package com.follow.clash

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString

internal enum class GuardSyncOutcome {
    FOREGROUND_SERVICE,
    FALLBACK_NOTIFICATION,
    STOPPED,
}

internal interface BankGuardHost {
    val isBankPrivacyActive: Boolean
    val hasNotificationPermission: Boolean

    fun ensureChannel()

    fun startForegroundService()

    fun stopService()

    fun postFallbackNotification(notificationId: Int)

    fun cancelNotification(notificationId: Int)
}

internal fun syncBankGuard(host: BankGuardHost): GuardSyncOutcome {
    if (!host.isBankPrivacyActive || !host.hasNotificationPermission) {
        runCatching { host.stopService() }
        runCatching { host.cancelNotification(BankGuardService.NOTIFICATION_ID) }
        return GuardSyncOutcome.STOPPED
    }
    runCatching { host.ensureChannel() }
    return try {
        host.startForegroundService()
        GuardSyncOutcome.FOREGROUND_SERVICE
    } catch (_: SecurityException) {
        runCatching { host.postFallbackNotification(BankGuardService.NOTIFICATION_ID) }
        GuardSyncOutcome.FALLBACK_NOTIFICATION
    } catch (_: IllegalStateException) {
        runCatching { host.postFallbackNotification(BankGuardService.NOTIFICATION_ID) }
        GuardSyncOutcome.FALLBACK_NOTIFICATION
    }
}

class BankGuardService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var observerRegistered = false

    private val settingsObserver = object : ContentObserver(mainHandler) {
        override fun onChange(selfChange: Boolean, uri: Uri?) {
            if (!DeveloperPrivacyManager.isBankPrivacyActive(applicationContext)) {
                DeveloperPrivacyManager.reconcileExternalChange(applicationContext)
                stopAndCleanup()
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel(this)
        registerSettingsObserver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannel(this)
        val notification = buildNotification(applicationContext)
        if (!startForegroundCompat(notification)) {
            if (DeveloperPrivacyManager.isBankPrivacyActive(applicationContext) &&
                hasNotificationPermission(applicationContext)
            ) {
                postDirectNotification(applicationContext)
            } else {
                cancelNotification(applicationContext)
            }
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_STOP ||
            !DeveloperPrivacyManager.isBankPrivacyActive(applicationContext) ||
            !hasNotificationPermission(applicationContext)
        ) {
            stopAndCleanup()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    override fun onDestroy() {
        unregisterSettingsObserver()
        super.onDestroy()
    }

    private fun registerSettingsObserver() {
        if (observerRegistered) return
        observerRegistered = true
        val uris = listOfNotNull(
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_ADB_USB),
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_ADB_WIFI),
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_DEV_OPTIONS),
        )
        for (uri in uris) {
            runCatching { contentResolver.registerContentObserver(uri, false, settingsObserver) }
        }
    }

    private fun unregisterSettingsObserver() {
        if (!observerRegistered) return
        observerRegistered = false
        runCatching { contentResolver.unregisterContentObserver(settingsObserver) }
    }

    private fun startForegroundCompat(notification: Notification): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (error: SecurityException) {
            GlobalState.log("BankGuardService startForeground denied: $error")
            false
        } catch (error: IllegalStateException) {
            GlobalState.log("BankGuardService startForeground disallowed: $error")
            false
        }
    }

    private fun stopAndCleanup() {
        unregisterSettingsObserver()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        cancelNotification(applicationContext)
        stopSelf()
    }

    companion object {
        internal const val NOTIFICATION_ID = 9341
        private const val CHANNEL_ID = "flclash_bank_privacy"
        private const val REQ_OPEN_APP = 9343
        private const val REQ_RESTORE_ACTION = 9344
        private const val ACTION_STOP = "com.follow.clash.bankguard.STOP"

        fun hasNotificationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
            return ContextCompat.checkSelfPermission(
                context.applicationContext,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val app = context.applicationContext
            val manager = app.getSystemService(NotificationManager::class.java) ?: return
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                app.localizedString(CommonR.string.bank_mode_notif_channel, "Bank Privacy"),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                setShowBadge(false)
            }
            runCatching { manager.createNotificationChannel(channel) }
        }

        fun buildNotification(context: Context): Notification {
            val app = context.applicationContext
            val title = app.localizedString(
                CommonR.string.bank_mode_notif_title,
                "Debugging hidden for banking",
            )
            val body = app.localizedString(
                CommonR.string.bank_mode_notif_body,
                "Tap below when done banking to restore debugging settings.",
            )
            val restoreLabel = app.localizedString(
                CommonR.string.bank_mode_notif_action_restore,
                "Done · Restore Debugging",
            )
            val openAppLabel = app.localizedString(
                CommonR.string.bank_guard_action_open_app,
                "Open FlClash",
            )
            val openIntent = Intent().apply {
                component = Components.mainActivity
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val openPi = PendingIntent.getActivity(
                app,
                REQ_OPEN_APP,
                openIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_PRIVACY)
                .setComponent(Components.bankPrivacyActionReceiver)
            val restorePi = PendingIntent.getBroadcast(
                app,
                REQ_RESTORE_ACTION,
                restoreIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            return NotificationCompat.Builder(app, CHANNEL_ID)
                .setSmallIcon(CommonR.drawable.ic_alert_shield)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(openPi)
                .addAction(0, restoreLabel, restorePi)
                .addAction(0, openAppLabel, openPi)
                .build()
        }

        @SuppressLint("MissingPermission")
        internal fun postDirectNotification(context: Context) {
            val app = context.applicationContext
            if (!hasNotificationPermission(app)) return
            ensureChannel(app)
            val manager = app.getSystemService(NotificationManager::class.java) ?: return
            runCatching { manager.notify(NOTIFICATION_ID, buildNotification(app)) }
        }

        fun cancelNotification(context: Context) {
            val app = context.applicationContext
            val manager = app.getSystemService(NotificationManager::class.java) ?: return
            runCatching { manager.cancel(NOTIFICATION_ID) }
        }

        fun sync(context: Context): Boolean {
            val app = context.applicationContext
            val outcome = syncBankGuard(AndroidBankGuardHost(app))
            return outcome != GuardSyncOutcome.STOPPED
        }

        private class AndroidBankGuardHost(
            private val app: Context,
        ) : BankGuardHost {
            override val isBankPrivacyActive: Boolean
                get() = DeveloperPrivacyManager.isBankPrivacyActive(app)

            override val hasNotificationPermission: Boolean
                get() = BankGuardService.hasNotificationPermission(app)

            override fun ensureChannel() = BankGuardService.ensureChannel(app)

            override fun startForegroundService() {
                ContextCompat.startForegroundService(app, Intent(app, BankGuardService::class.java))
            }

            override fun stopService() {
                app.stopService(Intent(app, BankGuardService::class.java))
            }

            override fun postFallbackNotification(notificationId: Int) {
                BankGuardService.postDirectNotification(app)
            }

            override fun cancelNotification(notificationId: Int) {
                BankGuardService.cancelNotification(app)
            }
        }
    }
}
