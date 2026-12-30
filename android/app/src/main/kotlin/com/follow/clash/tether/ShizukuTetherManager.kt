package com.follow.clash.tether

import android.content.Context
import android.os.Binder
import android.os.Build
import android.os.SystemClock
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.RootHotspotManager
import com.follow.clash.ServiceState
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.core.Core
import com.follow.clash.service.VpnService
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

object ShizukuTetherManager {
    private const val SHIZUKU_PERMISSION_REQ_CODE = 0x5445
    private const val TETHER_SUBNET_CIDR = "10.129.0.1/24"
    private const val TETHER_TUN_DNS = "0.0.0.0"
    private const val WATCHDOG_ALERT_ID = 9321

    private val lock = Any()
    private val deathToken = Binder()
    private val binder = ShizukuTetherBinder(deathToken)
    private val statusAssembler = ShizukuTetherStatusAssembler()
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mutableActiveFlow = MutableStateFlow(false)

    val activeStateFlow: StateFlow<Boolean> = mutableActiveFlow.asStateFlow()

    @Volatile
    private var active = false
    @Volatile
    private var attachOnlySession = false
    @Volatile
    private var hasAttemptedTetherThisProcess = false
    @Volatile
    private var sessionStartedAtMs = 0L
    @Volatile
    private var sessionEpoch = 0L
    @Volatile
    private var lastError = ""
    @Volatile
    private var lastHealError = ""
    @Volatile
    private var vpnRestartGraceUntilMs = 0L
    @Volatile
    private var lastPushedBlockedMacs: Set<String> = emptySet()
    private var watchdogJob: Job? = null

    enum class TileToggleResult { STOPPED, STARTED, START_FAILED, OPEN_GUIDE }

    internal enum class AutomationStopReason { NONE, SLEEP_TIMER, BATTERY_LOW, IDLE_TIMEOUT }

    internal enum class WatchdogAction { HEALTHY, REATTACH_HELPER, GRACE_WAIT, HEAL, STOP_AP_CLOSED, STOP_VPN_LOST }

    fun isAutoShareOnVpn(context: Context): Boolean = ShizukuTetherPrefs.isAutoShareOnVpn(context)

    fun setAutoShareOnVpn(context: Context, enabled: Boolean) = ShizukuTetherPrefs.setAutoShareOnVpn(context, enabled)

    fun isIncludeUsb(context: Context): Boolean = ShizukuTetherPrefs.isIncludeUsb(context)

    fun setIncludeUsb(context: Context, enabled: Boolean) = ShizukuTetherPrefs.setIncludeUsb(context, enabled)

    fun isStrictKillSwitch(context: Context): Boolean = ShizukuTetherPrefs.isStrictKillSwitch(context)

    fun setStrictKillSwitch(context: Context, enabled: Boolean) = ShizukuTetherPrefs.setStrictKillSwitch(context, enabled)

    fun prepareForVpnRestart(durationMs: Long = 25_000L) {
        vpnRestartGraceUntilMs = SystemClock.elapsedRealtime() + durationMs
    }

    fun isInVpnRestartGrace(): Boolean = SystemClock.elapsedRealtime() < vpnRestartGraceUntilMs

    fun shouldRestoreSession(context: Context): Boolean = ShizukuTetherPrefs.shouldRestoreSession(context)

    fun isSessionActiveFlag(context: Context = GlobalState.application): Boolean =
        active || shouldRestoreSession(context)

    fun clearSessionRestore(context: Context) = ShizukuTetherPrefs.clearSessionRestore(context)

    private fun markSessionActive(
        context: Context,
        running: Boolean,
        startedAtMs: Long = sessionStartedAtMs,
        attachOnly: Boolean? = null,
    ) = ShizukuTetherPrefs.markSessionActive(context, running, startedAtMs, attachOnly)

    fun isActive(): Boolean = active && (
        Core.isTetherTunRunning() ||
            isInVpnRestartGrace() ||
            !isStrictKillSwitch(GlobalState.application)
        )

    fun isAnyHotspotActive(): Boolean = isActive() || RootHotspotManager.isActive

    internal fun shouldKeepSoftApOnStop(
        keepSoftAp: Boolean,
        attachOnly: Boolean,
        isVpnLoss: Boolean,
        strictKillSwitch: Boolean,
    ): Boolean = if (isVpnLoss && strictKillSwitch) false else keepSoftAp || attachOnly

    internal fun isVpnReadyForTether(
        vpnRunning: Boolean = ServiceState.isVpnRunning,
        standbyActive: Boolean = VpnService.isStandbyActive,
    ): Boolean = vpnRunning && !standbyActive

