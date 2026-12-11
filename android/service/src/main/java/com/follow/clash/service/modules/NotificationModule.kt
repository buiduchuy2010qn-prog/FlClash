package com.follow.clash.service.modules

import android.app.NotificationManager
import android.app.Service
import android.app.Service.STOP_FOREGROUND_REMOVE
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.getSystemService
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.QuickAction
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.ensureNotificationChannel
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
    val contentText: String,
    val hotspotActive: Boolean,
    val hotspotClients: Int,
)

private fun NotificationParams.extended(
    speedText: String,
    hotspotActive: Boolean,
    hotspotClients: Int,
) = ExtendedNotificationParams(
    title = title,
    stopText = stopText,
    showStopAction = showStopAction,
    contentText = speedText,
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

    private val notificationManager by lazy {
        service.getSystemService<NotificationManager>()
    }

    override fun start() {
        service.ensureNotificationChannel()
        update(
            ServiceConfig.notificationParams.value.extended(
                idleSpeedText,
                LiveTelemetry.hotspotActive.value,
                LiveTelemetry.hotspotClientCount.value,
            ),
        )
        scope.launch {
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
                foregroundServiceBehavior = NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE
            }
            setShowWhen(true)
            setOnlyAlertOnce(true)
        }
    }

    private val stopIntent by lazy { QuickAction.STOP.quickIntent.toPendingIntent }

    private val switchFastestIntent by lazy {
        android.app.PendingIntent.getBroadcast(
            service,
            1,
            Intent(Components.ACTION_SWITCH_FASTEST).setPackage(service.packageName),
            android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private val hotspotIntent by lazy {
        android.app.PendingIntent.getBroadcast(
            service,
            3,
            Intent(Components.ACTION_TOGGLE_HOTSPOT_BG).setComponent(Components.hotspotActionReceiver),
            android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun update(params: ExtendedNotificationParams) {
        LiveTelemetry.updateSpeedText(params.contentText)
        val displayText = if (params.hotspotActive) {
            val prefix = service.localizedString(
                CommonR.string.hotspot_status_prefix,
                "Hotspot: %1\$d",
                params.hotspotClients,
            )
            if (params.contentText.isNotBlank()) "$prefix · ${params.contentText}" else prefix
        } else {
            params.contentText
        }
        val hotspotLabel = if (params.hotspotActive) {
            service.localizedString(CommonR.string.hotspot_action_stop, "Stop Hotspot")
        } else {
            service.localizedString(CommonR.string.hotspot_action_start, "Hotspot")
        }
        val notification = with(notificationBuilder) {
            setContentTitle(params.title)
            setContentText(displayText)
            clearActions()
            addAction(
                0,
                service.localizedString(CommonR.string.notification_switch_fastest, "Fastest"),
                switchFastestIntent,
            )
            addAction(0, hotspotLabel, hotspotIntent)
            if (params.showStopAction) {
                addAction(0, params.stopText, stopIntent)
            }
            build()
        }
        if (!foregroundStarted) {
            service.startForeground(notification)
            foregroundStarted = true
        } else {
            runCatching {
                notificationManager?.notify(GlobalState.NOTIFICATION_ID, notification)
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun stop() {
        foregroundStarted = false
        LiveTelemetry.resetSpeedText()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            service.stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            service.stopForeground(true)
        }
    }
}
