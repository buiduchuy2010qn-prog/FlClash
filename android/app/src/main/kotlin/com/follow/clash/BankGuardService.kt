package com.follow.clash

import android.Manifest
import android.annotation.SuppressLint
import android.app.AppOpsManager
import android.app.ForegroundServiceStartNotAllowedException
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
import android.os.SystemClock
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.QuickActionAuth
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

class BankGuardService : Service() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val debouncedRefreshTask = Runnable {
        serviceScope.launch {
            runCatching { DeveloperPrivacyManager.reconcileExternalChange(applicationContext) }
            runCatching { refreshStateAndWatcher() }
        }
    }

    private val watcherLock = Any()
    private var watcherJob: Job? = null
    private var lastQueryMs: Long = 0L
    private var lastAlertPkg: String? = null
    private var lastAlertAtMs: Long = 0L

    @Volatile
    private var screenInteractive: Boolean = true

    @Volatile
    private var cachedDebuggingExposed: Boolean = false

    @Volatile
    private var lastExposureSyncMonoMs: Long = 0L

    @Volatile
    private var registeredObservers: Boolean = false

    private val settingsObserver = object : ContentObserver(mainHandler) {
        override fun onChange(selfChange: Boolean, uri: Uri?) {
            scheduleRefreshState()
        }
    }

    private var usageOpsManager: AppOpsManager? = null

    private val usageOpListener = AppOpsManager.OnOpChangedListener { _, _ ->
        scheduleRefreshState(delayMs = 0L)
    }

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    synchronized(watcherLock) {
                        screenInteractive = false
                        stopWatcherLoopLocked()
                    }
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    synchronized(watcherLock) {
                        screenInteractive = true
                    }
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
        val ongoing = buildOngoingNotification(applicationContext)
        if (!startForegroundCompat(ongoing)) {
            if (DeveloperPrivacyManager.isPersistentGuardEnabled(applicationContext) &&
                hasNotificationPermission(applicationContext)
            ) {
                postDirectNotification(applicationContext)
            }
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_STOP ||
            !DeveloperPrivacyManager.isPersistentGuardEnabled(applicationContext) ||
            !hasNotificationPermission(applicationContext)
        ) {
            stopAndCleanup()
            return START_NOT_STICKY
        }
        isServiceRunning = true
        NotificationManagerCompat.from(applicationContext).cancel(
            DeveloperPrivacyManager.NOTIF_ID_BANK_STEALTH,
        )
        scheduleRefreshState(delayMs = 0L)
        return START_STICKY
    }

    override fun onDestroy() {
        isServiceRunning = false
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
        // SCREEN_ON, SCREEN_OFF, and USER_PRESENT are OS protected broadcasts, and
        // SystemUI sends USER_PRESENT from an app UID on Android 14-16, which a
        // RECEIVER_NOT_EXPORTED receiver never receives.
        runCatching {
            ContextCompat.registerReceiver(
                this,
                screenReceiver,
                filter,
                ContextCompat.RECEIVER_EXPORTED,
            )
        }
        runCatching {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return@runCatching
            appOps.startWatchingMode(AppOpsManager.OPSTR_GET_USAGE_STATS, packageName, usageOpListener)
            usageOpsManager = appOps
        }
    }

    private fun unregisterWatchers() {
        if (!registeredObservers) return
        registeredObservers = false
        runCatching { contentResolver.unregisterContentObserver(settingsObserver) }
        runCatching { unregisterReceiver(screenReceiver) }
        runCatching { usageOpsManager?.stopWatchingMode(usageOpListener) }
        usageOpsManager = null
    }

    @SuppressLint("MissingPermission")
    private fun refreshStateAndWatcher() {
        val appCtx = applicationContext
        if (!DeveloperPrivacyManager.isPersistentGuardEnabled(appCtx) ||
            !hasNotificationPermission(appCtx)
        ) {
            stopAndCleanup()
            return
        }
        runCatching {
            NotificationManagerCompat.from(appCtx).notify(
                NOTIF_ID_GUARD_STATUS,
                buildOngoingNotification(appCtx),
            )
        }
        val exposed = isDebuggingExposedNow(appCtx)
        cachedDebuggingExposed = exposed
        lastExposureSyncMonoMs = SystemClock.elapsedRealtime()
        if (!exposed) {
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
        synchronized(watcherLock) {
            if (!screenInteractive || watcherJob?.isActive == true) return
            lastQueryMs = (System.currentTimeMillis() - INITIAL_QUERY_LOOKBACK_MS).coerceAtLeast(0L)
            watcherJob = serviceScope.launch {
                var consecutiveIdlePolls = 0
                while (isActive) {
                    val transitioned = runCatching { pollForegroundBankApp() }.getOrDefault(false)
                    consecutiveIdlePolls = if (transitioned) {
                        0
                    } else {
                        (consecutiveIdlePolls + 1).coerceAtMost(BANK_POLL_STEADY_THRESHOLD)
                    }
                    delay(
                        computeBankPollDelayMs(
                            hadForegroundTransition = transitioned,
                            consecutiveIdlePolls = consecutiveIdlePolls,
                            bankAlertActive = lastAlertPkg != null,
                        ),
                    )
                }
            }
        }
    }

    private fun stopWatcherLoop() {
        synchronized(watcherLock) {
            stopWatcherLoopLocked()
        }
    }

    private fun stopWatcherLoopLocked() {
        watcherJob?.cancel()
        watcherJob = null
    }

    private fun pollForegroundBankApp(): Boolean {
        val appCtx = applicationContext
        if (!screenInteractive ||
            !DeveloperPrivacyManager.hasUsageStatsPermission(appCtx)
        ) {
            return false
        }
        val nowMonoMs = SystemClock.elapsedRealtime()
        val exposed = if (shouldRecheckExposureForPoll(lastExposureSyncMonoMs, nowMonoMs, lastAlertPkg != null)) {
            val fresh = isDebuggingExposedNow(appCtx)
            cachedDebuggingExposed = fresh
            lastExposureSyncMonoMs = nowMonoMs
            fresh
        } else {
            cachedDebuggingExposed
        }
        if (!exposed) {
            lastAlertPkg = null
            cancelBankAlert(appCtx)
            postDirectNotification(appCtx)
            stopWatcherLoop()
            return false
        }
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return false
        val nowMs = System.currentTimeMillis()
        val fromMs = computeUsageQueryStartMs(lastQueryMs, nowMs)
        val events = usm.queryEvents(fromMs, nowMs) ?: return false
        lastQueryMs = nowMs

        val resumeEventType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }

        val event = UsageEvents.Event()
        val resumedPackages = mutableListOf<String>()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == resumeEventType) {
                val pkg = event.packageName?.trim().orEmpty()
                if (pkg.isNotEmpty()) resumedPackages.add(pkg)
            }
        }
        val resumedPkg = resolveForegroundResumedPackage(resumedPackages) ?: return false
        val customSafeApps = DeveloperPrivacyManager.getCustomSafeApps(appCtx)
        val watched = isWatchedBankPackage(resumedPkg, customSafeApps)
        if (!watched) {
            if (shouldDismissBankAlertOnResume(
                    resumedPkg = resumedPkg,
                    selfPackageName = appCtx.packageName,
                    watched = false,
                    hasActiveAlert = lastAlertPkg != null,
                )
            ) {
                lastAlertPkg = null
                cancelBankAlert(appCtx)
            }
            return true
        }
        if (lastAlertAtMs > nowMonoMs) {
            lastAlertAtMs = 0L
        }
        if (shouldTriggerBankAlert(
                foregroundPkg = resumedPkg,
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = lastAlertPkg,
                lastAlertAtMs = lastAlertAtMs,
                nowMs = nowMonoMs,
            )
        ) {
            lastAlertPkg = resumedPkg
            lastAlertAtMs = nowMonoMs
            postBankOpenAlert(resumedPkg)
        }
        return true
    }

    @SuppressLint("MissingPermission")
    private fun postBankOpenAlert(bankPkg: String) {
        val appCtx = applicationContext
        if (!hasNotificationPermission(appCtx)) return
        ensureChannels(appCtx)
        val appLabel = runCatching {
            val info = appCtx.packageManager.getApplicationInfo(bankPkg, 0)
            appCtx.packageManager.getApplicationLabel(info).toString().trim()
        }.getOrNull()?.takeIf { it.isNotEmpty() } ?: bankPkg

        val hideIntent = Intent(Components.ACTION_HIDE_BANK_PRIVACY)
            .setComponent(Components.bankPrivacyActionReceiver)
        val hidePi = PendingIntent.getBroadcast(
            appCtx,
            REQ_ALERT_HIDE,
            hideIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val reopenIntent = QuickActionAuth.attach(
            appCtx,
            Intent(Components.ACTION_LAUNCH_BANK_SAFE).apply {
                component = Components.quickActionActivity
                putExtra(Components.EXTRA_BANK_PACKAGE, bankPkg)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            },
        )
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

    private fun startForegroundCompat(notification: Notification): Boolean = try {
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
    } catch (error: SecurityException) {
        GlobalState.log("BankGuardService startForeground denied: $error")
        false
    } catch (error: IllegalStateException) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            error is ForegroundServiceStartNotAllowedException
        ) {
            GlobalState.log(
                "BankGuardService startForeground deferred on API ${Build.VERSION.SDK_INT}: ${error.message}",
            )
        } else if (Build.VERSION.SDK_INT >= ANDROID_15_API_LEVEL) {
            GlobalState.log(
                "BankGuardService startForeground disallowed on Android 15+: ${error.message}",
            )
        } else {
            GlobalState.log("BankGuardService startForeground disallowed: $error")
        }
        false
    }

    private fun stopAndCleanup() {
        isServiceRunning = false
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
        @Volatile
        internal var isServiceRunning: Boolean = false
        private const val CHANNEL_ID_STATUS = "flclash_bank_guard_status"
        private const val CHANNEL_ID_ALERT = "flclash_bank_guard_alert"
        private const val NOTIF_ID_ALERT = 9345
        private const val NOTIF_ID_GUARD_STATUS = 9346
        private const val REQ_OPEN_APP = 9350
        private const val REQ_HIDE_ACTION = 9351
        private const val REQ_RESTORE_ACTION = 9352
        private const val REQ_ALERT_HIDE = 9353
        private const val REQ_ALERT_REOPEN = 9354
        private const val SETTINGS_DEBOUNCE_MS = 180L
        private const val INITIAL_QUERY_LOOKBACK_MS = 3_000L
        private const val QUERY_OVERLAP_MS = 500L
        private const val ACTION_STOP = "com.follow.clash.bankguard.STOP"
        private const val ANDROID_15_API_LEVEL = 35

        internal fun computeUsageQueryStartMs(lastQueryMs: Long, nowMs: Long): Long {
            if (lastQueryMs <= 0L || nowMs < lastQueryMs) {
                return (nowMs - INITIAL_QUERY_LOOKBACK_MS).coerceAtLeast(0L)
            }
            return (lastQueryMs - QUERY_OVERLAP_MS).coerceAtLeast(0L)
        }

        internal fun shouldRecheckExposureForPoll(
            lastSyncMonoMs: Long,
            nowMonoMs: Long,
            hasActiveAlert: Boolean,
        ): Boolean = hasActiveAlert || shouldRecheckDebuggingExposure(lastSyncMonoMs, nowMonoMs)

        fun hasNotificationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
            return ContextCompat.checkSelfPermission(
                context.applicationContext,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }

        internal fun isDebuggingExposed(
            effectiveMode: String,
            stealthActive: Boolean,
            dev: Boolean,
            usb: Boolean,
            wifi: Boolean,
            waitForDebugger: Boolean,
        ): Boolean {
            if (stealthActive &&
                effectiveMode == DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT &&
                !dev && !wifi && !waitForDebugger
            ) {
                return false
            }
            val devExposed = effectiveMode == DeveloperPrivacyManager.STEALTH_MODE_FULL && dev
            return usb || wifi || waitForDebugger || devExposed
        }

        internal fun isDebuggingExposedNow(context: Context): Boolean {
            val app = context.applicationContext
            val dev = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
            val usb = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_USB)
            val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_WIFI)
            } else {
                false
            }
            val waitDbg = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
            val stealthActive = DeveloperPrivacyManager.prefs(app)
                .getBoolean(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            return isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.resolveEffectiveStealthMode(app),
                stealthActive = stealthActive,
                dev = dev,
                usb = usb,
                wifi = wifi,
                waitForDebugger = waitDbg,
            )
        }

        fun ensureChannel(context: Context) = ensureChannels(context)

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val app = context.applicationContext
            val nm = app.getSystemService(NotificationManager::class.java) ?: return
            val statusChannel = NotificationChannel(
                CHANNEL_ID_STATUS,
                app.localizedString(CommonR.string.bank_guard_channel_status, "Bank Guard (Ongoing)"),
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                setShowBadge(false)
            }
            val alertChannel = NotificationChannel(
                CHANNEL_ID_ALERT,
                app.localizedString(CommonR.string.bank_guard_channel_alert, "Banking App Debugging Alert"),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                enableVibration(true)
            }
            runCatching {
                nm.createNotificationChannel(statusChannel)
                nm.createNotificationChannel(alertChannel)
            }
        }

        fun buildOngoingNotification(context: Context): Notification {
            val appCtx = context.applicationContext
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
                val hideIntent = Intent(Components.ACTION_HIDE_BANK_PRIVACY)
                    .setComponent(Components.bankPrivacyActionReceiver)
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
            val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_PRIVACY)
                .setComponent(Components.bankPrivacyActionReceiver)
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

        @SuppressLint("MissingPermission")
        internal fun postDirectNotification(context: Context) {
            val app = context.applicationContext
            if (!hasNotificationPermission(app)) return
            ensureChannels(app)
            val manager = app.getSystemService(NotificationManager::class.java) ?: return
            runCatching { manager.notify(NOTIF_ID_GUARD_STATUS, buildOngoingNotification(app)) }
        }

        fun cancelNotification(context: Context) {
            val app = context.applicationContext
            val manager = app.getSystemService(NotificationManager::class.java) ?: return
            runCatching {
                manager.cancel(NOTIFICATION_ID)
                manager.cancel(NOTIF_ID_GUARD_STATUS)
            }
        }

        fun cancelBankAlert(context: Context) {
            runCatching {
                NotificationManagerCompat.from(context.applicationContext).cancel(NOTIF_ID_ALERT)
            }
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
                get() = DeveloperPrivacyManager.isPersistentGuardEnabled(app)

            override val hasNotificationPermission: Boolean
                get() = BankGuardService.hasNotificationPermission(app)

            override fun ensureChannel() = BankGuardService.ensureChannels(app)

            override fun startForegroundService() {
                try {
                    ContextCompat.startForegroundService(app, Intent(app, BankGuardService::class.java))
                } catch (error: IllegalStateException) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        error is ForegroundServiceStartNotAllowedException
                    ) {
                        GlobalState.log(
                            "BankGuardService FGS start deferred on API ${Build.VERSION.SDK_INT}: ${error.message}",
                        )
                    } else if (Build.VERSION.SDK_INT >= ANDROID_15_API_LEVEL) {
                        GlobalState.log(
                            "BankGuardService startForegroundService failed on Android 15+: ${error.message}",
                        )
                    }
                    throw error
                }
            }

            override fun stopService() {
                cancelBankAlert(app)
                app.stopService(Intent(app, BankGuardService::class.java))
            }

            override fun postFallbackNotification(notificationId: Int) {
                BankGuardService.postDirectNotification(app)
            }

            override fun cancelNotification(notificationId: Int) {
                val manager = app.getSystemService(NotificationManager::class.java) ?: return
                runCatching { manager.cancel(NOTIF_ID_GUARD_STATUS) }
            }
        }
    }
}
