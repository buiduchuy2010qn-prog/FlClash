package com.follow.clash.tether

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.RootHotspotManager
import com.follow.clash.RunState
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.service.VpnService
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postAlertNotification
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import rikka.shizuku.Shizuku

/**
 * Caches short-lived IPC poll snapshots and builds the Flutter status map +
 * SoftAP update control payloads for [ShizukuTetherManager].
 */
internal class ShizukuTetherStatusAssembler {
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

    fun recordPolledClients(clients: List<Map<String, String>>, hotspotUp: Boolean) {
        lastPolledClients = clients
        lastPolledHotspotUp = hotspotUp
        lastClientPollElapsedMs = SystemClock.elapsedRealtime()
    }

    fun buildStatus(
        context: Context,
        binder: ShizukuTetherBinder,
        activeHelper: ITetherService?,
        isRunning: Boolean,
        sessionStartedAtMs: Long,
        savedSessionStartedAtMs: Long,
        currentLastError: () -> String,
        clearLastError: () -> Unit,
        healNowAsync: (Context) -> Unit,
        applyEnforcement: (Context, ITetherService, PollEnforcementResult) -> Unit,
    ): Map<String, Any?> {
        val daemonAlive = (binder.isAdbBound && activeHelper != null) || AdbTetherLauncher.isDaemonReachable(context)
        val (privilegeMode, state) = ShizukuTetherStatusAndDiag.resolvePrivilegeAndState(
            context = context,
            isRunning = isRunning,
            daemonAliveOverride = daemonAlive,
        )
        val installed = ShizukuTetherStatusAndDiag.isShizukuInstalled(context)
        val rootAvail = RootTetherLauncher.hasSuBinary()
        val rootGranted = RootTetherLauncher.isRootConfirmed
        if (!isRunning &&
            ShizukuTetherPrefs.readPreferredShareMode(context) == ShizukuTetherPrefs.MODE_AUTO_TESTTUN &&
            AdbPairClient.isPaired(context) &&
            (AdbHelperRegistry.live() == null || AdbPairClient.isTcpMode(context)) &&
            !DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(context)
        ) {
            AdbTetherLauncher.ensureDaemonWarmAsync(context)
        }
        if (isRunning &&
            (activeHelper == null || !binder.isServiceHealthy(activeHelper)) &&
            ServiceState.isVpnRunning &&
            !VpnService.isStandbyActive
        ) {
            healNowAsync(context)
        }
        if (ShizukuTetherStatusAndDiag.shouldClearStaleError(isRunning, daemonAlive, state, currentLastError())) {
            clearLastError()
        }
        val nowElapsed = SystemClock.elapsedRealtime()
        val rootIptablesActive = !isRunning && RootHotspotManager.isActive
        val statusHelper = activeHelper ?: if (rootIptablesActive) AdbHelperRegistry.live() else null
        val recentClientCache = (isRunning || rootIptablesActive) &&
            statusHelper != null &&
            lastClientPollElapsedMs > 0L &&
            nowElapsed - lastClientPollElapsedMs < STATUS_IPC_CACHE_MS
        val hotspotUp = if (recentClientCache) {
            lastPolledHotspotUp
        } else {
            runCatching { statusHelper?.isWifiHotspotActive }.getOrNull()
                ?: HotspotAutoHookController.isSystemHotspotCurrentlyActive(context)
        }
        val rawClients = if (recentClientCache) {
            lastPolledClients
        } else if ((isRunning || rootIptablesActive) && statusHelper != null) {
            ShizukuTetherStatusAndDiag.parseConnectedClientsJson(
                runCatching { statusHelper.connectedClientsJson }.getOrNull(),
            ).also {
                lastPolledClients = it
                lastPolledHotspotUp = hotspotUp
                lastClientPollElapsedMs = nowElapsed
            }
        } else if (rootIptablesActive) {
            RootHotspotManager.readConnectedClients()
        } else {
            emptyList()
        }
        if (isRunning && activeHelper != null && hotspotUp && !recentClientCache) {
            val trafficJson = runCatching { activeHelper.clientTrafficStatsJson }.getOrNull()
            val enforcement = HotspotClientStore.recordPoll(context, rawClients, trafficJson)
            applyEnforcement(context, activeHelper, enforcement)
        } else if (rootIptablesActive && !recentClientCache) {
            val trafficJson = if (statusHelper != null && hotspotUp) {
                runCatching { statusHelper.clientTrafficStatsJson }.getOrNull()
            } else {
                null
            }
            val enforcement = HotspotClientStore.recordPoll(context, rawClients, trafficJson)
            if (enforcement.newlyBlocked.isNotEmpty()) {
                RootHotspotManager.syncBlockedMacs(context, enforcement.blockedMacs)
            }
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
            else -> ShizukuTetherStatusAndDiag.parseUpstreamStatusJson(upstreamJson)
        }
        LiveTelemetry.updateHotspot(isRunning || rootIptablesActive, rawClients.size)
        val shizukuVersion = if (privilegeMode == "shizuku") {
            runCatching { Shizuku.getVersion() }.getOrNull()
        } else {
            null
        }
        val rawErr = currentLastError()
        val safeError = if (privilegeMode == "none" && !installed && rawErr.startsWith("Shizuku")) {
            ""
        } else {
            ShizukuTetherStatusAndDiag.sanitizeErrorMessage(context, rawErr)
        }
        val resolvedStartedAtMs = if (isRunning) {
            sessionStartedAtMs.takeIf { it > 0L } ?: savedSessionStartedAtMs
        } else {
            0L
        }
        val waitHotspotArmed = HotspotAutoHookController.isArmed(context)
        val waitHotspotMode = HotspotAutoHookController.getMode(context)
        val waitHotspotPausedByBank = HotspotAutoHookController.isPausedByBankPrivacy(context)
        val waitHotspotState = HotspotAutoHookController.currentUiState(
            context = context,
            shizukuActive = isRunning,
            rootActive = rootIptablesActive,
            hasAdbOrShizuku = privilegeMode != "none",
            hasRoot = rootGranted,
        )
        val activeTcpPortThisBoot = AdbPairClient.getActiveTcpPortThisBoot(context)
        return mapOf(
            "state" to state,
            "privilegeMode" to privilegeMode,
            "shizukuInstalled" to installed,
            "rootAvailable" to rootAvail,
            "rootGranted" to rootGranted,
            "active" to isRunning,
            "wifiHotspotActive" to hotspotUp,
            "waitHotspotArmed" to waitHotspotArmed,
            "waitHotspotMode" to waitHotspotMode,
            "waitHotspotState" to waitHotspotState,
            "waitHotspotPausedByBank" to waitHotspotPausedByBank,
            "connectedClients" to enrichedClients,
            "connectedClientCount" to enrichedClients.size,
            "blockedClients" to clientPayload["blockedClients"],
            "dailyClientHistory" to clientPayload["dailyClientHistory"],
            "todayHotspotBytes" to clientPayload["todayHotspotBytes"],
            "automationConfig" to clientPayload["automationConfig"],
            "strictKillSwitch" to ShizukuTetherManager.isStrictKillSwitch(context),
            "clientBlockingSupported" to blockingSupported,
            "autoShareOnVpn" to ShizukuTetherManager.isAutoShareOnVpn(context),
            "includeUsb" to ShizukuTetherManager.isIncludeUsb(context),
            "lastError" to safeError,
            "shizukuVersion" to shizukuVersion,
            "adbPaired" to AdbPairClient.isPaired(context),
            "adbHelperRunning" to (AdbHelperRegistry.live() != null),
            "adbDaemonAlive" to daemonAlive,
            "adbConnected" to isAdbConnected(daemonAlive, activeTcpPortThisBoot),
            "vpnReady" to ShizukuTetherManager.isVpnReadyForTether(),
            "adbTcpMode" to AdbPairClient.isTcpMode(context),
            "adbTcpPort" to AdbPairClient.getTcpPort(context),
            "adbTcpActivePort" to activeTcpPortThisBoot,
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

    fun updateSoftApConfig(
        context: Context,
        helper: ITetherService?,
        lastError: String,
        ssid: String,
        passphrase: String,
        hidden: Boolean,
        band: Int = -1,
        securityType: Int = -1,
        wifi6Mode: Int = -1,
        readConfig: () -> Map<String, Any?>,
    ): Map<String, Any?> {
        if (helper == null) {
            return mapOf(
                "ok" to false,
                "supported" to false,
                "error" to lastError.ifEmpty {
                    context.localizedString(
                        CommonR.string.tether_err_need_privilege,
                        "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
                    )
                },
            )
        }
        val updated = runCatching {
            if (band >= 0 || securityType >= 0 || wifi6Mode >= 0) {
                helper.updateSoftApConfigEx(ssid, passphrase, hidden, band, securityType, wifi6Mode)
            } else {
                helper.updateSoftApConfig(ssid, passphrase, hidden)
            }
        }.getOrElse {
            runCatching { helper.updateSoftApConfig(ssid, passphrase, hidden) }.getOrDefault(false)
        }
        val err = if (updated) "" else runCatching { helper.lastError }.getOrNull().orEmpty()
        val latest = readConfig().toMutableMap()
        latest["ok"] = updated
        if (err.isNotEmpty()) latest["error"] = ShizukuTetherStatusAndDiag.sanitizeErrorMessage(context, err)
        return latest
    }

    fun requestPermission(reqCode: Int, onResult: (Boolean) -> Unit) {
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
                if (requestCode == reqCode) {
                    Shizuku.removeRequestPermissionResultListener(this)
                    onResult(grantResult == PackageManager.PERMISSION_GRANTED)
                }
            }
        }
        Shizuku.addRequestPermissionResultListener(listener)
        runCatching {
            Shizuku.requestPermission(reqCode)
        }.onFailure {
            Shizuku.removeRequestPermissionResultListener(listener)
            onResult(false)
        }
    }

