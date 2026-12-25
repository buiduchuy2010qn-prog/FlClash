package com.follow.clash.service.modules

import android.app.Notification.FOREGROUND_SERVICE_IMMEDIATE
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.Service.STOP_FOREGROUND_REMOVE
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.content.getSystemService
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.QuickAction
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.ensureNotificationChannel
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.common.quickIntent
import com.follow.clash.common.receiveBroadcastFlow
import com.follow.clash.common.startForeground
import com.follow.clash.common.toPendingIntent
import com.follow.clash.service.R
import com.follow.clash.service.ServiceConfig
import com.follow.clash.service.idleSpeedText
import com.follow.clash.service.models.NotificationParams
import com.follow.clash.service.speedTexts
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.onStart
import kotlinx.coroutines.launch

private data class ExtendedNotificationParams(
    val title: String,
    val stopText: String,
    val showStopAction: Boolean,
    val speedText: String,
    val hotspotActive: Boolean,
    val hotspotClients: Int,
)

internal data class NotificationStructuralState(
    val title: String,
    val stopText: String,
    val showStopAction: Boolean,
    val hotspotActive: Boolean,
    val hotspotClients: Int,
    val hotspotNeedsActivity: Boolean,
)

internal data class NotificationActionSignature(
    val fastestLabel: String,
    val hotspotLabel: String,
    val hotspotNeedsActivity: Boolean,
    val showStopAction: Boolean,
    val stopText: String,
)

internal object NotificationUpdatePolicy {
    const val SPEED_UPDATE_MIN_INTERVAL_MS = 2_000L

    fun shouldPost(
        foregroundStarted: Boolean,
        previousState: NotificationStructuralState?,
        currentState: NotificationStructuralState,
        lastNotifyElapsedMs: Long,
        nowElapsedMs: Long,
        minSpeedIntervalMs: Long = SPEED_UPDATE_MIN_INTERVAL_MS,
    ): Boolean {
        if (!foregroundStarted || previousState != currentState) {
            return true
        }
        if (nowElapsedMs < lastNotifyElapsedMs) {
            return true
        }
        return nowElapsedMs - lastNotifyElapsedMs >= minSpeedIntervalMs
    }
}

private fun NotificationParams.extended(
    speedText: String,
    hotspotActive: Boolean,
    hotspotClients: Int,
) = ExtendedNotificationParams(
    title = title,
    stopText = stopText,
    showStopAction = showStopAction,
    speedText = speedText,
    hotspotActive = hotspotActive,
    hotspotClients = hotspotClients,
)

