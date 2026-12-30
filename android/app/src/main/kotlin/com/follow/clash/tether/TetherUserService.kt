package com.follow.clash.tether

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.os.Process
import android.os.SystemClock
import androidx.annotation.Keep
import java.net.InetAddress
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess

@Keep
class TetherUserService() : ITetherService.Stub() {
    private var injectedContext: Context? = null
    private val lock = Any()
    private val keepAwake = TetherSoftApHelper.KeepAwakeAndTimeoutController()
    private val exitCleanupDone = AtomicBoolean(false)
    private val shutdownHook = Thread { runCatching { cleanupForProcessExit() } }

    @Volatile
    private var cachedShellContext: Context? = null
    @Volatile
    private var adbDaemonMode = false
    @Volatile
    private var parentDeathGeneration = 0L
    private var ownsTetherSession = false
    private var hotspotOwnedByHelper = false
    private var standaloneHotspotStarted = false
    private var savedSoftApConfigBeforeBandFallback: Any? = null
    private var parentToken: IBinder? = null
    private val parentDeathRecipient = IBinder.DeathRecipient {
        val gen = synchronized(lock) { ++parentDeathGeneration }
        Thread {
            runCatching { Thread.sleep(PARENT_DEATH_GRACE_MS) }
            val shouldExit = synchronized(lock) {
                val successor = hasSuccessorHelperActiveLocked()
                val action = TetherUpstreamInspector.resolveParentDeathAction(
                    adbDaemonMode = adbDaemonMode,
                    ownsSession = ownsTetherSession,
                    successorOwnsUpstream = successor,
                    generationChanged = parentDeathGeneration != gen,
                    parentAlive = runCatching { parentToken?.pingBinder() == true }.getOrDefault(false),
                    ownsHotspot = hotspotOwnedByHelper || standaloneHotspotStarted,
                )
                when (action) {
                    ParentDeathAction.IGNORE -> false
                    ParentDeathAction.STOP_AND_KEEP_ALIVE -> { runCatching { stopTetherLocked() }; false }
                    ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_KEEP_ALIVE -> { runCatching { stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = !successor) }; false }
                    ParentDeathAction.STOP_AND_EXIT -> { runCatching { stopTetherLocked() }; true }
                    ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_EXIT -> { runCatching { stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = !successor) }; true }
                    ParentDeathAction.EXIT_ONLY -> { runCatching { releaseCallbacksAndLocksOnlyLocked() }; true }
                }
            }
            if (shouldExit) {
                exitCleanupDone.set(true)
                runCatching { Runtime.getRuntime().removeShutdownHook(shutdownHook) }
                exitProcess(0)
            }
        }.apply { isDaemon = true }.start()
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
            var reuseHotspot = false
            return try {
                val context = resolveShellContext()
                val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                    ?: error("ConnectivityManager unavailable")
                val tm = context.getSystemService("tethering")
                    ?: error("TetheringManager unavailable")
                if (!TetherNetworkBridge.isPreferTestNetworksAvailable(tm, cm)) {
                    error("setPreferTestNetworks API unavailable on this ROM (Android ${Build.VERSION.SDK_INT})")
                }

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
                    val observedList = TetherUpstreamInspector.queryObservedUpstreams()
                    if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(existingIface, observedList)) {
                        liveUpstreamIface.set(existingIface)
                        lastUpstreamDumpElapsedMs.set(SystemClock.elapsedRealtime())
                        ownsTetherSession = true
                        pendingNetworkSlot = null
                        pendingReuseHotspot = true
                        pendingReusedActiveSession = true
                        return ParcelFileDescriptor.dup(existingPfd.fileDescriptor)
                    }
                }

                reuseHotspot = isWifiHotspotActiveInternal(context, tm)
                if (reuseHotspot) {
                    stopTestNetworkOnlyLocked(keepPreferTest = true, context = context)
                } else if (ownsTetherSession || activeTetheringTypes.isNotEmpty() || testInterfaceName != null) {
                    stopTetherLocked()
                } else {
                    stopTestNetworkOnlyLocked(keepPreferTest = false, context = context)
                }
                ownsTetherSession = true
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
                if (reuseHotspot) stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = true) else stopTetherLocked()
                null
            }
        }
    }

    override fun activateTetherHotspot(includeUsb: Boolean): Boolean =
        activateHotspotInternal(includeUsb, attachOnly = false)

    override fun activateTetherHotspotAttachOnly(includeUsb: Boolean): Boolean =
        activateHotspotInternal(includeUsb, attachOnly = true)

    private fun activateHotspotInternal(includeUsb: Boolean, attachOnly: Boolean): Boolean {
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

                ownsTetherSession = true
                if (pendingReusedActiveSession) {
                    registerTetheringEventCallback(tm, cm)
                    registerSoftApCallback(context)
                    TetherNetworkBridge.setPreferTestNetworks(tm, cm, true)
                } else {
                    val slot = pendingNetworkSlot ?: AtomicReference<Network?>(null)
                    val resolvedTestNet = TetherNetworkBridge.awaitTestNetwork(cm, ifaceName, slot, 6000L)
                        ?: throw IllegalStateException("Test network ($ifaceName) did not become ready")
                    testNetwork = resolvedTestNet
                    if (attachOnly || pendingReuseHotspot) {
                        runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, false) }
                        runCatching { Thread.sleep(60L) }
                    }
                    TetherNetworkBridge.setPreferTestNetworks(tm, cm, true)
                }
                val apAlreadyActive = (pendingReusedActiveSession || pendingReuseHotspot || attachOnly) &&
                    isWifiHotspotActiveInternal(context, tm)
                if (attachOnly) hotspotOwnedByHelper = false else if (!pendingReusedActiveSession && !apAlreadyActive) hotspotOwnedByHelper = true
                keepAwake.acquireLocks(context)
                keepAwake.disableIdleTimeout(context, allowSoftApConfigWrite = !apAlreadyActive && !attachOnly)
                val stopConflicting = { stopConflictingDownstreamsLocked(tm, includeUsb, restartAllNonWifi = false) }
                val markWifiAndExtras = {
                    activeTetheringTypes.add(TETHERING_WIFI)
                    if (includeUsb) startExtraTetheringTypes(tm)
                }
                val verify: (Long) -> Boolean = { timeout -> verifyUpstreamLocked(cm, tm, ifaceName, timeout) }
                val queryObserved = { TetherUpstreamInspector.queryObservedUpstreams() }
                val onObserved: (String?) -> Unit = { primary ->
                    liveUpstreamIface.set(primary)
                    lastUpstreamDumpElapsedMs.set(SystemClock.elapsedRealtime())
                }
                if (attachOnly) {
                    TetherDownstreamController.attachToExistingHotspotWithVerification(
                        apAlreadyActive, stopConflicting, markWifiAndExtras, verify, queryObserved, ifaceName, onObserved,
                        isApStillActive = { isWifiHotspotActiveInternal(context, tm) },
                        rebindActiveHotspotOnce = { startTetheringTypes(context, tm, includeUsb) },
                    )
                } else {
                    TetherDownstreamController.activateHotspotWithVerification(
                        pendingReusedActiveSession, apAlreadyActive, stopConflicting,
                        { hotspotOwnedByHelper = true; startTetheringTypes(context, tm, includeUsb) }, markWifiAndExtras,
                        verify, queryObserved, ifaceName, onObserved, UPSTREAM_VERIFY_TIMEOUT_MS,
                    )
                }
                pendingNetworkSlot = null
                pendingReuseHotspot = false
                pendingReusedActiveSession = false
                lastUpstreamDumpElapsedMs.set(SystemClock.elapsedRealtime())
                upstreamLeakTracker.markReady(SystemClock.elapsedRealtime())
                true
            } catch (error: Throwable) {
                lastErrorMessage = unwrapThrowableMessage(error)
                if (attachOnly) stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = true) else stopTetherLocked()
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

    override fun detachTetherKeepHotspot() {
        synchronized(lock) { stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = true) }
    }

    override fun startSystemWifiHotspot(): Boolean = synchronized(lock) {
        lastErrorMessage = ""
        runCatching {
            val ctx = resolveShellContext()
            val tm = ctx.getSystemService("tethering") ?: error("TetheringManager unavailable")
            registerTetheringEventCallback(tm, ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager)
            registerSoftApCallback(ctx)
            TetherDownstreamController.startStandaloneWifiHotspot(ctx, tm, ::isWifiHotspotActiveInternal) {
                if (savedSoftApConfigBeforeBandFallback == null) savedSoftApConfigBeforeBandFallback = it
            }.also { if (it) standaloneHotspotStarted = true }
        }.onFailure { lastErrorMessage = unwrapThrowableMessage(it) }.getOrDefault(false)
    }

    override fun stopSystemWifiHotspot(): Boolean = synchronized(lock) {
        standaloneHotspotStarted = false
        val ctx = runCatching { resolveShellContext() }.getOrNull() ?: return false
        TetherDownstreamController.stopStandaloneWifiHotspot(ctx, ::isWifiHotspotActiveInternal).also {
            savedSoftApConfigBeforeBandFallback?.let { cfg -> TetherSoftApBandFallback.restoreSoftApConfiguration(ctx, cfg) }
            savedSoftApConfigBeforeBandFallback = null
        }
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
        val ctx = runCatching { resolveShellContext() }.getOrNull()
        val cm = ctx?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val tm = ctx?.getSystemService("tethering")
        return TetherDownstreamController.evaluateUpstreamHealth(
            iface = iface,
            cm = cm,
            tm = tm,
            liveUpstreamNetwork = liveUpstreamNetwork,
            liveUpstreamIface = liveUpstreamIface,
            lastUpstreamDumpElapsedMs = lastUpstreamDumpElapsedMs,
            evaluateTracker = { obs ->
                synchronized(lock) { upstreamLeakTracker.evaluate(iface, obs, SystemClock.elapsedRealtime()) }
            },
            stillOwnsSession = {
                synchronized(lock) { testNetworkBinder != null && !testNetworkLost && testInterfaceName == iface }
            },
            onHealthy = { keepAwake.refreshWakeLockIfNeeded() },
        )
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

    override fun destroy() {
        runCatching { Runtime.getRuntime().removeShutdownHook(shutdownHook) }
        runCatching { cleanupForProcessExit() }
        exitProcess(0)
    }

    override fun destroyService() {
        runCatching { Runtime.getRuntime().removeShutdownHook(shutdownHook) }
        runCatching { cleanupForProcessExit() }
        exitProcess(0)
    }

    override fun respawnFromApk(apkPath: String?, libPath: String?, packageName: String?, secret: String?): Boolean =
        TetherMain.respawnFromApk(apkPath, libPath, packageName, secret) {
            runCatching { Runtime.getRuntime().removeShutdownHook(shutdownHook) }
            runCatching { cleanupForProcessExit() }
        }

    override fun getConnectedClientsJson(): String {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val wifiStarted = synchronized(lock) { TETHERING_WIFI in activeTetheringTypes || standaloneHotspotStarted }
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
            testInterfaceName to (TETHERING_WIFI in activeTetheringTypes || standaloneHotspotStarted)
        }
        return clientCollector.collectClientTrafficStatsJson(
            context = context,
            testInterfaceName = iface,
            wifiTetheringStarted = wifiStarted,
            liveWifiApState = liveWifiApState.get(),
            liveTetheredIfaces = liveTetheredIfaces.get(),
        )
    }

    override fun setBlockedClientMacs(macs: Array<String>?): Boolean = synchronized(lock) {
        val normalized = linkedSetOf<String>()
        if (macs != null) {
            for (raw in macs) normalizeMac(raw)?.let(normalized::add)
        }
        if (normalized.isNotEmpty() && !ownsTetherSession && !standaloneHotspotStarted) {
            return@synchronized false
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
        softApOk || iptablesOk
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

    override fun updateSoftApConfig(ssid: String?, passphrase: String?, hidden: Boolean): Boolean =
        updateSoftApConfigEx(ssid, passphrase, hidden, -1, -1, -1)

    override fun updateSoftApConfigEx(
        ssid: String?, passphrase: String?, hidden: Boolean, band: Int, securityType: Int, wifi6Mode: Int,
    ): Boolean {
        val ctx = runCatching { resolveShellContext() }.getOrElse { err ->
            lastErrorMessage = unwrapThrowableMessage(err)
            return false
        }
        val (ok, err) = TetherSoftApHelper.updateSoftApConfig(ctx, ssid, passphrase, hidden, band, securityType, wifi6Mode)
        if (ok) synchronized(lock) { savedSoftApConfigBeforeBandFallback = null }
        lastErrorMessage = err
        return ok
    }

    internal fun keepAdbPersistentInShell(appPackageName: String? = null) =
        TetherShellContext.keepAdbPersistentInShell(resolveShellContext(), appPackageName)

    internal fun setAdbDaemonMode(enabled: Boolean) { adbDaemonMode = enabled }

    internal fun shellContextForBroadcast(): Context = resolveShellContext()

    private fun resolveShellContext(): Context {
        cachedShellContext?.let { return it }
        val base = injectedContext ?: acquireBaseContextOnMainLooper()
            ?: error("Unable to acquire Android Context in shell process")
        return TetherShellContext.buildShellContext(base).also { cachedShellContext = it }
    }

    private fun isTunInterfaceUp(ifaceName: String?): Boolean = TetherNetworkBridge.isTunInterfaceUp(ifaceName)

    private fun isWifiHotspotActiveInternal(context: Context, tm: Any?): Boolean =
        TetherDownstreamController.isWifiHotspotActive(
            context, tm, liveWifiApState.get(), synchronized(lock) { activeTetheringTypes.toSet() },
            liveTetheredIfaces.get(), clientCollector,
        )

    private fun registerSoftApCallback(context: Context) {
        if (softApCallback == null) softApCallback = TetherCallbackBridge.registerSoftApCallback(context, liveWifiApState, clientCollector)
    }

    private fun unregisterSoftApCallback(context: Context?) {
        val cb = softApCallback ?: return
        softApCallback = null
        TetherCallbackBridge.unregisterSoftApCallback(context, cb, liveWifiApState, clientCollector)
    }

    private fun registerTetheringEventCallback(tm: Any, cm: ConnectivityManager? = null) {
        if (tetheringEventCallback == null) {
            tetheringEventCallback = TetherCallbackBridge.registerTetheringEventCallback(
                tm, cm, liveTetheredIfaces, liveUpstreamNetwork, liveUpstreamIface, clientCollector,
            )
        }
    }

    private fun unregisterTetheringEventCallback(tm: Any?) {
        val cb = tetheringEventCallback ?: return
        tetheringEventCallback = null
        TetherCallbackBridge.unregisterTetheringEventCallback(
            tm, cb, liveTetheredIfaces, liveUpstreamNetwork, liveUpstreamIface, clientCollector,
        )
    }

    private fun awaitUpstreamInterface(
        cm: ConnectivityManager,
        expectedIface: String,
        timeoutMs: Long,
        onMidWaitNudge: (() -> Unit)? = null,
    ): Boolean = TetherNetworkBridge.awaitUpstreamInterface(
        cm, expectedIface, timeoutMs, liveUpstreamIface, liveUpstreamNetwork, onMidWaitNudge, testNetwork,
    )

    private fun verifyUpstreamLocked(cm: ConnectivityManager, tm: Any, expectedIface: String, timeoutMs: Long): Boolean =
        awaitUpstreamInterface(cm, expectedIface, timeoutMs) {
            runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, true) }
        }

    private fun stopConflictingDownstreamsLocked(tm: Any, includeUsb: Boolean, restartAllNonWifi: Boolean) =
        TetherDownstreamController.stopConflictingDownstreams(
            tm, includeUsb, restartAllNonWifi, activeTetheringTypes, liveTetheredIfaces.get(), ::isAnyUsbTetherInterfaceUp,
        )

    private fun startTetheringTypes(context: Context, tm: Any, includeUsb: Boolean) =
        TetherDownstreamController.startTetheringTypes(
            context, tm, includeUsb, activeTetheringTypes, liveTetheredIfaces.get(),
            ::isWifiHotspotActiveInternal, ::isAnyUsbTetherInterfaceUp,
        ) { prevCfg -> if (savedSoftApConfigBeforeBandFallback == null) savedSoftApConfigBeforeBandFallback = prevCfg }

    private fun startExtraTetheringTypes(tm: Any) =
        TetherDownstreamController.startExtraTetheringTypes(tm, activeTetheringTypes)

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
        if (ifaceName != null && TetherNetworkBridge.canMutateNetlink() && TetherUpstreamInspector.isSysClassNetPresent(ifaceName)) {
            runCatching {
                ProcessBuilder("ip", "link", "delete", ifaceName).start().waitFor(500, TimeUnit.MILLISECONDS)
            }
        }
    }

    private fun hasSuccessorHelperActiveLocked(): Boolean {
        if (TetherUpstreamInspector.hasLiveSiblingTestTunInterface(testInterfaceName)) return true
        val observed = runCatching { TetherUpstreamInspector.queryObservedUpstreams() }.getOrDefault(emptyList())
        return TetherUpstreamInspector.hasSuccessorTestTunUpstream(testInterfaceName, observed)
    }

    private fun releaseCallbacksAndLocksOnlyLocked() {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        unregisterSoftApCallback(context)
        unregisterTetheringEventCallback(tm)
        keepAwake.releaseLocks()
    }

    private fun stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest: Boolean = false) {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        unregisterSoftApCallback(context)
        unregisterTetheringEventCallback(tm)
        activeTetheringTypes.clear()
        stopTestNetworkOnlyLocked(keepPreferTest = !clearPreferTest, context = context)
        val savedBandCfg = savedSoftApConfigBeforeBandFallback
        if (savedBandCfg != null) {
            TetherSoftApBandFallback.restoreSoftApConfiguration(context, savedBandCfg)
        }
        savedSoftApConfigBeforeBandFallback = null
        if (clearPreferTest) {
            if (blockedClientMacs.isNotEmpty() && context != null) {
                runCatching { TetherSoftApHelper.applySoftApBlockedClients(context, emptySet()) }
                blockedClientMacs = emptySet()
            }
            if (Process.myUid() == 0) TetherSoftApHelper.clearIptablesBlockedClients()
            keepAwake.restoreIdleTimeout(context)
        }
        ownsTetherSession = false
        hotspotOwnedByHelper = false
        keepAwake.releaseLocks()
    }

    private fun cleanupForProcessExit() {
        if (!exitCleanupDone.compareAndSet(false, true)) return
        synchronized(lock) {
            val successor = hasSuccessorHelperActiveLocked()
            when {
                !ownsTetherSession -> releaseCallbacksAndLocksOnlyLocked()
                successor || (!hotspotOwnedByHelper && !standaloneHotspotStarted) ->
                    stopOwnResourcesWithoutTouchingSoftApLocked(clearPreferTest = !successor)
                else -> stopTetherLocked()
            }
        }
    }

    private fun stopTetherLocked() {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val expectedIface = testInterfaceName
        val typesToStop = (activeTetheringTypes + TETHERING_WIFI).distinct()
        if (context != null) {
            TetherDownstreamController.stopAllDownstreamsAndWait(
                context = context,
                tm = tm,
                cm = cm,
                expectedIface = expectedIface,
                typesToStop = typesToStop,
                liveUpstreamIface = liveUpstreamIface,
                isWifiApActive = ::isWifiHotspotActiveInternal,
                isAnyUsbUp = ::isAnyUsbTetherInterfaceUp,
            )
        }
        unregisterSoftApCallback(context)
        unregisterTetheringEventCallback(tm)
        activeTetheringTypes.clear()

        stopTestNetworkOnlyLocked(keepPreferTest = false, context = context)
        val savedBandCfg = savedSoftApConfigBeforeBandFallback
        savedSoftApConfigBeforeBandFallback = null
        if (savedBandCfg != null) {
            TetherSoftApBandFallback.restoreSoftApConfiguration(context, savedBandCfg)
        }
        if (blockedClientMacs.isNotEmpty() && context != null) {
            runCatching { TetherSoftApHelper.applySoftApBlockedClients(context, emptySet()) }
            blockedClientMacs = emptySet()
        }
        if (Process.myUid() == 0) {
            TetherSoftApHelper.clearIptablesBlockedClients()
        }
        ownsTetherSession = false
        hotspotOwnedByHelper = false
        standaloneHotspotStarted = false
        keepAwake.restoreIdleTimeout(context)
        keepAwake.releaseLocks()
    }

    internal companion object {
        const val CONTRACT_VERSION = 21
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
        private const val UPSTREAM_VERIFY_TIMEOUT_MS = 6_000L

        internal val tetheringCallbackExecutor: Executor get() = TetherNetworkBridge.tetheringCallbackExecutor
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
            requestedAirplane, uid, adbEnabled, wifiConnected, hotspotActive, adbWifiEnabled,
        )

        fun isDownstreamHotspotInterfaceName(name: String): Boolean = TetherClientDiscovery.isDownstreamHotspotInterfaceName(name)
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
        internal fun parseIpv6NeighborClients(ip6NeighOutput: String, includeWlan0: Boolean = false): List<Triple<String, String, String>> =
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
