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


internal fun ShizukuTetherManager.isShizukuUsableImpl(): Boolean {
    val pingOk = runCatching { Shizuku.pingBinder() }.getOrDefault(false)
    if (!pingOk) return false
    return runCatching {
        Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    }.getOrDefault(false)
}

internal fun ShizukuTetherManager.isAdbReadyImpl(context: Context, daemonAliveOverride: Boolean? = null): Boolean {
    if (daemonAliveOverride ?: AdbTetherLauncher.isDaemonReachable(context)) return true
    if (AdbPairClient.isPaired(context)) return true
    val activePort = AdbPairClient.getActiveTcpPortThisBoot(context)
    if (activePort in 1024..65535) return true
    val configuredPort = AdbPairClient.getTcpPort(context)
    return AdbPorts.isPortListening(configuredPort, 120)
}

internal fun ShizukuTetherManager.isShizukuInstalledImpl(context: Context): Boolean {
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

internal fun ShizukuTetherManager.sanitizeErrorMessageImpl(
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

internal fun ShizukuTetherManager.shouldClearStaleErrorImpl(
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

internal fun ShizukuTetherManager.requestPermissionImpl(onResult: (Boolean) -> Unit) {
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

internal fun ShizukuTetherManager.openShizukuAppImpl(context: Context): Boolean {
    val launchIntent = context.packageManager.getLaunchIntentForPackage(SHIZUKU_PACKAGE)
        ?: return false
    launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    return runCatching {
        context.startActivity(launchIntent)
        true
    }.getOrDefault(false)
}

internal suspend fun ShizukuTetherManager.startWithAutoVpnImpl(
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
    if (!ServiceState.isVpnActive) {
        if (!ServiceState.isRunRequested) {
            ServiceState.handleStartAction()
        }
        val startedAt = System.currentTimeMillis()
        val deadline = startedAt + 12_000L
        while (System.currentTimeMillis() < deadline) {
            if (ServiceState.isVpnActive) break
            val elapsed = System.currentTimeMillis() - startedAt
            if (ServiceState.isProxyOnlyActive) {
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
    val vpnReady = ServiceState.isVpnActive
    return withContext(Dispatchers.IO) {
        start(app, vpnRunning = vpnReady, includeUsb = includeUsb)
    }
}

internal suspend fun ShizukuTetherManager.toggleFromTileImpl(context: Context) {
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

internal fun ShizukuTetherManager.wakeDetachedAdbHelperIfNeeded(appCtx: Context, wasSessionActive: Boolean) {
    if (!wasSessionActive) return
    if (service != null || AdbHelperRegistry.live() != null) return
    if (!AdbHelperRegistry.isDaemonWakePortAlive(appCtx)) return
    runCatching { AdbHelperRegistry.wakeExistingDaemon(appCtx, 1200L) }
}

internal fun ShizukuTetherManager.bindHelperService(context: Context): ITetherService? = synchronized(bindLock) {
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

internal fun ShizukuTetherManager.bindShizukuUserService(context: Context): ITetherService? {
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

internal fun ShizukuTetherManager.resolvePrivilegeAndState(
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

internal fun ShizukuTetherManager.resolveVersionCode(context: Context): Int {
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

internal fun ShizukuTetherManager.parseUpstreamStatusJsonImpl(raw: String?): Pair<String, String> {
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

internal fun ShizukuTetherManager.currentLiveHelperImpl(): ITetherService? {
    service?.let { existing ->
        if (isServiceHealthy(existing)) return existing
    }
    return AdbHelperRegistry.live()?.takeIf { isServiceHealthy(it) }
}

internal fun ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackendImpl(context: Context): Boolean {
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

internal fun ShizukuTetherManager.resetCellularIpImpl(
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

internal fun ShizukuTetherManager.buildTetherTunOptionsImpl(allowQuic: Boolean): String =
    """{"mtu":1400,"allow-quic":$allowQuic}"""

internal fun ShizukuTetherManager.shouldAllowTetherQuic(context: Context): Boolean {
    val flutterPrefs = context.applicationContext.getSharedPreferences(
        FLUTTER_PREFS,
        Context.MODE_PRIVATE,
    )
    val optimize4g = flutterPrefs.getBoolean("flutter.optimize_4g_preset", false)
    val speedBoost = flutterPrefs.getBoolean("flutter.speed_boost_preset_v1", false)
    return speedBoost && !optimize4g
}

internal fun ShizukuTetherManager.prefs(context: Context) =
    context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