@OptIn(ExperimentalCoroutinesApi::class)
internal class NotificationModule(
    private val service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    @Volatile
    private var foregroundStarted = false

    @Volatile
    private var stopped = false

    private val notificationLock = Any()
    private var lastStructuralState: NotificationStructuralState? = null
    private var lastActionSignature: NotificationActionSignature? = null
    private var lastNotifyElapsedMs: Long = 0L

    private val notificationManager by lazy {
        service.getSystemService<NotificationManager>()
    }

    override fun start() {
        stopped = false
        service.ensureNotificationChannel()
        update(
            ServiceConfig.notificationParams.value.extended(
                speedText = idleSpeedText,
                hotspotActive = LiveTelemetry.hotspotActive.value,
                hotspotClients = LiveTelemetry.hotspotClientCount.value,
            ),
        )
        scope.launch {
            // Some ROMs, vivo's among them, drop updates posted behind the
            // keyguard, so unlocking restarts the loop to post once more.
            // SystemUI, an app, sends USER_PRESENT, which a receiver that is
            // not exported never gets; all three actions are protected.
            service.receiveBroadcastFlow(exported = true) {
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_USER_PRESENT)
            }.map { intent ->
                intent.action != Intent.ACTION_SCREEN_OFF
            }.onStart {
                emit(isScreenOn())
            }.collectLatest { screenOn ->
                if (!screenOn) return@collectLatest
                val params = ServiceConfig.notificationParams
                combine(
                    params.map { it.onlyStatisticsProxy }
                        .distinctUntilChanged()
                        .flatMapLatest(::speedTexts),
                    params,
                    LiveTelemetry.hotspotActive,
                    LiveTelemetry.hotspotClientCount,
                ) { speedText, current, hotspotActive, hotspotClients ->
                    current.extended(speedText, hotspotActive, hotspotClients)
                }.distinctUntilChanged()
                    .collect(::update)
            }
        }
    }

    private fun isScreenOn() =
        service.getSystemService<PowerManager>()?.isInteractive ?: true

    private val notificationBuilder: NotificationCompat.Builder by lazy {
        val intent = Intent().setComponent(Components.mainActivity)

        NotificationCompat.Builder(
            service,
            GlobalState.NOTIFICATION_CHANNEL,
        ).apply {
            setSmallIcon(R.drawable.ic_service)
            setContentTitle("FlClash")
            setContentIntent(intent.toPendingIntent)
            setPriority(NotificationCompat.PRIORITY_LOW)
            setCategory(NotificationCompat.CATEGORY_SERVICE)
            setOngoing(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                foregroundServiceBehavior = FOREGROUND_SERVICE_IMMEDIATE
            }
            setShowWhen(true)
            setOnlyAlertOnce(true)
        }
    }

    private val stopIntent by lazy { QuickAction.STOP.quickIntent.toPendingIntent }

    private val switchFastestIntent by lazy {
        PendingIntent.getBroadcast(
            service,
            1,
            Intent(Components.ACTION_SWITCH_FASTEST).setPackage(service.packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private val hotspotIntent by lazy {
        PendingIntent.getBroadcast(
            service,
            3,
            Intent(Components.ACTION_TOGGLE_HOTSPOT_BG).setComponent(Components.hotspotActionReceiver),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private val hotspotActivityIntent by lazy {
        val quick = QuickActionAuth.attach(
            service,
            Components.quickActionActivity.intent.apply {
                action = Components.ACTION_TOGGLE_HOTSPOT
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
            },
        )
        PendingIntent.getActivity(
            service,
            4,
            quick,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun update(params: ExtendedNotificationParams) {
        synchronized(notificationLock) {
            if (stopped) return
            LiveTelemetry.updateSpeedText(params.speedText)
            val hotspotNeedsActivity = !params.hotspotActive && VpnService.prepare(service) != null
            val structuralState = NotificationStructuralState(
                title = params.title,
                stopText = params.stopText,
                showStopAction = params.showStopAction,
                hotspotActive = params.hotspotActive,
                hotspotClients = params.hotspotClients,
                hotspotNeedsActivity = hotspotNeedsActivity,
            )
            val nowElapsedMs = SystemClock.elapsedRealtime()
            if (!NotificationUpdatePolicy.shouldPost(
                    foregroundStarted = foregroundStarted,
                    previousState = lastStructuralState,
                    currentState = structuralState,
                    lastNotifyElapsedMs = lastNotifyElapsedMs,
                    nowElapsedMs = nowElapsedMs,
                )
            ) {
                return
            }
            val displayText = if (params.hotspotActive) {
                val prefix = service.localizedString(
                    CommonR.string.hotspot_status_prefix,
                    "Hotspot: %1\$d",
                    params.hotspotClients,
                )
                if (params.speedText.isNotBlank()) "$prefix · ${params.speedText}" else prefix
            } else {
                params.speedText
            }
            val fastestLabel = service.localizedString(
                CommonR.string.notification_switch_fastest,
                "Fastest",
            )
            val hotspotLabel = if (params.hotspotActive) {
                service.localizedString(CommonR.string.hotspot_action_stop, "Stop Hotspot")
            } else {
                service.localizedString(CommonR.string.hotspot_action_start, "Hotspot")
            }
            val effectiveHotspotIntent = if (hotspotNeedsActivity) {
                hotspotActivityIntent
            } else {
                hotspotIntent
            }
            val actionSignature = NotificationActionSignature(
                fastestLabel = fastestLabel,
                hotspotLabel = hotspotLabel,
                hotspotNeedsActivity = hotspotNeedsActivity,
                showStopAction = params.showStopAction,
                stopText = params.stopText,
            )
            val notification = with(notificationBuilder) {
                setContentTitle(params.title)
                setContentText(displayText)
                if (actionSignature != lastActionSignature) {
                    clearActions()
                    addAction(0, fastestLabel, switchFastestIntent)
                    addAction(0, hotspotLabel, effectiveHotspotIntent)
                    if (params.showStopAction) {
                        addAction(0, params.stopText, stopIntent)
                    }
                    lastActionSignature = actionSignature
                }
                build()
            }
            if (stopped) return
            if (!foregroundStarted) {
                val promoted = runCatching {
                    service.startForeground(notification)
                }.onFailure { error ->
                    GlobalState.log("NotificationModule startForeground failed: $error")
                }.isSuccess
                if (!promoted) {
                    return
                }
                foregroundStarted = true
            } else {
                runCatching {
                    notificationManager?.notify(GlobalState.NOTIFICATION_ID, notification)
                }
            }
            lastStructuralState = structuralState
            lastNotifyElapsedMs = nowElapsedMs
        }
    }

    override fun stop() {
        synchronized(notificationLock) {
            stopped = true
            foregroundStarted = false
            lastStructuralState = null
            lastActionSignature = null
            lastNotifyElapsedMs = 0L
            LiveTelemetry.resetSpeedText()
            service.stopForeground(STOP_FOREGROUND_REMOVE)
            runCatching {
                notificationManager?.cancel(GlobalState.NOTIFICATION_ID)
            }
        }
    }
}
