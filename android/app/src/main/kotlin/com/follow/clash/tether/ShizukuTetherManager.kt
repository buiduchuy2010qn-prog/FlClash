package com.follow.clash.tether

import android.Manifest
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.ServiceConnection
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.content.ContextCompat
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.RootHotspotManager
import com.follow.clash.RunState
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPorts
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.common.postActionAlertNotification
import com.follow.clash.common.postAlertNotification
import com.follow.clash.core.Core
import org.json.JSONArray
import org.json.JSONObject
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import rikka.shizuku.Shizuku
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference


object ShizukuTetherManager {
    internal const val SHIZUKU_PACKAGE = "moe.shizuku.privileged.api"
    internal const val PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_AUTO_SHARE_ON_VPN = "auto_share_on_vpn"
    internal const val KEY_INCLUDE_USB = "tether_include_usb"
    internal const val KEY_SESSION_ACTIVE = "tether_session_active"
    internal const val KEY_SESSION_STARTED_AT_MS = "tether_session_started_at_ms"
    internal const val KEY_STRICT_KILL_SWITCH = "tether_strict_kill_switch"
    internal const val KEY_MANAGED_SOFTAP_BLOCKS = "tether_managed_softap_blocks"
    internal const val SHIZUKU_PERMISSION_REQ_CODE = 0x5445
    internal const val TETHER_SUBNET_CIDR = "10.129.0.1/24"
    internal const val TETHER_TUN_DNS = "0.0.0.0"
    internal const val TETHER_TUN_STACK = "gvisor"
    internal const val FLUTTER_PREFS = "FlutterSharedPreferences"
    internal const val WATCHDOG_INTERVAL_MS = 2500L
    internal const val WATCHDOG_AP_DOWN_STRIKES = 3
    internal const val WATCHDOG_AP_STARTUP_POLLS = 10
    internal const val WATCHDOG_HEAL_MAX_ATTEMPTS = 6
    internal const val WATCHDOG_VPN_GRACE_POLLS = 4
    internal const val WATCHDOG_ALERT_ID = 9321
    internal const val HOTSPOT_QUOTA_ALERT_ID = 9322
    internal const val HOTSPOT_QUOTA_WARN_ALERT_ID = 9323
    internal const val HOTSPOT_AUTO_STOP_ALERT_ID = 9324
    internal const val HOTSPOT_NEW_CLIENT_ALERT_BASE_ID = 9400
    internal const val STATUS_IPC_CACHE_MS = 1_500L

    internal val lock = Any()
    internal val bindLock = Any()
    internal val cellularResetInFlight = AtomicBoolean(false)
    internal val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    internal val deathToken = Binder()
    internal val mutableActiveFlow = MutableStateFlow(false)

    val activeStateFlow: StateFlow<Boolean> = mutableActiveFlow.asStateFlow()

    @Volatile
    internal var service: ITetherService? = null
    @Volatile
    internal var isAdbBound = false
    @Volatile
    internal var serviceConnection: ServiceConnection? = null
    @Volatile
    internal var boundArgs: Shizuku.UserServiceArgs? = null
    @Volatile
    internal var active = false
    @Volatile
    internal var hasAttemptedTetherThisProcess = false
    @Volatile
    internal var sessionStartedAtMs = 0L
    @Volatile
    internal var sessionEpoch = 0L
    @Volatile
    internal var lastError = ""
    @Volatile
    internal var vpnRestartGraceUntilMs = 0L
    @Volatile
    internal var lastPushedBlockedMacs: Set<String> = emptySet()
    internal var watchdogJob: Job? = null
    internal var appWakeLock: PowerManager.WakeLock? = null
    internal var appWifiLock: WifiManager.WifiLock? = null

    @Volatile
    internal var lastClientPollElapsedMs = 0L
    @Volatile
    internal var lastPolledClients: List<Map<String, String>> = emptyList()
    @Volatile
    internal var lastPolledHotspotUp = false
    @Volatile
    internal var lastUpstreamJson: String? = null
    @Volatile
    internal var lastUpstreamElapsedMs = 0L


    fun isAutoShareOnVpn(context: Context): Boolean =
        prefs(context).getBoolean(KEY_AUTO_SHARE_ON_VPN, false)