    fun reconcileOnAppLaunchAsync(context: Context) {
        val appCtx = context.applicationContext
        scope.launch {
            runCatching {
                val candidate = binder.service?.takeIf(binder::isServiceHealthy) ?: AdbHelperRegistry.live()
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
            if (!Core.isTetherTunRunning() && isVpnReadyForTether() && !isInVpnRestartGrace()) {
                healNowAsync(appCtx)
            }
            return candidateHelper
        }
        val startEpoch = sessionEpoch
        val reconciled = ShizukuTetherPrefs.resolveHealthyHelperForReconcile(appCtx, binder, candidateHelper)
            ?: return null
        val helper = reconciled.service

        val helperTether = runCatching { helper.isTetheringActive }.getOrDefault(false)
        val helperAp = runCatching { helper.isWifiHotspotActive }.getOrDefault(false)
        if (helperTether && helperAp) {
            var abortedDueToStop = false
            synchronized(lock) {
                if (sessionEpoch != startEpoch) {
                    abortedDueToStop = true
                } else if (!active) {
                    binder.service = helper
                    binder.isAdbBound = reconciled.isAdbBound
                    hasAttemptedTetherThisProcess = true
                    active = true
                    attachOnlySession = ShizukuTetherPrefs.isAttachOnlySession(appCtx)
                    val savedStart = ShizukuTetherPrefs.readSessionStartedAtMs(appCtx)
                    sessionStartedAtMs = if (savedStart > 0L) savedStart else System.currentTimeMillis()
                    if (!Core.isTetherTunRunning()) {
                        vpnRestartGraceUntilMs = SystemClock.elapsedRealtime() + 6_000L
                    }
                    mutableActiveFlow.value = true
                    markSessionActive(appCtx, true, sessionStartedAtMs)
                    runCatching { helper.bindParentDeath(deathToken) }
                    binder.acquireAppKeepAwakeLocks(appCtx)
                    startWatchdogLocked(appCtx)
                }
            }
            if (abortedDueToStop) {
                runCatching { helper.stopTether() }
                markSessionActive(appCtx, false)
                if (!reconciled.isAdbBound) binder.unbindShizukuIfBound()
                return helper
            }
            if (!Core.isTetherTunRunning() && isVpnReadyForTether()) {
                healNowAsync(appCtx)
            }
        } else if (helperTether && !helperAp) {
            runCatching { helper.stopTether() }
            sessionStartedAtMs = 0L
            markSessionActive(appCtx, false)
            TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(appCtx)
            if (!reconciled.isAdbBound) {
                synchronized(lock) {
                    if (!active && sessionEpoch == startEpoch) binder.unbindShizukuIfBound()
                }
            }
        } else {
            if (shouldRestoreSession(appCtx)) {
                sessionStartedAtMs = 0L
                markSessionActive(appCtx, false)
            }
            if (!helperAp) {
                TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(appCtx)
            }
            if (reconciled.newlyBoundShizuku) {
                synchronized(lock) {
                    if (!active && sessionEpoch == startEpoch) binder.unbindShizukuIfBound()
                }
            }
        }
        return helper
    }

    fun canToggleInBackground(context: Context): Boolean {
        if (isAnyHotspotActive()) return true
        return when (ShizukuTetherPrefs.readPreferredShareMode(context)) {
            ShizukuTetherPrefs.MODE_PROXY_LAN -> false
            ShizukuTetherPrefs.MODE_ROOT_IPTABLES -> RootTetherLauncher.isRootConfirmed
            else -> Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                (RootTetherLauncher.isRootConfirmed || !DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(context)) &&
                (isShizukuUsable() || isAdbReady(context) || RootTetherLauncher.isRootConfirmed)
        }
    }

    fun getLastError(context: Context): String = sanitizeErrorMessage(context, lastError)

    fun isShizukuUsable(): Boolean = ShizukuTetherStatusAndDiag.isShizukuUsable()

    fun isAdbReady(context: Context, daemonAliveOverride: Boolean? = null): Boolean =
        ShizukuTetherStatusAndDiag.isAdbReady(context, daemonAliveOverride)

    fun isShizukuInstalled(context: Context): Boolean = ShizukuTetherStatusAndDiag.isShizukuInstalled(context)

    internal fun sanitizeErrorMessage(context: Context, raw: String, oemOverride: String? = null): String =
        ShizukuTetherStatusAndDiag.sanitizeErrorMessage(context, raw, oemOverride)

    internal fun shouldClearStaleError(isRunning: Boolean, daemonAlive: Boolean, state: String, error: String): Boolean =
        ShizukuTetherStatusAndDiag.shouldClearStaleError(isRunning, daemonAlive, state, error)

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
    ): String = ShizukuTetherStatusAndDiag.resolveAdbDiagnosticRecommendation(
        sdkInt, daemonAlive, tcpPortListening, usbDebuggingEnabled, adbPaired,
        wifiConnected, wirelessPortFound, shizukuRunning, shizukuGranted, rootAvailable,
    )

