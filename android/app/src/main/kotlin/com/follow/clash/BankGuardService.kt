package com.follow.clash

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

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

internal val BUILTIN_BANK_PACKAGES = setOf(
    "vn.gov.etax.etaxmobile",
    "com.vnid",
    "com.bhxhapp",
    "com.VCB",
    "com.mbmobile",
    "vn.com.techcombank.bb.app",
    "com.vnpay.bidv",
    "com.vietinbank.ipay",
    "mobile.acb.com.vn",
    "com.vnpay.vpbankonline",
    "com.tpb.mb.gprsandroid",
    "com.sacombank.ewallet",
    "vn.shb.mbanking",
    "com.vnpay.hdbank",
    "com.ocb.omniextra",
    "com.vnpay.Agribank3g",
    "vn.cake.bank",
    "xyz.be.cake",
    "io.lifestyle.timo",
    "com.mservice.momotransfer",
    "vn.zalopay.app",
    "vn.com.vng.zalopay",
    "vn.vnpay.wallet",
    "com.bplus.vtpay",
    "com.MSB.mbank",
    "com.msb.digibank.retail",
    "ops.namabank.com.vn",
    "com.seabank.mbanking",
    "com.lpbank.lv24h",
    "vn.com.lpbank.digibank",
    "com.vib.myvib2",
    "com.shopee.sz",
    "com.beeasy.toppay",
    "com.shinhan.global.vn.bank",
    "vn.banvietbank.digimi",
    "com.pvcombank.pvconnect",
    "com.pvcombank.retail",
    "com.vetc.customer",
    "com.viettel.etc.epass",
    "com.wooribank.smart.vn",
    "com.uob.mightyvn",
    "com.kienlongbank.klbplus",
    "com.abbank.abditizen",
    "vn.abbank.retail",
    "com.bacabank.mobile",
    "vn.com.eximbank.edigi",
    "vn.com.ncb.izimobile",
    "vn.bankhub.mobile",
)

internal val BUILTIN_BANK_PREFIXES = listOf(
    "vn.gov.",
    "gov.vn.",
    "com.vnpay.",
)

internal fun isWatchedBankPackage(
    packageName: String?,
    customSafeApps: Collection<String> = emptyList(),
): Boolean {
    val clean = packageName?.trim().orEmpty()
    if (clean.isEmpty()) return false
    if (clean in BUILTIN_BANK_PACKAGES || clean in customSafeApps) return true
    return BUILTIN_BANK_PREFIXES.any { clean.startsWith(it) }
}

internal fun shouldTriggerBankAlert(
    foregroundPkg: String?,
    isWatched: Boolean,
    debuggingExposed: Boolean,
    lastAlertPkg: String?,
    lastAlertAtMs: Long,
    nowMs: Long,
    cooldownMs: Long = 20_000L,
): Boolean {
    if (!debuggingExposed || !isWatched) return false
    val pkg = foregroundPkg?.trim().orEmpty()
    if (pkg.isEmpty()) return false
    if (pkg != lastAlertPkg) return true
    return nowMs - lastAlertAtMs >= cooldownMs
}

