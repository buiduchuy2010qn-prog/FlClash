package com.follow.clash.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.HotspotTileService
import com.follow.clash.R
import com.follow.clash.RunState
import com.follow.clash.ServiceState
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.QuickAction
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.common.quickIntent
import com.follow.clash.plugins.AppPlugin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class VpnWidgetProvider : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        pinnedWidgetsKnown = true
    }

    override fun onDisabled(context: Context) {
        pinnedWidgetsKnown = false
        super.onDisabled(context)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        if (appWidgetIds.isEmpty()) return
        pinnedWidgetsKnown = true
        val appCtx = context.applicationContext
        val pendingResult = goAsync()
        GlobalState.launch(Dispatchers.IO) {
            try {
                updateWidgets(appCtx, appWidgetManager, appWidgetIds)
            } finally {
                runCatching { pendingResult.finish() }
            }
        }
    }

    companion object {
        @Volatile
        private var pinnedWidgetsKnown: Boolean? = null

        fun componentName(context: Context): ComponentName =
            ComponentName(context, VpnWidgetProvider::class.java)

        fun hasWidgets(context: Context): Boolean {
            pinnedWidgetsKnown?.let { return it }
            val manager = AppWidgetManager.getInstance(context) ?: return false
            return manager.getAppWidgetIds(componentName(context)).isNotEmpty().also {
                pinnedWidgetsKnown = it
            }
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(componentName(context))
            pinnedWidgetsKnown = ids.isNotEmpty()
            if (ids.isEmpty()) return
            updateWidgets(context, manager, ids)
        }

        private fun updateWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
        ) {
            val runState = ServiceState.runState.value
            val snapshot = VpnWidgetStore.load(context)
            val liveSpeed = LiveTelemetry.speedText.value
            val hotspotActive = LiveTelemetry.hotspotActive.value
            val hotspotClients = LiveTelemetry.hotspotClientCount.value
            val nowMs = System.currentTimeMillis()
            val (hasBankPerm, bankHidden) = DeveloperPrivacyManager.readWidgetBankState(context)

            for (appWidgetId in appWidgetIds) {
                val views = buildRemoteViews(
                    context = context,
                    runState = runState,
                    snapshot = snapshot,
                    liveSpeed = liveSpeed,
                    hotspotActive = hotspotActive,
                    hotspotClients = hotspotClients,
                    nowMs = nowMs,
                    hasBankPerm = hasBankPerm,
                    bankHidden = bankHidden,
                )
                appWidgetManager.updateAppWidget(appWidgetId, views)
            }
        }

        private fun buildRemoteViews(
            context: Context,
            runState: RunState,
            snapshot: VpnWidgetSnapshot,
            liveSpeed: String,
            hotspotActive: Boolean,
            hotspotClients: Int,
            nowMs: Long,
            hasBankPerm: Boolean,
            bankHidden: Boolean,
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_vpn_control)

            val launchIntent = Components.mainActivity.intent.apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val openAppPi = PendingIntent.getActivity(
                context,
                100,
                launchIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openAppPi)

            val togglePi = PendingIntent.getActivity(
                context,
                101,
                QuickAction.TOGGLE.quickIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            views.setOnClickPendingIntent(R.id.widget_power_btn, togglePi)

            val fastestPi = if (runState == RunState.STARTED || AppPlugin.hasAttachedEngine) {
                val fastestIntent = Intent(Components.ACTION_SWITCH_FASTEST)
                    .setPackage(context.packageName)
                PendingIntent.getBroadcast(
                    context,
                    102,
                    fastestIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            } else {
                openAppPi
            }
            views.setOnClickPendingIntent(R.id.widget_fastest_btn, fastestPi)

            // Always launch QuickActionActivity when starting hotspot from the widget so
            // Android 10-16 BAL never blocks a VPN permission prompt if consent was revoked
            // while stopped. Stopping an active hotspot runs silently via broadcast.
            val hotspotPi = if (!hotspotActive) {
                val quickHotspotIntent = QuickActionAuth.attach(
                    context,
                    Components.quickActionActivity.intent.apply {
                        this.action = "${context.packageName}${HotspotTileService.ACTION_SUFFIX}"
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
                    },
                )
                PendingIntent.getActivity(
                    context,
                    103,
                    quickHotspotIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            } else {
                val hotspotIntent = Intent(Components.ACTION_TOGGLE_HOTSPOT_BG)
                    .setComponent(Components.hotspotActionReceiver)
                PendingIntent.getBroadcast(
                    context,
                    103,
                    hotspotIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            }
            views.setOnClickPendingIntent(R.id.widget_hotspot_btn, hotspotPi)
            if (hotspotActive) {
                views.setInt(R.id.widget_hotspot_btn, "setBackgroundResource", R.drawable.widget_btn_on)
                views.setTextColor(
                    R.id.widget_hotspot_btn,
                    ContextCompat.getColor(context, R.color.widget_btn_text),
                )
                views.setTextViewText(
                    R.id.widget_hotspot_btn,
                    context.localizedString(CommonR.string.widget_hotspot_on, "Wi-Fi · %1\$d", hotspotClients),
                )
            } else {
                views.setInt(R.id.widget_hotspot_btn, "setBackgroundResource", R.drawable.widget_btn_secondary)
                views.setTextColor(
                    R.id.widget_hotspot_btn,
                    ContextCompat.getColor(context, R.color.widget_text_primary),
                )
                views.setTextViewText(
                    R.id.widget_hotspot_btn,
                    context.localizedString(CommonR.string.widget_hotspot_off, "Hotspot"),
                )
            }

            if (hasBankPerm) {
                val bankIntent = Intent(Components.ACTION_TOGGLE_BANK_PRIVACY)
                    .setComponent(Components.bankPrivacyActionReceiver)
                val bankPi = PendingIntent.getBroadcast(
                    context,
                    104,
                    bankIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
                views.setViewVisibility(R.id.widget_bank_btn, View.VISIBLE)
                views.setOnClickPendingIntent(R.id.widget_bank_btn, bankPi)
                if (bankHidden) {
                    views.setInt(R.id.widget_bank_btn, "setBackgroundResource", R.drawable.widget_btn_on)
                    views.setTextColor(
                        R.id.widget_bank_btn,
                        ContextCompat.getColor(context, R.color.widget_btn_text),
                    )
                    views.setTextViewText(
                        R.id.widget_bank_btn,
                        context.localizedString(CommonR.string.widget_bank_on, "Bank ✓"),
                    )
                } else {
                    views.setInt(R.id.widget_bank_btn, "setBackgroundResource", R.drawable.widget_btn_secondary)
                    views.setTextColor(
                        R.id.widget_bank_btn,
                        ContextCompat.getColor(context, R.color.widget_text_primary),
                    )
                    views.setTextViewText(
                        R.id.widget_bank_btn,
                        context.localizedString(CommonR.string.widget_bank_off, "Bank"),
                    )
                }
            } else {
                views.setViewVisibility(R.id.widget_bank_btn, View.GONE)
            }

            when (runState) {
                RunState.STARTED -> {
                    views.setImageViewResource(R.id.widget_status_dot, R.drawable.widget_dot_connected)
                    views.setTextViewText(
                        R.id.widget_status_text,
                        context.localizedString(CommonR.string.widget_status_connected, "Connected"),
                    )
                    views.setTextColor(
                        R.id.widget_status_text,
                        ContextCompat.getColor(context, R.color.widget_connected),
                    )
                    views.setInt(R.id.widget_power_btn, "setBackgroundResource", R.drawable.widget_btn_on)
                    views.setViewVisibility(R.id.widget_fastest_btn, View.VISIBLE)
                }

                RunState.STARTING, RunState.STOPPING -> {
                    views.setImageViewResource(R.id.widget_status_dot, R.drawable.widget_dot_connecting)
                    views.setTextViewText(
                        R.id.widget_status_text,
                        context.localizedString(CommonR.string.widget_status_connecting, "Connecting"),
                    )
                    views.setTextColor(
                        R.id.widget_status_text,
                        ContextCompat.getColor(context, R.color.widget_caution),
                    )
                    views.setInt(R.id.widget_power_btn, "setBackgroundResource", R.drawable.widget_btn_on)
                    views.setViewVisibility(R.id.widget_fastest_btn, View.GONE)
                }

                RunState.STOPPED -> {
                    views.setImageViewResource(R.id.widget_status_dot, R.drawable.widget_dot_stopped)
                    views.setTextViewText(
                        R.id.widget_status_text,
                        context.localizedString(CommonR.string.widget_status_stopped, "Stopped"),
                    )
                    views.setTextColor(
                        R.id.widget_status_text,
                        ContextCompat.getColor(context, R.color.widget_text_secondary),
                    )
                    views.setInt(R.id.widget_power_btn, "setBackgroundResource", R.drawable.widget_btn_off)
                    views.setViewVisibility(R.id.widget_fastest_btn, View.GONE)
                }
            }

            when (snapshot.securityLevel) {
                "danger" -> {
                    views.setInt(R.id.widget_shield_badge, "setBackgroundResource", R.drawable.widget_badge_danger)
                    views.setTextViewText(
                        R.id.widget_shield_badge,
                        context.localizedString(CommonR.string.widget_shield_danger, "Risk"),
                    )
                    views.setTextColor(
                        R.id.widget_shield_badge,
                        ContextCompat.getColor(context, R.color.widget_danger),
                    )
                }

                "caution" -> {
                    views.setInt(R.id.widget_shield_badge, "setBackgroundResource", R.drawable.widget_badge_caution)
                    views.setTextViewText(
                        R.id.widget_shield_badge,
                        context.localizedString(CommonR.string.widget_shield_caution, "Caution"),
                    )
                    views.setTextColor(
                        R.id.widget_shield_badge,
                        ContextCompat.getColor(context, R.color.widget_caution),
                    )
                }

                else -> {
                    views.setInt(R.id.widget_shield_badge, "setBackgroundResource", R.drawable.widget_badge_safe)
                    views.setTextViewText(
                        R.id.widget_shield_badge,
                        context.localizedString(CommonR.string.widget_shield_safe, "Safe"),
                    )
                    views.setTextColor(
                        R.id.widget_shield_badge,
                        ContextCompat.getColor(context, R.color.widget_connected),
                    )
                }
            }

            val modeTags = buildList {
                if (snapshot.optimize4gPreset) {
                    add("4G 0đ")
                } else if (snapshot.speedBoost) {
                    add("Speed")
                }
                if (snapshot.autoDecoySni) {
                    add("Decoy")
                }
            }
            if (modeTags.isNotEmpty()) {
                views.setTextViewText(R.id.widget_speed_badge, modeTags.joinToString(" · "))
                views.setViewVisibility(R.id.widget_speed_badge, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_speed_badge, View.GONE)
            }

            val profileLabel = snapshot.profileName.ifBlank {
                context.localizedString(CommonR.string.widget_no_profile, "No profile")
            }
            views.setTextViewText(R.id.widget_profile_name, profileLabel)

            val nodeLabel = when {
                snapshot.activeNode.isBlank() ->
                    context.localizedString(CommonR.string.widget_no_node, "No active node")
                snapshot.activeDelayMs != null && snapshot.activeDelayMs > 0 ->
                    context.localizedString(
                        CommonR.string.widget_node_with_ping,
                        "%1\$s · %2\$d ms",
                        snapshot.activeNode,
                        snapshot.activeDelayMs,
                    )
                else -> snapshot.activeNode
            }
            views.setTextViewText(R.id.widget_node_info, nodeLabel)

            val speedLabel = if (runState == RunState.STARTED && liveSpeed.isNotBlank()) {
                liveSpeed
            } else {
                context.localizedString(CommonR.string.widget_speed_idle, "0 B/s")
            }
            views.setTextViewText(R.id.widget_speed_text, speedLabel)

            val devicesLabel = when {
                snapshot.onlineDevices != null && snapshot.deviceLimit != null ->
                    context.localizedString(
                        CommonR.string.widget_devices_ratio,
                        "%1\$d/%2\$d",
                        snapshot.onlineDevices,
                        snapshot.deviceLimit,
                    )
                snapshot.deviceLimit != null ->
                    context.localizedString(
                        CommonR.string.widget_devices_limit,
                        "Limit %1\$d",
                        snapshot.deviceLimit,
                    )
                else -> context.localizedString(CommonR.string.widget_devices_empty, "--")
            }
            val devicesColor = when {
                snapshot.onlineDevices != null &&
                    snapshot.deviceLimit != null &&
                    snapshot.deviceLimit > 0 &&
                    snapshot.onlineDevices > snapshot.deviceLimit ->
                    ContextCompat.getColor(context, R.color.widget_danger)
                snapshot.onlineDevices != null &&
                    snapshot.deviceLimit != null &&
                    snapshot.deviceLimit > 0 &&
                    snapshot.onlineDevices >= snapshot.deviceLimit ->
                    ContextCompat.getColor(context, R.color.widget_caution)
                snapshot.onlineDevices != null ->
                    ContextCompat.getColor(context, R.color.widget_connected)
                else -> ContextCompat.getColor(context, R.color.widget_text_secondary)
            }
            views.setTextViewText(R.id.widget_devices_text, devicesLabel)
            views.setTextColor(R.id.widget_devices_text, devicesColor)

            val (urgency, value) = evaluateExpiryStatus(snapshot.expireEpochSec, nowMs)
            val expiryLabel = when (urgency) {
                ExpiryUrgency.EXPIRED ->
                    context.localizedString(CommonR.string.widget_expiry_expired, "Expired")
                ExpiryUrgency.HOURS ->
                    context.localizedString(CommonR.string.widget_expiry_hours, "%1\$dh", value)
                ExpiryUrgency.DAYS ->
                    context.localizedString(CommonR.string.widget_expiry_days, "%1\$dd", value)
                ExpiryUrgency.NONE ->
                    context.localizedString(CommonR.string.widget_expiry_empty, "--")
            }
            val expiryColor = when {
                urgency == ExpiryUrgency.EXPIRED || urgency == ExpiryUrgency.HOURS ->
                    ContextCompat.getColor(context, R.color.widget_danger)
                urgency == ExpiryUrgency.DAYS && value <= 5 ->
                    ContextCompat.getColor(context, R.color.widget_caution)
                urgency == ExpiryUrgency.DAYS ->
                    ContextCompat.getColor(context, R.color.widget_connected)
                else -> ContextCompat.getColor(context, R.color.widget_text_secondary)
            }
            views.setTextViewText(R.id.widget_expiry_text, expiryLabel)
            views.setTextColor(R.id.widget_expiry_text, expiryColor)

            return views
        }
    }
}