    fun openShizukuApp(context: Context): Boolean {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(ShizukuTetherStatusAndDiag.SHIZUKU_PACKAGE)
            ?: return false
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return runCatching {
            context.startActivity(launchIntent)
            true
        }.getOrDefault(false)
    }

    suspend fun startWithAutoVpn(
        context: Context,
        includeUsb: Boolean,
        setLastError: (String) -> Unit,
    ): Map<String, Any?> {
        val app = context.applicationContext
        ShizukuTetherManager.setIncludeUsb(app, includeUsb)
        return startWithAutoVpnWith(
            isAlreadyActive = ShizukuTetherManager::isActive,
            getStatus = { ShizukuTetherManager.getStatus(app) },
            hasPrivilege = {
                ShizukuTetherManager.isShizukuUsable() ||
                    ShizukuTetherManager.isAdbReady(app) ||
                    RootTetherLauncher.checkRootAccessIfGrantedBefore(app)
            },
            resolvePrivilegeError = {
                val (_, state) = ShizukuTetherStatusAndDiag.resolvePrivilegeAndState(app, isRunning = false)
                val err = app.localizedString(
                    CommonR.string.tether_err_need_privilege,
                    "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
                )
                state to err
            },
            setLastError = setLastError,
            isStandbyActive = { VpnService.isStandbyActive },
            resumeFromStandby = {
                com.follow.clash.AutoVpnController.notifyManualAction()
                ServiceState.resumeFromStandby()
            },
            isVpnRunning = { ServiceState.isVpnRunning },
            isRunRequested = { ServiceState.isRunRequested },
            isRunning = { ServiceState.isRunning },
            runState = { ServiceState.runState.value },
            requestVpnStart = { ServiceState.handleStartAction() },
            startTether = { vpnReady ->
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.start(app, vpnRunning = vpnReady, includeUsb = includeUsb)
                }
            },
        )
    }

    internal suspend fun startWithAutoVpnWith(
        isAlreadyActive: () -> Boolean,
        getStatus: () -> Map<String, Any?>,
        hasPrivilege: () -> Boolean,
        resolvePrivilegeError: () -> Pair<String, String>,
        setLastError: (String) -> Unit,
        isStandbyActive: () -> Boolean,
        resumeFromStandby: suspend () -> Boolean,
        isVpnRunning: () -> Boolean,
        isRunRequested: () -> Boolean,
        isRunning: () -> Boolean,
        runState: () -> RunState,
        requestVpnStart: suspend () -> Unit,
        startTether: suspend (vpnReady: Boolean) -> Map<String, Any?>,
        nowMs: () -> Long = System::currentTimeMillis,
        sleepMs: suspend (Long) -> Unit = { delay(it) },
    ): Map<String, Any?> {
        if (isAlreadyActive()) return mapOf("ok" to true, "status" to getStatus())
        if (!hasPrivilege()) {
            val (state, err) = resolvePrivilegeError()
            setLastError(err)
            return mapOf("ok" to false, "error" to state, "message" to err)
        }
        if (isStandbyActive()) {
            resumeFromStandby()
        }
        if (!isVpnRunning()) {
            if (!isRunRequested()) {
                requestVpnStart()
            }
            val startedAt = nowMs()
            val deadline = startedAt + 12_000L
            while (nowMs() < deadline) {
                if (isVpnRunning()) break
                val elapsed = nowMs() - startedAt
                if (isRunning() && !isVpnRunning() && runState() == RunState.STARTED) {
                    break
                }
                if (elapsed > 1500L &&
                    runState() == RunState.STOPPED &&
                    !isRunRequested()
                ) {
                    break
                }
                sleepMs(120L)
            }
        }
        val vpnReady = isVpnRunning() && !isStandbyActive()
        return startTether(vpnReady)
    }

    internal fun resumeOrHealAfterVpnStart(
        vpnRunning: Boolean,
        standbyActive: Boolean,
        sessionActive: Boolean,
        coreTetherTunRunning: () -> Boolean,
        shouldRestoreSession: () -> Boolean,
        tryHeal: () -> Unit,
        startHotspot: () -> Unit,
    ): Boolean {
        if (!vpnRunning || standbyActive) return false
        if (sessionActive) {
            if (!coreTetherTunRunning()) {
                tryHeal()
                return true
            }
            return false
        }
        if (shouldRestoreSession()) {
            startHotspot()
            return true
        }
        return false
    }

    suspend fun toggleFromTile(
        context: Context,
        alertId: Int,
        setLastError: (String) -> Unit = {},
        stopOnly: Boolean = false,
    ): ShizukuTetherManager.TileToggleResult {
        val app = context.applicationContext
        val preferredMode = ShizukuTetherPrefs.readPreferredShareMode(app)
        val (privMode, _) = ShizukuTetherStatusAndDiag.resolvePrivilegeAndState(app, isRunning = false)
        return toggleFromTileWith(
            isShizukuActive = ShizukuTetherManager::isActive,
            isRootActive = { RootHotspotManager.isActive },
            stopShizuku = { withContext(Dispatchers.IO) { ShizukuTetherManager.stop(app) } },
            disableRoot = { withContext(Dispatchers.IO) { RootHotspotManager.disable(app) } },
            startWithAutoVpn = { ShizukuTetherManager.startWithAutoVpn(app) },
            postFailureAlert = { msg ->
                app.postAlertNotification(
                    id = alertId,
                    title = app.localizedString(CommonR.string.tether_notif_hotspot_title, "FlClash VPN Hotspot"),
                    body = msg.ifEmpty {
                        app.localizedString(CommonR.string.tether_notif_hotspot_failed, "Could not start VPN hotspot.")
                    },
                )
            },
            stopOnly = stopOnly,
            disarm = { if (HotspotAutoHookController.isArmed(app)) HotspotAutoHookController.disarm(app) },
            preferredMode = preferredMode,
            sdkInt = Build.VERSION.SDK_INT,
            canUseRoot = {
                if (preferredMode == ShizukuTetherPrefs.MODE_ROOT_IPTABLES) {
                    RootTetherLauncher.checkRootAccess(app, prompt = false)
                } else {
                    RootTetherLauncher.checkRootAccessIfGrantedBefore(app)
                }
            },
            hasAdbOrShizukuPrivilege = { privMode != "none" || RootTetherLauncher.isRootConfirmed },
            isBankPrivacyActive = { com.follow.clash.DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(app) },
            vpnReady = {
                ServiceState.isVpnRunning &&
                    android.net.VpnService.prepare(app) == null
            },
            isWaitModeArmed = { HotspotAutoHookController.isArmed(app) },
            isSystemHotspotActive = { HotspotAutoHookController.isSystemHotspotCurrentlyActive(app) },
            startWaitModeHotspotNow = {
                withContext(Dispatchers.IO) {
                    HotspotAutoHookController.startSystemHotspotNow(app)
                }
            },
            enableRootWithAutoVpn = {
                startWithAutoVpnWith(
                    isAlreadyActive = { RootHotspotManager.isActive },
                    getStatus = { ShizukuTetherManager.getStatus(app) },
                    hasPrivilege = { RootTetherLauncher.checkRootAccess(app, prompt = false) },
                    resolvePrivilegeError = {
                        "need_root" to app.localizedString(
                            CommonR.string.hotspot_tile_toast_need_root,
                            "Root access (su) and active VPN tunnel are required",
                        )
                    },
                    setLastError = setLastError,
                    isStandbyActive = { VpnService.isStandbyActive },
                    resumeFromStandby = {
                        com.follow.clash.AutoVpnController.notifyManualAction()
                        ServiceState.resumeFromStandby()
                    },
                    isVpnRunning = { ServiceState.isVpnRunning },
                    isRunRequested = { ServiceState.isRunRequested },
                    isRunning = { ServiceState.isRunning },
                    runState = { ServiceState.runState.value },
                    requestVpnStart = { ServiceState.handleStartAction() },
                    startTether = { vpnReady ->
                        if (!vpnReady) {
                            val msg = app.localizedString(
                                CommonR.string.hotspot_tile_toast_need_vpn,
                                "Start VPN first before sharing hotspot",
                            )
                            setLastError(msg)
                            mapOf("ok" to false, "message" to msg)
                        } else {
                            val ok = withContext(Dispatchers.IO) { RootHotspotManager.enable(app) }
                            if (ok) {
                                setLastError("")
                                mapOf("ok" to true)
                            } else {
                                val msg = app.localizedString(
                                    CommonR.string.hotspot_tile_toast_need_root,
                                    "Root access (su) and active VPN tunnel are required",
                                )
                                setLastError(msg)
                                mapOf("ok" to false, "message" to msg)
                            }
                        }
                    },
                )
            },
            onOpenGuide = { msg -> setLastError(msg) },
            guideMessages = TileGuideMessages(
                proxyMode = app.localizedString(
                    CommonR.string.hotspot_tile_toast_proxy_mode,
                    "Proxy LAN mode is active — open FlClash Sharing Hub to enable Proxy & share via standard Wi-Fi Hotspot, or switch to Root/ADB mode.",
                ),
                needRoot = app.localizedString(
                    CommonR.string.hotspot_tile_toast_need_root,
                    "Root access (su) and active VPN tunnel are required",
                ),
                needAndroid11 = app.localizedString(
                    CommonR.string.tether_err_android11_required,
                    "VPN hotspot (testtun) requires Android 11 or newer. Switch to Root (iptables) or LAN Proxy mode.",
                ),
                bankPaused = app.localizedString(
                    CommonR.string.hotspot_tile_toast_bank_paused,
                    "Bank Debugging Privacy is active — restore debugging first before sharing VPN Wi-Fi.",
                ),
                needPrivilege = app.localizedString(
                    CommonR.string.tether_err_need_privilege,
                    "Pair Wireless Debugging once (or start Shizuku) before sharing VPN hotspot.",
                ),
                needVpn = app.localizedString(
                    CommonR.string.tether_err_vpn_not_running,
                    "VPN must be connected before starting hotspot sharing.",
                ),
            ),
        )
    }

    internal data class TileGuideMessages(
        val proxyMode: String = "Proxy LAN mode selected",
        val needRoot: String = "Root access required",
        val needAndroid11: String = "Android 11+ required",
        val bankPaused: String = "Bank privacy active",
        val needPrivilege: String = "ADB or Shizuku setup required",
        val needVpn: String = "Start VPN first before sharing hotspot",
    )

    internal suspend fun toggleFromTileWith(
        isShizukuActive: () -> Boolean,
        isRootActive: () -> Boolean,
        stopShizuku: suspend () -> Unit,
        disableRoot: suspend () -> Unit,
        startWithAutoVpn: suspend () -> Map<String, Any?>,
        postFailureAlert: (String) -> Unit,
        stopOnly: Boolean = false,
        disarm: () -> Unit = {},
        preferredMode: String = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
        sdkInt: Int = 34,
        canUseRoot: () -> Boolean = { false },
        hasAdbOrShizukuPrivilege: () -> Boolean = { true },
        isBankPrivacyActive: () -> Boolean = { false },
        vpnReady: () -> Boolean = { true },
        enableRootWithAutoVpn: (suspend () -> Map<String, Any?>)? = null,
        onOpenGuide: (String) -> Unit = {},
        guideMessages: TileGuideMessages = TileGuideMessages(),
        isWaitModeArmed: () -> Boolean = { false },
        isSystemHotspotActive: () -> Boolean = { false },
        startWaitModeHotspotNow: (suspend () -> Map<String, Any?>)? = null,
    ): ShizukuTetherManager.TileToggleResult {
        val shizukuActive = isShizukuActive()
        val rootActive = isRootActive()
        if (stopOnly || shizukuActive || rootActive) {
            if (shizukuActive) stopShizuku()
            if (rootActive) disableRoot()
            if (shizukuActive || rootActive) disarm()
            return ShizukuTetherManager.TileToggleResult.STOPPED
        }
        if (isWaitModeArmed() && startWaitModeHotspotNow != null) {
            val res = startWaitModeHotspotNow()
            if (res["ok"] != true) {
                val msg = res["lastError"]?.toString().orEmpty()
                    .ifBlank { res["message"]?.toString().orEmpty() }
                if (msg.isNotBlank()) onOpenGuide(msg)
                return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
            }
            return ShizukuTetherManager.TileToggleResult.STARTED
        }
        when (ShizukuTetherPrefs.normalizePreferredShareMode(preferredMode)) {
            ShizukuTetherPrefs.MODE_PROXY_LAN -> {
                onOpenGuide(guideMessages.proxyMode)
                return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
            }
            ShizukuTetherPrefs.MODE_ROOT_IPTABLES -> {
                if (!canUseRoot()) {
                    onOpenGuide(guideMessages.needRoot)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                if (!vpnReady()) {
                    onOpenGuide(guideMessages.needVpn)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                val res = (enableRootWithAutoVpn ?: startWithAutoVpn)()
                if (res["ok"] != true) {
                    postFailureAlert(res["message"]?.toString().orEmpty())
                    return ShizukuTetherManager.TileToggleResult.START_FAILED
                }
                return ShizukuTetherManager.TileToggleResult.STARTED
            }
            else -> {
                if (sdkInt in 1 until Build.VERSION_CODES.R) {
                    onOpenGuide(guideMessages.needAndroid11)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                if (isBankPrivacyActive() && !canUseRoot()) {
                    onOpenGuide(guideMessages.bankPaused)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                if (!hasAdbOrShizukuPrivilege()) {
                    onOpenGuide(guideMessages.needPrivilege)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                if (!vpnReady()) {
                    onOpenGuide(guideMessages.needVpn)
                    return ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                }
                val res = startWithAutoVpn()
                if (res["ok"] != true) {
                    postFailureAlert(res["message"]?.toString().orEmpty())
                    return ShizukuTetherManager.TileToggleResult.START_FAILED
                }
                return ShizukuTetherManager.TileToggleResult.STARTED
            }
        }
    }

    internal companion object {
        private const val STATUS_IPC_CACHE_MS = 1_500L

        internal fun isAdbConnected(daemonAlive: Boolean, activeTcpPortThisBoot: Int): Boolean =
            daemonAlive || activeTcpPortThisBoot > 0
    }
}
