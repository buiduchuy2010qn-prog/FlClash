package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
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
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import androidx.annotation.Keep
import java.io.File
import java.lang.reflect.Field
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess


@SuppressLint("WrongConstant", "PrivateApi")
internal fun TetherUserService.resolveTestNetworkManager(context: Context): Any {
    context.getSystemService("test_network")?.let { return it }
    runCatching {
        val sm = Class.forName("android.os.ServiceManager")
        val binder = sm.getMethod("getService", String::class.java)
            .invoke(null, "test_network") as? IBinder ?: return@runCatching null
        val stub = Class.forName("android.net.ITestNetworkManager\$Stub")
        val iface = stub.getMethod("asInterface", IBinder::class.java)
            .invoke(null, binder) ?: return@runCatching null
        val mgrClass = Class.forName("android.net.TestNetworkManager")
        mgrClass.declaredConstructors.firstOrNull { it.parameterTypes.size == 2 }?.let { ctor ->
            ctor.isAccessible = true
            return@runCatching ctor.newInstance(context, iface)
        }
        mgrClass.declaredConstructors.firstOrNull { it.parameterTypes.size == 1 }?.let { ctor ->
            ctor.isAccessible = true
            return@runCatching ctor.newInstance(iface)
        }
        null
    }.getOrNull()?.let { return it }
    error("TestNetworkManager system service unavailable")
}

internal fun TetherUserService.createTestTun(tnm: Any, linkAddr: LinkAddress): Any {
    val methods = tnm.javaClass.methods.filter { it.name == "createTunInterface" }
    methods.firstOrNull {
        it.parameterTypes.size == 1 && Collection::class.java.isAssignableFrom(it.parameterTypes[0])
    }?.let { method ->
        method.isAccessible = true
        return method.invoke(tnm, listOf(linkAddr))
            ?: error("createTunInterface(Collection) returned null")
    }
    methods.firstOrNull {
        it.parameterTypes.size == 1 && it.parameterTypes[0].isArray
    }?.let { method ->
        method.isAccessible = true
        return method.invoke(tnm, arrayOf(linkAddr))
            ?: error("createTunInterface(Array) returned null")
    }
    error("No compatible TestNetworkManager.createTunInterface method found")
}

internal fun TetherUserService.extractTunPfd(testIface: Any): ParcelFileDescriptor {
    val method = testIface.javaClass.methods.firstOrNull {
        it.name == "getFileDescriptor" && it.parameterTypes.isEmpty()
    } ?: error("TestNetworkInterface.getFileDescriptor not found")
    method.isAccessible = true
    return method.invoke(testIface) as? ParcelFileDescriptor
        ?: error("TestNetworkInterface returned null file descriptor")
}

internal fun TetherUserService.extractIfaceName(testIface: Any): String {
    val method = testIface.javaClass.methods.firstOrNull {
        it.name == "getInterfaceName" && it.parameterTypes.isEmpty()
    } ?: error("TestNetworkInterface.getInterfaceName not found")
    method.isAccessible = true
    return method.invoke(testIface) as? String ?: "test0"
}

internal fun TetherUserService.applyInterfaceMtu(ifaceName: String, mtu: Int) {
    runCatching {
        val proc = ProcessBuilder("ip", "link", "set", "dev", ifaceName, "mtu", mtu.toString())
            .redirectErrorStream(true)
            .start()
        proc.waitFor(1500, TimeUnit.MILLISECONDS)
    }
}

internal fun TetherUserService.registerTestNetworkRequest(
    cm: ConnectivityManager,
    networkSlot: AtomicReference<Network?>,
): ConnectivityManager.NetworkCallback {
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
        override fun onAvailable(network: Network) {
            networkSlot.compareAndSet(null, network)
        }

        override fun onLost(network: Network) {
            if (network == testNetwork) {
                testNetworkLost = true
            }
        }
    }
    val request = builder.build()
    val mainLooper = Looper.getMainLooper()
    if (mainLooper != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        runCatching {
            cm.requestNetwork(request, callback, Handler(mainLooper))
        }.onFailure {
            cm.requestNetwork(request, callback)
        }
    } else {
        cm.requestNetwork(request, callback)
    }
    return callback
}

