package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.os.Process
import android.os.SystemClock
import androidx.annotation.Keep
import java.lang.reflect.Proxy
import java.net.InetAddress
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess

@Keep
class TetherUserService() : ITetherService.Stub() {
    private var injectedContext: Context? = null
    private val lock = Any()
    private val keepAwake = TetherSoftApHelper.KeepAwakeAndTimeoutController()
    private val shutdownHook = Thread { runCatching { stopTether() } }

    @Volatile
    private var cachedShellContext: Context? = null
    @Volatile
    private var adbDaemonMode = false
    @Volatile
    private var parentDeathGeneration = 0L
    private var parentToken: IBinder? = null
    private val parentDeathRecipient = IBinder.DeathRecipient {
        if (!adbDaemonMode) {
            runCatching { stopTether() }
            exitProcess(0)
        } else {
            val gen = synchronized(lock) { ++parentDeathGeneration }
            val worker = Thread {
                runCatching { Thread.sleep(PARENT_DEATH_GRACE_MS) }
                synchronized(lock) {
                    if (parentDeathGeneration == gen &&
                        runCatching { parentToken?.pingBinder() == true }.getOrDefault(false).not()
                    ) {
                        runCatching { stopTetherLocked() }
                    }
                }
            }
            worker.isDaemon = true
            worker.start()
        }
    }

    private var testNetworkManager: Any? = null
    private var testNetworkBinder: Binder? = null
    private var testNetworkCallback: ConnectivityManager.NetworkCallback? = null
    private var testTunInterface: Any? = null
    @Volatile
    private var testNetwork: Network? = null
    @Volatile
    private var testNetworkLost = false
    private val upstreamLeakTracker = UpstreamLeakTracker()
    private val lastUpstreamDumpElapsedMs = AtomicLong(0L)
    private var tunPfd: ParcelFileDescriptor? = null
    private var testInterfaceName: String? = null
    private var pendingNetworkSlot: AtomicReference<Network?>? = null
    private var pendingReuseHotspot: Boolean = false
    private var pendingReusedActiveSession: Boolean = false
    private var activeTetheringTypes: MutableSet<Int> = mutableSetOf()
    private var tetheringEventCallback: Any? = null
    private var softApCallback: Any? = null
    private val liveWifiApState = AtomicInteger(-1)
    private val liveTetheredIfaces = AtomicReference<Set<String>>(emptySet())
    private val liveUpstreamNetwork = AtomicReference<Network?>(null)
    private val liveUpstreamIface = AtomicReference<String?>(null)
    private val clientCollector = TetherClientCollector()
    @Volatile
    private var blockedClientMacs: Set<String> = emptySet()
    private var lastErrorMessage: String = ""

    constructor(context: Context) : this() {
        injectedContext = context
    }

    init {
        exemptHiddenApis()
        runCatching { Runtime.getRuntime().addShutdownHook(shutdownHook) }
    }

    override fun bindParentDeath(clientToken: IBinder?) {
        synchronized(lock) {
            parentDeathGeneration++
            runCatching { parentToken?.unlinkToDeath(parentDeathRecipient, 0) }
            parentToken = clientToken
            if (clientToken != null) {
                runCatching { clientToken.linkToDeath(parentDeathRecipient, 0) }
            }
        }
    }

    override fun prepareTestTun(mtu: Int): ParcelFileDescriptor? {
        synchronized(lock) {
            lastErrorMessage = ""
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                stopTetherLocked()
                lastErrorMessage = "Shizuku tethering requires Android 11+"
                return null
            }
            return try {
                val context = resolveShellContext()
                val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                    ?: error("ConnectivityManager unavailable")
                val tm = context.getSystemService("tethering")
                    ?: error("TetheringManager unavailable")

                val existingPfd = tunPfd
                val existingIface = testInterfaceName
                val effectiveMtu = mtu.coerceIn(1280, 1500)
                if (existingPfd != null &&
                    testNetworkBinder != null &&
                    testNetwork != null &&
                    !testNetworkLost &&
                    existingIface != null &&
                    isTunInterfaceUp(existingIface)
                ) {
                    if (!liveUpstreamIface.get().equals(existingIface, ignoreCase = true)) {
                        runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, true) }
                        awaitUpstreamInterface(cm, existingIface, timeoutMs = 2500L)
                    }
                    val verifiedUpstream = if (liveUpstreamIface.get().equals(existingIface, ignoreCase = true)) {
                        existingIface
                    } else {
                        refreshObservedUpstream(cm, existingIface, forceDump = true)
                    }
                    if (!verifiedUpstream.isNullOrBlank() &&
                        verifiedUpstream.equals(existingIface, ignoreCase = true)
                    ) {
                        pendingNetworkSlot = null
                        pendingReuseHotspot = true
                        pendingReusedActiveSession = true
                        return ParcelFileDescriptor.dup(existingPfd.fileDescriptor)
                    }
                }