    fun setAutoShareOnVpn(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_AUTO_SHARE_ON_VPN, enabled).apply()
    }

    fun isIncludeUsb(context: Context): Boolean =
        prefs(context).getBoolean(KEY_INCLUDE_USB, false)

    fun setIncludeUsb(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_INCLUDE_USB, enabled).apply()
    }

    fun isStrictKillSwitch(context: Context): Boolean =
        prefs(context).getBoolean(KEY_STRICT_KILL_SWITCH, false)

    fun setStrictKillSwitch(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_STRICT_KILL_SWITCH, enabled).apply()
    }

    fun prepareForVpnRestart(durationMs: Long = 25_000L) {
        vpnRestartGraceUntilMs = SystemClock.elapsedRealtime() + durationMs
    }

    fun isInVpnRestartGrace(): Boolean =
        SystemClock.elapsedRealtime() < vpnRestartGraceUntilMs

    fun shouldRestoreSession(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SESSION_ACTIVE, false)

    fun isSessionActiveFlag(context: Context = GlobalState.application): Boolean =
        active || shouldRestoreSession(context)

    fun clearSessionRestore(context: Context) {
        prefs(context).edit().putBoolean(KEY_SESSION_ACTIVE, false).apply()
    }

    internal fun markSessionActive(context: Context, running: Boolean, startedAtMs: Long = sessionStartedAtMs) {
        val editor = prefs(context).edit().putBoolean(KEY_SESSION_ACTIVE, running)
        if (running && startedAtMs > 0L) {
            editor.putLong(KEY_SESSION_STARTED_AT_MS, startedAtMs)
        } else if (!running) {
            editor.putLong(KEY_SESSION_STARTED_AT_MS, 0L)
        }
        editor.apply()
    }

    fun isActive(): Boolean = active && (
        Core.isTetherTunRunning() ||
            isInVpnRestartGrace() ||
            !isStrictKillSwitch(GlobalState.application)
        )

    fun reconcileOnAppLaunchAsync(context: Context) {
        val appCtx = context.applicationContext
        scope.launch {
            runCatching {
                val candidate = service?.takeIf(::isServiceHealthy) ?: AdbHelperRegistry.live()
                reconcileRunningSessionIfNeeded(appCtx, candidate)
            }
        }
    }

    internal fun reconcileRunningSessionIfNeeded(
        context: Context,
        candidateHelper: ITetherService?,
    ): ITetherService? {
        val appCtx = context.applicationContext
        if (active) {
            if (!Core.isTetherTunRunning() &&
                ServiceState.isVpnActive &&
                !isInVpnRestartGrace()
            ) {
                healNowAsync(appCtx)
            }
            return candidateHelper
        }
        val startEpoch = sessionEpoch
        val fromAdbRegistry = (candidateHelper == null) || (candidateHelper === AdbHelperRegistry.live())
        val helper = candidateHelper?.takeIf(::isServiceHealthy) ?: run {
            if ((shouldRestoreSession(appCtx) || AdbPairClient.isPaired(appCtx)) &&
                AdbHelperRegistry.isDaemonWakePortAlive(appCtx)
            ) {
                AdbHelperRegistry.wakeExistingDaemon(appCtx, 1200L)?.takeIf(::isServiceHealthy)
            } else {
                null
            }
        } ?: return null

        val helperTether = runCatching { helper.isTetheringActive }.getOrDefault(false)
        val helperAp = runCatching { helper.isWifiHotspotActive }.getOrDefault(false)
        if (helperTether && helperAp) {
            var abortedDueToStop = false
            synchronized(lock) {
                if (sessionEpoch != startEpoch) {
                    abortedDueToStop = true
                } else if (!active) {
                    service = helper
                    isAdbBound = fromAdbRegistry || !isShizukuUsable()
                    hasAttemptedTetherThisProcess = true
                    active = true
                    val savedStart = prefs(appCtx).getLong(KEY_SESSION_STARTED_AT_MS, 0L)
                    sessionStartedAtMs = if (savedStart > 0L) savedStart else System.currentTimeMillis()
                    if (!Core.isTetherTunRunning()) {
                        vpnRestartGraceUntilMs = SystemClock.elapsedRealtime() + 6_000L
                    }
                    mutableActiveFlow.value = true
                    markSessionActive(appCtx, true, sessionStartedAtMs)
                    runCatching { helper.bindParentDeath(deathToken) }
                    acquireAppKeepAwakeLocksLocked(appCtx)
                    startWatchdogLocked(appCtx)
                }
            }
            if (abortedDueToStop) {
                runCatching { helper.stopTether() }
                markSessionActive(appCtx, false)
                return helper
            }
            if (!Core.isTetherTunRunning() && ServiceState.isVpnActive) {
                healNowAsync(appCtx)
            }
        } else if (helperTether && !helperAp) {
            runCatching { helper.stopTether() }
            sessionStartedAtMs = 0L
            markSessionActive(appCtx, false)
        } else if (!helperTether && !helperAp && shouldRestoreSession(appCtx)) {
            sessionStartedAtMs = 0L
            markSessionActive(appCtx, false)
        }
        return helper
    }

    fun canToggleInBackground(context: Context): Boolean =
        isActive() || isShizukuUsable() || isAdbReady(context) || RootTetherLauncher.hasSuBinary()

    fun getLastError(context: Context): String = sanitizeErrorMessage(context, lastError)

    internal fun parseConnectedClientsJson(raw: String?): List<Map<String, String>> {
        if (raw.isNullOrBlank()) return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            val list = mutableListOf<Map<String, String>>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val ip = obj.optString("ip", "").trim()
                val mac = obj.optString("mac", "").trim()
                val hostname = obj.optString("hostname", "").trim()
                if (ip.isEmpty() && mac.isEmpty()) continue
                list.add(mapOf("ip" to ip, "mac" to mac, "hostname" to hostname))
            }
            list
        }.getOrDefault(emptyList())
    }


    fun start(
        context: Context,
        vpnRunning: Boolean,
        includeUsb: Boolean = isIncludeUsb(context),
    ): Map<String, Any?> {
        AdbTetherLauncher.resetWarmCooldown()
        setIncludeUsb(context, includeUsb)
        if (!vpnRunning) {
            lastError = context.localizedString(
                CommonR.string.tether_err_vpn_not_running,
                "VPN must be connected before starting hotspot sharing.",
            )
            return mapOf("ok" to false, "error" to "vpn_not_running", "message" to lastError)
        }
        val (privilegeMode, state) = resolvePrivilegeAndState(context)
        if (privilegeMode == "none") {
            lastError = context.localizedString(
                CommonR.string.tether_err_need_privilege,
                "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
            )
            return mapOf("ok" to false, "error" to state, "message" to lastError)
        }

        val entryEpoch: Long
        synchronized(lock) {
            if (isActive()) {
                lastError = ""
                return mapOf("ok" to true, "status" to getStatus(context))
            }
            lastError = ""
            entryEpoch = sessionEpoch
        }

        var bound = bindHelperService(context)
        if (bound == null) {
            synchronized(lock) {
                if (lastError.isEmpty()) {
                    lastError = context.localizedString(
                        CommonR.string.tether_err_bind_timeout,
                        "Timed out connecting to hotspot helper service.",
                    )
                }
            }
            return mapOf("ok" to false, "error" to "bind_failed", "message" to lastError)
        }
        if (!isServiceHealthy(bound)) {
            bound = bindHelperService(context) ?: run {
                synchronized(lock) {
                    if (lastError.isEmpty()) {
                        lastError = context.localizedString(
                            CommonR.string.tether_err_bind_timeout,
                            "Timed out connecting to hotspot helper service.",
                        )
                    }
                }
                return mapOf("ok" to false, "error" to "bind_failed", "message" to lastError)
            }
        }

        synchronized(lock) {
            if (sessionEpoch != entryEpoch) {
                return mapOf("ok" to false, "error" to "cancelled", "message" to "")
            }
            if (isActive()) {
                lastError = ""
                return mapOf("ok" to true, "status" to getStatus(context))
            }
            if (!ServiceState.isVpnActive) {
                lastError = context.localizedString(
                    CommonR.string.tether_err_vpn_not_running,
                    "VPN must be connected before starting hotspot sharing.",
                )
                return mapOf("ok" to false, "error" to "vpn_not_running", "message" to lastError)
            }
            val svc = bound
            hasAttemptedTetherThisProcess = true
            RootHotspotManager.disableIfActive(context)
            runCatching { svc.bindParentDeath(deathToken) }
            val pfd = runCatching { svc.startTetherTun(includeUsb, 1400) }.getOrNull()
            if (pfd == null) {
                val rawErr = runCatching { svc.lastError }.getOrNull().orEmpty()
                lastError = sanitizeErrorMessage(context, rawErr).ifEmpty {
                    context.localizedString(
                        CommonR.string.tether_err_start_failed,
                        "Failed to start VPN hotspot tunnel.",
                    )
                }
                stopLocked(notifyLoss = false, context = context)
                return mapOf("ok" to false, "error" to "tether_start_failed", "message" to lastError)
            }
            val rawFd = runCatching { pfd.detachFd() }.getOrElse { err ->
                lastError = sanitizeErrorMessage(context, err.message.orEmpty()).ifEmpty {
                    context.localizedString(
                        CommonR.string.tether_err_fd_failed,
                        "Failed to attach hotspot tunnel interface.",
                    )
                }
                runCatching { pfd.close() }
                stopLocked(notifyLoss = false, context = context)
                return mapOf("ok" to false, "error" to "fd_detach_failed", "message" to lastError)
            }
            val started = Core.startTetherTun(
                fd = rawFd,
                stack = TETHER_TUN_STACK,
                address = TETHER_SUBNET_CIDR,
                dns = TETHER_TUN_DNS,
                options = buildTetherTunOptions(shouldAllowTetherQuic(context)),
            )
            if (!started) {
                lastError = context.localizedString(
                    CommonR.string.tether_err_core_rejected,
                    "VPN core could not attach hotspot tunnel.",
                )
                stopLocked(notifyLoss = false, context = context)
                return mapOf("ok" to false, "error" to "core_tether_failed", "message" to lastError)
            }
            active = true
            sessionStartedAtMs = System.currentTimeMillis()
            lastError = ""
            vpnRestartGraceUntilMs = 0L
            lastPushedBlockedMacs = emptySet()
            HotspotClientStore.resetLiveBaselines()
            mutableActiveFlow.value = true
            val initialClients = parseConnectedClientsJson(runCatching { svc.connectedClientsJson }.getOrNull())
            LiveTelemetry.updateHotspot(true, initialClients.size)
            val appCtx = context.applicationContext
            val hadManagedBlocks = prefs(appCtx).getBoolean(KEY_MANAGED_SOFTAP_BLOCKS, false)
            val savedBlocked = HotspotClientStore.effectiveBlockedMacs(appCtx)
            if (savedBlocked.isNotEmpty() || hadManagedBlocks) {
                runCatching {
                    svc.setBlockedClientMacs(savedBlocked.toTypedArray())
                    lastPushedBlockedMacs = savedBlocked
                    prefs(appCtx).edit().putBoolean(KEY_MANAGED_SOFTAP_BLOCKS, savedBlocked.isNotEmpty()).apply()
                }
            }
            markSessionActive(context.applicationContext, true, sessionStartedAtMs)
            acquireAppKeepAwakeLocksLocked(context.applicationContext)
            startWatchdogLocked(context.applicationContext)
            GlobalState.log("VPN tether hotspot started via $privilegeMode ($TETHER_SUBNET_CIDR)")
            return mapOf("ok" to true, "status" to getStatus(context))
        }
    }


    fun stop(context: Context = GlobalState.application): Map<String, Any?> {
        val appCtx = context.applicationContext
        val wasFlagActive = active || shouldRestoreSession(appCtx)
        wakeDetachedAdbHelperIfNeeded(appCtx, wasFlagActive)
        synchronized(lock) {
            sessionEpoch++
            vpnRestartGraceUntilMs = 0L
            val wasSessionActive = wasFlagActive || active || shouldRestoreSession(appCtx)
            markSessionActive(appCtx, false)
            stopLocked(
                notifyLoss = false,
                context = context,
                wasSessionActive = wasSessionActive,
            )
            return getStatus(context)
        }
    }

    fun stopIfActive(context: Context = GlobalState.application) {
        val appCtx = context.applicationContext
        val wasFlagActive = active || shouldRestoreSession(appCtx)
        if (!wasFlagActive && !hasAttemptedTetherThisProcess && !Core.isTetherTunRunning()) {
            return
        }
        wakeDetachedAdbHelperIfNeeded(appCtx, wasFlagActive)
        synchronized(lock) {
            sessionEpoch++
            vpnRestartGraceUntilMs = 0L
            val wasSessionActive = wasFlagActive || active || shouldRestoreSession(appCtx)
            markSessionActive(appCtx, false)
            val helper = service ?: AdbHelperRegistry.live()
            val helperTethering = if (wasSessionActive || hasAttemptedTetherThisProcess) {
                runCatching { helper?.isTetheringActive == true }.getOrDefault(false)
            } else {
                false
            }
            if (!wasSessionActive && !Core.isTetherTunRunning() && !helperTethering) {
                return
            }
            stopLocked(
                notifyLoss = false,
                context = context,
                wasSessionActive = wasSessionActive,
            )
        }
    }

    fun stopForVpnRestart(context: Context = GlobalState.application) {
        runCatching { Core.stopTetherTun() }
        GlobalState.log("Preserving hotspot SoftAP during intentional VPN restart")
    }

    fun onVpnDisconnected(context: Context = GlobalState.application) {
        runCatching { Core.stopTetherTun() }
        synchronized(lock) {
            if (!active) return
            if (isInVpnRestartGrace() || !isStrictKillSwitch(context)) {
                GlobalState.log("VPN disconnected while hotspot soft killswitch active; blackholing testtun0 until VPN resumes")
                return
            }
        }
    }

    fun healNowAsync(context: Context = GlobalState.application) {
        val appCtx = context.applicationContext
        scope.launch {
            if (!active || !ServiceState.isVpnActive) return@launch
            val healthySvc = service?.takeIf {
                isServiceHealthy(it) && runCatching { it.isTetheringActive }.getOrDefault(false)
            }
            if (Core.isTetherTunRunning() && healthySvc != null) return@launch
            tryHealTether(appCtx)
        }
    }

    fun resumeOrHealAfterVpnStart(context: Context = GlobalState.application) {
        val appCtx = context.applicationContext
        if (active) {
            if (!Core.isTetherTunRunning()) {
                tryHealTether(appCtx)
            }
        } else if (shouldRestoreSession(appCtx)) {
            start(appCtx, vpnRunning = true)
        }
    }


    internal enum class AutomationStopReason {
        NONE,
        SLEEP_TIMER,
        BATTERY_LOW,
        IDLE_TIMEOUT,
    }


    internal enum class WatchdogAction {
        HEALTHY,
        REATTACH_HELPER,
        GRACE_WAIT,
        HEAL,
        STOP_AP_CLOSED,
        STOP_VPN_LOST,
    }


    internal fun sanitizeErrorMessage(context: Context, raw: String, oemOverride: String? = null): String = sanitizeErrorMessageImpl(context, raw, oemOverride)
    internal fun shouldClearStaleError(isRunning: Boolean, daemonAlive: Boolean, state: String, error: String): Boolean = shouldClearStaleErrorImpl(isRunning, daemonAlive, state, error)
    fun isShizukuUsable(): Boolean = isShizukuUsableImpl()
    fun isAdbReady(context: Context, daemonAliveOverride: Boolean? = null): Boolean = isAdbReadyImpl(context, daemonAliveOverride)
    fun isShizukuInstalled(context: Context): Boolean = isShizukuInstalledImpl(context)
    fun getStatus(context: Context): Map<String, Any?> = getStatusImpl(context)
    fun requestPermission(onResult: (Boolean) -> Unit) = requestPermissionImpl(onResult)
    fun openShizukuApp(context: Context): Boolean = openShizukuAppImpl(context)
    suspend fun startWithAutoVpn(context: Context, includeUsb: Boolean = isIncludeUsb(context)): Map<String, Any?> = startWithAutoVpnImpl(context, includeUsb)
    suspend fun toggleFromTile(context: Context) = toggleFromTileImpl(context)
    fun setClientLimit(context: Context, mac: String, timeLimitMinutes: Int, dataLimitMb: Int, nickname: String?): Map<String, Any?> = setClientLimitImpl(context, mac, timeLimitMinutes, dataLimitMb, nickname)
    fun setClientBlocked(context: Context, mac: String, blocked: Boolean, resetTodayQuota: Boolean = false): Map<String, Any?> = setClientBlockedImpl(context, mac, blocked, resetTodayQuota)
    fun clearClientHistory(context: Context, dayKey: String? = null): Map<String, Any?> = clearClientHistoryImpl(context, dayKey)
    fun setAutomationConfig(context: Context, config: HotspotAutomationConfig): Map<String, Any?> = setAutomationConfigImpl(context, config)
    fun exportHotspotState(context: Context): String = exportHotspotStateImpl(context)
    fun importHotspotState(context: Context, raw: String): Map<String, Any?> = importHotspotStateImpl(context, raw)
    fun getSoftApConfig(context: Context): Map<String, Any?> = getSoftApConfigImpl(context)
    fun updateSoftApConfig(context: Context, ssid: String, passphrase: String, hidden: Boolean): Map<String, Any?> = updateSoftApConfigImpl(context, ssid, passphrase, hidden)
    internal fun resolveAdbDiagnosticRecommendation(sdkInt: Int, daemonAlive: Boolean, tcpPortListening: Boolean, usbDebuggingEnabled: Boolean, adbPaired: Boolean, wifiConnected: Boolean, wirelessPortFound: Boolean, shizukuRunning: Boolean, shizukuGranted: Boolean, rootAvailable: Boolean): String = resolveAdbDiagnosticRecommendationImpl(sdkInt, daemonAlive, tcpPortListening, usbDebuggingEnabled, adbPaired, wifiConnected, wirelessPortFound, shizukuRunning, shizukuGranted, rootAvailable)
    fun runAdbDiagnostic(context: Context): Map<String, Any?> = runAdbDiagnosticImpl(context)
    fun stopForVpnLoss(context: Context = GlobalState.application) = stopForVpnLossImpl(context)
    internal fun decideAutomationStopReason(nowMs: Long, sleepTimerEndMs: Long, batteryGuardPercent: Int, batteryPercent: Int, isCharging: Boolean, idleAutoStopMinutes: Int, clientCount: Int, zeroClientsSinceMs: Long): AutomationStopReason = decideAutomationStopReasonImpl(nowMs, sleepTimerEndMs, batteryGuardPercent, batteryPercent, isCharging, idleAutoStopMinutes, clientCount, zeroClientsSinceMs)
    internal fun decideWatchdogAction(coreUp: Boolean, svcUp: Boolean, hotspotUp: Boolean, hotspotSeenUp: Boolean, consecutiveApDown: Int, startupPolls: Int, vpnRunning: Boolean, vpnStartingOrRequested: Boolean, consecutiveHealFailures: Int, vpnGraceWaits: Int, strictKillSwitch: Boolean = true, apDownStrikeLimit: Int = WATCHDOG_AP_DOWN_STRIKES, apStartupGraceLimit: Int = WATCHDOG_AP_STARTUP_POLLS, healMaxAttempts: Int = WATCHDOG_HEAL_MAX_ATTEMPTS, vpnGraceLimit: Int = WATCHDOG_VPN_GRACE_POLLS): WatchdogAction = decideWatchdogActionImpl(coreUp, svcUp, hotspotUp, hotspotSeenUp, consecutiveApDown, startupPolls, vpnRunning, vpnStartingOrRequested, consecutiveHealFailures, vpnGraceWaits, strictKillSwitch, apDownStrikeLimit, apStartupGraceLimit, healMaxAttempts, vpnGraceLimit)
    internal fun parseUpstreamStatusJson(raw: String?): Pair<String, String> = parseUpstreamStatusJsonImpl(raw)
    internal fun currentLiveHelper(): ITetherService? = currentLiveHelperImpl()
    fun grantSecureSettingsViaPrivilegedBackend(context: Context): Boolean = grantSecureSettingsViaPrivilegedBackendImpl(context)
    fun resetCellularIp(context: Context, airplaneMode: Boolean = true, holdMs: Int = 1800): Map<String, Any?> = resetCellularIpImpl(context, airplaneMode, holdMs)
    internal fun buildTetherTunOptions(allowQuic: Boolean): String = buildTetherTunOptionsImpl(allowQuic)
}