@Suppress("DEPRECATION")
internal fun TetherUserService.awaitTestNetwork(
    cm: ConnectivityManager,
    ifaceName: String,
    networkSlot: AtomicReference<Network?>,
    timeoutMs: Long,
): Network? {
    val deadline = System.currentTimeMillis() + timeoutMs
    var found: Network? = null
    while (System.currentTimeMillis() < deadline) {
        val matched = runCatching {
            cm.allNetworks.firstOrNull { net ->
                cm.getLinkProperties(net)?.interfaceName == ifaceName
            }
        }.getOrNull()
        if (matched != null) {
            found = matched
            break
        }
        val fromCb = networkSlot.get()
        if (fromCb != null) {
            val cbIface = runCatching { cm.getLinkProperties(fromCb)?.interfaceName }.getOrNull()
            if (cbIface == null || cbIface == ifaceName) {
                found = fromCb
                break
            }
        }
        runCatching { Thread.sleep(80) }
    }
    val net = found ?: networkSlot.get() ?: return null
    val validatedDeadline = minOf(deadline, System.currentTimeMillis() + 1200L)
    while (System.currentTimeMillis() < validatedDeadline) {
        val validated = runCatching {
            cm.getNetworkCapabilities(net)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
        }.getOrDefault(false)
        if (validated) break
        runCatching { Thread.sleep(80) }
    }
    return net
}

internal fun TetherUserService.awaitUpstreamInterface(
    cm: ConnectivityManager,
    expectedIface: String,
    timeoutMs: Long,
): Boolean {
    val deadline = System.currentTimeMillis() + timeoutMs
    while (System.currentTimeMillis() < deadline) {
        val liveIface = liveUpstreamIface.get()
            ?: liveUpstreamNetwork.get()?.let { net ->
                runCatching { cm.getLinkProperties(net)?.interfaceName }.getOrNull()
            }
        if (liveIface.equals(expectedIface, ignoreCase = true)) {
            liveUpstreamIface.set(expectedIface)
            return true
        }
        val dump = readCommandOutput(
            listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep 'Current upstream interface' | head -n 1"),
        )
        val upstreams = parseDumpsysCurrentUpstreams(dump)
        if (upstreams.any { it.equals(expectedIface, ignoreCase = true) }) {
            liveUpstreamIface.set(expectedIface)
            return true
        }
        runCatching { Thread.sleep(200) }
    }
    return false
}

internal fun TetherUserService.setupTestNetwork(
    tnm: Any,
    ifaceName: String,
    linkAddr: LinkAddress,
    binder: Binder,
) {
    val lp = LinkProperties().apply {
        interfaceName = ifaceName
        runCatching { setLinkAddresses(listOf(linkAddr)) }
        runCatching {
            val anyV4 = Inet4Address.getByAddress(byteArrayOf(0, 0, 0, 0))
            val ipPrefix = IpPrefix(anyV4, 0)
            val routeCtor = Class.forName("android.net.RouteInfo")
                .getDeclaredConstructor(
                    IpPrefix::class.java,
                    InetAddress::class.java,
                    String::class.java,
                )
            routeCtor.isAccessible = true
            addRoute(routeCtor.newInstance(ipPrefix, null, ifaceName) as RouteInfo)
        }
        setDnsServers(
            listOf(
                InetAddress.getByName(TEST_TUN_DNS_IP),
                InetAddress.getByName(FALLBACK_PUBLIC_DNS_IP),
            ),
        )
    }
    val methods = tnm.javaClass.methods.filter { it.name == "setupTestNetwork" }
    var lastErr: Throwable? = null

    methods.firstOrNull {
        val p = it.parameterTypes
        p.size == 3 &&
            p[0] == LinkProperties::class.java &&
            p[1] == Boolean::class.javaPrimitiveType &&
            IBinder::class.java.isAssignableFrom(p[2])
    }?.let { method ->
        runCatching {
            method.isAccessible = true
            method.invoke(tnm, lp, true, binder)
            return
        }.onFailure { lastErr = it }
    }

    methods.firstOrNull {
        val p = it.parameterTypes
        p.size == 4 &&
            p[0] == LinkProperties::class.java &&
            p[1] == Boolean::class.javaPrimitiveType &&
            IBinder::class.java.isAssignableFrom(p[3])
    }?.let { method ->
        runCatching {
            method.isAccessible = true
            method.invoke(tnm, lp, true, intArrayOf(), binder)
            return
        }.onFailure { lastErr = it }
    }

    methods.firstOrNull {
        val p = it.parameterTypes
        p.size == 2 && p[0] == String::class.java && IBinder::class.java.isAssignableFrom(p[1])
    }?.let { method ->
        method.isAccessible = true
        method.invoke(tnm, ifaceName, binder)
        return
    }

    lastErr?.let { throw it }
    error("No compatible TestNetworkManager.setupTestNetwork overload found")
}

