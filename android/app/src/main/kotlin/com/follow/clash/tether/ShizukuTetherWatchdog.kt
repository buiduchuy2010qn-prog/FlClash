package com.follow.clash.tether

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import com.follow.clash.RunState
import com.follow.clash.ServiceState
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postActionAlertNotification
import com.follow.clash.common.postAlertGroupSummary
import com.follow.clash.common.postAlertNotification
import com.follow.clash.core.Core
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap

internal object ShizukuTetherWatchdog {
    const val WATCHDOG_INTERVAL_MS = 2500L
    const val WATCHDOG_SCREEN_OFF_INTERVAL_MS = 5000L
    const val WATCHDOG_HEALTHY_BACKOFF_TICKS = 3
    const val WATCHDOG_SVC_TRANSIENT_GRACE = 2
    const val BATTERY_CACHE_TTL_MS = 45_000L
    const val NEW_CLIENT_ALERT_COOLDOWN_MS = 10 * 60_000L
    const val WATCHDOG_AP_DOWN_STRIKES = 3
    const val WATCHDOG_AP_STARTUP_POLLS = 10
    const val WATCHDOG_HEAL_MAX_ATTEMPTS = 6
    const val WATCHDOG_VPN_GRACE_POLLS = 4
    const val WATCHDOG_SOFT_VPN_GRACE_POLLS = 24
    const val HOTSPOT_QUOTA_ALERT_ID = 9322
    const val HOTSPOT_QUOTA_WARN_ALERT_ID = 9323
    const val HOTSPOT_AUTO_STOP_ALERT_ID = 9324
    const val HOTSPOT_NEW_CLIENT_SUMMARY_ID = 9399
    const val HOTSPOT_NEW_CLIENT_ALERT_BASE_ID = 9400
    const val HOTSPOT_NEW_CLIENT_GROUP_KEY = "com.follow.clash.HOTSPOT_NEW_CLIENTS"

    private val newClientAlertCooldownByMac = ConcurrentHashMap<String, Long>()

    private class BatteryCache {
        var percent: Int = -1
        var charging: Boolean = false
        var lastReadMonoMs: Long = 0L
    }

    internal fun computeWatchdogDelayMs(
        screenInteractive: Boolean,
        action: ShizukuTetherManager.WatchdogAction,
        hotspotUp: Boolean,
        consecutiveHealthyTicks: Int,
    ): Long = if (
        !screenInteractive &&
        action == ShizukuTetherManager.WatchdogAction.HEALTHY &&
        hotspotUp &&
        consecutiveHealthyTicks >= WATCHDOG_HEALTHY_BACKOFF_TICKS
    ) {
        WATCHDOG_SCREEN_OFF_INTERVAL_MS
    } else {
        WATCHDOG_INTERVAL_MS
    }

    internal fun shouldRefreshBatteryCache(
        lastReadMonoMs: Long,
        nowMonoMs: Long,
        cachedPercent: Int,
        ttlMs: Long = BATTERY_CACHE_TTL_MS,
    ): Boolean {
        if (cachedPercent !in 0..100 || lastReadMonoMs <= 0L || nowMonoMs < lastReadMonoMs) {
            return true
        }
        return nowMonoMs - lastReadMonoMs >= ttlMs
    }

    internal fun shouldEmitNewClientAlert(
        mac: String,
        nowMonoMs: Long,
        lastAlertByMac: MutableMap<String, Long>,
        cooldownMs: Long = NEW_CLIENT_ALERT_COOLDOWN_MS,
    ): Boolean {
        val key = mac.trim().lowercase(Locale.ROOT)
        if (key.isEmpty()) return false
        val previous = lastAlertByMac[key]
        if (previous != null && nowMonoMs >= previous && nowMonoMs - previous < cooldownMs) {
            return false
        }
        if (lastAlertByMac.size >= 64) {
            lastAlertByMac.entries.removeIf { (_, ts) ->
                nowMonoMs < ts || nowMonoMs - ts >= cooldownMs
            }
        }
        lastAlertByMac[key] = nowMonoMs
        return true
    }

    internal fun clearNewClientAlertCooldowns() {
        newClientAlertCooldownByMac.clear()
    }