    internal fun parseUpstreamStatusJson(raw: String?): Pair<String, String> =
        ShizukuTetherStatusAndDiag.parseUpstreamStatusJson(raw)

    internal fun buildTetherTunOptions(allowQuic: Boolean): String =
        ShizukuTetherStatusAndDiag.buildTetherTunOptions(allowQuic)

    internal fun decideAutomationStopReason(
        nowMs: Long, sleepTimerEndMs: Long, batteryGuardPercent: Int, batteryPercent: Int,
        isCharging: Boolean, idleAutoStopMinutes: Int, clientCount: Int,
        zeroClientsSinceMs: Long, monotonicNowMs: Long = nowMs,
    ): AutomationStopReason = ShizukuTetherWatchdog.decideAutomationStopReason(
        nowMs, sleepTimerEndMs, batteryGuardPercent, batteryPercent,
        isCharging, idleAutoStopMinutes, clientCount, zeroClientsSinceMs, monotonicNowMs,
    )

    internal fun decideWatchdogAction(
        coreUp: Boolean, svcUp: Boolean, hotspotUp: Boolean, hotspotSeenUp: Boolean,
        consecutiveApDown: Int, startupPolls: Int, vpnRunning: Boolean, vpnStartingOrRequested: Boolean,
        consecutiveHealFailures: Int, vpnGraceWaits: Int, strictKillSwitch: Boolean = true,
        apDownStrikeLimit: Int = ShizukuTetherWatchdog.WATCHDOG_AP_DOWN_STRIKES,
        apStartupGraceLimit: Int = ShizukuTetherWatchdog.WATCHDOG_AP_STARTUP_POLLS,
        healMaxAttempts: Int = ShizukuTetherWatchdog.WATCHDOG_HEAL_MAX_ATTEMPTS,
        vpnGraceLimit: Int = ShizukuTetherWatchdog.WATCHDOG_VPN_GRACE_POLLS,
        softVpnGraceLimit: Int = ShizukuTetherWatchdog.WATCHDOG_SOFT_VPN_GRACE_POLLS,
        transientSvcMisses: Int = 0, transientSvcGraceLimit: Int = 0,
    ): WatchdogAction = ShizukuTetherWatchdog.decideWatchdogAction(
        coreUp, svcUp, hotspotUp, hotspotSeenUp, consecutiveApDown, startupPolls,
        vpnRunning, vpnStartingOrRequested, consecutiveHealFailures, vpnGraceWaits,
        strictKillSwitch, apDownStrikeLimit, apStartupGraceLimit, healMaxAttempts,
        vpnGraceLimit, softVpnGraceLimit, transientSvcMisses, transientSvcGraceLimit,
    )

    internal fun shouldUnbindAfterAsyncBind(
        entryEpoch: Long,
        currentEpoch: Long,
        isSessionActive: Boolean,
        requireActive: Boolean,
        isVpnRunning: Boolean,
    ): Boolean {
        if (currentEpoch != entryEpoch) return true
        if (requireActive && !isSessionActive) return true
        if (!isVpnRunning && !isSessionActive) return true
        return false
    }

    fun getStatus(context: Context): Map<String, Any?> {
        val initialHelper = binder.service?.takeIf { runCatching { it.asBinder().pingBinder() }.getOrDefault(false) }
            ?: AdbHelperRegistry.live()
        val activeHelper = reconcileRunningSessionIfNeeded(context, initialHelper) ?: initialHelper
        return statusAssembler.buildStatus(
            context = context,
            binder = binder,
            activeHelper = activeHelper,
            isRunning = isActive(),
            sessionStartedAtMs = sessionStartedAtMs,
            savedSessionStartedAtMs = ShizukuTetherPrefs.readSessionStartedAtMs(context),
            currentLastError = { lastError },
            clearLastError = { lastError = "" },
            healNowAsync = ::healNowAsync,
            applyEnforcement = ::applyEnforcementResult,
        )
    }