internal fun TetherUserService.createLinkAddress(address: InetAddress, prefixLen: Int): LinkAddress {
    val ctor = LinkAddress::class.java.getDeclaredConstructor(
        InetAddress::class.java,
        Int::class.javaPrimitiveType,
    )
    ctor.isAccessible = true
    return ctor.newInstance(address, prefixLen)
}

internal fun TetherUserService.setPreferTestNetworks(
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
        tmMethod.isAccessible = true
        tmMethod.invoke(tm, prefer)
        return
    }
    val cmMethod = cm.javaClass.methods.firstOrNull {
        it.name == "setPreferTestNetworks" &&
            it.parameterTypes.size == 1 &&
            it.parameterTypes[0] == Boolean::class.javaPrimitiveType
    }
    if (cmMethod != null) {
        cmMethod.isAccessible = true
        cmMethod.invoke(cm, prefer)
        return
    }
    if (prefer) {
        error("setPreferTestNetworks API unavailable on this ROM")
    }
}

internal fun TetherUserService.startTetheringTypes(
    context: Context,
    tm: Any,
    includeUsb: Boolean,
) {
    if (isWifiHotspotActiveInternal(context, tm)) {
        stopTetheringType(tm, TETHERING_WIFI)
        if (includeUsb) stopTetheringType(tm, TETHERING_USB)
        val deadline = System.currentTimeMillis() + 2000L
        while (System.currentTimeMillis() < deadline && isWifiHotspotActiveInternal(context, tm)) {
            runCatching { Thread.sleep(150L) }
        }
    }

    val callbackExecutor = tetheringCallbackExecutor
    val exemptErr = invokeStartTethering(tm, TETHERING_WIFI, callbackExecutor, exemptEntitlement = true)
    if (exemptErr == null) {
        activeTetheringTypes.add(TETHERING_WIFI)
    } else {
        val plainErr = invokeStartTethering(tm, TETHERING_WIFI, callbackExecutor, exemptEntitlement = false)
        if (plainErr == null) {
            activeTetheringTypes.add(TETHERING_WIFI)
        } else {
            val wifiErr = startWifiHotspotFallback(context)
            if (wifiErr != null) {
                error("Failed to start Wi-Fi hotspot: exempt[$exemptErr]; plain[$plainErr]; wifi[$wifiErr]")
            }
            activeTetheringTypes.add(TETHERING_WIFI)
        }
    }
    if (includeUsb) {
        val usbOk = invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = true) == null ||
            invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = false) == null
        if (usbOk) {
            activeTetheringTypes.add(TETHERING_USB)
        }
        val ethOk = invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = true) == null ||
            invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = false) == null
        if (ethOk) {
            activeTetheringTypes.add(TETHERING_ETHERNET)
        }
    }
}

internal fun TetherUserService.invokeStartTethering(
    tm: Any,
    type: Int,
    executor: Executor,
    exemptEntitlement: Boolean,
): String? {
    return try {
        val reqBuilderClass = Class.forName("android.net.TetheringManager\$TetheringRequest\$Builder")
        val builder = runCatching {
            reqBuilderClass.getConstructor(Int::class.javaPrimitiveType).newInstance(type)
        }.getOrElse {
            val b = reqBuilderClass.getConstructor().newInstance()
            reqBuilderClass.getMethod("setTetheringType", Int::class.javaPrimitiveType)
                .invoke(b, type)
            b
        }
        if (exemptEntitlement) {
            runCatching {
                reqBuilderClass.getMethod("setExemptFromEntitlementCheck", Boolean::class.javaPrimitiveType)
                    .invoke(builder, true)
            }
            runCatching {
                reqBuilderClass.getMethod("setShouldShowEntitlementUi", Boolean::class.javaPrimitiveType)
                    .invoke(builder, false)
            }
        }
        val request = reqBuilderClass.getMethod("build").invoke(builder)
        val callbackClass = Class.forName("android.net.TetheringManager\$StartTetheringCallback")
        val latch = CountDownLatch(1)
        var failureReason: String? = "timed out"
        val callback = Proxy.newProxyInstance(
            callbackClass.classLoader,
            arrayOf(callbackClass),
        ) { proxy, method, args ->
            when (method.name) {
                "onTetheringStarted" -> {
                    failureReason = null
                    latch.countDown()
                    null
                }
                "onTetheringFailed" -> {
                    val code = args?.firstOrNull()?.toString() ?: "?"
                    failureReason = "onTetheringFailed(error=$code)"
                    latch.countDown()
                    null
                }
                "hashCode" -> System.identityHashCode(proxy)
                "equals" -> proxy === args?.firstOrNull()
                "toString" -> "StartTetheringCallback"
                else -> null
            }
        }
        val startMethod = tm.javaClass.methods.first {
            it.name == "startTethering" &&
                it.parameterTypes.size == 3 &&
                it.parameterTypes[0].name.endsWith("TetheringRequest")
        }
        startMethod.isAccessible = true
        startMethod.invoke(tm, request, executor, callback)
        latch.await(5000, TimeUnit.MILLISECONDS)
        failureReason
    } catch (error: Throwable) {
        unwrapThrowableMessage(error)
    }
}

