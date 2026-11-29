package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.RouteInfo
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.Process
import androidx.annotation.Keep
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import kotlin.system.exitProcess

@Keep
class TetherUserService() : ITetherService.Stub() {
    private var injectedContext: Context? = null
    private val lock = Any()
    private val shutdownHook = Thread {
        runCatching { stopTether() }
    }

    private var parentToken: IBinder? = null
    private val parentDeathRecipient = IBinder.DeathRecipient {
        runCatching { stopTether() }
        exitProcess(0)
    }

    private var testNetworkManager: Any? = null
    private var testNetworkBinder: Binder? = null
    private var testNetworkCallback: ConnectivityManager.NetworkCallback? = null
    private var tunPfd: ParcelFileDescriptor? = null
    private var testInterfaceName: String? = null
    private var activeTetheringTypes: MutableSet<Int> = mutableSetOf()
    private var lastErrorMessage: String = ""

    constructor(context: Context) : this() {
        injectedContext = context
    }

    init {
        runCatching { Runtime.getRuntime().addShutdownHook(shutdownHook) }
    }

    override fun bindParentDeath(clientToken: IBinder?) {
        synchronized(lock) {
            runCatching { parentToken?.unlinkToDeath(parentDeathRecipient, 0) }
            parentToken = clientToken
            if (clientToken != null) {
                runCatching { clientToken.linkToDeath(parentDeathRecipient, 0) }
            }
        }
    }