    fun decideAutomationStopReason(
        nowMs: Long,
        sleepTimerEndMs: Long,
        batteryGuardPercent: Int,
        batteryPercent: Int,
        isCharging: Boolean,
        idleAutoStopMinutes: Int,
        clientCount: Int,
        zeroClientsSinceMs: Long,
        monotonicNowMs: Long = nowMs,
    ): ShizukuTetherManager.AutomationStopReason {
        if (sleepTimerEndMs > 0L && nowMs >= sleepTimerEndMs) {
            return ShizukuTetherManager.AutomationStopReason.SLEEP_TIMER
        }
        if (batteryGuardPercent > 0 && batteryPercent in 1..100 && !isCharging && batteryPercent <= batteryGuardPercent) {
            return ShizukuTetherManager.AutomationStopReason.BATTERY_LOW
        }
        if (idleAutoStopMinutes > 0 && clientCount == 0 && zeroClientsSinceMs > 0L) {
            val elapsedMs = monotonicNowMs - zeroClientsSinceMs
            if (elapsedMs >= idleAutoStopMinutes.toLong() * 60_000L) {
                return ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT
            }
        }
        return ShizukuTetherManager.AutomationStopReason.NONE
    }

    fun decideWatchdogAction(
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
        softVpnGraceLimit: Int = WATCHDOG_SOFT_VPN_GRACE_POLLS,
        transientSvcMisses: Int = 0,
        transientSvcGraceLimit: Int = 0,
    ): ShizukuTetherManager.WatchdogAction {
        if (vpnRunning && coreUp) {
            if (!svcUp) {
                if (transientSvcGraceLimit > 0 &&
                    consecutiveHealFailures == 0 &&
                    transientSvcMisses + 1 < transientSvcGraceLimit
                ) {
                    return ShizukuTetherManager.WatchdogAction.HEALTHY
                }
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
            if (!vpnStartingOrRequested && vpnGraceWaits >= softVpnGraceLimit) {
                return ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST
            }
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

    fun readBatteryPercentAndCharging(context: Context): Pair<Int, Boolean> {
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

    fun dispatchEnforcementAlerts(context: Context, result: PollEnforcementResult) {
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
        var emittedNewClientAlerts = 0
        val alertMonoNow = SystemClock.elapsedRealtime()
        for (client in result.newlyConnectedClients) {
            if (!shouldEmitNewClientAlert(client.mac, alertMonoNow, newClientAlertCooldownByMac)) {
                continue
            }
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
            if (context.postActionAlertNotification(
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
                    groupKey = HOTSPOT_NEW_CLIENT_GROUP_KEY,
                )
            ) {
                emittedNewClientAlerts++
            }
        }
        if (emittedNewClientAlerts > 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            context.postAlertGroupSummary(
                id = HOTSPOT_NEW_CLIENT_SUMMARY_ID,
                groupKey = HOTSPOT_NEW_CLIENT_GROUP_KEY,
                title = context.localizedString(
                    CommonR.string.tether_new_client_group_title,
                    "Hotspot Devices Connected",
                ),
                body = context.localizedString(
                    CommonR.string.tether_new_client_group_body,
                    "Tap to review devices connected to your VPN Wi-Fi hotspot.",
                ),
            )
        }
    }

    fun dispatchAutoStopAlert(
        appContext: Context,
        reason: ShizukuTetherManager.AutomationStopReason,
        batteryPercent: Int,
        idleAutoStopMinutes: Int,
    ) {
        val body = when (reason) {
            ShizukuTetherManager.AutomationStopReason.SLEEP_TIMER -> appContext.localizedString(
                CommonR.string.tether_autostop_timer_body,
                "Hotspot stopped automatically because the sleep timer ended.",
            )
            ShizukuTetherManager.AutomationStopReason.BATTERY_LOW -> appContext.localizedString(
                CommonR.string.tether_autostop_battery_body,
                "Hotspot stopped because phone battery dropped to %1\$d%%.",
                batteryPercent,
            )
            ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT -> appContext.localizedString(
                CommonR.string.tether_autostop_idle_body,
                "Hotspot stopped automatically after %1\$d minutes with no connected devices.",
                idleAutoStopMinutes,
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
    }

    internal interface LoopHost {
        val binder: ShizukuTetherBinder
        fun isSessionActive(): Boolean
        fun isInVpnRestartGrace(): Boolean
        fun isStrictKillSwitch(context: Context): Boolean
        fun recordPolledClients(clients: List<Map<String, String>>, hotspotUp: Boolean)
        fun applyEnforcement(context: Context, svc: ITetherService, result: PollEnforcementResult)
        fun tryReattachHelperOnly(appContext: Context): Boolean
        fun tryHealTether(appContext: Context): Boolean
        fun stopForAutomation(appContext: Context)
        fun stopForApClosed(appContext: Context)
        fun stopForVpnLost(appContext: Context, vpnRunning: Boolean, svcUp: Boolean)
    }

    internal fun isHelperBinderAlive(service: ITetherService?): Boolean =
        runCatching { service?.asBinder()?.pingBinder() == true }.getOrDefault(false)

    fun launchLoop(
        scope: CoroutineScope,
        appContext: Context,
        host: LoopHost,
    ): Job = scope.launch {
        var hotspotSeenUp = false
        var consecutiveApDown = 0
        var startupPolls = 0
        var consecutiveHealFailures = 0
        var consecutiveSvcTransientMisses = 0
        var vpnGraceWaits = 0
        var zeroClientsSinceMs = 0L
        var consecutiveHealthyTicks = 0
        var nextDelayMs = WATCHDOG_INTERVAL_MS
        val batteryCache = BatteryCache()
        while (isActive && host.isSessionActive()) {
            delay(nextDelayMs)
            if (!host.isSessionActive()) break
            val coreUp = Core.isTetherTunRunning()
            val svc = host.binder.service ?: AdbHelperRegistry.live()?.also {
                host.binder.service = it
                host.binder.isAdbBound = true
            }
            val binderUp = isHelperBinderAlive(svc)
            val svcUp = binderUp && svc != null && runCatching { svc.isTetheringActive }.getOrDefault(false)
            val hotspotUp = svcUp && runCatching { svc.isWifiHotspotActive }.getOrDefault(false)
            val vpnRunning = ServiceState.isVpnRunning && !com.follow.clash.service.VpnService.isStandbyActive
            val vpnStartingOrRequested = !vpnRunning && (
                host.isInVpnRestartGrace() ||
                    ServiceState.runState.value == RunState.STARTING ||
                    (ServiceState.isRunRequested && !ServiceState.isRunning)
                )
            val strictKillSwitch = host.isStrictKillSwitch(appContext) && !host.isInVpnRestartGrace()

            val action = decideWatchdogAction(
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
                transientSvcMisses = consecutiveSvcTransientMisses,
                transientSvcGraceLimit = if (binderUp) WATCHDOG_SVC_TRANSIENT_GRACE else 0,
            )
            when (action) {
                ShizukuTetherManager.WatchdogAction.HEALTHY -> {
                    vpnGraceWaits = 0
                    if (!svcUp) {
                        consecutiveHealthyTicks = 0
                        consecutiveSvcTransientMisses++
                    } else if (hotspotUp) {
                        consecutiveHealFailures = 0
                        consecutiveSvcTransientMisses = 0
                        hotspotSeenUp = true
                        consecutiveApDown = 0
                        consecutiveHealthyTicks =
                            (consecutiveHealthyTicks + 1).coerceAtMost(WATCHDOG_HEALTHY_BACKOFF_TICKS)
                        val nowWallMs = System.currentTimeMillis()
                        val nowMonoMs = SystemClock.elapsedRealtime()
                        host.binder.refreshAppWakeLockIfNeeded(nowMonoMs)
                        val clients = ShizukuTetherStatusAndDiag.parseConnectedClientsJson(
                            runCatching { svc.connectedClientsJson }.getOrNull(),
                        )
                        host.recordPolledClients(clients, hotspotUp = true)
                        val trafficJson = runCatching { svc.clientTrafficStatsJson }.getOrNull()
                        val enforcement = HotspotClientStore.recordPoll(appContext, clients, trafficJson)
                        host.applyEnforcement(appContext, svc, enforcement)
                        LiveTelemetry.updateHotspot(true, clients.size)

                        zeroClientsSinceMs = if (clients.isEmpty()) {
                            if (zeroClientsSinceMs == 0L) nowMonoMs else zeroClientsSinceMs
                        } else {
                            0L
                        }
                        if (evaluateAndStopForAutomation(
                                appContext = appContext,
                                host = host,
                                nowWallMs = nowWallMs,
                                nowMonoMs = nowMonoMs,
                                evaluateIdleTimeout = true,
                                clientCount = clients.size,
                                zeroClientsSinceMs = zeroClientsSinceMs,
                                batteryCache = batteryCache,
                            )
                        ) {
                            break
                        }
                    } else if (hotspotSeenUp) {
                        consecutiveHealFailures = 0
                        consecutiveSvcTransientMisses = 0
                        consecutiveHealthyTicks = 0
                        consecutiveApDown++
                    } else {
                        consecutiveHealFailures = 0
                        consecutiveSvcTransientMisses = 0
                        consecutiveHealthyTicks = 0
                        startupPolls++
                    }
                }

                ShizukuTetherManager.WatchdogAction.REATTACH_HELPER -> {
                    consecutiveHealthyTicks = 0
                    consecutiveSvcTransientMisses = 0
                    if (host.tryReattachHelperOnly(appContext)) {
                        consecutiveHealFailures = 0
                        vpnGraceWaits = 0
                    } else {
                        consecutiveHealFailures++
                        vpnGraceWaits = 0
                        if (!binderUp && host.tryHealTether(appContext)) {
                            consecutiveHealFailures = 0
                            consecutiveApDown = 0
                        }
                    }
                }

                ShizukuTetherManager.WatchdogAction.GRACE_WAIT -> {
                    consecutiveHealthyTicks = 0
                    vpnGraceWaits++
                    if (svcUp && hotspotSeenUp) {
                        if (hotspotUp) consecutiveApDown = 0 else consecutiveApDown++
                    }
                    if (evaluateAndStopForAutomation(
                            appContext = appContext,
                            host = host,
                            nowWallMs = System.currentTimeMillis(),
                            nowMonoMs = SystemClock.elapsedRealtime(),
                            evaluateIdleTimeout = false,
                            clientCount = 0,
                            zeroClientsSinceMs = 0L,
                            batteryCache = batteryCache,
                        )
                    ) {
                        break
                    }
                    if (!strictKillSwitch && vpnRunning && !coreUp && vpnGraceWaits % 3 == 0) {
                        if (host.tryHealTether(appContext)) {
                            consecutiveHealFailures = 0
                            consecutiveApDown = 0
                            vpnGraceWaits = 0
                        }
                    }
                }

                ShizukuTetherManager.WatchdogAction.HEAL -> {
                    consecutiveHealthyTicks = 0
                    consecutiveHealFailures++
                    vpnGraceWaits = 0
                    if (host.tryHealTether(appContext)) {
                        consecutiveHealFailures = 0
                        consecutiveApDown = 0
                    }
                }

                ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED -> {
                    GlobalState.log("Tether watchdog observed hotspot off while VPN stayed active")
                    host.stopForApClosed(appContext)
                    break
                }

                ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST -> {
                    GlobalState.log(
                        "Tether watchdog triggered teardown (core=$coreUp svc=$svcUp ap=$hotspotUp vpn=$vpnRunning)",
                    )
                    host.stopForVpnLost(appContext, vpnRunning, svcUp)
                    break
                }
            }
            val screenOn = runCatching {
                (appContext.getSystemService(Context.POWER_SERVICE) as? PowerManager)?.isInteractive
            }.getOrNull() ?: true
            nextDelayMs = computeWatchdogDelayMs(
                screenInteractive = screenOn,
                action = action,
                hotspotUp = hotspotUp,
                consecutiveHealthyTicks = consecutiveHealthyTicks,
            )
        }
    }

    private fun evaluateAndStopForAutomation(
        appContext: Context,
        host: LoopHost,
        nowWallMs: Long,
        nowMonoMs: Long,
        evaluateIdleTimeout: Boolean,
        clientCount: Int,
        zeroClientsSinceMs: Long,
        batteryCache: BatteryCache,
    ): Boolean {
        val autoCfg = HotspotClientStore.getAutomationConfig(appContext)
        val (batPct, charging) = if (autoCfg.batteryGuardPercent > 0) {
            if (shouldRefreshBatteryCache(batteryCache.lastReadMonoMs, nowMonoMs, batteryCache.percent)) {
                val (freshPct, freshCharging) = readBatteryPercentAndCharging(appContext)
                batteryCache.percent = freshPct
                batteryCache.charging = freshCharging
                batteryCache.lastReadMonoMs = nowMonoMs
            }
            batteryCache.percent to batteryCache.charging
        } else {
            -1 to false
        }
        val effectiveIdleMinutes = if (evaluateIdleTimeout) autoCfg.idleAutoStopMinutes else 0
        val autoStopReason = decideAutomationStopReason(
            nowMs = nowWallMs,
            sleepTimerEndMs = autoCfg.sleepTimerEndMs,
            batteryGuardPercent = autoCfg.batteryGuardPercent,
            batteryPercent = batPct,
            isCharging = charging,
            idleAutoStopMinutes = effectiveIdleMinutes,
            clientCount = clientCount,
            zeroClientsSinceMs = zeroClientsSinceMs,
            monotonicNowMs = nowMonoMs,
        )
        if (autoStopReason == ShizukuTetherManager.AutomationStopReason.NONE) return false
        GlobalState.log("Hotspot automation stopped session: $autoStopReason")
        host.stopForAutomation(appContext)
        dispatchAutoStopAlert(appContext, autoStopReason, batPct, autoCfg.idleAutoStopMinutes)
        return true
    }
}