    fun requestPermission(onResult: (Boolean) -> Unit) =
        statusAssembler.requestPermission(SHIZUKU_PERMISSION_REQ_CODE, onResult)

    fun openShizukuApp(context: Context): Boolean = statusAssembler.openShizukuApp(context)

    suspend fun startWithAutoVpn(
        context: Context,
        includeUsb: Boolean = isIncludeUsb(context),
    ): Map<String, Any?> = statusAssembler.startWithAutoVpn(context, includeUsb) { err -> lastError = err }

    suspend fun toggleFromTile(context: Context, stopOnly: Boolean = false): TileToggleResult =
        statusAssembler.toggleFromTile(context, WATCHDOG_ALERT_ID, ::recordControlError, stopOnly = stopOnly)

    fun start(
        context: Context,
        vpnRunning: Boolean,
        includeUsb: Boolean = isIncludeUsb(context),
        attachOnly: Boolean = false,
    ): Map<String, Any?> {
        AdbTetherLauncher.resetWarmCooldown()
        setIncludeUsb(context, includeUsb)
        if (!isVpnReadyForTether(vpnRunning = vpnRunning)) {
            lastError = context.localizedString(
                CommonR.string.tether_err_vpn_not_running,
                "VPN must be connected before starting hotspot sharing.",
            )
            return mapOf("ok" to false, "error" to "vpn_not_running", "message" to lastError)
        }
        val (privilegeMode, state) = ShizukuTetherStatusAndDiag.resolvePrivilegeAndState(context, isRunning = isActive())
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

        val bound = ShizukuTetherBinder.resolveHealthyBoundService(
            bindOnce = { binder.bindHelperService(context) { err -> lastError = err } },
            isHealthy = binder::isServiceHealthy,
            onUnhealthy = binder::retireUnhealthyService,
        )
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

        synchronized(lock) {
            if (sessionEpoch != entryEpoch) {
                binder.unbindShizukuIfBound()
                return mapOf("ok" to false, "error" to "cancelled", "message" to "")
            }
            if (isActive()) {
                lastError = ""
                return mapOf("ok" to true, "status" to getStatus(context))
            }
            if (!isVpnReadyForTether()) {
                if (!active) binder.unbindShizukuIfBound()
                lastError = context.localizedString(
                    CommonR.string.tether_err_vpn_not_running,
                    "VPN must be connected before starting hotspot sharing.",
                )
                return mapOf("ok" to false, "error" to "vpn_not_running", "message" to lastError)
            }
            val svc = bound
            hasAttemptedTetherThisProcess = true
            RootHotspotManager.clearPendingRestartRestore()
            if (RootHotspotManager.isActive) RootHotspotManager.disable(context, stopSystemHotspot = false) else if (!attachOnly) RootHotspotManager.disableIfActive(context)
            TetherSoftApHelper.recordAppSideTimeoutSnapshot(context)
            runCatching { svc.bindParentDeath(deathToken) }
            val pfd = runCatching { svc.prepareTestTun(1400) }.getOrNull()
            if (pfd == null) {
                val rawErr = runCatching { svc.lastError }.getOrNull().orEmpty()
                lastError = sanitizeErrorMessage(context, rawErr).ifEmpty {
                    context.localizedString(CommonR.string.tether_err_start_failed, "Failed to start VPN hotspot tunnel.")
                }
                stopLocked(notifyLoss = false, context = context, keepSoftAp = attachOnly)
                return mapOf("ok" to false, "error" to "tether_start_failed", "message" to lastError)
            }
            val rawFd = runCatching { pfd.detachFd() }.getOrElse { err ->
                lastError = sanitizeErrorMessage(context, err.message.orEmpty()).ifEmpty {
                    context.localizedString(CommonR.string.tether_err_fd_failed, "Failed to attach hotspot tunnel interface.")
                }
                runCatching { pfd.close() }
                stopLocked(notifyLoss = false, context = context, keepSoftAp = attachOnly)
                return mapOf("ok" to false, "error" to "fd_detach_failed", "message" to lastError)
            }
            val coreErr = Core.startTetherTun(
                fd = rawFd,
                mtu = 1400,
                address = TETHER_SUBNET_CIDR,
                dns = TETHER_TUN_DNS,
                allowQuic = ShizukuTetherStatusAndDiag.shouldAllowTetherQuic(context),
            )
            if (coreErr.isNotEmpty()) {
                GlobalState.log("Core.startTetherTun failed: $coreErr")
                lastError = context.localizedString(
                    CommonR.string.tether_err_core_rejected,
                    "VPN core could not attach hotspot tunnel.",
                )
                stopLocked(notifyLoss = false, context = context, keepSoftAp = attachOnly)
                return mapOf("ok" to false, "error" to "core_tether_failed", "message" to lastError)
            }
            val activated = runCatching {
                if (attachOnly) svc.activateTetherHotspotAttachOnly(includeUsb) else svc.activateTetherHotspot(includeUsb)
            }.getOrDefault(false)
            if (!activated) {
                val rawErr = runCatching { svc.lastError }.getOrNull().orEmpty()
                lastError = sanitizeErrorMessage(context, rawErr).ifEmpty {
                    context.localizedString(CommonR.string.tether_err_start_failed, "Failed to start VPN hotspot tunnel.")
                }
                stopLocked(notifyLoss = false, context = context, keepSoftAp = attachOnly)
                return mapOf("ok" to false, "error" to "tether_activate_failed", "message" to lastError)
            }
            active = true
            attachOnlySession = attachOnly
            sessionStartedAtMs = System.currentTimeMillis()
            lastError = ""
            lastHealError = ""
            vpnRestartGraceUntilMs = 0L
            lastPushedBlockedMacs = emptySet()
            HotspotClientStore.resetLiveBaselines()
            mutableActiveFlow.value = true
            val initialClients = ShizukuTetherStatusAndDiag.parseConnectedClientsJson(
                runCatching { svc.connectedClientsJson }.getOrNull(),
            )
            LiveTelemetry.updateHotspot(true, initialClients.size)
            val appCtx = context.applicationContext
            val hadManagedBlocks = ShizukuTetherPrefs.hasManagedSoftApBlocks(appCtx)
            val savedBlocked = HotspotClientStore.effectiveBlockedMacs(appCtx)
            if (savedBlocked.isNotEmpty() || hadManagedBlocks) {
                syncBlockedMacsToHelper(appCtx, svc, savedBlocked)
            }
            markSessionActive(appCtx, true, sessionStartedAtMs, attachOnly = attachOnly)
            binder.acquireAppKeepAwakeLocks(appCtx)
            startWatchdogLocked(appCtx)
            GlobalState.log("VPN tether hotspot started via $privilegeMode ($TETHER_SUBNET_CIDR)")
            return mapOf("ok" to true, "status" to getStatus(context))
        }
    }