                val reuseHotspot = isWifiHotspotActiveInternal(context, tm)
                if (reuseHotspot) {
                    stopTestNetworkOnlyLocked(keepPreferTest = true, context = context)
                } else {
                    stopTetherLocked()
                }
                registerTetheringEventCallback(tm, cm)
                registerSoftApCallback(context)
                if (!reuseHotspot) {
                    runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, false) }
                }
                TetherNetworkBridge.setPreferTestNetworks(tm, cm, true)
                val tnm = TetherNetworkBridge.resolveTestNetworkManager(context)
                testNetworkManager = tnm

                val linkAddr = TetherNetworkBridge.createLinkAddress(InetAddress.getByName(TEST_TUN_IP), TEST_TUN_PREFIX)
                val testIface = TetherNetworkBridge.createTestTun(tnm, linkAddr)
                testTunInterface = testIface
                val pfd = TetherNetworkBridge.extractTunPfd(testIface)
                val ifaceName = TetherNetworkBridge.extractIfaceName(testIface)
                tunPfd = pfd
                testInterfaceName = ifaceName

                TetherNetworkBridge.applyInterfaceMtu(ifaceName, effectiveMtu)
                val networkSlot = AtomicReference<Network?>(null)
                val keepalive = TetherNetworkBridge.registerTestNetworkRequest(cm, networkSlot) { net ->
                    if (net == testNetwork) testNetworkLost = true
                }
                testNetworkCallback = keepalive

                val binder = Binder()
                testNetworkBinder = binder
                testNetworkLost = false
                TetherNetworkBridge.setupTestNetwork(tnm, ifaceName, linkAddr, binder, effectiveMtu)
                pendingNetworkSlot = networkSlot
                pendingReuseHotspot = reuseHotspot
                pendingReusedActiveSession = false
                ParcelFileDescriptor.dup(pfd.fileDescriptor)
            } catch (error: Throwable) {
                lastErrorMessage = unwrapThrowableMessage(error)
                stopTetherLocked()
                null
            }
        }
    }

    override fun activateTetherHotspot(includeUsb: Boolean): Boolean {
        synchronized(lock) {
            return try {
                val context = resolveShellContext()
                val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                    ?: error("ConnectivityManager unavailable")
                val tm = context.getSystemService("tethering")
                    ?: error("TetheringManager unavailable")
                val ifaceName = testInterfaceName
                    ?: error("Test network interface not prepared")
                if (testNetworkBinder == null || tunPfd == null || testNetworkLost) {
                    error("Test network ($ifaceName) lost before activation")
                }

                if (pendingReusedActiveSession) {
                    registerTetheringEventCallback(tm, cm)
                    registerSoftApCallback(context)
                    TetherNetworkBridge.setPreferTestNetworks(tm, cm, true)
                    val apActive = isWifiHotspotActiveInternal(context, tm)
                    keepAwake.acquireLocks(context)
                    keepAwake.disableIdleTimeout(context, allowSoftApConfigWrite = !apActive)
                    if (!apActive) {
                        startTetheringTypes(context, tm, includeUsb)
                    } else {
                        activeTetheringTypes.add(TETHERING_WIFI)
                        if (includeUsb) startExtraTetheringTypes(tm)
                    }
                } else {
                    val slot = pendingNetworkSlot ?: AtomicReference<Network?>(null)
                    val resolvedTestNet = TetherNetworkBridge.awaitTestNetwork(cm, ifaceName, slot, 6000L)
                        ?: throw IllegalStateException("Test network ($ifaceName) did not become ready")
                    testNetwork = resolvedTestNet

                    TetherNetworkBridge.setPreferTestNetworks(tm, cm, true)
                    val apAlreadyActive = pendingReuseHotspot && isWifiHotspotActiveInternal(context, tm)
                    keepAwake.acquireLocks(context)
                    keepAwake.disableIdleTimeout(context, allowSoftApConfigWrite = !apAlreadyActive)
                    if (!apAlreadyActive) {
                        startTetheringTypes(context, tm, includeUsb)
                    } else {
                        val locked = awaitUpstreamInterface(cm, ifaceName, 4500L) {
                            runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, true) }
                        }
                        if (!locked && TetherNetworkBridge.shouldBounceSoftApAfterUpstreamWait(
                                ifaceName,
                                refreshObservedUpstream(cm, ifaceName, forceDump = true),
                            )
                        ) {
                            startTetheringTypes(context, tm, includeUsb)
                        } else {
                            activeTetheringTypes.add(TETHERING_WIFI)
                            if (includeUsb) startExtraTetheringTypes(tm)
                        }
                    }
                }
                pendingNetworkSlot = null
                pendingReuseHotspot = false
                pendingReusedActiveSession = false
                upstreamLeakTracker.markReady(SystemClock.elapsedRealtime())
                true
            } catch (error: Throwable) {
                lastErrorMessage = unwrapThrowableMessage(error)
                stopTetherLocked()
                false
            }
        }
    }

    override fun startTetherTun(includeUsb: Boolean, mtu: Int): ParcelFileDescriptor? {
        val pfd = prepareTestTun(mtu) ?: return null
        if (!activateTetherHotspot(includeUsb)) {
            runCatching { pfd.close() }
            return null
        }
        return pfd
    }

    override fun stopTether() {
        synchronized(lock) { stopTetherLocked() }
    }

    private fun refreshObservedUpstream(
        cm: ConnectivityManager?,
        expectedIface: String?,
        forceDump: Boolean = false,
    ): String? = TetherNetworkBridge.refreshObservedUpstream(
        cm,
        expectedIface,
        liveUpstreamNetwork,
        liveUpstreamIface,
        lastUpstreamDumpElapsedMs,
        forceDump,
    )

    override fun isTetheringActive(): Boolean {
        val iface = synchronized(lock) {
            if (testNetworkBinder == null || tunPfd == null || testNetworkLost) return false
            testInterfaceName
        }
        if (iface.isNullOrBlank()) {
            keepAwake.refreshWakeLockIfNeeded()
            return true
        }
        if (!isTunInterfaceUp(iface)) return false
        val initialObserved = liveUpstreamIface.get()?.trim().orEmpty()
        if (initialObserved.equals(iface, ignoreCase = true)) {
            synchronized(lock) { upstreamLeakTracker.evaluate(iface, initialObserved, SystemClock.elapsedRealtime()) }
            keepAwake.refreshWakeLockIfNeeded()
            return true
        }
        val ctx = runCatching { resolveShellContext() }.getOrNull()
        val cm = ctx?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val tm = ctx?.getSystemService("tethering")
        val observed = refreshObservedUpstream(cm, iface, forceDump = false)
        val decision = synchronized(lock) { upstreamLeakTracker.evaluate(iface, observed, SystemClock.elapsedRealtime()) }
        return when (decision) {
            UpstreamHealthDecision.HEALTHY,
            UpstreamHealthDecision.HOLD_COOLDOWN,
            -> {
                keepAwake.refreshWakeLockIfNeeded()
                true
            }
            UpstreamHealthDecision.RELOCK_PREFER_TEST -> {
                val stillSame = synchronized(lock) { testNetworkBinder != null && !testNetworkLost && testInterfaceName == iface }
                if (stillSame && tm != null && cm != null) runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, true) }
                keepAwake.refreshWakeLockIfNeeded()
                true
            }
            UpstreamHealthDecision.HEAL_REQUIRED -> {
                val confirmed = refreshObservedUpstream(cm, iface, forceDump = true)
                if (!confirmed.isNullOrBlank() && confirmed.equals(iface, ignoreCase = true)) {
                    synchronized(lock) { upstreamLeakTracker.evaluate(iface, confirmed, SystemClock.elapsedRealtime()) }
                    keepAwake.refreshWakeLockIfNeeded()
                    true
                } else false
            }
        }
    }

    override fun isWifiHotspotActive(): Boolean = runCatching {
        val context = resolveShellContext()
        val tm = context.getSystemService("tethering")
        val active = isWifiHotspotActiveInternal(context, tm)
        if (!active && !isTetheringActive()) {
            TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(context)
        }
        active
    }.getOrDefault(false)

    override fun getUpstreamStatusJson(): String {
        val (expected, lost) = synchronized(lock) {
            testInterfaceName?.trim().orEmpty() to testNetworkLost
        }
        val cm = runCatching {
            resolveShellContext().getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        }.getOrNull()
        val observed = if (expected.isNotEmpty()) refreshObservedUpstream(cm, expected, forceDump = false).orEmpty() else ""
        val state = classifyUpstreamState(expected, observed, lost)
        return "{\"expected\":\"${TetherClientDiscovery.escapeJson(expected)}\"," +
            "\"observed\":\"${TetherClientDiscovery.escapeJson(observed)}\"," +
            "\"state\":\"${TetherClientDiscovery.escapeJson(state)}\"}"
    }

    override fun grantWriteSecureSettings(packageName: String?): Boolean =
        TetherShellContext.grantWriteSecureSettings(packageName)

    override fun applyDeveloperSettings(devEnabled: Int, adbEnabled: Int, adbWifiEnabled: Int): Boolean {
        val ctx = runCatching { resolveShellContext() }.getOrNull()
        return TetherShellContext.applyDeveloperSettings(ctx, devEnabled, adbEnabled, adbWifiEnabled)
    }

    private fun isAnyUsbTetherInterfaceUp(): Boolean = TetherNetworkBridge.isAnyUsbTetherInterfaceUp()

    override fun resetCellularNetwork(airplaneMode: Boolean, holdMs: Int): String {
        val ctx = runCatching { resolveShellContext() }.getOrNull()
        val hotspotActive = runCatching {
            isWifiHotspotActive() ||
                isTetheringActive() ||
                liveTetheredIfaces.get().isNotEmpty() ||
                isAnyUsbTetherInterfaceUp()
        }.getOrDefault(false)
        return TetherCellularReset.resetCellularNetwork(ctx, airplaneMode, holdMs, hotspotActive)
    }

    override fun getLastError(): String = synchronized(lock) { lastErrorMessage }

    override fun getContractVersion(): Int = CONTRACT_VERSION

    override fun attachClient(client: IBinder?) {
        if (client != null) TetherMain.onAttached(client)
    }

    override fun destroyService() {
        runCatching { stopTether() }
        exitProcess(0)
    }

    override fun respawnFromApk(apkPath: String?, libPath: String?, packageName: String?, secret: String?): Boolean {
        runCatching { stopTether() }
        return TetherMain.respawnFromApk(apkPath, libPath, packageName, secret)
    }

    override fun getConnectedClientsJson(): String {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val wifiStarted = synchronized(lock) { TETHERING_WIFI in activeTetheringTypes }
        return clientCollector.collectConnectedClientsJson(
            context = context,
            wifiTetheringStarted = wifiStarted,
            liveWifiApState = liveWifiApState.get(),
            liveTetheredIfaces = liveTetheredIfaces.get(),
        )
    }

    override fun getClientTrafficStatsJson(): String {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val (iface, wifiStarted) = synchronized(lock) {
            testInterfaceName to (TETHERING_WIFI in activeTetheringTypes)
        }
        return clientCollector.collectClientTrafficStatsJson(
            context = context,
            testInterfaceName = iface,
            wifiTetheringStarted = wifiStarted,
            liveWifiApState = liveWifiApState.get(),
            liveTetheredIfaces = liveTetheredIfaces.get(),
        )
    }

    override fun setBlockedClientMacs(macs: Array<String>?): Boolean {
        val normalized = linkedSetOf<String>()
        if (macs != null) {
            for (raw in macs) normalizeMac(raw)?.let(normalized::add)
        }
        blockedClientMacs = normalized
        val softApOk = runCatching {
            TetherSoftApHelper.applySoftApBlockedClients(resolveShellContext(), normalized)
        }.getOrDefault(false)
        val iptablesOk = if (Process.myUid() == 0) {
            TetherSoftApHelper.applyIptablesBlockedClients(normalized)
        } else {
            false
        }
        return softApOk || iptablesOk
    }

    override fun getBlockedClientMacsJson(): String {
        val sb = StringBuilder("[")
        blockedClientMacs.forEachIndexed { idx, mac ->
            if (idx > 0) sb.append(',')
            sb.append('"').append(TetherClientDiscovery.escapeJson(mac)).append('"')
        }
        sb.append(']')
        return sb.toString()
    }

    override fun isClientBlockingSupported(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R || Process.myUid() == 0

    override fun getSoftApConfigJson(): String = runCatching {
        TetherSoftApHelper.getSoftApConfigJson(resolveShellContext())
    }.getOrDefault("{\"supported\":false}")

    override fun updateSoftApConfig(ssid: String?, passphrase: String?, hidden: Boolean): Boolean {
        val ctx = runCatching { resolveShellContext() }.getOrElse { err ->
            lastErrorMessage = unwrapThrowableMessage(err)
            return false
        }
        val (ok, err) = TetherSoftApHelper.updateSoftApConfig(ctx, ssid, passphrase, hidden)
        lastErrorMessage = err
        return ok
    }

    internal fun keepAdbPersistentInShell(appPackageName: String? = null) {
        TetherShellContext.keepAdbPersistentInShell(resolveShellContext(), appPackageName)
    }

    internal fun setAdbDaemonMode(enabled: Boolean) {
        adbDaemonMode = enabled
    }

    internal fun shellContextForBroadcast(): Context = resolveShellContext()

    private fun resolveShellContext(): Context {
        cachedShellContext?.let { return it }
        val base = injectedContext ?: acquireBaseContextOnMainLooper()
            ?: error("Unable to acquire Android Context in shell process")
        return TetherShellContext.buildShellContext(base).also { cachedShellContext = it }
    }

    private fun isTunInterfaceUp(ifaceName: String?): Boolean = TetherNetworkBridge.isTunInterfaceUp(ifaceName)

    private fun isWifiHotspotActiveInternal(context: Context, tm: Any?): Boolean {
        val apState = TetherSoftApHelper.readWifiManagerApState(context, liveWifiApState.get())
        if (apState == 12 || apState == 13) return true
        if (apState == 10 || apState == 11) {
            if (TETHERING_USB in activeTetheringTypes || TETHERING_ETHERNET in activeTetheringTypes) {
                if (liveTetheredIfaces.get().any { TetherClientDiscovery.isUsbOrEthInterfaceName(it) }) return true
                if (TetherNetworkBridge.hasTetheredIfaces(tm)) return true
            }
            return false
        }
        val reported = liveTetheredIfaces.get()
        if (reported.any { isDownstreamHotspotInterfaceName(it) }) return true
        if (TetherNetworkBridge.hasTetheredIfaces(tm)) return true
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE)
        if (TetherNetworkBridge.hasTetheredIfaces(cm)) return true
        val wifiStarted = synchronized(lock) { TETHERING_WIFI in activeTetheringTypes }
        if (clientCollector.hasActiveDownstreamHotspotInterface(context, wifiStarted, apState, reported)) {
            return true
        }
        val ipLinkUp = TetherClientDiscovery.readCommandOutput(listOf("sh", "-c", "ip -o link show up 2>/dev/null"))
        return isHotspotActiveFromShellOutputs(ipLinkUp, "")
    }

    @SuppressLint("PrivateApi")
    private fun registerSoftApCallback(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || softApCallback != null) return
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
            val cbClass = Class.forName("android.net.wifi.WifiManager\$SoftApCallback")
            val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
                when (method.name) {
                    "onStateChanged" -> {
                        val st = args?.firstOrNull() as? Int
                        if (st != null) {
                            liveWifiApState.set(st)
                            if (st == 10 || st == 11) clientCollector.onSoftApDisabled()
                        }
                        null
                    }
                    "onConnectedClientsChanged" -> {
                        clientCollector.onSoftApClientsChanged(args)
                        null
                    }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.firstOrNull()
                    "toString" -> "SoftApCallback"
                    else -> null
                }
            }
            val reg = wm.javaClass.methods.firstOrNull {
                it.name == "registerSoftApCallback" &&
                    it.parameterTypes.size == 2 &&
                    Executor::class.java.isAssignableFrom(it.parameterTypes[0])
            } ?: return
            reg.isAccessible = true
            reg.invoke(wm, TetherNetworkBridge.tetheringCallbackExecutor, proxy)
            softApCallback = proxy
        }
    }

    private fun unregisterSoftApCallback(context: Context?) {
        val cb = softApCallback
        softApCallback = null
        liveWifiApState.set(-1)
        clientCollector.clearSoftApState()
        if (cb == null || context == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
            val unreg = wm.javaClass.methods.firstOrNull {
                it.name == "unregisterSoftApCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(wm, cb)
        }
    }

    private fun registerTetheringEventCallback(tm: Any, cm: ConnectivityManager? = null) {
        if (tetheringEventCallback != null) return
        runCatching {
            val cbClass = Class.forName("android.net.TetheringManager\$TetheringEventCallback")
            val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
                when (method.name) {
                    "onTetheredInterfacesChanged" -> {
                        val raw = args?.firstOrNull()
                        val names = when (raw) {
                            is Collection<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                            is Array<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                            else -> emptySet()
                        }
                        liveTetheredIfaces.set(names)
                        null
                    }
                    "onUpstreamChanged" -> {
                        val net = args?.firstOrNull() as? Network
                        liveUpstreamNetwork.set(net)
                        val upstreamIface = net?.let { n ->
                            runCatching { cm?.getLinkProperties(n)?.interfaceName }.getOrNull()
                        }
                        liveUpstreamIface.set(upstreamIface)
                        null
                    }
                    "onClientsChanged" -> {
                        clientCollector.onTetheringClientsChanged(args?.firstOrNull())
                        null
                    }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.firstOrNull()
                    "toString" -> "TetheringEventCallback"
                    else -> null
                }
            }
            val reg = tm.javaClass.methods.firstOrNull {
                it.name == "registerTetheringEventCallback" && it.parameterTypes.size == 2
            } ?: return
            reg.isAccessible = true
            reg.invoke(tm, TetherNetworkBridge.tetheringCallbackExecutor, proxy)
            tetheringEventCallback = proxy
        }
    }

    private fun unregisterTetheringEventCallback(tm: Any?) {
        val cb = tetheringEventCallback ?: return
        tetheringEventCallback = null
        liveTetheredIfaces.set(emptySet())
        liveUpstreamNetwork.set(null)
        liveUpstreamIface.set(null)
        clientCollector.clearTetheringCallbackClients()
        if (tm == null) return
        runCatching {
            val unreg = tm.javaClass.methods.firstOrNull {
                it.name == "unregisterTetheringEventCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(tm, cb)
        }
    }

    private fun awaitUpstreamInterface(
        cm: ConnectivityManager,
        expectedIface: String,
        timeoutMs: Long,
        onMidWaitNudge: (() -> Unit)? = null,
    ): Boolean = TetherNetworkBridge.awaitUpstreamInterface(
        cm,
        expectedIface,
        timeoutMs,
        liveUpstreamIface,
        liveUpstreamNetwork,
        onMidWaitNudge,
    )

    private fun startTetheringTypes(context: Context, tm: Any, includeUsb: Boolean) {
        if (isWifiHotspotActiveInternal(context, tm)) {
            TetherNetworkBridge.stopTetheringType(tm, TETHERING_WIFI)
            if (includeUsb) TetherNetworkBridge.stopTetheringType(tm, TETHERING_USB)
            val deadline = System.currentTimeMillis() + 2000L
            while (System.currentTimeMillis() < deadline && isWifiHotspotActiveInternal(context, tm)) {
                runCatching { Thread.sleep(150L) }
            }
        }
        val executor = TetherNetworkBridge.tetheringCallbackExecutor
        val exemptErr = TetherNetworkBridge.invokeStartTethering(tm, TETHERING_WIFI, executor, exemptEntitlement = true)
        if (exemptErr == null) {
            activeTetheringTypes.add(TETHERING_WIFI)
        } else {
            val plainErr = TetherNetworkBridge.invokeStartTethering(tm, TETHERING_WIFI, executor, exemptEntitlement = false)
            if (plainErr == null) {
                activeTetheringTypes.add(TETHERING_WIFI)
            } else {
                val wifiErr = TetherSoftApHelper.startWifiHotspotFallback(context) {
                    isWifiHotspotActiveInternal(context, null)
                }
                if (wifiErr != null) {
                    error("Failed to start Wi-Fi hotspot: exempt[$exemptErr]; plain[$plainErr]; wifi[$wifiErr]")
                }
                activeTetheringTypes.add(TETHERING_WIFI)
            }
        }
        if (includeUsb) startExtraTetheringTypes(tm)
    }

    private fun startExtraTetheringTypes(tm: Any) {
        val executor = TetherNetworkBridge.tetheringCallbackExecutor
        if (TETHERING_USB !in activeTetheringTypes) {
            val usbOk = TetherNetworkBridge.invokeStartTethering(tm, TETHERING_USB, executor, true) == null ||
                TetherNetworkBridge.invokeStartTethering(tm, TETHERING_USB, executor, false) == null
            if (usbOk) activeTetheringTypes.add(TETHERING_USB)
        }
        if (TETHERING_ETHERNET !in activeTetheringTypes) {
            val ethOk = TetherNetworkBridge.invokeStartTethering(tm, TETHERING_ETHERNET, executor, true) == null ||
                TetherNetworkBridge.invokeStartTethering(tm, TETHERING_ETHERNET, executor, false) == null
            if (ethOk) activeTetheringTypes.add(TETHERING_ETHERNET)
        }
    }

    private fun stopTestNetworkOnlyLocked(keepPreferTest: Boolean, context: Context?) {
        val tm = context?.getSystemService("tethering")
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (!keepPreferTest && tm != null && cm != null) {
            runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, false) }
        }
        testNetworkCallback?.let { cb -> runCatching { cm?.unregisterNetworkCallback(cb) } }
        testNetworkCallback = null
        (testTunInterface as? AutoCloseable)?.let { runCatching { it.close() } }
        testTunInterface = null

        val ifaceName = testInterfaceName
        TetherNetworkBridge.teardownTestNetwork(testNetworkManager, testNetwork, testNetworkBinder)
        testNetwork = null
        testNetworkLost = false
        upstreamLeakTracker.reset()
        liveUpstreamNetwork.set(null)
        liveUpstreamIface.set(null)
        testNetworkBinder = null
        testNetworkManager = null
        testInterfaceName = null
        pendingNetworkSlot = null
        pendingReuseHotspot = false
        pendingReusedActiveSession = false
        tunPfd?.let { runCatching { it.close() } }
        tunPfd = null
        if (ifaceName != null) {
            runCatching {
                ProcessBuilder("ip", "link", "delete", ifaceName).start().waitFor(500, TimeUnit.MILLISECONDS)
            }
        }
    }

    private fun stopTetherLocked() {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        unregisterSoftApCallback(context)
        unregisterTetheringEventCallback(tm)

        val typesToStop = (activeTetheringTypes + TETHERING_WIFI).distinct()
        if (tm != null) {
            for (type in typesToStop) TetherNetworkBridge.stopTetheringType(tm, type)
        }
        TetherSoftApHelper.stopSoftApManagers(context)
        activeTetheringTypes.clear()

        stopTestNetworkOnlyLocked(keepPreferTest = false, context = context)
        if (blockedClientMacs.isNotEmpty() && context != null) {
            runCatching { TetherSoftApHelper.applySoftApBlockedClients(context, emptySet()) }
            blockedClientMacs = emptySet()
        }
        if (Process.myUid() == 0) {
            TetherSoftApHelper.clearIptablesBlockedClients()
        }
        keepAwake.restoreIdleTimeout(context)
        keepAwake.releaseLocks()
    }

    internal companion object {
        const val CONTRACT_VERSION = 18
        const val SHELL_PACKAGE = TetherShellContext.SHELL_PACKAGE
        const val TEST_TUN_IP = "10.129.0.1"
        const val TEST_TUN_DNS_IP = "10.129.0.2"
        const val FALLBACK_PUBLIC_DNS_IP = "1.1.1.1"
        const val TEST_TUN_PREFIX = 24
        const val TRANSPORT_TEST_FALLBACK = 7
        const val TETHERING_WIFI = 0
        const val TETHERING_USB = 1
        const val TETHERING_ETHERNET = 5
        private const val PARENT_DEATH_GRACE_MS = 30_000L

        internal val tetheringCallbackExecutor: Executor
            get() = TetherNetworkBridge.tetheringCallbackExecutor

        fun exemptHiddenApis() = TetherShellContext.exemptHiddenApis()

        fun acquireBaseContextOnMainLooper(): Context? = TetherShellContext.acquireBaseContextOnMainLooper()

        fun unwrapThrowableMessage(error: Throwable): String = TetherClientDiscovery.unwrapThrowableMessage(error)

        internal fun resolveCellularResetStrategy(
            requestedAirplane: Boolean,
            uid: Int,
            adbEnabled: Int,
            wifiConnected: Boolean,
            hotspotActive: Boolean = false,
            adbWifiEnabled: Int = 0,
        ): Pair<String, Boolean> = TetherClientDiscovery.resolveCellularResetStrategy(
            requestedAirplane,
            uid,
            adbEnabled,
            wifiConnected,
            hotspotActive,
            adbWifiEnabled,
        )

        fun isDownstreamHotspotInterfaceName(name: String): Boolean =
            TetherClientDiscovery.isDownstreamHotspotInterfaceName(name)

        internal fun classifyUpstreamState(expectedIface: String?, observedIface: String?, testNetworkLost: Boolean): String =
            TetherClientDiscovery.classifyUpstreamState(expectedIface, observedIface, testNetworkLost)

        internal fun isPrivateHotspotIpv4(host: String): Boolean = TetherClientDiscovery.isPrivateHotspotIpv4(host)

        internal fun isWlan0HotspotIpv4(host: String, wifiTetheringStarted: Boolean, apExplicitlyDisabled: Boolean): Boolean =
            TetherClientDiscovery.isWlan0HotspotIpv4(host, wifiTetheringStarted, apExplicitlyDisabled)

        internal fun isHotspotActiveFromShellOutputs(ipLinkUpOutput: String, dumpsysOutput: String): Boolean =
            TetherClientDiscovery.isHotspotActiveFromShellOutputs(ipLinkUpOutput, dumpsysOutput)

        internal fun parseNeighborClients(
            ipNeighOutput: String,
            procArpOutput: String,
            leasesOutput: String = "",
            includeWlan0: Boolean = false,
        ): List<Triple<String, String, String>> =
            TetherClientDiscovery.parseNeighborClients(ipNeighOutput, procArpOutput, leasesOutput, includeWlan0)

        internal fun parseIpv6NeighborClients(
            ip6NeighOutput: String,
            includeWlan0: Boolean = false,
        ): List<Triple<String, String, String>> =
            TetherClientDiscovery.parseIpv6NeighborClients(ip6NeighOutput, includeWlan0)

        internal fun parseDumpsysTetheringClients(dumpsysOutput: String): List<Triple<String, String, String>> =
            TetherClientDiscovery.parseDumpsysTetheringClients(dumpsysOutput)

        internal fun parseSemWifiApStaList(raw: Any?): List<Triple<String, String, String>> =
            TetherClientDiscovery.parseSemWifiApStaList(raw)

        internal fun enrichClientsWithMetaCache(
            clients: List<Triple<String, String, String>>,
            cache: MutableMap<String, Pair<String, String>>,
        ): List<Triple<String, String, String>> = TetherClientDiscovery.enrichClientsWithMetaCache(clients, cache)

        internal fun mergeConnectedClients(
            primary: List<Triple<String, String, String>>,
            secondary: List<Triple<String, String, String>>,
        ): List<Triple<String, String, String>> = TetherClientDiscovery.mergeConnectedClients(primary, secondary)

        internal fun parseDumpsysCurrentUpstreams(dumpsysOutput: String): List<String> =
            TetherClientDiscovery.parseDumpsysCurrentUpstreams(dumpsysOutput)

        internal fun isUpstreamLeaked(expectedIface: String?, observedUpstreamIface: String?): Boolean =
            TetherClientDiscovery.isUpstreamLeaked(expectedIface, observedUpstreamIface)

        internal fun normalizeMac(raw: String): String? = TetherClientDiscovery.normalizeMac(raw)

        internal fun parseProcNetDevBytes(content: String, ifaceName: String): Pair<Long, Long> =
            TetherClientDiscovery.parseProcNetDevBytes(content, ifaceName)

        internal fun parseIwStationDump(output: String): Map<String, Pair<Long, Long>> =
            TetherClientDiscovery.parseIwStationDump(output)

        internal fun formatWifiQrPayload(ssid: String, passphrase: String, hidden: Boolean = false): String =
            TetherClientDiscovery.formatWifiQrPayload(ssid, passphrase, hidden)

        internal fun encodeClientsJson(clients: List<Triple<String, String, String>>): String =
            TetherClientDiscovery.encodeClientsJson(clients)
    }
}
