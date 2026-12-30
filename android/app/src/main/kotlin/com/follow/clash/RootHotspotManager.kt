package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkRequest
import android.net.wifi.WifiManager
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.content.ContextCompat
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.service.VpnService
import com.follow.clash.tether.AdbHelperRegistry
import com.follow.clash.tether.HotspotAutoHookController
import com.follow.clash.tether.HotspotClientStore
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.io.File
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread

/**
 * Routes tethered hotspot/USB interfaces through the active Android VPN TUN
 * interface (`tun*` / `utun*`) using root `iptables` + `ip6tables` + `ip rule`
 * NAT, DNS port-53 DNAT, anti-4G/IPv6 leak kill-switch, TCP MSS clamping,
 * MAC blocking, WakeLock/WifiLock keep-awake, and automatic event-driven
 * rule re-application on hotspot/tether/network changes.
 */
object RootHotspotManager {
    private const val SENTINEL = RootHotspotScripts.SENTINEL
    internal const val RULE_PREF = RootHotspotScripts.RULE_PREF
    internal const val DEFAULT_DNS_TARGET = RootHotspotScripts.DEFAULT_DNS_TARGET
    private const val SU_TIMEOUT_SECONDS = 12L
    private const val CLIENT_READ_TIMEOUT_SECONDS = 3L
    internal const val CLIENT_CACHE_MS = 20_000L
    private const val REAPPLY_DEBOUNCE_MS = 800L
    private const val HOTSPOT_IFACE_WAIT_MS = 4_000L
    private const val PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_ROOT_HOTSPOT_ACTIVE = "root_hotspot_active"
    private const val ACTION_WIFI_AP_STATE_CHANGED = "android.net.wifi.WIFI_AP_STATE_CHANGED"
    private const val ACTION_TETHER_STATE_CHANGED = "android.net.conn.TETHER_STATE_CHANGED"
    private val CANDIDATE_IFACE_REGEX get() = RootHotspotScripts.CANDIDATE_IFACE_REGEX
    private val WHITESPACE_REGEX get() = RootHotspotScripts.WHITESPACE_REGEX
    private val scriptLock = Any()

    // Long-lived daemon executor — never shut down (safe for ConnectivityManager callbacks).
    private val reapplyExecutor = Executors.newSingleThreadScheduledExecutor { r ->
        Thread(r, "flclash-root-hotspot-reapply").apply { isDaemon = true }
    }

    @Volatile
    private var restoreAfterVpnRestart = false

    @Volatile
    private var startedSystemHotspotByRoot = false

    @Volatile
    private var activeBlockedMacs: Set<String> = emptySet()

    @Volatile
    private var lastClientReadElapsedMs = 0L

    @Volatile
    private var cachedClients: List<Map<String, String>> = emptyList()

    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null
    private var tetherReceiver: BroadcastReceiver? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var registeredContext: Context? = null
    private var pendingReapply: ScheduledFuture<*>? = null

    private val mutableActiveState = MutableStateFlow(false)

    val activeStateFlow: StateFlow<Boolean> = mutableActiveState.asStateFlow()

    val isActive: Boolean
        get() = mutableActiveState.value

    internal val isPendingRestartRestore: Boolean
        get() = restoreAfterVpnRestart

    private val enableTransitionDepth = AtomicInteger(0)

    val isEnableInProgress: Boolean
        get() = enableTransitionDepth.get() > 0

    fun beginEnableTransition() {
        enableTransitionDepth.incrementAndGet()
    }

    fun endEnableTransition() {
        enableTransitionDepth.updateAndGet { current -> if (current > 0) current - 1 else 0 }
    }

    internal fun sanitizeBlockedMacs(macs: Iterable<String>): List<String> =
        RootHotspotScripts.sanitizeBlockedMacs(macs)

    internal fun parseUpstreamDefaultRouteIfaces(ipRouteTableAllOutput: String): Set<String> {
        val result = linkedSetOf<String>()
        for (rawLine in ipRouteTableAllOutput.lineSequence()) {
            val line = rawLine.trim()
            if (!line.startsWith("default ")) continue
            val tokens = line.split(WHITESPACE_REGEX)
            if ("via" !in tokens) continue
            for (i in 0 until tokens.size - 1) {
                if (tokens[i] == "dev") {
                    val dev = tokens[i + 1].trim()
                    if (dev.isNotEmpty()) result += dev
                }
            }
        }
        return result
    }

