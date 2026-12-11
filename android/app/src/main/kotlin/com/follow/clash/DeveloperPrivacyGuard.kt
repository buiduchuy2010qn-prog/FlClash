package com.follow.clash

import android.Manifest
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import org.json.JSONArray
import org.json.JSONObject
import com.follow.clash.DeveloperPrivacyManager.PREFS_NAME
import com.follow.clash.DeveloperPrivacyManager.KEY_STEALTH_ACTIVE
import com.follow.clash.DeveloperPrivacyManager.KEY_STEALTH_MODE
import com.follow.clash.DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_DEV
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_USB
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_WIFI
import com.follow.clash.DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES
import com.follow.clash.DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS
import com.follow.clash.DeveloperPrivacyManager.KEY_CUSTOM_SAFE_APPS
import com.follow.clash.DeveloperPrivacyManager.KEY_PERSISTENT_GUARD_ENABLED
import com.follow.clash.DeveloperPrivacyManager.MAX_CUSTOM_SAFE_APPS
import com.follow.clash.DeveloperPrivacyManager.MIN_BOOT_RESCHEDULE_MS
import com.follow.clash.DeveloperPrivacyManager.CHANNEL_ID_BANK_PRIVACY
import com.follow.clash.DeveloperPrivacyManager.NOTIF_ID_BANK_PRIVACY
import com.follow.clash.DeveloperPrivacyManager.NOTIF_ID_BANK_STEALTH
import com.follow.clash.DeveloperPrivacyManager.ALARM_REQ_AUTO_RESTORE
import com.follow.clash.DeveloperPrivacyManager.NOTIF_REQ_OPEN_APP
import com.follow.clash.DeveloperPrivacyManager.NOTIF_REQ_RESTORE_ACTION
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_FULL
import com.follow.clash.DeveloperPrivacyManager.SETTING_DEV_OPTIONS
import com.follow.clash.DeveloperPrivacyManager.SETTING_ADB_USB
import com.follow.clash.DeveloperPrivacyManager.SETTING_ADB_WIFI
import com.follow.clash.DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER
import com.follow.clash.DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS
import com.follow.clash.DeveloperPrivacyManager.FLAG_USB_DEBUGGING
import com.follow.clash.DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_NO_PERM_ERROR
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_OEM_BLOCKED_ERROR
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_HIDDEN_FULL
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_HIDDEN_DEBUG_ONLY
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_RESTORED

import com.follow.clash.DeveloperPrivacySupport.normalizeAutoRestoreMinutes
import com.follow.clash.DeveloperPrivacySupport.decideBootRecoveryAction
import com.follow.clash.DeveloperPrivacySupport.readBoolSafe
import com.follow.clash.DeveloperPrivacySupport.readWifiDebugSafe
import com.follow.clash.DeveloperPrivacySupport.prefs