internal fun TetherUserService.startWifiHotspotFallback(context: Context): String? {
    val semOk = runCatching {
        val semWifi = context.getSystemService("sem_wifi") ?: return@runCatching false
        val semSet = semWifi.javaClass.methods.firstOrNull {
            it.name == "semSetWifiApEnabled" &&
                it.parameterTypes.size == 2 &&
                it.parameterTypes[1] == Boolean::class.javaPrimitiveType
        } ?: return@runCatching false
        semSet.isAccessible = true
        if ((semSet.invoke(semWifi, null, true) as? Boolean) != true) return@runCatching false
        val deadline = System.currentTimeMillis() + 2500L
        while (System.currentTimeMillis() < deadline && !isWifiHotspotActiveInternal(context, null)) {
            runCatching { Thread.sleep(150L) }
        }
        isWifiHotspotActiveInternal(context, null)
    }.getOrDefault(false)
    if (semOk) return null

    val legacyCmOk = runCatching {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) ?: return@runCatching false
        val cbClass = Class.forName("android.net.ConnectivityManager\$OnStartTetheringCallback")
        val startMethod = cm.javaClass.methods.firstOrNull {
            it.name == "startTethering" &&
                it.parameterTypes.size >= 3 &&
                it.parameterTypes[0] == Int::class.javaPrimitiveType &&
                it.parameterTypes[1] == Boolean::class.javaPrimitiveType &&
                cbClass.isAssignableFrom(it.parameterTypes[2])
        } ?: return@runCatching false
        val cb = if (cbClass.isInterface) {
            Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { _, _, _ -> null }
        } else {
            null
        }
        startMethod.isAccessible = true
        if (startMethod.parameterTypes.size == 3) {
            startMethod.invoke(cm, TETHERING_WIFI, false, cb)
        } else {
            startMethod.invoke(cm, TETHERING_WIFI, false, cb, Handler(Looper.getMainLooper()))
        }
        val deadline = System.currentTimeMillis() + 2500L
        while (System.currentTimeMillis() < deadline && !isWifiHotspotActiveInternal(context, null)) {
            runCatching { Thread.sleep(150L) }
        }
        isWifiHotspotActiveInternal(context, null)
    }.getOrDefault(false)
    if (legacyCmOk) return null

    val wifiErr = try {
        val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            ?: return startWifiHotspotViaCmd("wifi service unavailable")
        val method = wifiManager.javaClass.methods.firstOrNull {
            it.name == "startTetheredHotspot" && it.parameterTypes.size == 1
        }
        if (method != null) {
            method.isAccessible = true
            if ((method.invoke(wifiManager, null) as? Boolean) == true) return null
            "startTetheredHotspot returned false"
        } else {
            "startTetheredHotspot unavailable"
        }
    } catch (error: Throwable) {
        unwrapThrowableMessage(error)
    }
    return startWifiHotspotViaCmd(wifiErr)
}

internal fun TetherUserService.startWifiHotspotViaCmd(priorError: String): String? {
    val cmdOk = runCatching {
        val proc = ProcessBuilder("cmd", "connectivity", "start-tethering", "wifi")
            .redirectErrorStream(true)
            .start()
        val finished = proc.waitFor(4000L, TimeUnit.MILLISECONDS)
        if (!finished) {
            proc.destroyForcibly()
            false
        } else {
            proc.exitValue() == 0
        }
    }.getOrDefault(false)
    return if (cmdOk) null else priorError
}

