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


internal fun ShizukuTetherManager.getStatusImpl(context: Context): Map<String, Any?> {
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
        ServiceState.isVpnActive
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

internal fun ShizukuTetherManager.setClientLimitImpl(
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

internal fun ShizukuTetherManager.setClientBlockedImpl(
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

internal fun ShizukuTetherManager.clearClientHistoryImpl(context: Context, dayKey: String? = null): Map<String, Any?> {
    HotspotClientStore.clearHistory(context, dayKey)
    return getStatus(context)
}

internal fun ShizukuTetherManager.setAutomationConfigImpl(
    context: Context,
    config: HotspotAutomationConfig,
): Map<String, Any?> {
    val blocked = HotspotClientStore.setAutomationConfig(context, config)
    pushBlockedMacsIfRunning(context, blocked)
    return getStatus(context)
}

internal fun ShizukuTetherManager.exportHotspotStateImpl(context: Context): String =
    HotspotClientStore.exportStateJson(context)

internal fun ShizukuTetherManager.importHotspotStateImpl(context: Context, raw: String): Map<String, Any?> {
    val ok = HotspotClientStore.importStateJson(context, raw)
    if (ok) {
        pushBlockedMacsIfRunning(context, HotspotClientStore.effectiveBlockedMacs(context))
    }
    return mapOf(
        "ok" to ok,
        "status" to getStatus(context),
    )
}

internal fun ShizukuTetherManager.resolveHelperForControl(context: Context): ITetherService? {
    service?.takeIf(::isServiceHealthy)?.let { return it }
    AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)?.let { return it }
    return bindHelperService(context)
}

internal fun ShizukuTetherManager.getSoftApConfigImpl(context: Context): Map<String, Any?> {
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

internal fun ShizukuTetherManager.updateSoftApConfigImpl(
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

internal fun ShizukuTetherManager.resolveAdbDiagnosticRecommendationImpl(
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

internal fun ShizukuTetherManager.runAdbDiagnosticImpl(context: Context): Map<String, Any?> {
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

internal fun ShizukuTetherManager.stopLocked(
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