    fun stop(context: Context = GlobalState.application): Map<String, Any?> {
        stopInternal(context, force = true, notifyLoss = false)
        return getStatus(context)
    }

    fun detachKeepHotspot(context: Context = GlobalState.application): Map<String, Any?> {
        stopInternal(context, force = true, notifyLoss = false, keepSoftAp = true)
        return getStatus(context)
    }

    fun stopIfActive(context: Context = GlobalState.application) = stopInternal(context, force = false, notifyLoss = false)

    fun stopForVpnRestart(context: Context = GlobalState.application) {
        synchronized(lock) {
            if (!isInVpnRestartGrace() && ServiceState.isVpnRunning) {
                return
            }
            runCatching { Core.stopTetherTun() }
            GlobalState.log("Preserving hotspot SoftAP during intentional VPN restart")
        }
    }

    fun stopForVpnLoss(context: Context = GlobalState.application) {
        stopInternal(context, force = false, notifyLoss = true)
    }

    private fun stopInternal(context: Context, force: Boolean, notifyLoss: Boolean, keepSoftAp: Boolean = false) {
        val appCtx = context.applicationContext
        val wasFlagActive = active || shouldRestoreSession(appCtx)
        if (!force && !wasFlagActive && !hasAttemptedTetherThisProcess && !Core.isTetherTunRunning()) return
        binder.reattachDetachedHelperForStop(appCtx, wasFlagActive)
        synchronized(lock) {
            sessionEpoch++
            vpnRestartGraceUntilMs = 0L
            val wasSessionActive = wasFlagActive || active || shouldRestoreSession(appCtx)
            markSessionActive(appCtx, false)
            if (!force) {
                val helper = binder.service ?: AdbHelperRegistry.live()
                val helperTethering = if (notifyLoss || wasSessionActive || hasAttemptedTetherThisProcess) {
                    runCatching { helper?.isTetheringActive == true }.getOrDefault(false)
                } else {
                    false
                }
                if (!wasSessionActive && !Core.isTetherTunRunning() && !helperTethering) return
            }
            stopLocked(notifyLoss = notifyLoss, context = context, wasSessionActive = wasSessionActive, keepSoftAp = keepSoftAp)
        }
    }

