package com.follow.clash.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Build
import android.os.SystemClock
import com.follow.clash.RunState
import com.follow.clash.ServiceState
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postAlertNotification
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

object VpnWidgetController {
    private val lock = Any()

    @Volatile
    private var started = false

    @Volatile
    private var lastSpeedRefreshElapsedMs = 0L

    fun launch() {
        start(GlobalState.application)
    }

    fun start(context: Context) {
        val ctx = context.applicationContext
        synchronized(lock) {
            if (started) return
            started = true
        }
        GlobalState.launch {
            ServiceState.runState.collectLatest { state ->
                if (VpnWidgetProvider.hasWidgets(ctx)) {
                    VpnWidgetProvider.updateAll(ctx)
                }
                if (state == RunState.STARTED) {
                    maybeDispatchExpiryAlert(ctx)
                }
            }
        }
        GlobalState.launch {
            LiveTelemetry.speedText.collectLatest {
                if (!VpnWidgetProvider.hasWidgets(ctx)) return@collectLatest
                val now = SystemClock.elapsedRealtime()
                val remaining = SPEED_REFRESH_MIN_INTERVAL_MS - (now - lastSpeedRefreshElapsedMs)
                if (remaining > 0L) {
                    delay(remaining)
                }
                lastSpeedRefreshElapsedMs = SystemClock.elapsedRealtime()
                refreshNow(ctx)
            }
        }
        GlobalState.launch {
            LiveTelemetry.hotspotActive.collectLatest {
                refreshNow(ctx)
            }
        }
        GlobalState.launch {
            LiveTelemetry.hotspotClientCount.collectLatest {
                refreshNow(ctx)
            }
        }
    }

    fun refreshNow(context: Context) {
        val ctx = context.applicationContext
        if (VpnWidgetProvider.hasWidgets(ctx)) {
            VpnWidgetProvider.updateAll(ctx)
        }
    }

    fun updateSnapshot(context: Context, snapshot: VpnWidgetSnapshot) {
        val ctx = context.applicationContext
        VpnWidgetStore.save(ctx, snapshot)
        if (VpnWidgetProvider.hasWidgets(ctx)) {
            VpnWidgetProvider.updateAll(ctx)
        }
        maybeDispatchExpiryAlert(ctx)
    }

    fun canPinWidget(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(context) ?: return false
        return manager.isRequestPinAppWidgetSupported
    }

    fun pinWidget(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(context) ?: return false
        if (!manager.isRequestPinAppWidgetSupported) return false
        return runCatching {
            manager.requestPinAppWidget(
                VpnWidgetProvider.componentName(context),
                null,
                null,
            )
        }.getOrDefault(false)
    }

    private fun maybeDispatchExpiryAlert(context: Context) {
        val decision = VpnWidgetStore.pendingExpiryAlert(context) ?: return
        val snapshot = VpnWidgetStore.load(context)
        val profileTitle = snapshot.profileName.ifBlank {
            context.localizedString(CommonR.string.app_name, "FlClash")
        }
        val title = context.localizedString(
            CommonR.string.widget_expiry_alert_title,
            "%1\$s",
            profileTitle,
        )
        val body = when (decision.urgency) {
            ExpiryUrgency.EXPIRED ->
                context.localizedString(
                    CommonR.string.widget_expiry_alert_expired_body,
                    "Subscription expired",
                )
            ExpiryUrgency.HOURS ->
                context.localizedString(
                    CommonR.string.widget_expiry_alert_hours_body,
                    "Expires in %1\$dh",
                    decision.value,
                )
            ExpiryUrgency.DAYS ->
                context.localizedString(
                    CommonR.string.widget_expiry_alert_days_body,
                    "Expires in %1\$dd",
                    decision.value,
                )
            ExpiryUrgency.NONE -> return
        }
        if (context.postAlertNotification(NOTIFICATION_ID_EXPIRY, title, body)) {
            VpnWidgetStore.markExpiryAlertDispatched(context, decision.bucketKey)
        }
    }

    private const val NOTIFICATION_ID_EXPIRY = 2101
    private const val SPEED_REFRESH_MIN_INTERVAL_MS = 6_000L
}