    internal fun filterDownstreamInterfaces(
        candidateIfaces: Iterable<String>,
        tunIface: String,
        upstreamDefaultIfaces: Set<String>,
    ): List<String> = candidateIfaces
        .map { it.trim() }
        .filter { iface ->
            iface.isNotEmpty() &&
                CANDIDATE_IFACE_REGEX.matches(iface) &&
                iface != tunIface &&
                iface !in upstreamDefaultIfaces
        }
        .distinct()

    internal fun shouldCleanupOnDisableIfActive(
        inMemoryActive: Boolean,
        persistedActive: Boolean,
    ): Boolean = inMemoryActive || persistedActive

    internal fun shouldCleanupOnAppLaunch(
        inMemoryActive: Boolean,
        persistedActive: Boolean,
        isVpnRunning: Boolean,
    ): Boolean = !inMemoryActive && persistedActive && !isVpnRunning

    internal fun shouldRestoreAfterVpnRestart(
        restorePending: Boolean,
        inMemoryActive: Boolean,
        isVpnRunning: Boolean,
        isStandbyActive: Boolean,
    ): Boolean = (restorePending || inMemoryActive) && isVpnRunning && !isStandbyActive

    internal fun shouldEnableHotspot(
        hasSuBinary: Boolean,
        isStandbyActive: Boolean,
    ): Boolean = hasSuBinary && !isStandbyActive

    internal fun parseTunRouteTable(
        ipRouteTableAllOutput: String,
        tunIface: String,
    ): String? {
        val targetDev = tunIface.trim()
        if (targetDev.isEmpty()) return null
        var fallback: String? = null
        for (rawLine in ipRouteTableAllOutput.lineSequence()) {
            val tokens = rawLine.trim().split(WHITESPACE_REGEX)
            if (tokens.size < 4) continue
            var matchedDev = false
            var table: String? = null
            for (i in 0 until tokens.size - 1) {
                if (tokens[i] == "dev" && tokens[i + 1] == targetDev) {
                    matchedDev = true
                }
                if (tokens[i] == "table") {
                    table = tokens[i + 1]
                }
            }
            if (!matchedDev || table.isNullOrEmpty() || table == "local" || table == "main") {
                continue
            }
            if (tokens[0] == "default") {
                return table
            }
            if (fallback == null) {
                fallback = table
            }
        }
        return fallback
    }

    internal fun buildEnableScript(
        blockedMacs: Iterable<String> = emptyList(),
        dnsTarget: String = DEFAULT_DNS_TARGET,
    ): String = RootHotspotScripts.buildEnableScript(blockedMacs, dnsTarget)

    internal fun buildDisableScript(): String = RootHotspotScripts.buildDisableScript()

    internal fun buildReadClientsScript(): String = RootHotspotScripts.buildReadClientsScript()

    internal fun parseRootClientsOutput(rawOutput: String): List<Map<String, String>> =
        RootHotspotScripts.parseRootClientsOutput(rawOutput)