    fun healNowAsync(context: Context = GlobalState.application) {
        val appCtx = context.applicationContext
        scope.launch {
            if (!active || !isVpnReadyForTether()) return@launch
            val healthySvc = binder.service?.takeIf {
                binder.isServiceHealthy(it) && runCatching { it.isTetheringActive }.getOrDefault(false)
            }
            if (Core.isTetherTunRunning() && healthySvc != null) return@launch
            tryHealTether(appCtx)
        }
    }

    fun resumeOrHealAfterVpnStart(context: Context = GlobalState.application) {
        val appCtx = context.applicationContext
        statusAssembler.resumeOrHealAfterVpnStart(
            vpnRunning = ServiceState.isVpnRunning,
            standbyActive = VpnService.isStandbyActive,
            sessionActive = active,
            coreTetherTunRunning = Core::isTetherTunRunning,
            shouldRestoreSession = { shouldRestoreSession(appCtx) },
            tryHeal = { tryHealTether(appCtx) },
            startHotspot = { start(appCtx, vpnRunning = true) },
        )
    }

    fun setClientLimit(
        context: Context, mac: String, timeLimitMinutes: Int, dataLimitMb: Int, nickname: String? = null,
    ): Map<String, Any?> {
        pushBlockedMacsIfRunning(context, HotspotClientStore.setClientLimit(context, mac, timeLimitMinutes, dataLimitMb, nickname))
        return getStatus(context)
    }

    fun setClientBlocked(
        context: Context, mac: String, blocked: Boolean, resetTodayQuota: Boolean = false,
    ): Map<String, Any?> {
        pushBlockedMacsIfRunning(context, HotspotClientStore.setClientBlocked(context, mac, blocked, resetTodayQuota))
        return getStatus(context)
    }

    fun clearClientHistory(context: Context, dayKey: String? = null): Map<String, Any?> {
        HotspotClientStore.clearHistory(context, dayKey)
        return getStatus(context)
    }

    fun setAutomationConfig(context: Context, config: HotspotAutomationConfig): Map<String, Any?> {
        pushBlockedMacsIfRunning(context, HotspotClientStore.setAutomationConfig(context, config))
        return getStatus(context)
    }

    fun exportHotspotState(context: Context): String = HotspotClientStore.exportStateJson(context)

    fun importHotspotState(context: Context, raw: String): Map<String, Any?> {
        val ok = HotspotClientStore.importStateJson(context, raw)
        if (ok) pushBlockedMacsIfRunning(context, HotspotClientStore.effectiveBlockedMacs(context))
        return mapOf("ok" to ok, "status" to getStatus(context))
    }

    internal fun resolveHelperForControl(context: Context): ITetherService? =
        binder.currentLiveHelper() ?: binder.bindHelperService(context) { err -> lastError = err }

    internal fun recordControlError(message: String) { lastError = message }

    fun getSoftApConfig(context: Context): Map<String, Any?> =
        ShizukuTetherStatusAndDiag.getSoftApConfig(
            context = context,
            helper = resolveHelperForControl(context),
            isRunning = isActive(),
            lastError = getLastError(context),
        )

    fun updateSoftApConfig(
        context: Context, ssid: String, passphrase: String, hidden: Boolean,
        band: Int = -1, securityType: Int = -1, wifi6Mode: Int = -1,
    ): Map<String, Any?> = statusAssembler.updateSoftApConfig(
        context, resolveHelperForControl(context), getLastError(context),
        ssid, passphrase, hidden, band, securityType, wifi6Mode,
    ) { getSoftApConfig(context) }

    fun runAdbDiagnostic(context: Context): Map<String, Any?> =
        ShizukuTetherStatusAndDiag.runAdbDiagnostic(context, binder)

    internal fun currentLiveHelper(): ITetherService? = binder.currentLiveHelper()

    fun grantSecureSettingsViaPrivilegedBackend(context: Context): Boolean =
        ShizukuTetherStatusAndDiag.grantSecureSettingsViaPrivilegedBackend(context, binder) { err -> lastError = err }