class BankGuardService : Service() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val debouncedRefreshTask = Runnable {
        serviceScope.launch {
            runCatching { refreshStateAndWatcher() }
        }
    }

    private var watcherJob: Job? = null
    private var lastQueryMs: Long = 0L
    private var lastAlertPkg: String? = null
    private var lastAlertAtMs: Long = 0L

    @Volatile
    private var screenInteractive: Boolean = true

    @Volatile
    private var cachedDebuggingExposed: Boolean = false

    @Volatile
    private var registeredObservers: Boolean = false

    private val settingsObserver = object : ContentObserver(mainHandler) {
        override fun onChange(selfChange: Boolean, uri: Uri?) {
            scheduleRefreshState()
        }
    }

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    screenInteractive = false
                    stopWatcherLoop()
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    screenInteractive = true
                    scheduleRefreshState(delayMs = 0L)
                }
            }
        }
    }

    private fun scheduleRefreshState(delayMs: Long = SETTINGS_DEBOUNCE_MS) {
        mainHandler.removeCallbacks(debouncedRefreshTask)
        if (delayMs <= 0L) {
            mainHandler.post(debouncedRefreshTask)
        } else {
            mainHandler.postDelayed(debouncedRefreshTask, delayMs)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val pm = getSystemService(PowerManager::class.java)
        screenInteractive = pm?.isInteractive ?: true
        ensureChannels(this)
        registerWatchersOnce()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannels(this)
        if (!startForegroundCompat(buildOngoingNotification())) {
            return START_NOT_STICKY
        }
        val shouldStay = DeveloperPrivacyManager.isPersistentGuardEnabled(applicationContext) ||
            DeveloperPrivacyManager.isBankPrivacyActive(applicationContext)
        if (intent?.action == ACTION_STOP ||
            !shouldStay ||
            !hasNotificationPermission(applicationContext)
        ) {
            stopAndCleanup()
            return START_NOT_STICKY
        }
        NotificationManagerCompat.from(applicationContext).cancel(NOTIFICATION_ID)
        scheduleRefreshState(delayMs = 0L)
        return START_STICKY
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(debouncedRefreshTask)
        stopWatcherLoop()
        unregisterWatchers()
        serviceScope.cancel()
        super.onDestroy()
    }

    private fun registerWatchersOnce() {
        if (registeredObservers) return
        registeredObservers = true
        val cr = contentResolver
        val uris = listOfNotNull(
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_ADB_USB),
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_ADB_WIFI),
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_DEV_OPTIONS),
            Settings.Global.getUriFor(DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER),
        )
        for (uri in uris) {
            runCatching { cr.registerContentObserver(uri, false, settingsObserver) }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        runCatching {
            ContextCompat.registerReceiver(
                this,
                screenReceiver,
                filter,
                ContextCompat.RECEIVER_NOT_EXPORTED,
            )
        }
    }

    private fun unregisterWatchers() {
        if (!registeredObservers) return
        registeredObservers = false
        runCatching { contentResolver.unregisterContentObserver(settingsObserver) }
        runCatching { unregisterReceiver(screenReceiver) }
    }

    private fun refreshStateAndWatcher() {
        val appCtx = applicationContext
        val persistent = DeveloperPrivacyManager.isPersistentGuardEnabled(appCtx)
        val activeStealth = DeveloperPrivacyManager.isBankPrivacyActive(appCtx)
        if ((!persistent && !activeStealth) || !hasNotificationPermission(appCtx)) {
            if (!activeStealth) {
                DeveloperPrivacyManager.reconcileExternalChange(appCtx)
            }
            stopAndCleanup()
            return
        }
        runCatching {
            NotificationManagerCompat.from(appCtx).notify(
                NOTIF_ID_GUARD_STATUS,
                buildOngoingNotification(),
            )
        }
        val exposed = isDebuggingExposedNow(appCtx)
        cachedDebuggingExposed = exposed
        if (!exposed || !persistent) {
            lastAlertPkg = null
            cancelBankAlert(appCtx)
            stopWatcherLoop()
            return
        }
        if (screenInteractive && DeveloperPrivacyManager.hasUsageStatsPermission(appCtx)) {
            startWatcherLoop()
        } else {
            stopWatcherLoop()
        }
    }

    private fun startWatcherLoop() {
        if (watcherJob?.isActive == true) return
        lastQueryMs = (System.currentTimeMillis() - 3_000L).coerceAtLeast(0L)
        watcherJob = serviceScope.launch {
            while (isActive) {
                runCatching { pollForegroundBankApp() }
                delay(POLL_INTERVAL_MS)
            }
        }
    }

    private fun stopWatcherLoop() {
        watcherJob?.cancel()
        watcherJob = null
    }

    private fun pollForegroundBankApp() {
        val appCtx = applicationContext
        if (!screenInteractive ||
            !cachedDebuggingExposed ||
            !DeveloperPrivacyManager.hasUsageStatsPermission(appCtx)
        ) {
            return
        }
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return
        val nowMs = System.currentTimeMillis()
        val fromMs = (lastQueryMs - 500L).coerceAtLeast(0L)
        val events = usm.queryEvents(fromMs, nowMs) ?: return
        lastQueryMs = nowMs

        val resumeEventType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }

        val event = UsageEvents.Event()
        var latestPkg: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == resumeEventType) {
                val pkg = event.packageName?.trim().orEmpty()
                if (pkg.isNotEmpty()) {
                    latestPkg = pkg
                }
            }
        }
        val resumedPkg = latestPkg ?: return
        val customSafeApps = DeveloperPrivacyManager.getCustomSafeApps(appCtx)
        val watched = isWatchedBankPackage(resumedPkg, customSafeApps)
        if (!watched) {
            if (resumedPkg != appCtx.packageName && resumedPkg != SYSTEM_UI_PACKAGE) {
                lastAlertPkg = null
            }
            return
        }
        if (shouldTriggerBankAlert(
                foregroundPkg = resumedPkg,
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = lastAlertPkg,
                lastAlertAtMs = lastAlertAtMs,
                nowMs = nowMs,
            )
        ) {
            lastAlertPkg = resumedPkg
            lastAlertAtMs = nowMs
            postBankOpenAlert(resumedPkg)
        }
    }

    private fun postBankOpenAlert(bankPkg: String) {
        val appCtx = applicationContext
        if (!hasNotificationPermission(appCtx)) return
        ensureChannels(appCtx)
        val appLabel = runCatching {
            val info = appCtx.packageManager.getApplicationInfo(bankPkg, 0)
            appCtx.packageManager.getApplicationLabel(info).toString().trim()
        }.getOrNull()?.takeIf { it.isNotEmpty() } ?: bankPkg

        val hideIntent = Intent(Components.ACTION_HIDE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val hidePi = PendingIntent.getBroadcast(
            appCtx,
            REQ_ALERT_HIDE,
            hideIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val reopenIntent = Intent(Components.ACTION_LAUNCH_BANK_SAFE).apply {
            component = Components.quickActionActivity
            putExtra(Components.EXTRA_BANK_PACKAGE, bankPkg)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val reopenPi = PendingIntent.getActivity(
            appCtx,
            REQ_ALERT_REOPEN,
            reopenIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val title = appCtx.localizedString(
            CommonR.string.bank_guard_alert_title,
            "Debugging ON — %1\$s may block you",
            appLabel,
        )
        val body = appCtx.localizedString(
            CommonR.string.bank_guard_alert_body,
            "Tap here to hide USB Debugging right away for %1\$s.",
            appLabel,
        )
        val hideActionLabel = appCtx.localizedString(
            CommonR.string.bank_guard_alert_action_hide,
            "Hide Debugging Now",
        )
        val reopenActionLabel = appCtx.localizedString(
            CommonR.string.bank_guard_alert_action_reopen,
            "Hide & Open Bank",
        )

        val notification = NotificationCompat.Builder(appCtx, CHANNEL_ID_ALERT)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setAutoCancel(true)
            .setOnlyAlertOnce(false)
            .setContentIntent(hidePi)
            .addAction(0, hideActionLabel, hidePi)
            .addAction(0, reopenActionLabel, reopenPi)
            .build()

        runCatching {
            NotificationManagerCompat.from(appCtx).notify(NOTIF_ID_ALERT, notification)
        }
    }

    private fun buildOngoingNotification(): Notification {
        val appCtx = applicationContext
        val exposed = isDebuggingExposedNow(appCtx)

        val openIntent = Intent().apply {
            component = Components.mainActivity
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val openPi = PendingIntent.getActivity(
            appCtx,
            REQ_OPEN_APP,
            openIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        if (exposed) {
            val hideIntent = Intent(Components.ACTION_HIDE_BANK_STEALTH)
                .setComponent(Components.hotspotActionReceiver)
            val hidePi = PendingIntent.getBroadcast(
                appCtx,
                REQ_HIDE_ACTION,
                hideIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val title = appCtx.localizedString(
                CommonR.string.bank_guard_notif_exposed_title,
                "USB Debugging ON · Bank Warning",
            )
            val body = appCtx.localizedString(
                CommonR.string.bank_guard_notif_exposed_body,
                "Tap here to turn off USB Debugging before opening banking apps.",
            )
            val hideActionLabel = appCtx.localizedString(
                CommonR.string.bank_guard_action_hide,
                "Hide Debugging · Bank",
            )
            val openAppLabel = appCtx.localizedString(
                CommonR.string.bank_guard_action_open_app,
                "Open FlClash",
            )
            return NotificationCompat.Builder(appCtx, CHANNEL_ID_STATUS)
                .setSmallIcon(CommonR.drawable.ic_alert_shield)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(hidePi)
                .addAction(0, hideActionLabel, hidePi)
                .addAction(0, openAppLabel, openPi)
                .build()
        }

        val deadlineMs = DeveloperPrivacyManager.readAutoRestoreDeadlineMs(appCtx)
        val remainingMin = if (deadlineMs > System.currentTimeMillis()) {
            ((deadlineMs - System.currentTimeMillis() + 59_999L) / 60_000L).toInt().coerceAtLeast(1)
        } else {
            0
        }
        val title = appCtx.localizedString(
            CommonR.string.bank_guard_notif_safe_title,
            "Debugging hidden · Safe for banking",
        )
        val baseBody = appCtx.localizedString(
            CommonR.string.bank_mode_notif_body,
            "Tap below when done banking to restore USB Debugging.",
        )
        val body = if (remainingMin > 0) {
            val timerLine = appCtx.localizedString(
                CommonR.string.bank_mode_notif_body_timer,
                "Auto-restores in ~%1\$d min. Tap below to restore now.",
                remainingMin,
            )
            "$baseBody\n$timerLine"
        } else {
            baseBody
        }
        val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val restorePi = PendingIntent.getBroadcast(
            appCtx,
            REQ_RESTORE_ACTION,
            restoreIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val restoreActionLabel = appCtx.localizedString(
            CommonR.string.bank_mode_notif_action_restore,
            "Done · Restore Debugging",
        )
        val openAppLabel = appCtx.localizedString(
            CommonR.string.bank_guard_action_open_app,
            "Open FlClash",
        )
        return NotificationCompat.Builder(appCtx, CHANNEL_ID_STATUS)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(baseBody)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(restorePi)
            .addAction(0, restoreActionLabel, restorePi)
            .addAction(0, openAppLabel, openPi)
            .build()
    }

    private fun startForegroundCompat(notification: Notification): Boolean {
        return runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIF_ID_GUARD_STATUS,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(NOTIF_ID_GUARD_STATUS, notification)
            }
            true
        }.getOrElse { error ->
            GlobalState.log("BankGuardService startForeground failed: $error")
            stopSelf()
            false
        }
    }

    private fun stopAndCleanup() {
        stopWatcherLoop()
        unregisterWatchers()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        cancelBankAlert(applicationContext)
        NotificationManagerCompat.from(applicationContext).cancel(NOTIF_ID_GUARD_STATUS)
        stopSelf()
    }

    companion object {
        internal const val NOTIFICATION_ID = 9341
        private const val CHANNEL_ID_STATUS = "flclash_bank_guard_status"
        private const val CHANNEL_ID_ALERT = "flclash_bank_guard_alert"
        private const val NOTIF_ID_ALERT = 9345
        private const val NOTIF_ID_GUARD_STATUS = 9346
        private const val REQ_OPEN_APP = 9350
        private const val REQ_HIDE_ACTION = 9351
        private const val REQ_RESTORE_ACTION = 9352
        private const val REQ_ALERT_HIDE = 9353
        private const val REQ_ALERT_REOPEN = 9354
        private const val POLL_INTERVAL_MS = 1_800L
        private const val SETTINGS_DEBOUNCE_MS = 180L
        private const val SYSTEM_UI_PACKAGE = "com.android.systemui"
        private const val ACTION_STOP = "com.follow.clash.bankguard.STOP"

        fun hasNotificationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
            return ContextCompat.checkSelfPermission(
                context.applicationContext,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }

        internal fun isDebuggingExposedNow(context: Context): Boolean {
            val app = context.applicationContext
            val usb = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_USB)
            val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_WIFI)
            } else {
                false
            }
            val waitDbg = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
            val devExposed = DeveloperPrivacyManager.resolveStealthMode(app) == DeveloperPrivacyManager.STEALTH_MODE_FULL &&
                DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
            return usb || wifi || waitDbg || devExposed
        }

        fun ensureChannel(context: Context) = ensureChannels(context)

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val app = context.applicationContext
            val nm = app.getSystemService(NotificationManager::class.java) ?: return
            val statusChannel = NotificationChannel(
                CHANNEL_ID_STATUS,
                app.localizedString(
                    CommonR.string.bank_guard_channel_status,
                    "Bank Guard (Ongoing)",
                ),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                setShowBadge(false)
            }
            val alertChannel = NotificationChannel(
                CHANNEL_ID_ALERT,
                app.localizedString(
                    CommonR.string.bank_guard_channel_alert,
                    "Banking App Debugging Alert",
                ),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                enableVibration(true)
            }
            runCatching {
                nm.createNotificationChannel(statusChannel)
                nm.createNotificationChannel(alertChannel)
            }
        }

        fun postDirectNotification(context: Context) {
            val app = context.applicationContext
            if (!hasNotificationPermission(app)) return
            ensureChannels(app)
            val manager = NotificationManagerCompat.from(app)
            val title = app.localizedString(
                CommonR.string.bank_guard_notif_safe_title,
                "Debugging hidden · Safe for banking",
            )
            val body = app.localizedString(
                CommonR.string.bank_mode_notif_body,
                "Tap below when done banking to restore USB Debugging.",
            )
            val notification = NotificationCompat.Builder(app, CHANNEL_ID_STATUS)
                .setSmallIcon(CommonR.drawable.ic_alert_shield)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .build()
            runCatching { manager.notify(NOTIFICATION_ID, notification) }
        }

        fun cancelNotification(context: Context) {
            val app = context.applicationContext
            runCatching { NotificationManagerCompat.from(app).cancel(NOTIFICATION_ID) }
        }

        fun cancelBankAlert(context: Context) {
            runCatching {
                NotificationManagerCompat.from(context.applicationContext).cancel(NOTIF_ID_ALERT)
            }
        }

        fun sync(context: Context): Boolean {
            val app = context.applicationContext
            val persistent = DeveloperPrivacyManager.isPersistentGuardEnabled(app)
            val outcome = syncBankGuard(AndroidBankGuardHost(app, persistent))
            if (!persistent) {
                cancelBankAlert(app)
            }
            return outcome != GuardSyncOutcome.STOPPED
        }

        private class AndroidBankGuardHost(
            private val app: Context,
            private val persistent: Boolean,
        ) : BankGuardHost {
            override val isBankPrivacyActive: Boolean
                get() = persistent

            override val hasNotificationPermission: Boolean
                get() = BankGuardService.hasNotificationPermission(app)

            override fun ensureChannel() = BankGuardService.ensureChannels(app)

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