    override fun startTetherTun(includeUsb: Boolean, mtu: Int): ParcelFileDescriptor? {
        synchronized(lock) {
            stopTetherLocked()
            lastErrorMessage = ""
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                lastErrorMessage = "Shizuku tethering requires Android 11+"
                return null
            }
            return try {
                val context = resolveShellContext()
                val cm = context.getSystemService(ConnectivityManager::class.java)
                    ?: error("ConnectivityManager unavailable")
                val tm = context.getSystemService("tethering")
                    ?: error("TetheringManager unavailable")
                val tnm = resolveTestNetworkManager(context)
                testNetworkManager = tnm

                val linkAddr = createLinkAddress(InetAddress.getByName(TEST_TUN_IP), TEST_TUN_PREFIX)
                val testIface = createTestTun(tnm, linkAddr)
                val pfd = extractTunPfd(testIface)
                val ifaceName = extractIfaceName(testIface)
                tunPfd = pfd
                testInterfaceName = ifaceName

                applyInterfaceMtu(ifaceName, mtu.coerceIn(1280, 1500))
                val keepalive = registerTestNetworkRequest(cm)
                testNetworkCallback = keepalive

                val binder = Binder()
                testNetworkBinder = binder
                setupTestNetwork(tnm, ifaceName, linkAddr, binder)

                setPreferTestNetworks(tm, cm, true)
                startTetheringTypes(context, tm, includeUsb)
                pfd
            } catch (error: Throwable) {
                lastErrorMessage = error.message ?: error::class.java.simpleName
                stopTetherLocked()
                null
            }
        }
    }

    override fun stopTether() {
        synchronized(lock) {
            stopTetherLocked()
        }
    }

    override fun isTetheringActive(): Boolean {
        synchronized(lock) {
            return testNetworkBinder != null && tunPfd != null
        }
    }

    override fun isWifiHotspotActive(): Boolean {
        return runCatching {
            val context = resolveShellContext()
            val wifiManager = context.getSystemService(WifiManager::class.java)
                ?: return false
            val stateMethod = wifiManager.javaClass.methods.firstOrNull {
                it.name == "getWifiApState" && it.parameterTypes.isEmpty()
            }
            if (stateMethod != null) {
                val state = (stateMethod.invoke(wifiManager) as? Int) ?: return false
                // 12 = WIFI_AP_STATE_ENABLING, 13 = WIFI_AP_STATE_ENABLED
                return state == 12 || state == 13
            }
            val enabledMethod = wifiManager.javaClass.methods.firstOrNull {
                it.name == "isWifiApEnabled" && it.parameterTypes.isEmpty()
            }
            (enabledMethod?.invoke(wifiManager) as? Boolean) ?: false
        }.getOrDefault(false)
    }

    override fun getLastError(): String {
        synchronized(lock) {
            return lastErrorMessage
        }
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    private fun resolveShellContext(): Context {
        if (Looper.getMainLooper() == null) {
            runCatching { Looper.prepareMainLooper() }
        }
        injectedContext?.let { existing ->
            if (existing.opPackageName == SHELL_PACKAGE || Process.myUid() == 0) {
                return existing
            }
            runCatching {
                val pkgCtx = existing.createPackageContext(SHELL_PACKAGE, Context.CONTEXT_IGNORE_SECURITY)
                return pkgCtx
            }
        }
        val atClass = Class.forName("android.app.ActivityThread")
        val thread = runCatching {
            atClass.getMethod("currentActivityThread").invoke(null)
        }.getOrNull() ?: atClass.getMethod("systemMain").invoke(null)
        val systemCtx = atClass.getMethod("getSystemContext").invoke(thread) as Context
        if (Process.myUid() == 2000) {
            runCatching {
                return systemCtx.createPackageContext(SHELL_PACKAGE, Context.CONTEXT_IGNORE_SECURITY)
            }
        }
        return systemCtx
    }

    @SuppressLint("WrongConstant")
    private fun resolveTestNetworkManager(context: Context): Any {
        context.getSystemService("test_network")?.let { return it }
        injectedContext?.getSystemService("test_network")?.let { return it }
        error("TestNetworkManager system service unavailable")
    }

    private fun createTestTun(tnm: Any, linkAddr: LinkAddress): Any {
        val methods = tnm.javaClass.methods.filter { it.name == "createTunInterface" }
        methods.firstOrNull {
            it.parameterTypes.size == 1 && Collection::class.java.isAssignableFrom(it.parameterTypes[0])
        }?.let { method ->
            return method.invoke(tnm, listOf(linkAddr))
                ?: error("createTunInterface(Collection) returned null")
        }
        methods.firstOrNull {
            it.parameterTypes.size == 1 && it.parameterTypes[0].isArray
        }?.let { method ->
            return method.invoke(tnm, arrayOf(linkAddr))
                ?: error("createTunInterface(Array) returned null")
        }
        error("No compatible TestNetworkManager.createTunInterface method found")
    }

    private fun extractTunPfd(testIface: Any): ParcelFileDescriptor {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getFileDescriptor" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getFileDescriptor not found")
        return method.invoke(testIface) as? ParcelFileDescriptor
            ?: error("TestNetworkInterface returned null file descriptor")
    }

    private fun extractIfaceName(testIface: Any): String {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getInterfaceName" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getInterfaceName not found")
        return method.invoke(testIface) as? String ?: "test0"
    }

    private fun applyInterfaceMtu(ifaceName: String, mtu: Int) {
        runCatching {
            val proc = ProcessBuilder("ip", "link", "set", "dev", ifaceName, "mtu", mtu.toString())
                .redirectErrorStream(true)
                .start()
            proc.waitFor(1500, TimeUnit.MILLISECONDS)
        }
    }

    private fun registerTestNetworkRequest(cm: ConnectivityManager): ConnectivityManager.NetworkCallback {
        val builder = NetworkRequest.Builder()
        runCatching {
            builder.javaClass.getMethod("clearCapabilities").invoke(builder)
        }.onFailure {
            builder.removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            builder.removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
        }
        val transportTest = runCatching {
            NetworkCapabilities::class.java.getField("TRANSPORT_TEST").getInt(null)
        }.getOrDefault(TRANSPORT_TEST_FALLBACK)
        builder.addTransportType(transportTest)
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = Unit
        }
        cm.requestNetwork(builder.build(), callback)
        return callback
    }

    private fun setupTestNetwork(
        tnm: Any,
        ifaceName: String,
        linkAddr: LinkAddress,
        binder: Binder,
    ) {
        val methods = tnm.javaClass.methods.filter { it.name == "setupTestNetwork" }
        methods.firstOrNull {
            val p = it.parameterTypes
            p.size == 2 && p[0] == String::class.java && IBinder::class.java.isAssignableFrom(p[1])
        }?.let { method ->
            method.invoke(tnm, ifaceName, binder)
            return
        }
        val lp = LinkProperties().apply {
            interfaceName = ifaceName
            setLinkAddresses(listOf(linkAddr))
            val anyV4 = Inet4Address.getByAddress(byteArrayOf(0, 0, 0, 0))
            val ipPrefix = IpPrefix(anyV4, 0)
            val route = Class.forName("android.net.RouteInfo")
                .getConstructor(IpPrefix::class.java, InetAddress::class.java, String::class.java)
                .newInstance(ipPrefix, null, ifaceName) as RouteInfo
            addRoute(route)
            setDnsServers(listOf(InetAddress.getByName(TEST_TUN_DNS_IP)))
        }
        methods.firstOrNull {
            val p = it.parameterTypes
            p.size == 4 &&
                p[0] == LinkProperties::class.java &&
                p[1] == Boolean::class.javaPrimitiveType &&
                IBinder::class.java.isAssignableFrom(p[3])
        }?.let { method ->
            method.invoke(tnm, lp, false, intArrayOf(), binder)
            return
        }
        error("No compatible TestNetworkManager.setupTestNetwork overload found")
    }

    private fun createLinkAddress(address: InetAddress, prefixLen: Int): LinkAddress {
        val ctor = LinkAddress::class.java.getConstructor(
            InetAddress::class.java,
            Int::class.javaPrimitiveType,
        )
        return ctor.newInstance(address, prefixLen)
    }

    private fun setPreferTestNetworks(
        tm: Any,
        cm: ConnectivityManager,
        prefer: Boolean,
    ) {
        val tmMethod = tm.javaClass.methods.firstOrNull {
            it.name == "setPreferTestNetworks" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Boolean::class.javaPrimitiveType
        }
        if (tmMethod != null) {
            tmMethod.invoke(tm, prefer)
            return
        }
        val cmMethod = cm.javaClass.methods.firstOrNull {
            it.name == "setPreferTestNetworks" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Boolean::class.javaPrimitiveType
        }
        if (cmMethod != null) {
            cmMethod.invoke(cm, prefer)
            return
        }
        if (prefer) {
            error("setPreferTestNetworks API unavailable on this ROM")
        }
    }

    private fun startTetheringTypes(
        context: Context,
        tm: Any,
        includeUsb: Boolean,
    ) {
        val directExecutor = Executor { command -> command.run() }
        val wifiStarted = invokeStartTethering(tm, TETHERING_WIFI, directExecutor)
        if (wifiStarted) {
            activeTetheringTypes.add(TETHERING_WIFI)
        } else {
            val hotspotFallback = startWifiHotspotFallback(context)
            if (!hotspotFallback) {
                error("Failed to start Wi-Fi hotspot via TetheringManager or WifiManager")
            }
            activeTetheringTypes.add(TETHERING_WIFI)
        }
        if (includeUsb && invokeStartTethering(tm, TETHERING_USB, directExecutor)) {
            activeTetheringTypes.add(TETHERING_USB)
        }
    }

    private fun invokeStartTethering(
        tm: Any,
        type: Int,
        executor: Executor,
    ): Boolean {
        return runCatching {
            val reqBuilderClass = Class.forName("android.net.TetheringManager\$TetheringRequest\$Builder")
            val builder = reqBuilderClass.getConstructor(Int::class.javaPrimitiveType).newInstance(type)
            runCatching {
                reqBuilderClass.getMethod("setExemptFromEntitlementCheck", Boolean::class.javaPrimitiveType)
                    .invoke(builder, true)
            }
            runCatching {
                reqBuilderClass.getMethod("setShouldShowEntitlementUi", Boolean::class.javaPrimitiveType)
                    .invoke(builder, false)
            }
            runCatching {
                reqBuilderClass.getMethod("setConnectivityScope", Int::class.javaPrimitiveType)
                    .invoke(builder, CONNECTIVITY_SCOPE_GLOBAL)
            }
            val request = reqBuilderClass.getMethod("build").invoke(builder)
            val callbackClass = Class.forName("android.net.TetheringManager\$StartTetheringCallback")
            val latch = CountDownLatch(1)
            var started = false
            val callback = Proxy.newProxyInstance(
                callbackClass.classLoader,
                arrayOf(callbackClass),
            ) { _, method, _ ->
                when (method.name) {
                    "onTetheringStarted" -> {
                        started = true
                        latch.countDown()
                    }
                    "onTetheringFailed" -> {
                        started = false
                        latch.countDown()
                    }
                }
                null
            }
            val startMethod = tm.javaClass.methods.first {
                it.name == "startTethering" &&
                    it.parameterTypes.size == 3 &&
                    it.parameterTypes[0].name.endsWith("TetheringRequest")
            }
            startMethod.invoke(tm, request, executor, callback)
            latch.await(4500, TimeUnit.MILLISECONDS)
            started
        }.getOrDefault(false)
    }

    private fun startWifiHotspotFallback(context: Context): Boolean {
        return runCatching {
            val wifiManager = context.getSystemService(WifiManager::class.java) ?: return false
            val method = wifiManager.javaClass.methods.firstOrNull {
                it.name == "startTetheredHotspot" && it.parameterTypes.size == 1
            } ?: return false
            (method.invoke(wifiManager, null) as? Boolean) ?: false
        }.getOrDefault(false)
    }

    private fun stopTetherLocked() {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        val cm = context?.getSystemService(ConnectivityManager::class.java)

        if (tm != null) {
            for (type in activeTetheringTypes.toList()) {
                runCatching {
                    val stopMethod = tm.javaClass.methods.firstOrNull {
                        it.name == "stopTethering" &&
                            it.parameterTypes.size == 1 &&
                            it.parameterTypes[0] == Int::class.javaPrimitiveType
                    }
                    if (stopMethod != null) {
                        stopMethod.invoke(tm, type)
                    } else {
                        val reqBuilderClass =
                            Class.forName("android.net.TetheringManager\$TetheringRequest\$Builder")
                        val builder = reqBuilderClass.getConstructor(Int::class.javaPrimitiveType)
                            .newInstance(type)
                        val request = reqBuilderClass.getMethod("build").invoke(builder)
                        val cbClass = Class.forName("android.net.TetheringManager\$StopTetheringCallback")
                        val cb = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { _, _, _ -> null }
                        val stopReqMethod = tm.javaClass.methods.firstOrNull {
                            it.name == "stopTethering" && it.parameterTypes.size == 3
                        }
                        stopReqMethod?.invoke(tm, request, Executor { it.run() }, cb)
                    }
                }
            }
        }
        if (context != null && TETHERING_WIFI in activeTetheringTypes) {
            runCatching {
                val wifiManager = context.getSystemService(WifiManager::class.java)
                wifiManager?.javaClass?.methods?.firstOrNull {
                    it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
                }?.invoke(wifiManager)
            }
        }
        activeTetheringTypes.clear()

        if (tm != null && cm != null) {
            runCatching { setPreferTestNetworks(tm, cm, false) }
        }

        val ifaceName = testInterfaceName
        val tnm = testNetworkManager
        val binder = testNetworkBinder
        if (tnm != null && binder != null) {
            runCatching {
                val teardown = tnm.javaClass.methods.firstOrNull {
                    it.name == "teardownTestNetwork" &&
                        it.parameterTypes.size == 1 &&
                        IBinder::class.java.isAssignableFrom(it.parameterTypes[0])
                }
                teardown?.invoke(tnm, binder)
            }
        }
        testNetworkBinder = null
        testNetworkManager = null
        testInterfaceName = null

        testNetworkCallback?.let { cb ->
            runCatching { cm?.unregisterNetworkCallback(cb) }
        }
        testNetworkCallback = null

        tunPfd?.let { pfd ->
            runCatching { pfd.close() }
        }
        tunPfd = null
        if (ifaceName != null) {
            runCatching {
                ProcessBuilder("ip", "link", "delete", ifaceName).start().waitFor(500, TimeUnit.MILLISECONDS)
            }
        }
    }

    private companion object {
        const val SHELL_PACKAGE = "com.android.shell"
        const val TEST_TUN_IP = "10.129.0.1"
        const val TEST_TUN_DNS_IP = "10.129.0.2"
        const val TEST_TUN_PREFIX = 24
        const val TRANSPORT_TEST_FALLBACK = 7
        const val TETHERING_WIFI = 0
        const val TETHERING_USB = 1
        const val CONNECTIVITY_SCOPE_GLOBAL = 1
    }
}