    fun resetCellularIp(
        context: Context,
        airplaneMode: Boolean = true,
        holdMs: Int = 3200,
    ): Map<String, Any?> =
        ShizukuTetherStatusAndDiag.resetCellularIp(
            context = context,
            scope = scope,
            resolveHelper = { onError ->
                binder.currentLiveHelper() ?: binder.bindHelperService(context, onError)
            },
            canBindHelperProvider = {
                ShizukuTetherStatusAndDiag.isShizukuUsable() ||
                    ShizukuTetherStatusAndDiag.isAdbReady(context) ||
                    RootTetherLauncher.canUseRoot() ||
                    binder.currentLiveHelper() != null
            },
            hotspotActiveProvider = {
                isActive() || com.follow.clash.RootHotspotManager.isActive
            },
            airplaneMode = airplaneMode,
            holdMs = holdMs,
        )

    private fun tryHealTether(appContext: Context): Boolean {
        val (entryEpoch, currentSvc) = synchronized(lock) {
            if (!active || !isVpnReadyForTether()) return false
            sessionEpoch to binder.currentLiveHelper()
        }
        val savedError = lastError
        val svc = currentSvc ?: ShizukuTetherBinder.resolveHealthyBoundService(
            bindOnce = { binder.bindHelperService(appContext) { err -> lastError = err } },
            isHealthy = binder::isServiceHealthy,
            onUnhealthy = binder::retireUnhealthyService,
        ) ?: run {
            lastError = savedError
            return false
        }
        synchronized(lock) {
            if (sessionEpoch != entryEpoch || !active) {
                binder.unbindShizukuIfBound()
                return false
            }
            if (!isVpnReadyForTether()) return false
            if (attachOnlySession && !runCatching { svc.isWifiHotspotActive }.getOrDefault(false)) return false
            binder.service = svc
            runCatching { svc.bindParentDeath(deathToken) }
            val pfd = runCatching { svc.prepareTestTun(1400) }.getOrNull()
            if (pfd == null) {
                val rawErr = runCatching { svc.lastError }.getOrNull().orEmpty()
                if (rawErr.isNotBlank()) lastHealError = sanitizeErrorMessage(appContext, rawErr)
                runCatching { Core.stopTetherTun() }
                return false
            }
            val rawFd = runCatching { pfd.detachFd() }.getOrElse {
                runCatching { pfd.close() }
                return false
            }
            runCatching { Core.stopTetherTun() }
            val coreErr = Core.startTetherTun(
                fd = rawFd,
                mtu = 1400,
                address = TETHER_SUBNET_CIDR,
                dns = TETHER_TUN_DNS,
                allowQuic = ShizukuTetherStatusAndDiag.shouldAllowTetherQuic(appContext),
            )
            if (coreErr.isNotEmpty()) return false
            val activated = runCatching {
                val usb = isIncludeUsb(appContext)
                if (attachOnlySession) svc.activateTetherHotspotAttachOnly(usb) else svc.activateTetherHotspot(usb)
            }.getOrDefault(false)
            if (!activated) {
                val rawErr = runCatching { svc.lastError }.getOrNull().orEmpty()
                if (rawErr.isNotBlank()) lastHealError = sanitizeErrorMessage(appContext, rawErr)
                runCatching { Core.stopTetherTun() }
                return false
            }
            lastHealError = ""
            val savedBlocked = HotspotClientStore.effectiveBlockedMacs(appContext)
            if (savedBlocked != lastPushedBlockedMacs) {
                syncBlockedMacsToHelper(appContext, svc, savedBlocked)
            }
            val refreshedClients = ShizukuTetherStatusAndDiag.parseConnectedClientsJson(
                runCatching { svc.connectedClientsJson }.getOrNull(),
            )
            LiveTelemetry.updateHotspot(true, refreshedClients.size)
            GlobalState.log("Tether watchdog self-healed hotspot tunnel seamlessly")
            return true
        }
    }

    private fun tryReattachHelperOnly(appContext: Context): Boolean {
        val (recovered, fromAdbRegistry) = binder.findLiveHelperForReattach(appContext) ?: return false
        if (!runCatching { recovered.isTetheringActive }.getOrDefault(false)) return false
        synchronized(lock) {
            if (!active) return false
            binder.service = recovered
            binder.isAdbBound = fromAdbRegistry
            runCatching { recovered.bindParentDeath(deathToken) }
        }
        return true
    }

    private fun syncBlockedMacsToHelper(context: Context, svc: ITetherService, blockedMacs: Set<String>) {
        runCatching {
            svc.setBlockedClientMacs(blockedMacs.toTypedArray())
            lastPushedBlockedMacs = blockedMacs.toSet()
            ShizukuTetherPrefs.setManagedSoftApBlocks(context, blockedMacs.isNotEmpty())
        }
    }

