package com.follow.clash

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.follow.clash.common.Components
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController

internal object DeveloperPrivacyAutoRestore {
    private const val CHANNEL_ID_BANK_PRIVACY = "flclash_bank_privacy"
    private const val ALARM_REQ_AUTO_RESTORE = 9342
    private const val NOTIF_REQ_OPEN_APP = 9343
    private const val NOTIF_REQ_RESTORE_ACTION = 9344

    @Volatile
    private var cachedCustomSafeApps: List<String>? = null

    fun invalidateCustomSafeAppsCache() {
        cachedCustomSafeApps = null
    }

    fun setAutoRestoreMinutes(context: Context, minutes: Int): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = DeveloperPrivacyManager.normalizeAutoRestoreMinutes(minutes)
        DeveloperPrivacyManager.prefs(app).edit()
            .putInt(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, normalized)
            .apply()
        val effectiveMode = DeveloperPrivacyManager.resolveEffectiveStealthMode(app)
        if (effectiveMode != DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT &&
            DeveloperPrivacyManager.isBankPrivacyActive(app)
        ) {
            val deadlineMs = if (normalized > 0) {
                scheduleAutoRestore(app, normalized)
            } else {
                cancelAutoRestore(app)
                0L
            }
            showStealthRestoreNotification(
                context = app,
                mode = effectiveMode,
                deadlineMs = deadlineMs,
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    internal fun shouldShowRestoreNotificationAfterBankLaunch(
        didHideNow: Boolean,
        stealthActive: Boolean,
        hasSnapshot: Boolean,
    ): Boolean = didHideNow || (stealthActive && hasSnapshot)

    fun launchBankAppWithStealth(
        context: Context,
        packageName: String,
        bankLabel: String = "",
    ): Map<String, Any?> {
        val app = context.applicationContext
        val pkg = packageName.trim()
        val launchIntent = if (pkg.isEmpty()) {
            null
        } else {
            runCatching { app.packageManager.getLaunchIntentForPackage(pkg) }.getOrNull()
        }
        if (launchIntent == null) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Could not launch selected banking app.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val targetMode = if (DeveloperPrivacyManager.resolveStealthMode(app) == DeveloperPrivacyManager.STEALTH_MODE_FULL) {
            DeveloperPrivacyManager.STEALTH_MODE_FULL
        } else {
            DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
        }
        val dev = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_WIFI)
        } else {
            false
        }
        val waitDbg = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
        val alreadyHidden = DeveloperPrivacyManager.isHiddenForMode(targetMode, dev, usb, wifi, waitDbg)
        var didHide = false
        if (!alreadyHidden) {
            if (!DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
                runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
            }
            val res = DeveloperPrivacyManager.setBankStealthMode(
                app,
                hide = true,
                modeOverride = targetMode,
                persistMode = false,
            )
            if (res["ok"] != true) return res
            didHide = true
        }
        BankGuardService.cancelBankAlert(app)
        val prefs = DeveloperPrivacyManager.prefs(app)
        if (shouldShowRestoreNotificationAfterBankLaunch(
                didHideNow = didHide,
                stealthActive = prefs.getBoolean(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false),
                hasSnapshot = prefs.getBoolean(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false),
            )
        ) {
            val deadlineMs = DeveloperPrivacyManager.readAutoRestoreDeadlineMs(app)
            showStealthRestoreNotification(
                context = app,
                mode = targetMode,
                bankLabel = bankLabel.trim(),
                deadlineMs = deadlineMs,
            )
        }
        val launched = runCatching {
            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            app.startActivity(launchIntent)
            true
        }.getOrDefault(false)
        if (!launched) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Could not launch selected banking app.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun pinSafeBankShortcut(context: Context, packageName: String, label: String): Map<String, Any?> {
        val app = context.applicationContext
        val cleanPkg = packageName.trim()
        if (!ShortcutManagerCompat.isRequestPinShortcutSupported(app)) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_pin_unsupported,
                    "Your launcher does not support pinned shortcuts.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val launchIntent = if (cleanPkg.isEmpty()) {
            null
        } else {
            runCatching { app.packageManager.getLaunchIntentForPackage(cleanPkg) }.getOrNull()
        }
        if (launchIntent == null) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Could not find selected app on this device.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val resolvedLabel = label.trim().ifEmpty {
            runCatching {
                val info = app.packageManager.getApplicationInfo(cleanPkg, 0)
                app.packageManager.getApplicationLabel(info).toString().trim()
            }.getOrNull().orEmpty().ifEmpty { cleanPkg }
        }
        val icon = runCatching {
            val drawable = app.packageManager.getApplicationIcon(cleanPkg)
            val bmp = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            IconCompat.createWithBitmap(bmp)
        }.getOrElse {
            IconCompat.createWithResource(app, R.mipmap.ic_launcher)
        }
        val shortcutIntent = QuickActionAuth.attach(
            app,
            Intent(Components.ACTION_LAUNCH_BANK_SAFE).apply {
                component = Components.quickActionActivity
                putExtra(Components.EXTRA_BANK_PACKAGE, cleanPkg)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            },
        )
        val shortcut = ShortcutInfoCompat.Builder(app, "bank_safe_$cleanPkg")
            .setShortLabel(resolvedLabel)
            .setLongLabel("$resolvedLabel · Bank")
            .setIcon(icon)
            .setIntent(shortcutIntent)
            .build()
        val requested = runCatching {
            ShortcutManagerCompat.requestPinShortcut(app, shortcut, null)
        }.getOrDefault(false)
        if (!requested) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_pin_unsupported,
                    "Your launcher does not support pinned shortcuts.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to app.localizedString(
                CommonR.string.bank_mode_pin_sent,
                "Shortcut sent for %1\$s. Confirm Add on your home screen if prompted.",
                resolvedLabel,
            ),
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun getCustomSafeApps(context: Context): List<String> {
        cachedCustomSafeApps?.let { return it }
        val raw = DeveloperPrivacyManager.prefs(context).getString(DeveloperPrivacyManager.KEY_CUSTOM_SAFE_APPS, null)
        return DeveloperPrivacyManager.parseCustomSafeApps(raw).also { cachedCustomSafeApps = it }
    }

