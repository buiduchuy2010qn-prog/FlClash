package com.follow.clash.service.modules

import android.app.Notification.FOREGROUND_SERVICE_IMMEDIATE
import android.app.NotificationManager
import android.app.PendingIntent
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
import com.follow.clash.service.SpeedTextReader
import com.follow.clash.service.models.NotificationParams
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flow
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

internal class NotificationModule(
    private val service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    @Volatile
    private var foregroundStarted = false

    private val notificationManager by lazy {
        service.getSystemService<NotificationManager>()
    }

    private val speedTexts = SpeedTextReader()

    private fun NotificationParams.toExtended(
        hotspotActive: Boolean,
        hotspotClients: Int,
    ): ExtendedNotificationParams = ExtendedNotificationParams(
        title = title,
        stopText = stopText,
        showStopAction = showStopAction,
        speedText = speedTexts.read(onlyStatisticsProxy),
        hotspotActive = hotspotActive,
        hotspotClients = hotspotClients,
    )

    override fun start() {
        service.ensureNotificationChannel()
        update(
            ServiceConfig.notificationParams.value.toExtended(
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
                combine(
                    flow {
                        emit(Unit)
                        while (true) {
                            delay(2_500)
                            emit(Unit)
                        }
                    },
                    ServiceConfig.notificationParams,
                    LiveTelemetry.hotspotActive,
                    LiveTelemetry.hotspotClientCount,
                ) { _, params, hotspotActive, hotspotClients ->
                    params.toExtended(hotspotActive, hotspotClients)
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
            Intent("${service.packageName}.action.SWITCH_FASTEST").setPackage(service.packageName),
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

    private fun update(params: ExtendedNotificationParams) {
        LiveTelemetry.updateSpeed(params.speedText)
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
        LiveTelemetry.clear()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            service.stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            service.stopForeground(true)
        }
    }
}