    private fun pushBlockedMacsIfRunning(context: Context, blockedMacs: Set<String>) {
        if (com.follow.clash.RootHotspotManager.isActive) {
            com.follow.clash.RootHotspotManager.syncBlockedMacs(context, blockedMacs)
        }
        val activeSvc = binder.currentLiveHelper()
        if (active && activeSvc != null) syncBlockedMacsToHelper(context, activeSvc, blockedMacs)
    }

    private fun applyEnforcementResult(context: Context, svc: ITetherService, result: PollEnforcementResult) {
        if (result.blockedMacs != lastPushedBlockedMacs || result.newlyBlocked.isNotEmpty()) {
            syncBlockedMacsToHelper(context, svc, result.blockedMacs)
        }
        ShizukuTetherWatchdog.dispatchEnforcementAlerts(context, result)
    }

    private fun stopFromWatchdog(
        appContext: Context,
        clearSleepTimer: Boolean = false,
        errorMsg: String = "",
        notifyLoss: Boolean = false,
    ) {
        synchronized(lock) {
            if (!active) return
            sessionEpoch++
            markSessionActive(appContext, false)
            if (clearSleepTimer) HotspotClientStore.clearSleepTimer(appContext)
            lastError = errorMsg
            stopLocked(notifyLoss = notifyLoss, context = appContext)
        }
    }

    private fun startWatchdogLocked(appContext: Context) {
        watchdogJob?.cancel()
        watchdogJob = ShizukuTetherWatchdog.launchLoop(scope, appContext, watchdogHost)
    }

    private val watchdogHost = object : ShizukuTetherWatchdog.LoopHost {
        override val binder: ShizukuTetherBinder get() = this@ShizukuTetherManager.binder
        override fun isSessionActive(): Boolean = active
        override fun isInVpnRestartGrace(): Boolean = this@ShizukuTetherManager.isInVpnRestartGrace()
        override fun isStrictKillSwitch(context: Context): Boolean = this@ShizukuTetherManager.isStrictKillSwitch(context)
        override fun recordPolledClients(clients: List<Map<String, String>>, hotspotUp: Boolean) = statusAssembler.recordPolledClients(clients, hotspotUp)
        override fun applyEnforcement(context: Context, svc: ITetherService, result: PollEnforcementResult) = applyEnforcementResult(context, svc, result)
        override fun tryReattachHelperOnly(appContext: Context): Boolean = this@ShizukuTetherManager.tryReattachHelperOnly(appContext)
        override fun tryHealTether(appContext: Context): Boolean = this@ShizukuTetherManager.tryHealTether(appContext)
        override fun stopForAutomation(appContext: Context) = stopFromWatchdog(appContext, clearSleepTimer = true)
        override fun stopForApClosed(appContext: Context) = stopFromWatchdog(appContext)
        override fun stopForVpnLost(appContext: Context, vpnRunning: Boolean, svcUp: Boolean) = stopFromWatchdog(
            appContext,
            errorMsg = ShizukuTetherPrefs.resolveVpnLostErrorMessage(appContext, vpnRunning, lastHealError),
            notifyLoss = !vpnRunning || !svcUp,
        )
    }

    private fun stopLocked(
        notifyLoss: Boolean,
        context: Context,
        wasSessionActive: Boolean = active,
        keepSoftAp: Boolean = false,
    ) {
        val coreWasRunning = Core.isTetherTunRunning()
        val keepAp = shouldKeepSoftApOnStop(keepSoftAp, attachOnlySession, notifyLoss, isStrictKillSwitch(context))
        watchdogJob?.cancel()
        watchdogJob = null
        active = false
        attachOnlySession = false
        sessionStartedAtMs = 0L
        lastHealError = ""
        lastPushedBlockedMacs = emptySet()
        HotspotClientStore.flushAndResetLiveBaselines(context)
        mutableActiveFlow.value = false
        if (!RootHotspotManager.isActive) LiveTelemetry.updateHotspot(false, 0)
        binder.releaseAppKeepAwakeLocks()
        runCatching { Core.stopTetherTun() }
        val helper = binder.service ?: AdbHelperRegistry.live()
        val shouldStopHelper = wasSessionActive || coreWasRunning ||
            runCatching { helper?.isTetheringActive == true }.getOrDefault(false)
        if (shouldStopHelper) {
            runCatching { if (keepAp) helper?.detachTetherKeepHotspot() else helper?.stopTether() }
        }
        if (!keepAp) TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(context)
        binder.unbindShizukuIfBound()
        if (notifyLoss) ShizukuTetherPrefs.postKillswitchAlert(context, WATCHDOG_ALERT_ID)
    }
}