    fun readConnectedClients(): List<Map<String, String>> {
        if (!isActive || !hasSuBinary()) return emptyList()
        val now = SystemClock.elapsedRealtime()
        if (lastClientReadElapsedMs > 0L && now - lastClientReadElapsedMs < CLIENT_CACHE_MS) {
            return cachedClients
        }
        val nonRoot = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) readLocalClientsWithoutSu() else null
        val raw = nonRoot ?: runSuCapture(buildReadClientsScript(), CLIENT_READ_TIMEOUT_SECONDS) ?: return cachedClients
        val parsed = parseRootClientsOutput(raw)
        cachedClients = parsed
        lastClientReadElapsedMs = SystemClock.elapsedRealtime()
        return parsed
    }

    private fun readLocalClientsWithoutSu(): String? = runCatching {
        val proc = ProcessBuilder("sh", "-c", buildReadClientsScript()).redirectErrorStream(true).start()
        if (!proc.waitFor(CLIENT_READ_TIMEOUT_SECONDS, TimeUnit.SECONDS)) {
            proc.destroyForcibly()
            return null
        }
        val out = proc.inputStream.bufferedReader().use { it.readText() }
        if (proc.exitValue() == 0 && out.contains("===NEIGH===") && !out.contains("Permission denied", ignoreCase = true)) {
            out
        } else {
            null
        }
    }.getOrNull()

    private fun hasLiveDownstreamIpv4Interface(): Boolean = runCatching {
        val ifaces = NetworkInterface.getNetworkInterfaces() ?: return false
        while (ifaces.hasMoreElements()) {
            val ni = ifaces.nextElement()
            val name = ni.name.orEmpty()
            if (!CANDIDATE_IFACE_REGEX.matches(name) || !ni.isUp || ni.isLoopback) continue
            val addrs = ni.inetAddresses
            while (addrs.hasMoreElements()) {
                val addr = addrs.nextElement()
                if (addr is Inet4Address && !addr.isLoopbackAddress && !addr.isLinkLocalAddress) return true
            }
        }
        false
    }.getOrDefault(false)

    private fun ensureSystemHotspotStartedLocked(app: Context, enforcePreferredMatch: Boolean = false): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val helper = runCatching { RootTetherLauncher.launchOrAttach(app) }.getOrNull() ?: return false
        if (runCatching { helper.isWifiHotspotActive }.getOrDefault(false)) return false
        if (HotspotAutoHookController.startBlockReason(
                app,
                HotspotAutoHookController.MODE_ROOT_IPTABLES,
                startWifi = true,
                enforcePreferredMatch = enforcePreferredMatch,
            ) != null
        ) {
            return false
        }
        val started = runCatching { helper.startSystemWifiHotspot() }.getOrDefault(false)
        if (!started) return false
        val deadline = SystemClock.elapsedRealtime() + HOTSPOT_IFACE_WAIT_MS
        while (SystemClock.elapsedRealtime() < deadline) {
            if (hasLiveDownstreamIpv4Interface()) {
                runCatching { Thread.sleep(250L) }
                break
            }
            runCatching { Thread.sleep(200L) }
        }
        return true
    }

    fun syncBlockedMacs(context: Context, blockedMacs: Set<String>): Boolean = synchronized(scriptLock) {
        val sanitized = sanitizeBlockedMacs(blockedMacs).toSet()
        if (sanitized == activeBlockedMacs && !isActive) return true
        activeBlockedMacs = sanitized
        if (!isActive || !hasSuBinary()) return true
        runSuScript(buildEnableScript(blockedMacs = sanitized))
    }

    fun prepareForVpnRestart(context: Context? = null) {
        synchronized(scriptLock) {
            val app = resolveContext(context)
            if (shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) {
                restoreAfterVpnRestart = true
            }
        }
    }

    fun clearPendingRestartRestore() {
        synchronized(scriptLock) {
            restoreAfterVpnRestart = false
        }
    }

    internal fun shouldEnforcePreferredModeOnEnable(isAutomaticRestore: Boolean): Boolean =
        isAutomaticRestore

    fun restoreAfterVpnRestartIfNeeded(context: Context) {
        restoreAfterVpnRestartIfNeededWith(
            isVpnRunning = { ServiceState.isVpnRunning },
            isStandbyActive = { VpnService.isStandbyActive },
            enableAction = {
                enableLocked(
                    context,
                    autoStartSystemHotspot = false,
                    enforcePreferredMatch = shouldEnforcePreferredModeOnEnable(isAutomaticRestore = true),
                )
            },
        )
    }

    internal fun restoreAfterVpnRestartIfNeededWith(
        isVpnRunning: () -> Boolean,
        isStandbyActive: () -> Boolean,
        enableAction: () -> Boolean,
    ): Boolean = synchronized(scriptLock) {
        if (!shouldRestoreAfterVpnRestart(
                restorePending = restoreAfterVpnRestart,
                inMemoryActive = isActive,
                isVpnRunning = isVpnRunning(),
                isStandbyActive = isStandbyActive(),
            )
        ) {
            return false
        }
        restoreAfterVpnRestart = false
        enableAction()
    }

    fun enable(context: Context, autoStartSystemHotspot: Boolean = true): Boolean = synchronized(scriptLock) {
        restoreAfterVpnRestart = false
        enableLocked(
            context,
            autoStartSystemHotspot = autoStartSystemHotspot,
            enforcePreferredMatch = shouldEnforcePreferredModeOnEnable(isAutomaticRestore = false),
        )
    }

    private fun enableLocked(
        context: Context,
        autoStartSystemHotspot: Boolean = true,
        enforcePreferredMatch: Boolean = false,
    ): Boolean {
        val app = context.applicationContext
        if (HotspotAutoHookController.startBlockReason(
                app,
                HotspotAutoHookController.MODE_ROOT_IPTABLES,
                enforcePreferredMatch = enforcePreferredMatch,
            ) != null
        ) {
            return false
        }
        if (!shouldEnableHotspot(hasSuBinary = hasSuBinary(), isStandbyActive = VpnService.isStandbyActive)) {
            mutableActiveState.value = false
            setPersistedActive(app, false)
            releaseKeepAwakeLocks()
            unregisterMonitorsLocked()
            if (!ShizukuTetherManager.isActive()) {
                LiveTelemetry.updateHotspot(false, 0)
            }
            HotspotTileService.requestSync(app)
            return false
        }
        val startedHotspotNow = if (autoStartSystemHotspot) {
            ensureSystemHotspotStartedLocked(app, enforcePreferredMatch = enforcePreferredMatch)
        } else {
            false
        }
        if (startedHotspotNow) {
            startedSystemHotspotByRoot = true
        }
        val blocked = runCatching { HotspotClientStore.effectiveBlockedMacs(app) }.getOrDefault(activeBlockedMacs)
        activeBlockedMacs = sanitizeBlockedMacs(blocked).toSet()
        val ok = ShizukuTetherManager.isVpnReadyForTether() && runSuScript(buildEnableScript(blockedMacs = activeBlockedMacs))
        if (!ok && startedHotspotNow) {
            startedSystemHotspotByRoot = false
            runCatching { AdbHelperRegistry.live()?.stopSystemWifiHotspot() }
        }
        mutableActiveState.value = ok
        setPersistedActive(app, ok)
        if (ok) {
            acquireKeepAwakeLocks(app)
            registerMonitorsLocked(app)
            LiveTelemetry.updateHotspot(true, cachedClients.size)
        } else {
            releaseKeepAwakeLocks()
            unregisterMonitorsLocked()
            if (!ShizukuTetherManager.isActive()) {
                LiveTelemetry.updateHotspot(false, 0)
            }
        }
        HotspotTileService.requestSync(app)
        return ok
    }

    fun disable(context: Context? = null, stopSystemHotspot: Boolean = true): Boolean = synchronized(scriptLock) {
        restoreAfterVpnRestart = false
        disableLocked(context, stopSystemHotspot = stopSystemHotspot)
    }

    internal fun shouldClearHotspotOwnerOnDisable(
        stopSystemHotspot: Boolean,
        preserveHotspotOwner: Boolean,
    ): Boolean = stopSystemHotspot || !preserveHotspotOwner

    fun disableKeepPendingRestore(context: Context? = null): Boolean = synchronized(scriptLock) {
        val app = resolveContext(context)
        if (!shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) return true
        disableLocked(app, stopSystemHotspot = false, preserveHotspotOwner = true)
    }

    internal fun disableKeepPendingRestoreWith(
        context: Context?,
        hasSu: Boolean,
        runDisable: () -> Boolean,
    ): Boolean = synchronized(scriptLock) {
        val app = resolveContext(context)
        if (!shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) return true
        disableLocked(
            app,
            stopSystemHotspot = false,
            preserveHotspotOwner = true,
            hasSuOverride = hasSu,
            runDisableOverride = runDisable,
        )
    }

    private fun disableLocked(
        context: Context?,
        stopSystemHotspot: Boolean = true,
        preserveHotspotOwner: Boolean = false,
        hasSuOverride: Boolean? = null,
        runDisableOverride: (() -> Boolean)? = null,
    ): Boolean {
        val app = resolveContext(context)
        cancelPendingReapplyLocked()
        unregisterMonitorsLocked()
        releaseKeepAwakeLocks()
        cachedClients = emptyList()
        lastClientReadElapsedMs = 0L
        val suPresent = hasSuOverride ?: hasSuBinary()
        if (!suPresent) {
            mutableActiveState.value = false
            setPersistedActive(app, false)
            if (!ShizukuTetherManager.isActive()) {
                LiveTelemetry.updateHotspot(false, 0)
            }
            app?.let(HotspotTileService::requestSync)
            return true
        }
        val ok = runDisableOverride?.invoke() ?: runSuScript(buildDisableScript())
        if (stopSystemHotspot && startedSystemHotspotByRoot) {
            startedSystemHotspotByRoot = false
            runCatching { AdbHelperRegistry.live()?.stopSystemWifiHotspot() }
        } else if (shouldClearHotspotOwnerOnDisable(stopSystemHotspot, preserveHotspotOwner)) {
            startedSystemHotspotByRoot = false
        }
        mutableActiveState.value = false
        if (ok) {
            setPersistedActive(app, false)
        }
        if (!ShizukuTetherManager.isActive()) {
            LiveTelemetry.updateHotspot(false, 0)
        }
        app?.let(HotspotTileService::requestSync)
        return ok
    }

    fun disableIfActive(context: Context? = null) {
        synchronized(scriptLock) {
            val app = resolveContext(context)
            if (!shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) return
            disableLocked(app)
        }
    }

    /**
     * Cleans up stale root ip rules / iptables chains left behind if the app process died
     * (crash / OOM) while Root Hotspot was active and VPN is no longer running on cold launch.
     */
    fun reconcileOnAppLaunchAsync(context: Context) {
        val app = context.applicationContext
        reapplyExecutor.execute {
            runCatching {
                synchronized(scriptLock) {
                    if (!shouldCleanupOnAppLaunch(
                            inMemoryActive = isActive,
                            persistedActive = isPersistedActive(app),
                            isVpnRunning = ServiceState.isVpnRunning,
                        )
                    ) {
                        return@synchronized
                    }
                    GlobalState.log("RootHotspotManager cleaning stale persisted hotspot rules on cold launch")
                    disableLocked(app)
                }
            }
        }
    }

    private fun scheduleDebouncedReapply(context: Context) {
        val app = context.applicationContext
        synchronized(scriptLock) {
            if (!isActive) return
            pendingReapply?.cancel(false)
            pendingReapply = reapplyExecutor.schedule(
                {
                    synchronized(scriptLock) {
                        if (!isActive || !ServiceState.isVpnRunning || VpnService.isStandbyActive || !hasSuBinary()) {
                            return@synchronized
                        }
                        val blocked = runCatching {
                            HotspotClientStore.effectiveBlockedMacs(app)
                        }.getOrDefault(activeBlockedMacs)
                        activeBlockedMacs = sanitizeBlockedMacs(blocked).toSet()
                        val ok = ShizukuTetherManager.isVpnReadyForTether() && runSuScript(buildEnableScript(blockedMacs = activeBlockedMacs))
                        if (!ok) {
                            disableLocked(app, stopSystemHotspot = false)
                        }
                    }
                },
                REAPPLY_DEBOUNCE_MS,
                TimeUnit.MILLISECONDS,
            )
        }
    }

    private fun cancelPendingReapplyLocked() {
        pendingReapply?.cancel(false)
        pendingReapply = null
    }

    private fun registerMonitorsLocked(app: Context) {
        if (registeredContext != null) return
        registeredContext = app
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                if (isActive) scheduleDebouncedReapply(app)
            }
        }
        val filter = IntentFilter().apply {
            addAction(ACTION_WIFI_AP_STATE_CHANGED)
            addAction(ACTION_TETHER_STATE_CHANGED)
        }
        runCatching {
            ContextCompat.registerReceiver(app, receiver, filter, ContextCompat.RECEIVER_EXPORTED)
            tetherReceiver = receiver
        }
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (cm != null) {
            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    if (isActive) scheduleDebouncedReapply(app)
                }

                override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
                    if (isActive) scheduleDebouncedReapply(app)
                }

                override fun onLost(network: Network) {
                    if (isActive) scheduleDebouncedReapply(app)
                }
            }
            runCatching {
                cm.registerNetworkCallback(NetworkRequest.Builder().build(), cb)
                networkCallback = cb
            }
        }
    }

    private fun unregisterMonitorsLocked() {
        val app = registeredContext ?: return
        tetherReceiver?.let { r -> runCatching { app.unregisterReceiver(r) } }
        tetherReceiver = null
        networkCallback?.let { cb ->
            val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            runCatching { cm?.unregisterNetworkCallback(cb) }
        }
        networkCallback = null
        registeredContext = null
    }

    private fun acquireKeepAwakeLocks(app: Context) {
        runCatching {
            if (wakeLock?.isHeld != true) {
                val pm = app.getSystemService(Context.POWER_SERVICE) as? PowerManager
                wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "FlClash:RootHotspotWake")?.apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }
        }
        runCatching {
            if (wifiLock?.isHeld != true) {
                val wm = app.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    @Suppress("DEPRECATION")
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                wifiLock = wm?.createWifiLock(mode, "FlClash:RootHotspotWifi")?.apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }
        }
    }

    private fun releaseKeepAwakeLocks() {
        runCatching { wakeLock?.takeIf { it.isHeld }?.release() }
        wakeLock = null
        runCatching { wifiLock?.takeIf { it.isHeld }?.release() }
        wifiLock = null
    }

    private fun resolveContext(context: Context?): Context? =
        context?.applicationContext ?: runCatching { GlobalState.application }.getOrNull()

    private fun isPersistedActive(context: Context?): Boolean = runCatching {
        context?.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            ?.getBoolean(KEY_ROOT_HOTSPOT_ACTIVE, false) == true
    }.getOrDefault(false)

    private fun setPersistedActive(context: Context?, active: Boolean) {
        runCatching {
            context?.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                ?.edit()
                ?.putBoolean(KEY_ROOT_HOTSPOT_ACTIVE, active)
                ?.apply()
        }
    }

    fun hasSuBinary(): Boolean {
        val dirs = System.getenv("PATH").orEmpty().split(':') +
            listOf("/system/xbin", "/sbin", "/system/bin", "/debug_ramdisk", "/system/sbin", "/vendor/bin", "/su/bin")
        return dirs.any { it.isNotEmpty() && File(it, "su").exists() }
    }

    private fun runSuScript(script: String): Boolean {
        val output = runSuCapture(script, SU_TIMEOUT_SECONDS) ?: return false
        return output.contains(SENTINEL) && output.contains("FLCLASH_HOTSPOT_OK")
    }

    private fun runSuCapture(script: String, timeoutSeconds: Long): String? {
        var process: Process? = null
        return try {
            val proc = ProcessBuilder("su").redirectErrorStream(true).start()
            process = proc
            val outputRef = AtomicReference("")
            val readerThread = thread(name = "flclash-root-hotspot-io", isDaemon = true) {
                outputRef.set(
                    runCatching { proc.inputStream.bufferedReader().use { it.readText() } }
                        .getOrDefault(""),
                )
            }
            proc.outputStream.bufferedWriter().use { writer ->
                writer.write(script)
                writer.write("\nexit\n")
            }
            val finished = proc.waitFor(timeoutSeconds, TimeUnit.SECONDS)
            if (!finished) {
                proc.destroyForcibly()
                GlobalState.log("RootHotspotManager su timed out after ${timeoutSeconds}s")
                return null
            }
            runCatching { readerThread.join(1000L) }
            if (proc.exitValue() == 0) outputRef.get() else null
        } catch (error: Throwable) {
            runCatching { process?.destroyForcibly() }
            GlobalState.log("RootHotspotManager su failed: $error")
            null
        }
    }
}