internal fun TetherUserService.stopTetheringType(tm: Any, type: Int) {
    runCatching {
        val stopMethod = tm.javaClass.methods.firstOrNull {
            it.name == "stopTethering" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Int::class.javaPrimitiveType
        }
        if (stopMethod != null) {
            stopMethod.isAccessible = true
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
            stopReqMethod?.isAccessible = true
            stopReqMethod?.invoke(tm, request, Executor { it.run() }, cb)
        }
    }
}

internal fun TetherUserService.startExtraTetheringTypes(tm: Any) {
    val callbackExecutor = tetheringCallbackExecutor
    if (TETHERING_USB !in activeTetheringTypes) {
        val usbOk = invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = true) == null ||
            invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = false) == null
        if (usbOk) activeTetheringTypes.add(TETHERING_USB)
    }
    if (TETHERING_ETHERNET !in activeTetheringTypes) {
        val ethOk = invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = true) == null ||
            invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = false) == null
        if (ethOk) activeTetheringTypes.add(TETHERING_ETHERNET)
    }
}

internal fun TetherUserService.stopTestNetworkOnlyLocked(keepPreferTest: Boolean, context: Context?) {
    val tm = context?.getSystemService("tethering")
    val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
    if (!keepPreferTest && tm != null && cm != null) {
        runCatching { setPreferTestNetworks(tm, cm, false) }
    }

    testNetworkCallback?.let { cb ->
        runCatching { cm?.unregisterNetworkCallback(cb) }
    }
    testNetworkCallback = null

    (testTunInterface as? AutoCloseable)?.let { closeable ->
        runCatching { closeable.close() }
    }
    testTunInterface = null

    val ifaceName = testInterfaceName
    val tnm = testNetworkManager
    val net = testNetwork
    val binder = testNetworkBinder
    if (tnm != null) {
        var tornDown = false
        if (net != null) {
            tornDown = runCatching {
                val teardown = tnm.javaClass.methods.firstOrNull {
                    it.name == "teardownTestNetwork" &&
                        it.parameterTypes.size == 1 &&
                        it.parameterTypes[0] == Network::class.java
                } ?: return@runCatching false
                teardown.isAccessible = true
                teardown.invoke(tnm, net)
                true
            }.getOrDefault(false)
        }
        if (!tornDown && binder != null) {
            runCatching {
                val teardown = tnm.javaClass.methods.firstOrNull {
                    it.name == "teardownTestNetwork" &&
                        it.parameterTypes.size == 1 &&
                        IBinder::class.java.isAssignableFrom(it.parameterTypes[0])
                }
                teardown?.isAccessible = true
                teardown?.invoke(tnm, binder)
            }
        }
    }
    testNetwork = null
    testNetworkLost = false
    tetherReadyAtMs = 0L
    liveUpstreamNetwork.set(null)
    liveUpstreamIface.set(null)
    testNetworkBinder = null
    testNetworkManager = null
    testInterfaceName = null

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

internal fun TetherUserService.stopTetherLocked() {
    val context = runCatching { resolveShellContext() }.getOrNull()
    val tm = context?.getSystemService("tethering")
    unregisterSoftApCallback(context)
    unregisterTetheringEventCallback(tm)

    val typesToStop = (activeTetheringTypes + TETHERING_WIFI).distinct()
    if (tm != null) {
        for (type in typesToStop) {
            stopTetheringType(tm, type)
        }
    }
    if (context != null) {
        runCatching {
            val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            wifiManager?.javaClass?.methods?.firstOrNull {
                it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
            }?.invoke(wifiManager)
        }
        runCatching {
            val semWifi = context.getSystemService("sem_wifi")
            if (semWifi != null) {
                semWifi.javaClass.methods.firstOrNull {
                    it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
                }?.invoke(semWifi)
                semWifi.javaClass.methods.firstOrNull {
                    it.name == "semSetWifiApEnabled" && it.parameterTypes.size == 2 &&
                        it.parameterTypes[1] == Boolean::class.javaPrimitiveType
                }?.invoke(semWifi, null, false)
            }
        }
    }
    activeTetheringTypes.clear()

    stopTestNetworkOnlyLocked(keepPreferTest = false, context = context)
    if (blockedClientMacs.isNotEmpty()) {
        runCatching { applySoftApBlockedClients(emptySet()) }
        blockedClientMacs = emptySet()
    }
    if (Process.myUid() == 0) {
        runCatching {
            ProcessBuilder("sh", "-c", "iptables -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true")
                .start()
                .waitFor(1000L, TimeUnit.MILLISECONDS)
        }
    }
    restoreSoftApIdleTimeout(context)
    releaseShellKeepAwakeLocks()
}