    fun setCustomSafeApp(context: Context, packageName: String, added: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        val cleanPkg = packageName.trim()
        if (!DeveloperPrivacyManager.isValidPackageName(cleanPkg)) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Invalid package name.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val current = getCustomSafeApps(app).toMutableSet()
        if (added) {
            if (current.size < DeveloperPrivacyManager.MAX_CUSTOM_SAFE_APPS) current.add(cleanPkg)
        } else {
            current.remove(cleanPkg)
        }
        val clean = current.map { it.trim() }
            .filter(DeveloperPrivacyManager::isValidPackageName)
            .distinct()
            .take(DeveloperPrivacyManager.MAX_CUSTOM_SAFE_APPS)
        cachedCustomSafeApps = clean
        DeveloperPrivacyManager.prefs(app).edit()
            .putString(DeveloperPrivacyManager.KEY_CUSTOM_SAFE_APPS, DeveloperPrivacyManager.encodeCustomSafeApps(clean))
            .apply()
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun readEnabledAccessibilityServices(context: Context): List<Map<String, String>> {
        val app = context.applicationContext
        val enabled = runCatching {
            Settings.Secure.getInt(app.contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED, 0)
        }.getOrDefault(0)
        val raw = runCatching {
            Settings.Secure.getString(app.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
        }.getOrNull()
        val packages = DeveloperPrivacyManager.parseEnabledAccessibilityPackages(enabled, raw, app.packageName)
        if (packages.isEmpty()) return emptyList()
        val pm = app.packageManager
        return packages.map { pkg ->
            val label = runCatching {
                val info = pm.getApplicationInfo(pkg, 0)
                pm.getApplicationLabel(info).toString().trim()
            }.getOrNull()?.takeIf { it.isNotEmpty() } ?: pkg
            mapOf("package" to pkg, "label" to label)
        }
    }

    fun reconcileExternalChange(context: Context) {
        val app = context.applicationContext
        val host = AndroidBankPrivacyHost(app)
        val wasActive = host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
        val hasDeadline = host.getLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L) > 0L
        if ((wasActive || hasDeadline) && !DeveloperPrivacyManager.isBankPrivacyActive(host)) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            cancelAutoRestore(app)
            cancelStealthRestoreNotification(app)
            host.onSyncGuard(false)
            host.onResumeHotspotWaitMode()
            host.onRefreshExternalUi()
        }
    }

