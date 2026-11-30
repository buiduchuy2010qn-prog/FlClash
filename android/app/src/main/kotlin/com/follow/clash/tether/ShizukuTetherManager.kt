package com.follow.clash.tether

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.RunState
import com.follow.clash.ServiceController
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPorts
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postAlertNotification
import com.follow.clash.core.Core
import org.json.JSONArray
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

object ShizukuTetherManager {
    private const val SHIZUKU_PACKAGE = "moe.shizuku.privileged.api"
    private const val PREFS_NAME = "flclash_shizuku_tether"
    private const val KEY_AUTO_SHARE_ON_VPN = "auto_share_on_vpn"
    private const val KEY_INCLUDE_USB = "tether_include_usb"
    private const val KEY_SESSION_ACTIVE = "tether_session_active"
    private const val SHIZUKU_PERMISSION_REQ_CODE = 0x5445
    private const val TETHER_SUBNET_CIDR = "10.129.0.1/24"
    private const val TETHER_TUN_DNS = "0.0.0.0"
    private const val TETHER_TUN_STACK = "gvisor"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val WATCHDOG_INTERVAL_MS = 4000L
    private const val WATCHDOG_AP_DOWN_STRIKES = 3
    private const val WATCHDOG_HEAL_MAX_ATTEMPTS = 2
    private const val WATCHDOG_ALERT_ID = 9331

    private val lock = Any()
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
    private var lastError = ""
    private var watchdogJob: Job? = null
    private var appWakeLock: PowerManager.WakeLock? = null
    private var appWifiLock: WifiManager.WifiLock? = null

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

    fun shouldRestoreSession(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SESSION_ACTIVE, false)

    fun clearSessionRestore(context: Context) {
        prefs(context).edit().putBoolean(KEY_SESSION_ACTIVE, false).apply()
    }

    private fun markSessionActive(context: Context, running: Boolean) {
        prefs(context).edit().putBoolean(KEY_SESSION_ACTIVE, running).apply()
    }

    fun isActive(): Boolean = active && Core.isTetherTunRunning()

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

