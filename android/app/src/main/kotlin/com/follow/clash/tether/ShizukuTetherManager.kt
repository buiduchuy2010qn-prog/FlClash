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
import com.follow.clash.ServiceController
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
    private const val SHIZUKU_PACKAGE = "moe.shizuku.privileged.api"
    private const val PREFS_NAME = "flclash_shizuku_tether"
    private const val KEY_AUTO_SHARE_ON_VPN = "auto_share_on_vpn"
    private const val KEY_INCLUDE_USB = "tether_include_usb"
    private const val KEY_SESSION_ACTIVE = "tether_session_active"
    private const val KEY_SESSION_STARTED_AT_MS = "tether_session_started_at_ms"
    private const val KEY_STRICT_KILL_SWITCH = "tether_strict_kill_switch"
    private const val KEY_MANAGED_SOFTAP_BLOCKS = "tether_managed_softap_blocks"
    private const val SHIZUKU_PERMISSION_REQ_CODE = 0x5445
    private const val TETHER_SUBNET_CIDR = "10.129.0.1/24"
    private const val TETHER_TUN_DNS = "0.0.0.0"
    private const val TETHER_TUN_STACK = "gvisor"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val WATCHDOG_INTERVAL_MS = 2500L
    private const val WATCHDOG_AP_DOWN_STRIKES = 3
    private const val WATCHDOG_AP_STARTUP_POLLS = 10
    private const val WATCHDOG_HEAL_MAX_ATTEMPTS = 6
    private const val WATCHDOG_VPN_GRACE_POLLS = 4
    private const val WATCHDOG_ALERT_ID = 9321
    private const val HOTSPOT_QUOTA_ALERT_ID = 9322
    private const val HOTSPOT_QUOTA_WARN_ALERT_ID = 9323
    private const val HOTSPOT_AUTO_STOP_ALERT_ID = 9324
    private const val HOTSPOT_NEW_CLIENT_ALERT_BASE_ID = 9400
    private const val STATUS_IPC_CACHE_MS = 1_500L

    private val lock = Any()
    private val bindLock = Any()
    private val cellularResetInFlight = AtomicBoolean(false)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val deathToken = Binder()
    private val mutableActiveFlow = MutableStateFlow(false)

    val activeStateFlow: StateFlow<Boolean> = mutableActiveFlow.asStateFlow()

    @Volatile
    private var service: ITetherService? = null
    @Volatile
    private var isAdbBound = false
    @Volatile
    private var serviceConnection: ServiceConnection? = null
    @Volatile
    private var boundArgs: Shizuku.UserServiceArgs? = null
    @Volatile
    private var active = false
    @Volatile
    private var hasAttemptedTetherThisProcess = false
    @Volatile
    private var sessionStartedAtMs = 0L
    @Volatile
    private var sessionEpoch = 0L
    @Volatile
    private var lastError = ""
    @Volatile
    private var vpnRestartGraceUntilMs = 0L
    @Volatile
    private var lastPushedBlockedMacs: Set<String> = emptySet()
    private var watchdogJob: Job? = null
    private var appWakeLock: PowerManager.WakeLock? = null
    private var appWifiLock: WifiManager.WifiLock? = null

    @Volatile
    private var lastClientPollElapsedMs = 0L
    @Volatile
    private var lastPolledClients: List<Map<String, String>> = emptyList()
    @Volatile
    private var lastPolledHotspotUp = false
    @Volatile
    private var lastUpstreamJson: String? = null
    @Volatile
    private var lastUpstreamElapsedMs = 0L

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

    private fun markSessionActive(context: Context, running: Boolean, startedAtMs: Long = sessionStartedAtMs) {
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

    private fun reconcileRunningSessionIfNeeded(
        context: Context,
        candidateHelper: ITetherService?,
    ): ITetherService? {
        val appCtx = context.applicationContext
        if (active) {
            if (!Core.isTetherTunRunning() &&
                ServiceController.runtime?.vpn == true &&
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
            if (!Core.isTetherTunRunning() && ServiceController.runtime?.vpn == true) {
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

    fun isShizukuUsable(): Boolean {
        val pingOk = runCatching { Shizuku.pingBinder() }.getOrDefault(false)
        if (!pingOk) return false
        return runCatching {
            Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
    }

    fun isAdbReady(context: Context, daemonAliveOverride: Boolean? = null): Boolean {
        if (daemonAliveOverride ?: AdbTetherLauncher.isDaemonReachable(context)) return true
        if (AdbPairClient.isPaired(context)) return true
        val activePort = AdbPairClient.getActiveTcpPortThisBoot(context)
        if (activePort in 1024..65535) return true
        val configuredPort = AdbPairClient.getTcpPort(context)
        return AdbPorts.isPortListening(configuredPort, 120)
    }

    fun isShizukuInstalled(context: Context): Boolean {
        return runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    SHIZUKU_PACKAGE,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(SHIZUKU_PACKAGE, 0)
            }
            true
        }.getOrDefault(false)
    }

    internal fun sanitizeErrorMessage(
        context: Context,
        raw: String,
        oemOverride: String? = null,
    ): String {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) return ""
        val lower = trimmed.lowercase()
        val oem = oemOverride ?: OemCompatHelper.detectOem()
        return when {
            lower.startsWith("shizuku state is ") ||
                lower.contains("start shizuku or pair wireless debugging") -> {
                context.localizedString(
                    CommonR.string.tether_err_need_privilege,
                    "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
                )
            }
            (lower.contains("securityexception") ||
                lower.contains("permission denied") ||
                lower.contains("neither user 2000")) && oem == "xiaomi" -> {
                context.localizedString(
                    CommonR.string.tether_err_xiaomi_security,
                    "On Xiaomi/HyperOS, enable \"USB debugging (Security settings)\" in Developer Options and try again.",
                )
            }
            (lower.contains("securityexception") ||
                lower.contains("permission denied") ||
                lower.contains("neither user 2000")) && (oem == "oppo" || oem == "vivo") -> {
                context.localizedString(
                    CommonR.string.tether_err_oppo_vivo_perm,
                    "On OPPO/Realme/Vivo, enable \"Disable permission monitoring\" at the bottom of Developer Options and try again.",
                )
            }
            (lower.contains("securityexception") ||
                lower.contains("permission denied") ||
                lower.contains("neither user 2000")) && oem == "huawei" -> {
                context.localizedString(
                    CommonR.string.tether_err_huawei_adb,
                    "On Huawei/Honor, enable \"Allow ADB debugging in charge-only mode\" in Developer Options and try again.",
                )
            }
            lower.contains("does not belong to 2000") ||
                lower.contains("unable to acquire android context") ||
                lower.contains("shell process") ||
                lower.contains("testnetworkmanager") ||
                lower.contains("failed to start wi-fi hotspot") -> {
                context.localizedString(
                    CommonR.string.tether_err_start_failed,
                    "Failed to start VPN hotspot tunnel.",
                )
            }
            else -> trimmed
        }
    }

    internal fun shouldClearStaleError(
        isRunning: Boolean,
        daemonAlive: Boolean,
        state: String,
        error: String,
    ): Boolean {
        if (error.isEmpty()) return false
        if (isRunning) return true
        if (daemonAlive && (state == "ready" || state == "active")) {
            val lower = error.lowercase()
            val isOemSecurityHint = lower.contains("security settings") ||
                lower.contains("cài đặt bảo mật") ||
                lower.contains("permission monitoring") ||
                lower.contains("giám sát quyền")
            if (isOemSecurityHint) return false
            return error.startsWith("Shizuku state is ") ||
                lower.contains("does not belong to 2000") ||
                lower.contains("wireless debugging") ||
                lower.contains("gỡ lỗi không dây") ||
                lower.contains("usb debugging") ||
                lower.contains("gỡ lỗi usb") ||
                lower.contains("5555") ||
                lower.contains("adb") ||
                lower.contains("bind") ||
                lower.contains("helper service") ||
                lower.contains("timeout") ||
                lower.contains("timed out")
        }
        return false
    }

    fun getStatus(context: Context): Map<String, Any?> {
        val initialHelper = service?.takeIf { runCatching { it.asBinder().pingBinder() }.getOrDefault(false) }
            ?: AdbHelperRegistry.live()
        val activeHelper = reconcileRunningSessionIfNeeded(context, initialHelper) ?: initialHelper
        val isRunning = isActive()
        val daemonAlive = (isAdbBound && activeHelper != null) || AdbTetherLauncher.isDaemonReachable(context)
        val (privilegeMode, state) = resolvePrivilegeAndState(context, daemonAliveOverride = daemonAlive)
        val installed = isShizukuInstalled(context)
        val rootAvail = RootTetherLauncher.hasSuBinary()
        if (!isRunning &&
            AdbPairClient.isPaired(context) &&
            AdbHelperRegistry.live() == null &&
            !DeveloperPrivacyManager.isFullStealthHidden(context)
        ) {
            AdbTetherLauncher.ensureDaemonWarmAsync(context)
        }
        if (isRunning &&
            (activeHelper == null || !isServiceHealthy(activeHelper)) &&
            ServiceController.runtime?.vpn == true
        ) {
            healNowAsync(context)
        }
        if (shouldClearStaleError(
                isRunning = isRunning,
                daemonAlive = daemonAlive,
                state = state,
                error = lastError,
            )
        ) {
            lastError = ""
        }
        val nowElapsed = SystemClock.elapsedRealtime()
        val recentClientCache = isRunning &&
            activeHelper != null &&
            lastClientPollElapsedMs > 0L &&
            nowElapsed - lastClientPollElapsedMs < STATUS_IPC_CACHE_MS
        val hotspotUp = if (recentClientCache) {
            lastPolledHotspotUp
        } else {
            runCatching { activeHelper?.isWifiHotspotActive == true }.getOrDefault(false)
        }
        val rawClients = if (recentClientCache) {
            lastPolledClients
        } else if (isRunning && activeHelper != null) {
            parseConnectedClientsJson(runCatching { activeHelper.connectedClientsJson }.getOrNull()).also {
                lastPolledClients = it
                lastPolledHotspotUp = hotspotUp
                lastClientPollElapsedMs = nowElapsed
            }
        } else {
            emptyList()
        }
        if (isRunning && activeHelper != null && hotspotUp && !recentClientCache) {
            val trafficJson = runCatching { activeHelper.clientTrafficStatsJson }.getOrNull()
            val enforcement = HotspotClientStore.recordPoll(context, rawClients, trafficJson)
            applyEnforcementResult(context, activeHelper, enforcement)
        }
        val clientPayload = HotspotClientStore.buildStatusPayload(context, rawClients)
        @Suppress("UNCHECKED_CAST")
        val enrichedClients = (clientPayload["connectedClients"] as? List<Map<String, Any?>>).orEmpty()
        val blockingSupported = runCatching {
            activeHelper?.isClientBlockingSupported
        }.getOrNull() ?: (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R || rootAvail)
        val upstreamJson = if (isRunning && activeHelper != null) {
            if (lastUpstreamElapsedMs > 0L && nowElapsed - lastUpstreamElapsedMs < STATUS_IPC_CACHE_MS) {
                lastUpstreamJson
            } else {
                runCatching { activeHelper.upstreamStatusJson }.getOrNull()?.also {
                    lastUpstreamJson = it
                    lastUpstreamElapsedMs = nowElapsed
                }
            }
        } else {
            null
        }
        val (upstreamStatus, upstreamIface) = when {
            !isRunning -> "off" to ""
            activeHelper == null -> "healing" to ""
            else -> parseUpstreamStatusJson(upstreamJson)
        }
        LiveTelemetry.updateHotspot(isRunning, rawClients.size)
        val shizukuVersion = if (privilegeMode == "shizuku") {
            runCatching { Shizuku.getVersion() }.getOrNull()
        } else {
            null
        }
        val safeError = if (privilegeMode == "none" && !installed && lastError.startsWith("Shizuku")) {
            ""
        } else {
            sanitizeErrorMessage(context, lastError)
        }
        val resolvedStartedAtMs = if (isRunning) {
            sessionStartedAtMs.takeIf { it > 0L }
                ?: prefs(context.applicationContext).getLong(KEY_SESSION_STARTED_AT_MS, 0L)
        } else {
            0L
        }
        return mapOf(
            "state" to state,
            "privilegeMode" to privilegeMode,
            "shizukuInstalled" to installed,
            "rootAvailable" to rootAvail,
            "active" to isRunning,
            "wifiHotspotActive" to hotspotUp,
            "connectedClients" to enrichedClients,
            "connectedClientCount" to enrichedClients.size,
            "blockedClients" to clientPayload["blockedClients"],
            "dailyClientHistory" to clientPayload["dailyClientHistory"],
            "todayHotspotBytes" to clientPayload["todayHotspotBytes"],
            "automationConfig" to clientPayload["automationConfig"],
            "strictKillSwitch" to isStrictKillSwitch(context),
            "clientBlockingSupported" to blockingSupported,
            "autoShareOnVpn" to isAutoShareOnVpn(context),
            "includeUsb" to isIncludeUsb(context),
            "lastError" to safeError,
            "shizukuVersion" to shizukuVersion,
            "adbPaired" to AdbPairClient.isPaired(context),
            "adbHelperRunning" to (AdbHelperRegistry.live() != null),
            "adbDaemonAlive" to daemonAlive,
            "adbTcpMode" to AdbPairClient.isTcpMode(context),
            "adbTcpPort" to AdbPairClient.getTcpPort(context),
            "adbTcpActivePort" to AdbPairClient.getActiveTcpPortThisBoot(context),
            "usbDebuggingEnabled" to OemCompatHelper.isUsbDebuggingEnabled(context),
            "oem" to OemCompatHelper.detectOem(),
            "sdkInt" to Build.VERSION.SDK_INT,
            "batteryUnrestricted" to OemCompatHelper.isBatteryUnrestricted(context),
            "upstreamStatus" to upstreamStatus,
            "upstreamIface" to upstreamIface,
            "sessionStartedAtMs" to resolvedStartedAtMs,
            "serverNowMs" to System.currentTimeMillis(),
        )
    }

    fun requestPermission(onResult: (Boolean) -> Unit) {
        if (!runCatching { Shizuku.pingBinder() }.getOrDefault(false)) {
            onResult(false)
            return
        }
        val granted = runCatching {
            Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
        if (granted) {
            onResult(true)
            return
        }
        val listener = object : Shizuku.OnRequestPermissionResultListener {
            override fun onRequestPermissionResult(requestCode: Int, grantResult: Int) {
                if (requestCode == SHIZUKU_PERMISSION_REQ_CODE) {
                    Shizuku.removeRequestPermissionResultListener(this)
                    onResult(grantResult == PackageManager.PERMISSION_GRANTED)
                }
            }
        }
        Shizuku.addRequestPermissionResultListener(listener)
        runCatching {
            Shizuku.requestPermission(SHIZUKU_PERMISSION_REQ_CODE)
        }.onFailure {
            Shizuku.removeRequestPermissionResultListener(listener)
            onResult(false)
        }
    }

    fun openShizukuApp(context: Context): Boolean {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(SHIZUKU_PACKAGE)
            ?: return false
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return runCatching {
            context.startActivity(launchIntent)
            true
        }.getOrDefault(false)
    }

    suspend fun startWithAutoVpn(
        context: Context,
        includeUsb: Boolean = isIncludeUsb(context),
    ): Map<String, Any?> {
        val app = context.applicationContext
        setIncludeUsb(app, includeUsb)
        if (isActive()) {
            return mapOf("ok" to true, "status" to getStatus(app))
        }
        if (!isShizukuUsable() && !isAdbReady(app) && !RootTetherLauncher.hasSuBinary()) {
            val (_, state) = resolvePrivilegeAndState(app)
            lastError = app.localizedString(
                CommonR.string.tether_err_need_privilege,
                "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
            )
            return mapOf("ok" to false, "error" to state, "message" to lastError)
        }
        if (ServiceController.runtime?.vpn != true) {
            if (!ServiceState.isRunRequested) {
                ServiceState.handleStartAction()
            }
            val startedAt = System.currentTimeMillis()
            val deadline = startedAt + 12_000L
            while (System.currentTimeMillis() < deadline) {
                val rt = ServiceController.runtime
                if (rt?.vpn == true) break
                val elapsed = System.currentTimeMillis() - startedAt
                if (rt != null && !rt.vpn && ServiceState.runState.value == RunState.STARTED) {
                    break
                }
                if (elapsed > 1500L &&
                    ServiceState.runState.value == RunState.STOPPED &&
                    !ServiceState.isRunRequested
                ) {
                    break
                }
                delay(120L)
            }
        }
        val vpnReady = ServiceController.runtime?.vpn == true
        return withContext(Dispatchers.IO) {
            start(app, vpnRunning = vpnReady, includeUsb = includeUsb)
        }
    }

    suspend fun toggleFromTile(context: Context) {
        val app = context.applicationContext
        if (isActive()) {
            withContext(Dispatchers.IO) { stop(app) }
            return
        }
        val res = startWithAutoVpn(app)
        if (res["ok"] != true) {
            val msg = res["message"]?.toString().orEmpty()
                .ifEmpty {
                    app.localizedString(
                        CommonR.string.tether_notif_hotspot_failed,
                        "Could not start VPN hotspot.",
                    )
                }
            app.postAlertNotification(
                id = WATCHDOG_ALERT_ID,
                title = app.localizedString(CommonR.string.tether_notif_hotspot_title, "FlClash VPN Hotspot"),
                body = msg,
            )
        }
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
            if (ServiceController.runtime?.vpn != true) {
                lastError = context.localizedString(
                    CommonR.string.tether_err_vpn_not_running,
                    "VPN must be connected before starting hotspot sharing.",
                )
                return mapOf("ok" to false, "error" to "vpn_not_running", "message" to lastError)
            }
            val svc = bound
            hasAttemptedTetherThisProcess = true
            RootHotspotManager.disableIfActive()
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

    private fun wakeDetachedAdbHelperIfNeeded(appCtx: Context, wasSessionActive: Boolean) {
        if (!wasSessionActive) return
        if (service != null || AdbHelperRegistry.live() != null) return
        if (!AdbHelperRegistry.isDaemonWakePortAlive(appCtx)) return
        runCatching { AdbHelperRegistry.wakeExistingDaemon(appCtx, 1200L) }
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
            if (!active || ServiceController.runtime?.vpn != true) return@launch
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

    fun setClientLimit(
        context: Context,
        mac: String,
        timeLimitMinutes: Int,
        dataLimitMb: Int,
        nickname: String? = null,
    ): Map<String, Any?> {
        val blocked = HotspotClientStore.setClientLimit(
            context = context,
            mac = mac,
            timeLimitMinutes = timeLimitMinutes,
            dataLimitMb = dataLimitMb,
            nickname = nickname,
        )
        pushBlockedMacsIfRunning(context, blocked)
        return getStatus(context)
    }

    fun setClientBlocked(
        context: Context,
        mac: String,
        blocked: Boolean,
        resetTodayQuota: Boolean = false,
    ): Map<String, Any?> {
        val updated = HotspotClientStore.setClientBlocked(
            context = context,
            mac = mac,
            blocked = blocked,
            resetTodayQuota = resetTodayQuota,
        )
        pushBlockedMacsIfRunning(context, updated)
        return getStatus(context)
    }

    fun clearClientHistory(context: Context, dayKey: String? = null): Map<String, Any?> {
        HotspotClientStore.clearHistory(context, dayKey)
        return getStatus(context)
    }

    fun setAutomationConfig(
        context: Context,
        config: HotspotAutomationConfig,
    ): Map<String, Any?> {
        val blocked = HotspotClientStore.setAutomationConfig(context, config)
        pushBlockedMacsIfRunning(context, blocked)
        return getStatus(context)
    }

    fun exportHotspotState(context: Context): String =
        HotspotClientStore.exportStateJson(context)

    fun importHotspotState(context: Context, raw: String): Map<String, Any?> {
        val ok = HotspotClientStore.importStateJson(context, raw)
        if (ok) {
            pushBlockedMacsIfRunning(context, HotspotClientStore.effectiveBlockedMacs(context))
        }
        return mapOf(
            "ok" to ok,
            "status" to getStatus(context),
        )
    }

    private fun resolveHelperForControl(context: Context): ITetherService? {
        service?.takeIf(::isServiceHealthy)?.let { return it }
        AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)?.let { return it }
        return bindHelperService(context)
    }

    fun getSoftApConfig(context: Context): Map<String, Any?> {
        val helper = resolveHelperForControl(context) ?: return mapOf(
            "supported" to false,
            "error" to getLastError(context),
        )
        val raw = runCatching { helper.softApConfigJson }.getOrNull().orEmpty()
        if (raw.isBlank()) return mapOf("supported" to false)
        return runCatching {
            val obj = JSONObject(raw)
            mapOf(
                "supported" to obj.optBoolean("supported", false),
                "ssid" to obj.optString("ssid", ""),
                "passphrase" to obj.optString("passphrase", ""),
                "hidden" to obj.optBoolean("hidden", false),
                "securityType" to obj.optInt("securityType", 1),
                "qrPayload" to obj.optString("qrPayload", ""),
                "active" to isActive(),
            )
        }.getOrDefault(mapOf("supported" to false))
    }

    fun updateSoftApConfig(
        context: Context,
        ssid: String,
        passphrase: String,
        hidden: Boolean,
    ): Map<String, Any?> {
        val helper = resolveHelperForControl(context) ?: return mapOf(
            "ok" to false,
            "supported" to false,
            "error" to getLastError(context).ifEmpty {
                context.localizedString(
                    CommonR.string.tether_err_need_privilege,
                    "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
                )
            },
        )
        val updated = runCatching { helper.updateSoftApConfig(ssid, passphrase, hidden) }.getOrDefault(false)
        val err = if (updated) {
            ""
        } else {
            runCatching { helper.lastError }.getOrNull().orEmpty()
        }
        val latest = getSoftApConfig(context).toMutableMap()
        latest["ok"] = updated
        if (err.isNotEmpty()) {
            latest["error"] = sanitizeErrorMessage(context, err)
        }
        return latest
    }

    internal fun resolveAdbDiagnosticRecommendation(
        sdkInt: Int,
        daemonAlive: Boolean,
        tcpPortListening: Boolean,
        usbDebuggingEnabled: Boolean,
        adbPaired: Boolean,
        wifiConnected: Boolean,
        wirelessPortFound: Boolean,
        shizukuRunning: Boolean,
        shizukuGranted: Boolean,
        rootAvailable: Boolean,
    ): String = when {
        sdkInt < Build.VERSION_CODES.R -> "need_android_11"
        (daemonAlive || tcpPortListening) && !usbDebuggingEnabled && !rootAvailable && !shizukuGranted -> "ready_wifi_need_usb_debug"
        daemonAlive || tcpPortListening -> "ready_offline"
        adbPaired && wirelessPortFound -> "ready_wifi_adb"
        shizukuRunning && shizukuGranted -> "ready_shizuku"
        rootAvailable -> "ready_root"
        !adbPaired -> "need_pair"
        !wifiConnected && !usbDebuggingEnabled -> "need_usb_debug_for_offline"
        !wifiConnected -> "need_wifi_or_tcp"
        else -> "need_wireless_debug_toggle"
    }

    fun runAdbDiagnostic(context: Context): Map<String, Any?> {
        val appCtx = context.applicationContext
        val cm = appCtx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        @Suppress("DEPRECATION")
        val wifiConnected = cm?.allNetworks?.any { network ->
            val caps = cm.getNetworkCapabilities(network) ?: return@any false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } == true

        val adbPaired = AdbPairClient.isPaired(appCtx)
        val activeHelper = service?.takeIf(::isServiceHealthy) ?: AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
        val daemonAlive = (isAdbBound && activeHelper != null) || AdbTetherLauncher.isDaemonReachable(appCtx)
        val contractVersion = runCatching { activeHelper?.contractVersion }.getOrNull() ?: 0
        val tcpModeEnabled = AdbPairClient.isTcpMode(appCtx)
        val tcpPort = AdbPairClient.getTcpPort(appCtx)
        val tcpPortListening = AdbPorts.isPortListening(tcpPort, 200)
        val usbDebuggingEnabled = OemCompatHelper.isUsbDebuggingEnabled(appCtx)
        val endpoint = if (wifiConnected) {
            AdbPorts.findWirelessConnectEndpoint(appCtx, timeoutMs = 1500L)
        } else {
            null
        }
        val shizukuInstalled = isShizukuInstalled(appCtx)
        val shizukuRunning = runCatching { Shizuku.pingBinder() }.getOrDefault(false)
        val shizukuGranted = shizukuRunning && runCatching {
            Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
        val rootAvail = RootTetherLauncher.hasSuBinary()

        val recommendation = resolveAdbDiagnosticRecommendation(
            sdkInt = Build.VERSION.SDK_INT,
            daemonAlive = daemonAlive,
            tcpPortListening = tcpPortListening,
            usbDebuggingEnabled = usbDebuggingEnabled,
            adbPaired = adbPaired,
            wifiConnected = wifiConnected,
            wirelessPortFound = endpoint != null,
            shizukuRunning = shizukuRunning,
            shizukuGranted = shizukuGranted,
            rootAvailable = rootAvail,
        )

        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "wifiConnected" to wifiConnected,
            "adbPaired" to adbPaired,
            "daemonAlive" to daemonAlive,
            "contractVersion" to contractVersion,
            "expectedContractVersion" to TetherUserService.CONTRACT_VERSION,
            "tcpModeEnabled" to tcpModeEnabled,
            "tcpPort" to tcpPort,
            "tcpPortListening" to tcpPortListening,
            "usbDebuggingEnabled" to usbDebuggingEnabled,
            "wirelessPort" to (endpoint?.port ?: -1),
            "wirelessHost" to endpoint?.host,
            "shizukuInstalled" to shizukuInstalled,
            "shizukuRunning" to shizukuRunning,
            "shizukuGranted" to shizukuGranted,
            "rootAvailable" to rootAvail,
            "recommendation" to recommendation,
        )
    }

    fun stopForVpnLoss(context: Context = GlobalState.application) {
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
            val helperTethering = runCatching { helper?.isTetheringActive == true }.getOrDefault(false)
            if (!wasSessionActive && !Core.isTetherTunRunning() && !helperTethering) {
                return
            }
            stopLocked(
                notifyLoss = true,
                context = context,
                wasSessionActive = wasSessionActive,
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun acquireAppKeepAwakeLocksLocked(appContext: Context) {
        runCatching {
            val pm = appContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (appWakeLock == null && pm != null) {
                appWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "FlClash:HotspotWakeLock").apply {
                    setReferenceCounted(false)
                }
            }
            if (appWakeLock?.isHeld == false) {
                appWakeLock?.acquire()
            }
        }
        runCatching {
            val wm = appContext.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (appWifiLock == null && wm != null) {
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                appWifiLock = wm.createWifiLock(mode, "FlClash:HotspotWifiLock").apply {
                    setReferenceCounted(false)
                }
            }
            if (appWifiLock?.isHeld == false) {
                appWifiLock?.acquire()
            }
        }
    }

    private fun releaseAppKeepAwakeLocksLocked() {
        runCatching {
            if (appWakeLock?.isHeld == true) {
                appWakeLock?.release()
            }
        }
        appWakeLock = null
        runCatching {
            if (appWifiLock?.isHeld == true) {
                appWifiLock?.release()
            }
        }
        appWifiLock = null
    }

    private fun isServiceHealthy(candidate: ITetherService?): Boolean {
        if (candidate == null) return false
        return runCatching {
            candidate.asBinder().pingBinder() &&
                candidate.contractVersion == TetherUserService.CONTRACT_VERSION
        }.getOrDefault(false)
    }

    private fun tryHealTether(appContext: Context): Boolean {
        val currentSvc = synchronized(lock) {
            if (!active || ServiceController.runtime?.vpn != true) return false
            service?.takeIf(::isServiceHealthy) ?: AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
        }
        val savedError = lastError
        val svc = currentSvc ?: bindHelperService(appContext) ?: run {
            lastError = savedError
            return false
        }
        synchronized(lock) {
            if (!active || ServiceController.runtime?.vpn != true) return false
            service = svc
            runCatching { svc.bindParentDeath(deathToken) }
            val pfd = runCatching { svc.startTetherTun(isIncludeUsb(appContext), 1400) }.getOrNull() ?: return false
            val rawFd = runCatching { pfd.detachFd() }.getOrElse {
                runCatching { pfd.close() }
                return false
            }
            runCatching { Core.stopTetherTun() }
            val started = Core.startTetherTun(
                fd = rawFd,
                stack = TETHER_TUN_STACK,
                address = TETHER_SUBNET_CIDR,
                dns = TETHER_TUN_DNS,
                options = buildTetherTunOptions(shouldAllowTetherQuic(appContext)),
            )
            if (!started) {
                return false
            }
            val savedBlocked = HotspotClientStore.effectiveBlockedMacs(appContext)
            if (savedBlocked.isNotEmpty()) {
                runCatching {
                    svc.setBlockedClientMacs(savedBlocked.toTypedArray())
                    lastPushedBlockedMacs = savedBlocked
                }
            }
            val refreshedClients = parseConnectedClientsJson(
                runCatching { svc.connectedClientsJson }.getOrNull(),
            )
            LiveTelemetry.updateHotspot(true, refreshedClients.size)
            GlobalState.log("Tether watchdog self-healed hotspot tunnel seamlessly")
            return true
        }
    }

    private fun tryReattachHelperOnly(appContext: Context): Boolean {
        val recovered = AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
            ?: AdbHelperRegistry.wakeExistingDaemon(appContext, 1500L)?.takeIf(::isServiceHealthy)
            ?: return false
        if (!runCatching { recovered.isTetheringActive }.getOrDefault(false)) {
            return false
        }
        synchronized(lock) {
            if (!active) return false
            service = recovered
            isAdbBound = true
            runCatching { recovered.bindParentDeath(deathToken) }
        }
        return true
    }

    private fun pushBlockedMacsIfRunning(context: Context, blockedMacs: Set<String>) {
        val activeSvc = service?.takeIf(::isServiceHealthy) ?: AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
        if (active && activeSvc != null) {
            runCatching {
                activeSvc.setBlockedClientMacs(blockedMacs.toTypedArray())
                lastPushedBlockedMacs = blockedMacs.toSet()
                prefs(context.applicationContext)
                    .edit()
                    .putBoolean(KEY_MANAGED_SOFTAP_BLOCKS, blockedMacs.isNotEmpty())
                    .apply()
            }
        }
    }

    private fun applyEnforcementResult(
        context: Context,
        svc: ITetherService,
        result: PollEnforcementResult,
    ) {
        if (result.blockedMacs != lastPushedBlockedMacs || result.newlyBlocked.isNotEmpty()) {
            runCatching {
                svc.setBlockedClientMacs(result.blockedMacs.toTypedArray())
                lastPushedBlockedMacs = result.blockedMacs.toSet()
                prefs(context.applicationContext)
                    .edit()
                    .putBoolean(KEY_MANAGED_SOFTAP_BLOCKS, result.blockedMacs.isNotEmpty())
                    .apply()
            }
        }
        for (event in result.newlyBlocked) {
            val body = if (event.reason == HotspotClientTracker.REASON_TIME_LIMIT) {
                context.localizedString(
                    CommonR.string.tether_quota_blocked_time_body,
                    "%1\$s reached its %2\$d-minute daily limit and was blocked.",
                    event.displayName,
                    event.limitValue,
                )
            } else {
                context.localizedString(
                    CommonR.string.tether_quota_blocked_data_body,
                    "%1\$s reached its %2\$d MB daily limit and was blocked.",
                    event.displayName,
                    event.limitValue,
                )
            }
            context.postAlertNotification(
                id = HOTSPOT_QUOTA_ALERT_ID,
                title = context.localizedString(
                    CommonR.string.tether_quota_blocked_title,
                    "Hotspot Device Limit Reached",
                ),
                body = body,
            )
        }
        for (warn in result.quotaWarnings) {
            val body = if (warn.reason == HotspotClientTracker.REASON_TIME_LIMIT) {
                context.localizedString(
                    CommonR.string.tether_quota_warn_time_body,
                    "%1\$s has used %2\$d%% of its %3\$d-minute daily time limit.",
                    warn.displayName,
                    warn.percentUsed,
                    warn.limitValue,
                )
            } else {
                context.localizedString(
                    CommonR.string.tether_quota_warn_data_body,
                    "%1\$s has used %2\$d%% of its %3\$d MB daily data limit.",
                    warn.displayName,
                    warn.percentUsed,
                    warn.limitValue,
                )
            }
            context.postAlertNotification(
                id = HOTSPOT_QUOTA_WARN_ALERT_ID,
                title = context.localizedString(
                    CommonR.string.tether_quota_warn_title,
                    "Hotspot Limit Almost Reached",
                ),
                body = body,
            )
        }
        for (client in result.newlyConnectedClients) {
            val notifId = HOTSPOT_NEW_CLIENT_ALERT_BASE_ID + (client.mac.hashCode() and 0x1F)
            val blockIntent = Intent(Components.ACTION_BLOCK_HOTSPOT_CLIENT).apply {
                component = Components.hotspotActionReceiver
                putExtra(Components.EXTRA_CLIENT_MAC, client.mac)
                putExtra(Components.EXTRA_NOTIFICATION_ID, notifId)
            }
            val blockPi = PendingIntent.getBroadcast(
                context,
                notifId,
                blockIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            context.postActionAlertNotification(
                id = notifId,
                title = context.localizedString(
                    CommonR.string.tether_new_client_title,
                    "New Hotspot Device Joined",
                ),
                body = context.localizedString(
                    CommonR.string.tether_new_client_body,
                    "%1\$s (%2\$s) just connected to your VPN Wi-Fi hotspot.",
                    client.displayName,
                    client.ip,
                ),
                actionLabel = context.localizedString(
                    CommonR.string.tether_action_block_now,
                    "Block Now",
                ),
                actionIntent = blockPi,
            )
        }
    }

    internal enum class AutomationStopReason {
        NONE,
        SLEEP_TIMER,
        BATTERY_LOW,
        IDLE_TIMEOUT,
    }

    internal fun decideAutomationStopReason(
        nowMs: Long,
        sleepTimerEndMs: Long,
        batteryGuardPercent: Int,
        batteryPercent: Int,
        isCharging: Boolean,
        idleAutoStopMinutes: Int,
        clientCount: Int,
        zeroClientsSinceMs: Long,
    ): AutomationStopReason {
        if (sleepTimerEndMs > 0L && nowMs >= sleepTimerEndMs) {
            return AutomationStopReason.SLEEP_TIMER
        }
        if (batteryGuardPercent > 0 && batteryPercent in 1..100 && !isCharging && batteryPercent <= batteryGuardPercent) {
            return AutomationStopReason.BATTERY_LOW
        }
        if (idleAutoStopMinutes > 0 && clientCount == 0 && zeroClientsSinceMs > 0L) {
            val elapsedMs = nowMs - zeroClientsSinceMs
            if (elapsedMs >= idleAutoStopMinutes.toLong() * 60_000L) {
                return AutomationStopReason.IDLE_TIMEOUT
            }
        }
        return AutomationStopReason.NONE
    }

    private fun readBatteryPercentAndCharging(context: Context): Pair<Int, Boolean> {
        val statusIntent = runCatching {
            context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        }.getOrNull() ?: return -1 to false
        val level = statusIntent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = statusIntent.getIntExtra(BatteryManager.EXTRA_SCALE, 100).coerceAtLeast(1)
        val status = statusIntent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        val pct = if (level >= 0) ((level * 100) / scale).coerceIn(0, 100) else -1
        return pct to charging
    }

    internal enum class WatchdogAction {
        HEALTHY,
        REATTACH_HELPER,
        GRACE_WAIT,
        HEAL,
        STOP_AP_CLOSED,
        STOP_VPN_LOST,
    }

    internal fun decideWatchdogAction(
        coreUp: Boolean,
        svcUp: Boolean,
        hotspotUp: Boolean,
        hotspotSeenUp: Boolean,
        consecutiveApDown: Int,
        startupPolls: Int,
        vpnRunning: Boolean,
        vpnStartingOrRequested: Boolean,
        consecutiveHealFailures: Int,
        vpnGraceWaits: Int,
        strictKillSwitch: Boolean = true,
        apDownStrikeLimit: Int = WATCHDOG_AP_DOWN_STRIKES,
        apStartupGraceLimit: Int = WATCHDOG_AP_STARTUP_POLLS,
        healMaxAttempts: Int = WATCHDOG_HEAL_MAX_ATTEMPTS,
        vpnGraceLimit: Int = WATCHDOG_VPN_GRACE_POLLS,
    ): WatchdogAction {
        if (vpnRunning && coreUp) {
            if (!svcUp) {
                return when {
                    consecutiveHealFailures == 0 -> WatchdogAction.REATTACH_HELPER
                    consecutiveHealFailures < healMaxAttempts -> WatchdogAction.HEAL
                    else -> WatchdogAction.STOP_VPN_LOST
                }
            }
            if (hotspotUp) return WatchdogAction.HEALTHY
            if (hotspotSeenUp) {
                return if (consecutiveApDown + 1 >= apDownStrikeLimit) {
                    WatchdogAction.STOP_AP_CLOSED
                } else {
                    WatchdogAction.HEALTHY
                }
            }
            return if (startupPolls + 1 >= apStartupGraceLimit) {
                WatchdogAction.STOP_AP_CLOSED
            } else {
                WatchdogAction.HEALTHY
            }
        }
        if (vpnRunning) {
            if (consecutiveHealFailures < healMaxAttempts) {
                return WatchdogAction.HEAL
            }
            if (!svcUp || strictKillSwitch) {
                return WatchdogAction.STOP_VPN_LOST
            }
            return WatchdogAction.GRACE_WAIT
        }
        if (svcUp && hotspotSeenUp && !hotspotUp && consecutiveApDown + 1 >= apDownStrikeLimit) {
            return WatchdogAction.STOP_AP_CLOSED
        }
        if (!strictKillSwitch) {
            return WatchdogAction.GRACE_WAIT
        }
        if (vpnStartingOrRequested && vpnGraceWaits < vpnGraceLimit) {
            return WatchdogAction.GRACE_WAIT
        }
        if (vpnGraceWaits < 2) {
            return WatchdogAction.GRACE_WAIT
        }
        return WatchdogAction.STOP_VPN_LOST
    }

    private fun startWatchdogLocked(appContext: Context) {
        watchdogJob?.cancel()
        watchdogJob = scope.launch {
            var hotspotSeenUp = false
            var consecutiveApDown = 0
            var startupPolls = 0
            var consecutiveHealFailures = 0
            var vpnGraceWaits = 0
            var zeroClientsSinceMs = 0L
            while (isActive && active) {
                delay(WATCHDOG_INTERVAL_MS)
                if (!active) break
                val coreUp = Core.isTetherTunRunning()
                val svc = service ?: AdbHelperRegistry.live()?.also { service = it; isAdbBound = true }
                val binderUp = if (isAdbBound) {
                    runCatching { svc?.asBinder()?.pingBinder() == true }.getOrDefault(false)
                } else {
                    runCatching { Shizuku.pingBinder() }.getOrDefault(false)
                }
                val svcUp = binderUp && svc != null && runCatching { svc.isTetheringActive }.getOrDefault(false)
                val hotspotUp = svcUp && runCatching { svc.isWifiHotspotActive }.getOrDefault(false)
                val vpnRunning = ServiceController.runtime?.vpn == true
                val vpnStartingOrRequested = !vpnRunning && (
                    isInVpnRestartGrace() ||
                        ServiceState.runState.value == RunState.STARTING ||
                        (ServiceState.isRunRequested && ServiceController.runtime == null)
                    )
                val strictKillSwitch = isStrictKillSwitch(appContext) && !isInVpnRestartGrace()

                when (
                    decideWatchdogAction(
                        coreUp = coreUp,
                        svcUp = svcUp,
                        hotspotUp = hotspotUp,
                        hotspotSeenUp = hotspotSeenUp,
                        consecutiveApDown = consecutiveApDown,
                        startupPolls = startupPolls,
                        vpnRunning = vpnRunning,
                        vpnStartingOrRequested = vpnStartingOrRequested,
                        consecutiveHealFailures = consecutiveHealFailures,
                        vpnGraceWaits = vpnGraceWaits,
                        strictKillSwitch = strictKillSwitch,
                    )
                ) {
                    WatchdogAction.HEALTHY -> {
                        consecutiveHealFailures = 0
                        vpnGraceWaits = 0
                        if (hotspotUp) {
                            hotspotSeenUp = true
                            consecutiveApDown = 0
                            val clients = parseConnectedClientsJson(
                                runCatching { svc.connectedClientsJson }.getOrNull(),
                            )
                            lastPolledClients = clients
                            lastPolledHotspotUp = true
                            lastClientPollElapsedMs = SystemClock.elapsedRealtime()
                            val trafficJson = runCatching { svc.clientTrafficStatsJson }.getOrNull()
                            val enforcement = HotspotClientStore.recordPoll(appContext, clients, trafficJson)
                            applyEnforcementResult(appContext, svc, enforcement)
                            LiveTelemetry.updateHotspot(true, clients.size)

                            val nowWallMs = System.currentTimeMillis()
                            zeroClientsSinceMs = if (clients.isEmpty()) {
                                if (zeroClientsSinceMs == 0L) nowWallMs else zeroClientsSinceMs
                            } else {
                                0L
                            }
                            val autoCfg = HotspotClientStore.getAutomationConfig(appContext)
                            val (batPct, charging) = if (autoCfg.batteryGuardPercent > 0) {
                                readBatteryPercentAndCharging(appContext)
                            } else {
                                -1 to false
                            }
                            val autoStopReason = decideAutomationStopReason(
                                nowMs = nowWallMs,
                                sleepTimerEndMs = autoCfg.sleepTimerEndMs,
                                batteryGuardPercent = autoCfg.batteryGuardPercent,
                                batteryPercent = batPct,
                                isCharging = charging,
                                idleAutoStopMinutes = autoCfg.idleAutoStopMinutes,
                                clientCount = clients.size,
                                zeroClientsSinceMs = zeroClientsSinceMs,
                            )
                            if (autoStopReason != AutomationStopReason.NONE) {
                                GlobalState.log("Hotspot automation stopped session: $autoStopReason")
                                synchronized(lock) {
                                    if (active) {
                                        sessionEpoch++
                                        markSessionActive(appContext, false)
                                        HotspotClientStore.clearSleepTimer(appContext)
                                        lastError = ""
                                        stopLocked(notifyLoss = false, context = appContext)
                                    }
                                }
                                val body = when (autoStopReason) {
                                    AutomationStopReason.SLEEP_TIMER -> appContext.localizedString(
                                        CommonR.string.tether_autostop_timer_body,
                                        "Hotspot stopped automatically because the sleep timer ended.",
                                    )
                                    AutomationStopReason.BATTERY_LOW -> appContext.localizedString(
                                        CommonR.string.tether_autostop_battery_body,
                                        "Hotspot stopped because phone battery dropped to %1\$d%%.",
                                        batPct,
                                    )
                                    AutomationStopReason.IDLE_TIMEOUT -> appContext.localizedString(
                                        CommonR.string.tether_autostop_idle_body,
                                        "Hotspot stopped automatically after %1\$d minutes with no connected devices.",
                                        autoCfg.idleAutoStopMinutes,
                                    )
                                    AutomationStopReason.NONE -> ""
                                }
                                if (body.isNotEmpty()) {
                                    appContext.postAlertNotification(
                                        id = HOTSPOT_AUTO_STOP_ALERT_ID,
                                        title = appContext.localizedString(
                                            CommonR.string.tether_autostop_title,
                                            "Hotspot Auto-Stopped",
                                        ),
                                        body = body,
                                    )
                                }
                                break
                            }
                        } else if (hotspotSeenUp) {
                            consecutiveApDown++
                        } else {
                            startupPolls++
                        }
                    }

                    WatchdogAction.REATTACH_HELPER -> {
                        if (tryReattachHelperOnly(appContext)) {
                            consecutiveHealFailures = 0
                            vpnGraceWaits = 0
                        } else {
                            consecutiveHealFailures++
                            vpnGraceWaits = 0
                            if (tryHealTether(appContext)) {
                                consecutiveHealFailures = 0
                                consecutiveApDown = 0
                            }
                        }
                    }

                    WatchdogAction.GRACE_WAIT -> {
                        vpnGraceWaits++
                        if (svcUp && hotspotSeenUp) {
                            if (hotspotUp) {
                                consecutiveApDown = 0
                            } else {
                                consecutiveApDown++
                            }
                        }
                        if (!strictKillSwitch && vpnRunning && !coreUp && vpnGraceWaits % 3 == 0) {
                            if (tryHealTether(appContext)) {
                                consecutiveHealFailures = 0
                                consecutiveApDown = 0
                                vpnGraceWaits = 0
                            }
                        }
                    }

                    WatchdogAction.HEAL -> {
                        consecutiveHealFailures++
                        vpnGraceWaits = 0
                        if (tryHealTether(appContext)) {
                            consecutiveHealFailures = 0
                            consecutiveApDown = 0
                        }
                    }

                    WatchdogAction.STOP_AP_CLOSED -> {
                        GlobalState.log("Tether watchdog observed hotspot off while VPN stayed active")
                        synchronized(lock) {
                            if (active) {
                                sessionEpoch++
                                markSessionActive(appContext, false)
                                lastError = ""
                                stopLocked(notifyLoss = false, context = appContext)
                            }
                        }
                        break
                    }

                    WatchdogAction.STOP_VPN_LOST -> {
                        GlobalState.log("Tether watchdog triggered teardown (core=$coreUp svc=$svcUp ap=$hotspotUp vpn=$vpnRunning)")
                        synchronized(lock) {
                            if (active) {
                                sessionEpoch++
                                markSessionActive(appContext, false)
                                lastError = if (vpnRunning) {
                                    appContext.localizedString(
                                        CommonR.string.tether_err_tunnel_lost,
                                        "Hotspot tunnel lost connection to VPN core.",
                                    )
                                } else {
                                    appContext.localizedString(
                                        CommonR.string.tether_err_watchdog_stopped,
                                        "Hotspot was stopped automatically to prevent cellular IP leak.",
                                    )
                                }
                                stopLocked(notifyLoss = !vpnRunning || !svcUp, context = appContext)
                            }
                        }
                        break
                    }
                }
            }
        }
    }

    private fun stopLocked(
        notifyLoss: Boolean,
        context: Context,
        wasSessionActive: Boolean = active,
    ) {
        val coreWasRunning = Core.isTetherTunRunning()
        watchdogJob?.cancel()
        watchdogJob = null
        active = false
        sessionStartedAtMs = 0L
        lastPushedBlockedMacs = emptySet()
        HotspotClientStore.resetLiveBaselines()
        mutableActiveFlow.value = false
        LiveTelemetry.updateHotspot(false, 0)
        releaseAppKeepAwakeLocksLocked()
        runCatching { Core.stopTetherTun() }
        val helper = service ?: AdbHelperRegistry.live()
        val shouldStopHelper = wasSessionActive || coreWasRunning ||
            runCatching { helper?.isTetheringActive == true }.getOrDefault(false)
        if (shouldStopHelper) {
            runCatching { helper?.stopTether() }
        }
        if (!isAdbBound) {
            val conn = serviceConnection
            val args = boundArgs
            if (conn != null && args != null) {
                runCatching { Shizuku.unbindUserService(args, conn, true) }
            }
            service = null
            serviceConnection = null
            boundArgs = null
        }
        if (notifyLoss) {
            context.postAlertNotification(
                id = WATCHDOG_ALERT_ID,
                title = context.localizedString(CommonR.string.tether_killswitch_title, "Hotspot Stopped — IP Protected"),
                body = context.localizedString(
                    CommonR.string.tether_killswitch_body,
                    "Wi-Fi hotspot was stopped automatically because the VPN tunnel closed.",
                ),
            )
        }
    }

    private fun bindHelperService(context: Context): ITetherService? = synchronized(bindLock) {
        service?.let { existing ->
            if (isServiceHealthy(existing)) return@synchronized existing
            service = null
        }
        AdbHelperRegistry.live()?.let { live ->
            val current = runCatching {
                live.contractVersion == TetherUserService.CONTRACT_VERSION
            }.getOrDefault(false)
            if (current) {
                isAdbBound = true
                service = live
                return@synchronized live
            }
        }
        if (isShizukuUsable()) {
            isAdbBound = false
            return@synchronized bindShizukuUserService(context)
        }
        if (RootTetherLauncher.hasSuBinary() && (RootTetherLauncher.isRootConfirmed || !isAdbReady(context))) {
            runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                isAdbBound = true
                service = rootSvc
                return@synchronized rootSvc
            }
        }
        return@synchronized runCatching {
            val adbSvc = AdbTetherLauncher.launchOrAttach(context)
            isAdbBound = true
            service = adbSvc
            adbSvc
        }.getOrElse { err ->
            if (RootTetherLauncher.hasSuBinary()) {
                runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                    isAdbBound = true
                    service = rootSvc
                    return@synchronized rootSvc
                }
            }
            lastError = sanitizeErrorMessage(context, TetherUserService.unwrapThrowableMessage(err))
            null
        }
    }

    private fun bindShizukuUserService(context: Context): ITetherService? {
        val versionCode = resolveVersionCode(context)
        val debuggable = (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val args = Shizuku.UserServiceArgs(
            ComponentName(context.packageName, TetherUserService::class.java.name),
        )
            .daemon(true)
            .processNameSuffix("tether")
            .debuggable(debuggable)
            .version(versionCode)

        val prevConn = serviceConnection
        val prevArgs = boundArgs
        if (prevConn != null && prevArgs != null) {
            runCatching { Shizuku.unbindUserService(prevArgs, prevConn, false) }
            serviceConnection = null
            boundArgs = null
        }

        val latch = CountDownLatch(1)
        // 0 = pending, 1 = connected, 2 = timed out / failed
        val bindState = AtomicInteger(0)
        val connectedRef = AtomicReference<ITetherService?>(null)
        val conn = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
                val svc = ITetherService.Stub.asInterface(binder)
                if (!bindState.compareAndSet(0, 1)) {
                    runCatching { Shizuku.unbindUserService(args, this, false) }
                    return
                }
                connectedRef.set(svc)
                service = svc
                latch.countDown()
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                if (serviceConnection === this) {
                    service = null
                }
            }
        }
        boundArgs = args
        serviceConnection = conn
        runCatching {
            Shizuku.bindUserService(args, conn)
        }.onFailure { err ->
            bindState.set(2)
            if (serviceConnection === conn) {
                serviceConnection = null
                boundArgs = null
            }
            lastError = err.message ?: "Shizuku.bindUserService failed"
            return null
        }
        val completed = latch.await(8000, TimeUnit.MILLISECONDS)
        if (!completed) {
            if (bindState.compareAndSet(0, 2)) {
                if (serviceConnection === conn) {
                    serviceConnection = null
                    boundArgs = null
                }
                runCatching { Shizuku.unbindUserService(args, conn, false) }
                return null
            }
        }
        val connected = connectedRef.get()
        if (connected == null) {
            bindState.set(2)
            if (serviceConnection === conn) {
                serviceConnection = null
                boundArgs = null
            }
            runCatching { Shizuku.unbindUserService(args, conn, false) }
            return null
        }
        return connected
    }

    private fun resolvePrivilegeAndState(
        context: Context,
        daemonAliveOverride: Boolean? = null,
    ): Pair<String, String> {
        if (isShizukuUsable()) {
            return "shizuku" to (if (isActive()) "active" else "ready")
        }
        if (RootTetherLauncher.isRootConfirmed) {
            return "root" to (if (isActive()) "active" else "ready")
        }
        if (isAdbReady(context, daemonAliveOverride)) {
            return "adb" to (if (isActive()) "active" else "ready")
        }
        if (RootTetherLauncher.hasSuBinary()) {
            return "root" to (if (isActive()) "active" else "ready")
        }
        val pingOk = runCatching { Shizuku.pingBinder() }.getOrDefault(false)
        if (!pingOk) {
            val installed = runCatching {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    context.packageManager.getPackageInfo(
                        SHIZUKU_PACKAGE,
                        PackageManager.PackageInfoFlags.of(0),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    context.packageManager.getPackageInfo(SHIZUKU_PACKAGE, 0)
                }
                true
            }.getOrDefault(false)
            return "none" to (if (installed) "not_running" else "not_installed")
        }
        return "none" to "no_permission"
    }

    private fun resolveVersionCode(context: Context): Int {
        return runCatching {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.packageManager.getPackageInfo(
                    context.packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                context.packageManager.getPackageInfo(context.packageName, 0)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode.toInt()
            } else {
                @Suppress("DEPRECATION")
                info.versionCode
            }
        }.getOrDefault(1)
    }

    internal fun parseUpstreamStatusJson(raw: String?): Pair<String, String> {
        if (raw.isNullOrBlank()) return "pending" to ""
        fun extractStringField(json: String, key: String): String {
            val pattern = Regex("\"" + Regex.escape(key) + "\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
            val rawVal = pattern.find(json)?.groupValues?.getOrNull(1) ?: return ""
            return rawVal.replace("\\\"", "\"").replace("\\\\", "\\").trim()
        }
        val state = extractStringField(raw, "state").ifEmpty { "pending" }
        val iface = extractStringField(raw, "observed")
            .ifEmpty { extractStringField(raw, "expected") }
        return state to iface
    }

    internal fun currentLiveHelper(): ITetherService? {
        service?.let { existing ->
            if (isServiceHealthy(existing)) return existing
        }
        return AdbHelperRegistry.live()?.takeIf { isServiceHealthy(it) }
    }

    fun grantSecureSettingsViaPrivilegedBackend(context: Context): Boolean {
        val app = context.applicationContext
        val pkg = app.packageName
        val hasAllPerms = {
            ContextCompat.checkSelfPermission(app, Manifest.permission.WRITE_SECURE_SETTINGS) ==
                PackageManager.PERMISSION_GRANTED &&
                DeveloperPrivacyManager.hasUsageStatsPermission(app)
        }
        if (hasAllPerms()) {
            return true
        }
        val safePkg = Regex("^[a-zA-Z0-9._]+$")
        if (!safePkg.matches(pkg)) return false

        currentLiveHelper()?.let { live ->
            runCatching { live.grantWriteSecureSettings(pkg) }
            if (hasAllPerms()) {
                return true
            }
        }

        if (RootTetherLauncher.canUseRoot()) {
            runCatching {
                val proc = ProcessBuilder(
                    "su",
                    "-c",
                    "pm grant $pkg android.permission.WRITE_SECURE_SETTINGS && (cmd appops set $pkg GET_USAGE_STATS allow 2>/dev/null || true)",
                ).redirectErrorStream(true).start()
                if (!proc.waitFor(4000L, TimeUnit.MILLISECONDS)) {
                    proc.destroyForcibly()
                }
            }
            if (ContextCompat.checkSelfPermission(app, Manifest.permission.WRITE_SECURE_SETTINGS) ==
                PackageManager.PERMISSION_GRANTED
            ) {
                return true
            }
        }

        val canBind = isShizukuUsable() ||
            AdbPairClient.isPaired(app) ||
            AdbTetherLauncher.isDaemonReachable(app) ||
            RootTetherLauncher.hasSuBinary()
        if (canBind) {
            runCatching {
                bindHelperService(app)?.grantWriteSecureSettings(pkg)
            }
        }
        return ContextCompat.checkSelfPermission(app, Manifest.permission.WRITE_SECURE_SETTINGS) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun resetCellularIp(
        context: Context,
        airplaneMode: Boolean = false,
        holdMs: Int = 1800,
    ): Map<String, Any?> {
        if (!cellularResetInFlight.compareAndSet(false, true)) {
            return mapOf(
                "ok" to false,
                "mode" to "busy",
                "downgraded" to false,
                "needPrivilege" to false,
                "error" to "Reset already in progress",
            )
        }
        try {
            val helper = resolveHelperForControl(context)
            if (helper != null) {
                val raw = runCatching { helper.resetCellularNetwork(airplaneMode, holdMs) }.getOrNull().orEmpty()
                val parsed = runCatching { JSONObject(raw) }.getOrNull()
                if (parsed != null) {
                    val ok = parsed.optBoolean("ok", false)
                    val mode = parsed.optString("mode", "cellular_data")
                    val downgraded = parsed.optBoolean("downgraded", false)
                    val err = sanitizeErrorMessage(context, parsed.optString("error", ""))
                    if (ok) {
                        scope.launch {
                            delay(1500L)
                            runCatching { Core.resetNetwork() }
                        }
                    }
                    return mapOf(
                        "ok" to ok,
                        "mode" to mode,
                        "downgraded" to downgraded,
                        "needPrivilege" to false,
                        "error" to err,
                    )
                }
            }

            if (RootTetherLauncher.canUseRoot()) {
                val sleepSec = (holdMs.coerceIn(1000, 4000) / 1000.0)
                val ok = runCatching {
                    val script = "svc data disable >/dev/null 2>&1; RC_OFF=\$?; sleep $sleepSec; svc data enable >/dev/null 2>&1 || svc data enable >/dev/null 2>&1; RC_ON=\$?; [ \"\$RC_OFF\" -eq 0 ] && [ \"\$RC_ON\" -eq 0 ]"
                    val proc = ProcessBuilder("su", "-c", script).redirectErrorStream(true).start()
                    if (!proc.waitFor(7000L, TimeUnit.MILLISECONDS)) {
                        proc.destroyForcibly()
                        runCatching {
                            ProcessBuilder("su", "-c", "svc data enable >/dev/null 2>&1").start().waitFor(2000L, TimeUnit.MILLISECONDS)
                        }
                        false
                    } else {
                        proc.exitValue() == 0
                    }
                }.getOrDefault(false)
                if (ok) {
                    scope.launch {
                        delay(1500L)
                        runCatching { Core.resetNetwork() }
                    }
                    return mapOf(
                        "ok" to true,
                        "mode" to "cellular_data",
                        "downgraded" to airplaneMode,
                        "needPrivilege" to false,
                        "error" to "",
                    )
                }
            }

            return mapOf(
                "ok" to false,
                "mode" to "none",
                "downgraded" to false,
                "needPrivilege" to true,
                "error" to getLastError(context).ifEmpty {
                    context.localizedString(
                        CommonR.string.tether_err_need_privilege,
                        "Start Shizuku or pair Wireless Debugging to reset cellular IP.",
                    )
                },
            )
        } finally {
            cellularResetInFlight.set(false)
        }
    }

    internal fun buildTetherTunOptions(allowQuic: Boolean): String =
        """{"mtu":1400,"allow-quic":$allowQuic}"""

    private fun shouldAllowTetherQuic(context: Context): Boolean {
        val flutterPrefs = context.applicationContext.getSharedPreferences(
            FLUTTER_PREFS,
            Context.MODE_PRIVATE,
        )
        val optimize4g = flutterPrefs.getBoolean("flutter.optimize_4g_preset", false)
        val speedBoost = flutterPrefs.getBoolean("flutter.speed_boost_preset_v1", false)
        return speedBoost && !optimize4g
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
