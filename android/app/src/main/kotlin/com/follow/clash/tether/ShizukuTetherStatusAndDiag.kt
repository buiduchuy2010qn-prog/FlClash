package com.follow.clash.tether

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.RemoteException
import androidx.core.content.ContextCompat
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPorts
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.core.Core
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import rikka.shizuku.Shizuku
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

internal object ShizukuTetherStatusAndDiag {
    const val SHIZUKU_PACKAGE = "moe.shizuku.privileged.api"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private val cellularResetInFlight = AtomicBoolean(false)

    fun parseConnectedClientsJson(raw: String?): List<Map<String, String>> {
        if (raw.isNullOrBlank()) return emptyList()
        return runCatching {
            val elem = JsonParser.parseString(raw)
            if (!elem.isJsonArray) return@runCatching emptyList()
            val list = mutableListOf<Map<String, String>>()
            for (item in elem.asJsonArray) {
                if (!item.isJsonObject) continue
                val obj = item.asJsonObject
                val ip = obj.str("ip")
                val mac = obj.str("mac")
                val hostname = obj.str("hostname")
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

    fun isShizukuInstalled(context: Context): Boolean = runCatching {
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

    fun resolvePrivilegeAndState(
        context: Context,
        isRunning: Boolean,
        daemonAliveOverride: Boolean? = null,
    ): Pair<String, String> {
        if (isShizukuUsable()) {
            return "shizuku" to (if (isRunning) "active" else "ready")
        }
        if (RootTetherLauncher.isRootConfirmed) {
            return "root" to (if (isRunning) "active" else "ready")
        }
        if (isAdbReady(context, daemonAliveOverride)) {
            return "adb" to (if (isRunning) "active" else "ready")
        }
        if (RootTetherLauncher.hasSuBinary()) {
            return "root" to (if (isRunning) "active" else "ready")
        }
        val pingOk = runCatching { Shizuku.pingBinder() }.getOrDefault(false)
        if (!pingOk) {
            val installed = isShizukuInstalled(context)
            return "none" to (if (installed) "not_running" else "not_installed")
        }
        return "none" to "no_permission"
    }

    fun sanitizeErrorMessage(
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
            lower.contains("requires android 11") -> {
                context.localizedString(
                    CommonR.string.tether_err_android11_required,
                    "VPN hotspot (testtun) requires Android 11 or newer. Switch to Root (iptables) or LAN Proxy mode.",
                )
            }
            (lower.contains("setprefertestnetworks") || lower.contains("prefer_test_networks")) &&
                (lower.contains("unavailable") || lower.contains("unsupported") || lower.contains("nosuchmethod")) -> {
                context.localizedString(
                    CommonR.string.tether_err_prefer_test_unsupported,
                    "This Android ROM does not support test-network VPN tethering (setPreferTestNetworks). Switch to Root (iptables) or LAN Proxy mode, or update Google Play system updates.",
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
            lower.contains("setprefertestnetworks") || lower.contains("prefer_test_networks") -> {
                context.localizedString(
                    CommonR.string.tether_err_prefer_test_unsupported,
                    "This Android ROM does not support test-network VPN tethering (setPreferTestNetworks). Switch to Root (iptables) or LAN Proxy mode, or update Google Play system updates.",
                )
            }
            lower.contains("upstream failed to lock") || lower.contains("upstream_lock_failed") -> {
                context.localizedString(
                    CommonR.string.tether_err_upstream_lock_failed,
                    "Hotspot stopped to prevent direct 4G/Wi-Fi leak: Android did not route tethering through the VPN tunnel. Try again or switch to Root (iptables) mode.",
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
            lower == "mobile_data_disabled" -> {
                context.localizedString(
                    CommonR.string.tether_err_mobile_data_disabled,
                    "Mobile data is turned off. Enable 4G/5G first.",
                )
            }
            lower == "airplane_mode_active" -> {
                context.localizedString(
                    CommonR.string.tether_err_airplane_active,
                    "Airplane Mode is enabled. Turn it off before rotating 4G/5G IP.",
                )
            }
            lower == "svc_data_restore_failed" -> {
                context.localizedString(
                    CommonR.string.tether_err_mobile_data_restore_failed,
                    "Mobile data turned off and could not be restored automatically. Turn 4G/5G back on manually.",
                )
            }
            lower == "svc_data_toggle_failed" -> {
                context.localizedString(
                    CommonR.string.tether_err_mobile_data_toggle_failed,
                    "Unable to cycle mobile data automatically on this device. Ensure Shizuku or USB Debugging is enabled.",
                )
            }
            lower == "airplane_restore_failed" || lower == "airplane_toggle_failed" -> {
                context.localizedString(
                    CommonR.string.tether_err_airplane_restore_failed,
                    "Could not confirm Airplane Mode turned off cleanly; check network status.",
                )
            }
            else -> trimmed
        }
    }

    fun shouldClearStaleError(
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

    fun resolveAdbDiagnosticRecommendation(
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

    fun runAdbDiagnostic(
        context: Context,
        binder: ShizukuTetherBinder,
    ): Map<String, Any?> {
        val appCtx = context.applicationContext
        val cm = appCtx.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        @Suppress("DEPRECATION")
        val wifiConnected = cm?.allNetworks?.any { network ->
            val caps = cm.getNetworkCapabilities(network) ?: return@any false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } == true

        val adbPaired = AdbPairClient.isPaired(appCtx)
        val activeHelper = binder.currentLiveHelper()
        val daemonAlive = (binder.isAdbBound && activeHelper != null) || AdbTetherLauncher.isDaemonReachable(appCtx)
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

    fun getSoftApConfig(
        context: Context,
        helper: ITetherService?,
        isRunning: Boolean,
        lastError: String,
    ): Map<String, Any?> {
        if (helper == null) {
            return mapOf("supported" to false, "error" to lastError)
        }
        val raw = runCatching { helper.softApConfigJson }.getOrNull().orEmpty()
        if (raw.isBlank()) return mapOf("supported" to false)
        return runCatching {
            val elem = JsonParser.parseString(raw)
            if (!elem.isJsonObject) return@runCatching mapOf("supported" to false)
            val obj = elem.asJsonObject
            mapOf(
                "supported" to obj.bool("supported", false),
                "ssid" to obj.str("ssid"),
                "passphrase" to obj.str("passphrase"),
                "hidden" to obj.bool("hidden", false),
                "securityType" to obj.int("securityType", 1),
                "band" to obj.int("band", TetherSoftApHelper.BAND_2GHZ),
                "wifi6Enabled" to obj.bool("wifi6Enabled", false),
                "supports5Ghz" to obj.bool("supports5Ghz", false),
                "supports6Ghz" to obj.bool("supports6Ghz", false),
                "supportsDualBand" to obj.bool("supportsDualBand", false),
                "supportsWifi6" to obj.bool("supportsWifi6", false),
                "supportsWpa3" to obj.bool("supportsWpa3", false),
                "qrPayload" to obj.str("qrPayload"),
                "active" to isRunning,
            )
        }.getOrDefault(mapOf("supported" to false))
    }

    fun parseUpstreamStatusJson(raw: String?): Pair<String, String> {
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

    fun grantSecureSettingsViaPrivilegedBackend(
        context: Context,
        binder: ShizukuTetherBinder,
        onError: (String) -> Unit,
    ): Boolean {
        val app = context.applicationContext
        val pkg = app.packageName
        val hasAllPerms = {
            ContextCompat.checkSelfPermission(app, Manifest.permission.WRITE_SECURE_SETTINGS) ==
                PackageManager.PERMISSION_GRANTED &&
                DeveloperPrivacyManager.hasUsageStatsPermission(app)
        }
        if (hasAllPerms()) return true
        val safePkg = Regex("^[a-zA-Z0-9._]+$")
        if (!safePkg.matches(pkg)) return false

        binder.currentLiveHelper()?.let { live ->
            runCatching { live.grantWriteSecureSettings(pkg) }
            if (hasAllPerms()) return true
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
                binder.bindHelperService(app, onError)?.grantWriteSecureSettings(pkg)
            }
        }
        return ContextCompat.checkSelfPermission(app, Manifest.permission.WRITE_SECURE_SETTINGS) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun scheduleCoreNetworkReset(scope: CoroutineScope, timedOut: Boolean) {
        if (timedOut) {
            scope.launch {
                delay(3000L)
                runCatching { Core.resetNetwork() }
            }
            return
        }
        runCatching { Core.resetNetwork() }
        scope.launch {
            delay(1500L)
            runCatching { Core.resetNetwork() }
        }
    }

    @Suppress("DEPRECATION")
    private fun isWifiConnected(context: Context): Boolean {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        return runCatching {
            cm.allNetworks.any { network ->
                cm.getNetworkCapabilities(network)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
            }
        }.getOrDefault(false)
    }

    private fun formatResetError(context: Context, errRaw: String): String =
        when (errRaw) {
            "mobile_data_disabled", "airplane_mode_active" -> errRaw
            else -> sanitizeErrorMessage(context, errRaw)
        }

    fun resetCellularIp(
        context: Context,
        scope: CoroutineScope,
        resolveHelper: ((String) -> Unit) -> ITetherService?,
        canBindHelperProvider: () -> Boolean,
        hotspotActiveProvider: () -> Boolean = { false },
        airplaneMode: Boolean = true,
        holdMs: Int = 3200,
    ): Map<String, Any?> {
        if (!cellularResetInFlight.compareAndSet(false, true)) {
            return mapOf(
                "ok" to false,
                "mode" to "busy",
                "downgraded" to false,
                "beforeIp" to "",
                "afterIp" to "",
                "ipChanged" to false,
                "onWifi" to false,
                "needPrivilege" to false,
                "error" to "",
            )
        }
        try {
            val wifiConnected = isWifiConnected(context)
            val canRoot = RootTetherLauncher.canUseRoot()
            val canBind = runCatching { canBindHelperProvider() }.getOrDefault(false)
            if (!canRoot && !canBind) {
                return mapOf(
                    "ok" to false,
                    "mode" to "none",
                    "downgraded" to false,
                    "beforeIp" to "",
                    "afterIp" to "",
                    "ipChanged" to false,
                    "onWifi" to wifiConnected,
                    "needPrivilege" to true,
                    "error" to "",
                )
            }

            val hotspotActive = runCatching { hotspotActiveProvider() }.getOrDefault(false)
            val skipDowngradedHelper = canRoot &&
                RootTetherLauncher.isRootConfirmed &&
                airplaneMode &&
                !hotspotActive &&
                wifiConnected
            var bindErr = ""
            val helper = if (!skipDowngradedHelper && canBind) {
                resolveHelper { err -> bindErr = err }
            } else {
                null
            }

            var helperNeedsRootFallback = false
            if (helper != null) {
                val raw = try {
                    helper.resetCellularNetwork(airplaneMode, holdMs)
                } catch (_: RemoteException) {
                    if (canRoot) {
                        TetherCellularReset.emergencyRestoreViaSu()
                    }
                    return mapOf(
                        "ok" to false,
                        "mode" to "airplane",
                        "downgraded" to false,
                        "beforeIp" to "",
                        "afterIp" to "",
                        "ipChanged" to false,
                        "onWifi" to wifiConnected,
                        "needPrivilege" to false,
                        "error" to sanitizeErrorMessage(context, "airplane_restore_failed"),
                    )
                }
                val parsed = runCatching {
                    val elem = JsonParser.parseString(raw.orEmpty())
                    if (elem.isJsonObject) elem.asJsonObject else null
                }.getOrNull()
                if (parsed == null) {
                    helperNeedsRootFallback = true
                } else {
                    val ok = parsed.bool("ok", false)
                    val mode = parsed.str("mode").ifEmpty { "cellular_data" }
                    val downgraded = parsed.bool("downgraded", false)
                    val beforeIp = parsed.str("beforeIp")
                    val afterIp = parsed.str("afterIp")
                    val ipChanged = parsed.bool("ipChanged", false)
                    val onWifi = parsed.bool("onWifi", wifiConnected)
                    val errRaw = parsed.str("error")
                    if (!ok &&
                        canRoot &&
                        errRaw != "mobile_data_disabled" &&
                        errRaw != "airplane_mode_active" &&
                        errRaw != "airplane_restore_failed" &&
                        errRaw != "svc_data_restore_failed"
                    ) {
                        helperNeedsRootFallback = true
                    } else {
                        if (ok) {
                            scheduleCoreNetworkReset(
                                scope = scope,
                                timedOut = beforeIp.isNotEmpty() && afterIp.isEmpty(),
                            )
                        }
                        if (errRaw == "privileged_uid_required") {
                            return mapOf(
                                "ok" to false,
                                "mode" to "none",
                                "downgraded" to false,
                                "beforeIp" to "",
                                "afterIp" to "",
                                "ipChanged" to false,
                                "onWifi" to onWifi,
                                "needPrivilege" to true,
                                "error" to "",
                            )
                        }
                        return mapOf(
                            "ok" to ok,
                            "mode" to mode,
                            "downgraded" to downgraded,
                            "beforeIp" to beforeIp,
                            "afterIp" to afterIp,
                            "ipChanged" to ipChanged,
                            "onWifi" to onWifi,
                            "needPrivilege" to false,
                            "error" to formatResetError(context, errRaw),
                        )
                    }
                }
            }

            if (canRoot && (helper == null || helperNeedsRootFallback)) {
                val outcome = TetherCellularReset.runRootCellularReset(
                    context = context,
                    airplaneMode = airplaneMode,
                    holdMs = holdMs,
                    hotspotActive = hotspotActive,
                    wifiConnected = wifiConnected,
                )
                if (outcome.ok) {
                    scheduleCoreNetworkReset(
                        scope = scope,
                        timedOut = outcome.beforeIp.isNotEmpty() && outcome.afterIp.isEmpty(),
                    )
                }
                return mapOf(
                    "ok" to outcome.ok,
                    "mode" to outcome.mode,
                    "downgraded" to outcome.downgraded,
                    "beforeIp" to outcome.beforeIp,
                    "afterIp" to outcome.afterIp,
                    "ipChanged" to outcome.ipChanged,
                    "onWifi" to outcome.onWifi,
                    "needPrivilege" to false,
                    "error" to formatResetError(context, outcome.error),
                )
            }

            return mapOf(
                "ok" to false,
                "mode" to "none",
                "downgraded" to false,
                "beforeIp" to "",
                "afterIp" to "",
                "ipChanged" to false,
                "onWifi" to wifiConnected,
                "needPrivilege" to true,
                "error" to sanitizeErrorMessage(context, bindErr),
            )
        } finally {
            cellularResetInFlight.set(false)
        }
    }

    fun buildTetherTunOptions(allowQuic: Boolean): String =
        """{"mtu":1400,"allow-quic":$allowQuic}"""

    internal fun shouldAllowTetherQuic(optimize4gPreset: Boolean): Boolean = !optimize4gPreset

    fun shouldAllowTetherQuic(context: Context): Boolean = runCatching {
        val flutterPrefs = context.applicationContext.getSharedPreferences(
            FLUTTER_PREFS,
            Context.MODE_PRIVATE,
        )
        shouldAllowTetherQuic(
            optimize4gPreset = flutterPrefs.getBoolean("flutter.optimize_4g_preset", true),
        )
    }.getOrDefault(false)

    private fun JsonObject.str(key: String): String {
        val el = get(key) ?: return ""
        return if (el.isJsonPrimitive) runCatching { el.asString.trim() }.getOrDefault("") else ""
    }

    private fun JsonObject.bool(key: String, default: Boolean): Boolean {
        val el = get(key) ?: return default
        return if (el.isJsonPrimitive) runCatching { el.asBoolean }.getOrDefault(default) else default
    }

    private fun JsonObject.int(key: String, default: Int): Int {
        val el = get(key) ?: return default
        return if (el.isJsonPrimitive) runCatching { el.asInt }.getOrDefault(default) else default
    }
}