    fun isAdbReady(context: Context): Boolean {
        if (AdbTetherLauncher.isDaemonReachable(context)) return true
        if (AdbPairClient.isPaired(context)) return true
        val activePort = AdbPairClient.getActiveTcpPortThisBoot(context)
        if (activePort in 1024..65535) return true
        val configuredPort = AdbPairClient.getTcpPort(context)
        return AdbPorts.isPortListening(configuredPort, 200)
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

    fun getStatus(context: Context): Map<String, Any?> {
        val (privilegeMode, state) = resolvePrivilegeAndState(context)
        val installed = isShizukuInstalled(context)
        val rootAvail = RootTetherLauncher.hasSuBinary()
        val daemonAlive = AdbTetherLauncher.isDaemonReachable(context)
        if (AdbPairClient.isPaired(context) && !daemonAlive) {
            AdbTetherLauncher.ensureDaemonWarmAsync(context)
        }
        if ((state == "ready" || state == "active") &&
            (lastError.startsWith("Shizuku state is ") || lastError.contains("does not belong to 2000"))
        ) {
            lastError = ""
        }
        val activeHelper = service?.takeIf { runCatching { it.asBinder().pingBinder() }.getOrDefault(false) }
            ?: AdbHelperRegistry.live()
        val hotspotUp = runCatching { activeHelper?.isWifiHotspotActive == true }.getOrDefault(false)
        val isRunning = isActive()
        val clients = if (isRunning && activeHelper != null) {
            parseConnectedClientsJson(runCatching { activeHelper.connectedClientsJson }.getOrNull())
        } else {
            emptyList()
        }
        LiveTelemetry.updateHotspot(isRunning, clients.size)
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
        return mapOf(
            "state" to state,
            "privilegeMode" to privilegeMode,
            "shizukuInstalled" to installed,
            "rootAvailable" to rootAvail,
            "active" to isRunning,
            "wifiHotspotActive" to hotspotUp,
            "connectedClients" to clients,
            "connectedClientCount" to clients.size,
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
            "oem" to OemCompatHelper.detectOem(),
            "sdkInt" to Build.VERSION.SDK_INT,
            "batteryUnrestricted" to OemCompatHelper.isBatteryUnrestricted(context),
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
        if (!isShizukuUsable() && !isAdbReady(app) && !RootTetherLauncher.hasSuBinary()) {
            val (_, state) = resolvePrivilegeAndState(app)
            lastError = app.localizedString(
                CommonR.string.tether_err_need_privilege,
                "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
            )
            return mapOf("ok" to false, "error" to state, "message" to lastError)
        }
        if (ServiceController.runtime?.vpn != true) {
            ServiceState.handleStartAction()
            val startedAt = System.currentTimeMillis()
            val deadline = startedAt + 15_000L
            while (System.currentTimeMillis() < deadline) {
                if (ServiceController.runtime?.vpn == true) break
                val elapsed = System.currentTimeMillis() - startedAt
                if (elapsed > 2500L &&
                    ServiceState.runState.value == RunState.STOPPED &&
                    !ServiceState.isRunRequested
                ) {
                    break
                }
                delay(150L)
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

        synchronized(lock) {
            if (isActive()) {
                return mapOf("ok" to true, "status" to getStatus(context))
            }
            lastError = ""
            val svc = bindHelperService(context)
            if (svc == null) {
                if (lastError.isEmpty()) {
                    lastError = context.localizedString(
                        CommonR.string.tether_err_bind_timeout,
                        "Timed out connecting to hotspot helper service.",
                    )
                }
                return mapOf("ok" to false, "error" to "bind_failed", "message" to lastError)
            }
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
            mutableActiveFlow.value = true
            val initialClients = parseConnectedClientsJson(runCatching { svc.connectedClientsJson }.getOrNull())
            LiveTelemetry.updateHotspot(true, initialClients.size)
            markSessionActive(context.applicationContext, true)
            acquireAppKeepAwakeLocksLocked(context.applicationContext)
            startWatchdogLocked(context.applicationContext)
            GlobalState.log("VPN tether hotspot started via $privilegeMode ($TETHER_SUBNET_CIDR)")
            return mapOf("ok" to true, "status" to getStatus(context))
        }
    }

    fun stop(context: Context = GlobalState.application): Map<String, Any?> {
        synchronized(lock) {
            markSessionActive(context.applicationContext, false)
            stopLocked(notifyLoss = false, context = context)
            return getStatus(context)
        }
    }

    fun stopForVpnLoss(context: Context = GlobalState.application) {
        synchronized(lock) {
            if (!active && !Core.isTetherTunRunning()) {
                return
            }
            stopLocked(notifyLoss = true, context = context)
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

    private fun tryHealTetherLocked(appContext: Context): Boolean {
        if (!active || ServiceController.runtime?.vpn != true) return false
        service = null
        val svc = bindHelperService(appContext) ?: return false
        runCatching { svc.bindParentDeath(deathToken) }
        val pfd = runCatching { svc.startTetherTun(isIncludeUsb(appContext), 1400) }.getOrNull() ?: return false
        val rawFd = runCatching { pfd.detachFd() }.getOrElse {
            runCatching { pfd.close() }
            return false
        }
        val started = Core.startTetherTun(
            fd = rawFd,
            stack = TETHER_TUN_STACK,
            address = TETHER_SUBNET_CIDR,
            dns = TETHER_TUN_DNS,
            options = buildTetherTunOptions(shouldAllowTetherQuic(appContext)),
        )
        if (!started) {
            runCatching { svc.stopTether() }
            return false
        }
        GlobalState.log("Tether watchdog self-healed hotspot tunnel seamlessly")
        return true
    }

    private fun startWatchdogLocked(appContext: Context) {
        watchdogJob?.cancel()
        watchdogJob = scope.launch {
            var hotspotSeenUp = false
            var consecutiveApDown = 0
            var consecutiveSvcFailures = 0
            while (isActive && active) {
                delay(WATCHDOG_INTERVAL_MS)
                if (!active) break
                val coreUp = Core.isTetherTunRunning()
                val svc = service
                val binderUp = if (isAdbBound) {
                    runCatching { svc?.asBinder()?.pingBinder() == true }.getOrDefault(false)
                } else {
                    runCatching { Shizuku.pingBinder() }.getOrDefault(false)
                }
                val svcUp = binderUp && svc != null && runCatching { svc.isTetheringActive }.getOrDefault(false)
                val hotspotUp = svcUp && runCatching { svc.isWifiHotspotActive }.getOrDefault(false)

                if (coreUp && svcUp) {
                    consecutiveSvcFailures = 0
                    if (hotspotUp) {
                        hotspotSeenUp = true
                        consecutiveApDown = 0
                        val clients = parseConnectedClientsJson(runCatching { svc.connectedClientsJson }.getOrNull())
                        LiveTelemetry.updateHotspot(true, clients.size)
                    } else if (hotspotSeenUp) {
                        consecutiveApDown++
                        if (consecutiveApDown >= WATCHDOG_AP_DOWN_STRIKES) {
                            GlobalState.log("Tether watchdog observed hotspot off for $consecutiveApDown polls")
                            synchronized(lock) {
                                if (active) {
                                    markSessionActive(appContext, false)
                                    lastError = appContext.localizedString(
                                        CommonR.string.tether_err_watchdog_stopped,
                                        "Hotspot was stopped automatically to prevent cellular IP leak.",
                                    )
                                    stopLocked(notifyLoss = true, context = appContext)
                                }
                            }
                            break
                        }
                    }
                    continue
                }

                if (ServiceController.runtime?.vpn == true && consecutiveSvcFailures < WATCHDOG_HEAL_MAX_ATTEMPTS) {
                    consecutiveSvcFailures++
                    val healed = synchronized(lock) { tryHealTetherLocked(appContext) }
                    if (healed) {
                        consecutiveSvcFailures = 0
                        consecutiveApDown = 0
                        continue
                    }
                }

                GlobalState.log("Tether watchdog triggered teardown (core=$coreUp svc=$svcUp ap=$hotspotUp)")
                synchronized(lock) {
                    if (active) {
                        lastError = appContext.localizedString(
                            CommonR.string.tether_err_watchdog_stopped,
                            "Hotspot was stopped automatically to prevent cellular IP leak.",
                        )
                        stopLocked(notifyLoss = true, context = appContext)
                    }
                }
                break
            }
        }
    }

    private fun stopLocked(notifyLoss: Boolean, context: Context) {
        watchdogJob?.cancel()
        watchdogJob = null
        active = false
        mutableActiveFlow.value = false
        LiveTelemetry.updateHotspot(false, 0)
        releaseAppKeepAwakeLocksLocked()
        runCatching { Core.stopTetherTun() }
        runCatching { service?.stopTether() }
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

    private fun bindHelperService(context: Context): ITetherService? {
        service?.let { existing ->
            val healthy = runCatching {
                existing.asBinder().pingBinder() &&
                    existing.contractVersion == TetherUserService.CONTRACT_VERSION
            }.getOrDefault(false)
            if (healthy) return existing
            service = null
        }
        AdbHelperRegistry.live()?.let { live ->
            val current = runCatching {
                live.contractVersion == TetherUserService.CONTRACT_VERSION
            }.getOrDefault(false)
            if (current) {
                isAdbBound = true
                service = live
                return live
            }
        }
        if (isShizukuUsable()) {
            isAdbBound = false
            return bindShizukuUserService(context)
        }
        if (RootTetherLauncher.hasSuBinary() && (RootTetherLauncher.isRootConfirmed || !isAdbReady(context))) {
            runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                isAdbBound = true
                service = rootSvc
                return rootSvc
            }
        }
        return runCatching {
            val adbSvc = AdbTetherLauncher.launchOrAttach(context)
            isAdbBound = true
            service = adbSvc
            adbSvc
        }.getOrElse { err ->
            if (RootTetherLauncher.hasSuBinary()) {
                runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                    isAdbBound = true
                    service = rootSvc
                    return rootSvc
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

        val latch = CountDownLatch(1)
        var connected: ITetherService? = null
        val conn = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
                connected = ITetherService.Stub.asInterface(binder)
                service = connected
                latch.countDown()
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                service = null
            }
        }
        boundArgs = args
        serviceConnection = conn
        runCatching {
            Shizuku.bindUserService(args, conn)
        }.onFailure { err ->
            lastError = err.message ?: "Shizuku.bindUserService failed"
            return null
        }
        latch.await(8000, TimeUnit.MILLISECONDS)
        return connected
    }

    private fun resolvePrivilegeAndState(context: Context): Pair<String, String> {
        if (isShizukuUsable()) {
            return "shizuku" to (if (isActive()) "active" else "ready")
        }
        if (RootTetherLauncher.isRootConfirmed) {
            return "root" to (if (isActive()) "active" else "ready")
        }
        if (isAdbReady(context)) {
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

    internal fun buildTetherTunOptions(allowQuic: Boolean): String =
        """{"mtu":1400,"allow-quic":$allowQuic}"""

    private fun shouldAllowTetherQuic(context: Context): Boolean {
        val flutterPrefs = context.applicationContext.getSharedPreferences(
            FLUTTER_PREFS,
            Context.MODE_PRIVATE,
        )
        val optimize4g = flutterPrefs.getBoolean("flutter.optimize_4g_preset", true)
        val speedBoost = flutterPrefs.getBoolean("flutter.speed_boost_preset", false)
        return speedBoost && !optimize4g
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