    fun handleDeviceBoot(context: Context) {
        val app = context.applicationContext
        val p = DeveloperPrivacyManager.prefs(app)
        val stealthActive = p.getBoolean(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
        val usb = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_WIFI)
        } else {
            false
        }
        val nowMs = System.currentTimeMillis()
        val deadlineMs = p.getLong(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        val action = DeveloperPrivacyManager.decideBootRecoveryAction(
            stealthActive = stealthActive,
            usbDebuggingEnabled = usb,
            deadlineMs = deadlineMs,
            nowMs = nowMs,
            wifiDebuggingEnabled = wifi,
        )
        val mode = DeveloperPrivacyManager.resolveEffectiveStealthMode(app)
        when (action) {
            BootRecoveryAction.NONE -> {
                if (deadlineMs > 0L && (usb || wifi)) {
                    p.edit().putLong(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                }
            }
            BootRecoveryAction.RESTORE_NOW -> {
                if (DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
                    DeveloperPrivacyManager.setBankStealthMode(app, hide = false, modeOverride = mode)
                } else {
                    p.edit().putLong(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                    showStealthRestoreNotification(app, mode, deadlineMs = 0L)
                }
            }
            BootRecoveryAction.RESCHEDULE_ALARM -> {
                val targetMs = deadlineMs.coerceAtLeast(nowMs + DeveloperPrivacyManager.MIN_BOOT_RESCHEDULE_MS)
                scheduleAutoRestoreAtMs(app, targetMs)
                showStealthRestoreNotification(app, mode, deadlineMs = targetMs)
            }
            BootRecoveryAction.REPOST_NOTIFICATION -> {
                showStealthRestoreNotification(app, mode, deadlineMs = 0L)
            }
        }
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
        BankGuardService.sync(app)
    }

    fun scheduleAutoRestore(context: Context, minutes: Int): Long {
        val triggerAtMs = System.currentTimeMillis() + minutes * 60_000L
        return scheduleAutoRestoreAtMs(context, triggerAtMs)
    }

    private fun scheduleAutoRestoreAtMs(context: Context, triggerAtMs: Long): Long {
        val app = context.applicationContext
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return 0L
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_PRIVACY)
            .setComponent(Components.bankPrivacyActionReceiver)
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
        DeveloperPrivacyManager.prefs(app).edit()
            .putLong(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, triggerAtMs)
            .apply()
        return triggerAtMs
    }

    fun cancelAutoRestore(context: Context) {
        val app = context.applicationContext
        DeveloperPrivacyManager.prefs(app).edit()
            .putLong(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
            .apply()
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_PRIVACY)
            .setComponent(Components.bankPrivacyActionReceiver)
        val pi = PendingIntent.getBroadcast(
            app,
            ALARM_REQ_AUTO_RESTORE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE,
        ) ?: return
        runCatching { am.cancel(pi) }
        runCatching { pi.cancel() }
    }

    fun showStealthRestoreNotification(
        context: Context,
        mode: String,
        bankLabel: String = "",
        deadlineMs: Long = 0L,
    ) {
        if (mode == DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT) return
        val app = context.applicationContext
        if (DeveloperPrivacyManager.isPersistentGuardEnabled(app) &&
            BankGuardService.hasNotificationPermission(app) &&
            BankGuardService.sync(app)
        ) {
            return
        }
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channelName = app.localizedString(CommonR.string.bank_mode_notif_channel, "Bank Privacy")
            val channel = NotificationChannel(
                CHANNEL_ID_BANK_PRIVACY,
                channelName,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { setShowBadge(false) }
            runCatching { nm.createNotificationChannel(channel) }
        }
        val title = app.localizedString(CommonR.string.bank_mode_notif_title, "Debugging hidden for banking")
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
        val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_PRIVACY)
            .setComponent(Components.bankPrivacyActionReceiver)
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
        runCatching { nm.notify(DeveloperPrivacyManager.NOTIF_ID_BANK_STEALTH, builder.build()) }
    }

    fun cancelStealthRestoreNotification(context: Context) {
        val app = context.applicationContext
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        runCatching { nm?.cancel(DeveloperPrivacyManager.NOTIF_ID_BANK_STEALTH) }
        if (DeveloperPrivacyManager.isPersistentGuardEnabled(app) &&
            BankGuardService.hasNotificationPermission(app)
        ) {
            BankGuardService.sync(app)
        }
    }
}
