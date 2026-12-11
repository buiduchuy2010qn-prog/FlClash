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


internal fun ShizukuTetherManager.stopForVpnLossImpl(context: Context = GlobalState.application) {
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
internal fun ShizukuTetherManager.acquireAppKeepAwakeLocksLocked(appContext: Context) {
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

internal fun ShizukuTetherManager.releaseAppKeepAwakeLocksLocked() {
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

internal fun ShizukuTetherManager.isServiceHealthy(candidate: ITetherService?): Boolean {
    if (candidate == null) return false
    return runCatching {
        candidate.asBinder().pingBinder() &&
            candidate.contractVersion == TetherUserService.CONTRACT_VERSION
    }.getOrDefault(false)
}

internal fun ShizukuTetherManager.tryHealTether(appContext: Context): Boolean {
    val currentSvc = synchronized(lock) {
        if (!active || !ServiceState.isVpnActive) return false
        service?.takeIf(::isServiceHealthy) ?: AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
    }
    val savedError = lastError
    val svc = currentSvc ?: bindHelperService(appContext) ?: run {
        lastError = savedError
        return false
    }
    synchronized(lock) {
        if (!active || !ServiceState.isVpnActive) return false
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

internal fun ShizukuTetherManager.tryReattachHelperOnly(appContext: Context): Boolean {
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

internal fun ShizukuTetherManager.pushBlockedMacsIfRunning(context: Context, blockedMacs: Set<String>) {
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

internal fun ShizukuTetherManager.applyEnforcementResult(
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

internal fun ShizukuTetherManager.decideAutomationStopReasonImpl(
    nowMs: Long,
    sleepTimerEndMs: Long,
    batteryGuardPercent: Int,
    batteryPercent: Int,
    isCharging: Boolean,
    idleAutoStopMinutes: Int,
    clientCount: Int,
    zeroClientsSinceMs: Long,
): ShizukuTetherManager.AutomationStopReason {
    if (sleepTimerEndMs > 0L && nowMs >= sleepTimerEndMs) {
        return ShizukuTetherManager.AutomationStopReason.SLEEP_TIMER
    }
    if (batteryGuardPercent > 0 && batteryPercent in 1..100 && !isCharging && batteryPercent <= batteryGuardPercent) {
        return ShizukuTetherManager.AutomationStopReason.BATTERY_LOW
    }
    if (idleAutoStopMinutes > 0 && clientCount == 0 && zeroClientsSinceMs > 0L) {
        val elapsedMs = nowMs - zeroClientsSinceMs
        if (elapsedMs >= idleAutoStopMinutes.toLong() * 60_000L) {
            return ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT
        }
    }
    return ShizukuTetherManager.AutomationStopReason.NONE
}

internal fun ShizukuTetherManager.readBatteryPercentAndCharging(context: Context): Pair<Int, Boolean> {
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

internal fun ShizukuTetherManager.decideWatchdogActionImpl(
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
): ShizukuTetherManager.WatchdogAction {
    if (vpnRunning && coreUp) {
        if (!svcUp) {
            return when {
                consecutiveHealFailures == 0 -> ShizukuTetherManager.WatchdogAction.REATTACH_HELPER
                consecutiveHealFailures < healMaxAttempts -> ShizukuTetherManager.WatchdogAction.HEAL
                else -> ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST
            }
        }
        if (hotspotUp) return ShizukuTetherManager.WatchdogAction.HEALTHY
        if (hotspotSeenUp) {
            return if (consecutiveApDown + 1 >= apDownStrikeLimit) {
                ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED
            } else {
                ShizukuTetherManager.WatchdogAction.HEALTHY
            }
        }
        return if (startupPolls + 1 >= apStartupGraceLimit) {
            ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED
        } else {
            ShizukuTetherManager.WatchdogAction.HEALTHY
        }
    }
    if (vpnRunning) {
        if (consecutiveHealFailures < healMaxAttempts) {
            return ShizukuTetherManager.WatchdogAction.HEAL
        }
        if (!svcUp || strictKillSwitch) {
            return ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST
        }
        return ShizukuTetherManager.WatchdogAction.GRACE_WAIT
    }
    if (svcUp && hotspotSeenUp && !hotspotUp && consecutiveApDown + 1 >= apDownStrikeLimit) {
        return ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED
    }
    if (!strictKillSwitch) {
        return ShizukuTetherManager.WatchdogAction.GRACE_WAIT
    }
    if (vpnStartingOrRequested && vpnGraceWaits < vpnGraceLimit) {
        return ShizukuTetherManager.WatchdogAction.GRACE_WAIT
    }
    if (vpnGraceWaits < 2) {
        return ShizukuTetherManager.WatchdogAction.GRACE_WAIT
    }
    return ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST
}

internal fun ShizukuTetherManager.startWatchdogLocked(appContext: Context) {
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
            val vpnRunning = ServiceState.isVpnActive
            val vpnStartingOrRequested = !vpnRunning && (
                isInVpnRestartGrace() ||
                    ServiceState.runState.value == RunState.STARTING ||
                    (ServiceState.isRunRequested && !ServiceState.hasRuntime)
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
                ShizukuTetherManager.WatchdogAction.HEALTHY -> {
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
                        if (autoStopReason != ShizukuTetherManager.AutomationStopReason.NONE) {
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
                                ShizukuTetherManager.AutomationStopReason.SLEEP_TIMER -> appContext.localizedString(
                                    CommonR.string.tether_autostop_timer_body,
                                    "Hotspot stopped automatically because the sleep timer ended.",
                                )
                                ShizukuTetherManager.AutomationStopReason.BATTERY_LOW -> appContext.localizedString(
                                    CommonR.string.tether_autostop_battery_body,
                                    "Hotspot stopped because phone battery dropped to %1\$d%%.",
                                    batPct,
                                )
                                ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT -> appContext.localizedString(
                                    CommonR.string.tether_autostop_idle_body,
                                    "Hotspot stopped automatically after %1\$d minutes with no connected devices.",
                                    autoCfg.idleAutoStopMinutes,
                                )
                                ShizukuTetherManager.AutomationStopReason.NONE -> ""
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

                ShizukuTetherManager.WatchdogAction.REATTACH_HELPER -> {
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

                ShizukuTetherManager.WatchdogAction.GRACE_WAIT -> {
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

                ShizukuTetherManager.WatchdogAction.HEAL -> {
                    consecutiveHealFailures++
                    vpnGraceWaits = 0
                    if (tryHealTether(appContext)) {
                        consecutiveHealFailures = 0
                        consecutiveApDown = 0
                    }
                }

                ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED -> {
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

                ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST -> {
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