internal object DeveloperPrivacyGuard {
    internal fun readAutoRestoreDeadlineMs(context: Context): Long =
        prefs(context.applicationContext).getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)

    fun isPersistentGuardEnabled(context: Context): Boolean =
        prefs(context.applicationContext).getBoolean(KEY_PERSISTENT_GUARD_ENABLED, false)

    fun hasUsageStatsPermission(context: Context): Boolean {
        val app = context.applicationContext
        val appOps = app.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val uid = Process.myUid()
        val mode = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, uid, app.packageName)
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, uid, app.packageName)
            }
        }.getOrDefault(AppOpsManager.MODE_DEFAULT)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun setPersistentGuardEnabled(context: Context, enabled: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        if (enabled && !BankGuardService.hasNotificationPermission(app)) {
            prefs(app).edit().putBoolean(KEY_PERSISTENT_GUARD_ENABLED, false).apply()
            BankGuardService.sync(app)
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_guard_err_no_notif_perm,
                    "Allow notifications for FlClash to keep the Bank Guard alert pinned.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        prefs(app).edit().putBoolean(KEY_PERSISTENT_GUARD_ENABLED, enabled).apply()
        if (enabled && !hasUsageStatsPermission(app) && ShizukuTetherManager.currentLiveHelper() != null) {
            runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
        }
        BankGuardService.sync(app)
        if (!enabled) {
            val stealthActive = prefs(app).getBoolean(KEY_STEALTH_ACTIVE, false)
            val mode = DeveloperPrivacyManager.resolveStealthMode(app)
            val deadlineMs = readAutoRestoreDeadlineMs(app)
            val usb = DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_USB)
            val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_WIFI)
            } else {
                false
            }
            if (stealthActive && !usb && !wifi && mode != STEALTH_MODE_KEEP_HOTSPOT) {
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = deadlineMs,
                )
            }
        }
        val msg = if (enabled) {
            app.localizedString(
                CommonR.string.bank_guard_toast_enabled,
                "Continuous Bank Guard notification enabled.",
            )
        } else {
            app.localizedString(
                CommonR.string.bank_guard_toast_disabled,
                "Continuous Bank Guard notification turned off.",
            )
        }
        return mapOf(
            "ok" to true,
            "message" to msg,
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun grantUsageStatsPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        if (hasUsageStatsPermission(app)) {
            BankGuardService.sync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_guard_usage_granted_ok,
                    "Usage Access is ready — FlClash will alert automatically when you open a banking app.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
        if (hasUsageStatsPermission(app)) {
            BankGuardService.sync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_guard_usage_granted_ok,
                    "Usage Access is ready — FlClash will alert automatically when you open a banking app.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        OemCompatHelper.openUsageAccessSettings(app)
        return mapOf(
            "ok" to false,
            "error" to app.localizedString(
                CommonR.string.bank_guard_usage_open_settings,
                "Opened Usage Access settings — enable FlClash so it detects when you open banking apps.",
            ),
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun setAutoRestoreMinutes(context: Context, minutes: Int): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = normalizeAutoRestoreMinutes(minutes)
        prefs(app).edit().putInt(KEY_AUTO_RESTORE_MINUTES, normalized).apply()
        if (DeveloperPrivacyManager.isFullStealthHidden(app)) {
            val deadlineMs = if (normalized > 0) {
                scheduleAutoRestore(app, normalized)
            } else {
                cancelAutoRestore(app)
                0L
            }
            showStealthRestoreNotification(
                context = app,
                mode = DeveloperPrivacyManager.resolveStealthMode(app),
                deadlineMs = deadlineMs,
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun reconcileExternalChange(context: Context) {
        val app = context.applicationContext
        val host = DeveloperPrivacySupport.AndroidBankPrivacyHost(app)
        if (!DeveloperPrivacyManager.isBankPrivacyActive(host)) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            host.onRefreshExternalUi()
        }
    }

    fun handleDeviceBoot(context: Context) {
        val app = context.applicationContext
        val p = prefs(app)
        val stealthActive = p.getBoolean(KEY_STEALTH_ACTIVE, false)
        val usb = DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val nowMs = System.currentTimeMillis()
        val deadlineMs = p.getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        val action = decideBootRecoveryAction(
            stealthActive = stealthActive,
            usbDebuggingEnabled = usb,
            deadlineMs = deadlineMs,
            nowMs = nowMs,
            wifiDebuggingEnabled = wifi,
        )
        val mode = DeveloperPrivacyManager.resolveStealthMode(app)
        when (action) {
            BootRecoveryAction.NONE -> {
                if (deadlineMs > 0L && (usb || wifi)) {
                    p.edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                }
            }
            BootRecoveryAction.RESTORE_NOW -> {
                if (DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
                    DeveloperPrivacyManager.setBankStealthMode(app, hide = false, modeOverride = mode)
                } else {
                    p.edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                    showStealthRestoreNotification(
                        context = app,
                        mode = mode,
                        deadlineMs = 0L,
                    )
                }
            }
            BootRecoveryAction.RESCHEDULE_ALARM -> {
                val targetMs = deadlineMs.coerceAtLeast(nowMs + MIN_BOOT_RESCHEDULE_MS)
                scheduleAutoRestoreAtMs(app, targetMs)
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = targetMs,
                )
            }
            BootRecoveryAction.REPOST_NOTIFICATION -> {
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = 0L,
                )
            }
        }
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
        BankGuardService.sync(app)
    }

    internal fun scheduleAutoRestore(context: Context, minutes: Int): Long {
        val triggerAtMs = System.currentTimeMillis() + minutes * 60_000L
        return scheduleAutoRestoreAtMs(context, triggerAtMs)
    }

    internal fun scheduleAutoRestoreAtMs(context: Context, triggerAtMs: Long): Long {
        val app = context.applicationContext
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return 0L
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val pi = PendingIntent.getBroadcast(
            app,
            ALARM_REQ_AUTO_RESTORE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            }
        }
        prefs(app).edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, triggerAtMs).apply()
        return triggerAtMs
    }

    internal fun cancelAutoRestore(context: Context) {
        val app = context.applicationContext
        prefs(app).edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val pi = PendingIntent.getBroadcast(
            app,
            ALARM_REQ_AUTO_RESTORE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE,
        ) ?: return
        runCatching { am.cancel(pi) }
        runCatching { pi.cancel() }
    }

    internal fun showStealthRestoreNotification(
        context: Context,
        mode: String,
        bankLabel: String = "",
        deadlineMs: Long = 0L,
    ) {
        if (mode == STEALTH_MODE_KEEP_HOTSPOT) return
        val app = context.applicationContext
        if (isPersistentGuardEnabled(app) && BankGuardService.hasNotificationPermission(app)) {
            if (BankGuardService.sync(app)) {
                return
            }
        }
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channelName = app.localizedString(
                CommonR.string.bank_mode_notif_channel,
                "Bank Privacy",
            )
            val channel = NotificationChannel(
                CHANNEL_ID_BANK_PRIVACY,
                channelName,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                setShowBadge(false)
            }
            runCatching { nm.createNotificationChannel(channel) }
        }
        val title = app.localizedString(
            CommonR.string.bank_mode_notif_title,
            "Debugging hidden for banking",
        )
        val remainingMin = if (deadlineMs > System.currentTimeMillis()) {
            ((deadlineMs - System.currentTimeMillis() + 59_999L) / 60_000L).toInt().coerceAtLeast(1)
        } else {
            0
        }
        val baseBody = if (bankLabel.isNotEmpty()) {
            app.localizedString(
                CommonR.string.bank_mode_notif_body_app,
                "Opened %1\$s safely. Tap below when done to restore USB Debugging.",
                bankLabel,
            )
        } else {
            app.localizedString(
                CommonR.string.bank_mode_notif_body,
                "Tap below when done banking to restore USB Debugging.",
            )
        }
        val body = if (remainingMin > 0) {
            val timerLine = app.localizedString(
                CommonR.string.bank_mode_notif_body_timer,
                "Auto-restores in ~%1\$d min. Tap below to restore now.",
                remainingMin,
            )
            "$baseBody\n$timerLine"
        } else {
            baseBody
        }
        val openIntent = Intent().apply {
            component = Components.mainActivity
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val openPi = PendingIntent.getActivity(
            app,
            NOTIF_REQ_OPEN_APP,
            openIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val restorePi = PendingIntent.getBroadcast(
            app,
            NOTIF_REQ_RESTORE_ACTION,
            restoreIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val actionLabel = app.localizedString(
            CommonR.string.bank_mode_notif_action_restore,
            "Done · Restore Debugging",
        )
        val builder = NotificationCompat.Builder(app, CHANNEL_ID_BANK_PRIVACY)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(baseBody)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)
            .addAction(0, actionLabel, restorePi)
        runCatching { nm.notify(NOTIF_ID_BANK_STEALTH, builder.build()) }
    }

    internal fun cancelStealthRestoreNotification(context: Context) {
        val app = context.applicationContext
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        runCatching { nm?.cancel(NOTIF_ID_BANK_STEALTH) }
        if (isPersistentGuardEnabled(app) && BankGuardService.hasNotificationPermission(app)) {
            BankGuardService.sync(app)
        }
    }
}
