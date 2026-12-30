package com.follow.clash.adbpair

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
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.RemoteInput
import androidx.core.content.ContextCompat
import com.follow.clash.BankModeTileService
import com.follow.clash.common.Components
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import java.util.ArrayDeque
import java.util.concurrent.atomic.AtomicBoolean

class AdbPairingService : Service() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val queueLock = Any()
    private val resolveQueue = ArrayDeque<NsdServiceInfo>()

    @Volatile
    private var destroyed: Boolean = false

    private var multicastLock: WifiManager.MulticastLock? = null
    private var nsdManager: NsdManager? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var activeInfoCallback: Any? = null
    private var resolving = false
    private var timeoutRunnable: Runnable? = null

    @Volatile
    private var detectedPort: Int = -1

    @Volatile
    private var detectedHost: String = "127.0.0.1"

    private val verifying = AtomicBoolean(false)

    private val isVerifying: Boolean
        get() = verifying.get()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopAndDismiss()
                return START_NOT_STICKY
            }
            ACTION_OPEN_SETTINGS -> {
                AdbPairClient.openWirelessDebuggingSettings(this)
                return START_NOT_STICKY
            }
            ACTION_SUBMIT_CODE -> {
                isRunning = true
                val code = intent.getStringExtra(EXTRA_CODE).orEmpty().trim()
                val port = intent.getIntExtra(EXTRA_PORT, detectedPort)
                val host = intent.getStringExtra(EXTRA_HOST)?.takeIf { it.isNotBlank() } ?: detectedHost
                ensureChannel(this)
                val workingNotif = buildWorkingNotification()
                if (!promoteForegroundOrNotify(workingNotif)) {
                    stopAndDismiss()
                    return START_NOT_STICKY
                }
                handleSubmittedCode(code, host, port)
                return START_NOT_STICKY
            }
            else -> {
                isRunning = true
                isVerifyingCode = false
                lastError = ""
                ensureChannel(this)
                detectedPort = -1
                val searchingNotif = buildSearchingNotification()
                if (!promoteForegroundOrNotify(searchingNotif)) {
                    stopAndDismiss()
                    return START_NOT_STICKY
                }
                val cachedPort = AdbPairClient.latestDiscoveredPairingPort
                if (AdbPorts.isValidPort(cachedPort)) {
                    val cachedHost = AdbPairClient.latestDiscoveredPairingHost
                    serviceScope.launch {
                        val listening = AdbPorts.isEndpointListening(cachedHost, cachedPort, 250) ||
                            AdbPorts.isPortListening(cachedPort, 250)
                        if (!destroyed && !AdbPorts.isValidPort(detectedPort) && listening) {
                            detectedPort = cachedPort
                            detectedHost = cachedHost
                            notifyForeground(buildFoundNotification(cachedPort, detectedHost, null, alert = false))
                        }
                    }
                }
                startDiscovery()
                scheduleAutoTimeout()
                return START_NOT_STICKY
            }
        }
    }

    override fun onDestroy() {
        destroyed = true
        isRunning = false
        isVerifyingCode = false
        cleanupDiscovery()
        timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        timeoutRunnable = null
        serviceScope.cancel()
        super.onDestroy()
    }

    private fun promoteForegroundOrNotify(notification: Notification): Boolean {
        if (startForegroundCompat(notification)) return true
        return false
    }

    private fun startForegroundCompat(notification: Notification): Boolean = runCatching {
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
    }.getOrDefault(false)

    private fun scheduleAutoTimeout() {
        timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        val task = Runnable { stopAndDismiss() }
        timeoutRunnable = task
        mainHandler.postDelayed(task, AUTO_TIMEOUT_MS)
    }

    private fun stopAndDismiss() {
        isRunning = false
        isVerifyingCode = false
        cleanupDiscovery()
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        }
        NotificationManagerCompat.from(this).cancel(NOTIFICATION_ID)
        stopSelf()
    }

    @SuppressLint("WifiManagerPotentialLeak")
    private fun acquireMulticastLock() {
        if (multicastLock?.isHeld == true) return
        val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
        runCatching {
            val lock = wm.createMulticastLock("flclash:adb_pair_mdns")
            lock.setReferenceCounted(false)
            lock.acquire()
            multicastLock = lock
        }
    }

    private fun releaseMulticastLock() {
        runCatching {
            if (multicastLock?.isHeld == true) {
                multicastLock?.release()
            }
        }
        multicastLock = null
    }

    private fun startDiscovery() {
        cleanupDiscovery()
        acquireMulticastLock()
        val nsd = applicationContext.getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return
        nsdManager = nsd
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) = Unit
            override fun onDiscoveryStopped(serviceType: String) = Unit
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) = Unit
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) = Unit

            override fun onServiceLost(serviceInfo: NsdServiceInfo) {
                val snapPort = detectedPort
                val snapHost = detectedHost
                serviceScope.launch {
                    val stillUp = AdbPorts.isValidPort(snapPort) &&
                        (AdbPorts.isEndpointListening(snapHost, snapPort, 200) ||
                            AdbPorts.isPortListening(snapPort, 200))
                    if (!stillUp && detectedPort == snapPort) {
                        detectedPort = -1
                        AdbPairClient.clearDiscoveredPairingEndpoint()
                        if (!isVerifying) {
                            notifyForeground(buildSearchingNotification())
                        }
                    }
                }
            }

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                resolveDiscoveredService(nsd, serviceInfo)
            }
        }
        discoveryListener = listener
        runCatching {
            nsd.discoverServices(NSD_PAIRING_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        }
    }

    private fun resolveDiscoveredService(nsd: NsdManager, info: NsdServiceInfo) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            unregisterActiveInfoCallback(nsd)
            val callback = object : NsdManager.ServiceInfoCallback {
                override fun onServiceInfoCallbackRegistrationFailed(errorCode: Int) = Unit
                override fun onServiceInfoCallbackUnregistered() = Unit

                override fun onServiceLost() {
                    if (destroyed) return
                    val snapPort = detectedPort
                    val snapHost = detectedHost
                    serviceScope.launch {
                        val stillUp = AdbPorts.isValidPort(snapPort) &&
                            (AdbPorts.isEndpointListening(snapHost, snapPort, 200) ||
                                AdbPorts.isPortListening(snapPort, 200))
                        if (!stillUp && detectedPort == snapPort) {
                            detectedPort = -1
                            AdbPairClient.clearDiscoveredPairingEndpoint()
                            if (!isVerifying) {
                                notifyForeground(buildSearchingNotification())
                            }
                        }
                    }
                }

                override fun onServiceUpdated(updated: NsdServiceInfo) {
                    if (destroyed) return
                    val port = updated.port
                    val host = AdbPorts.preferIpv4Address(updated.hostAddresses) ?: "127.0.0.1"
                    if (AdbPorts.isValidPort(port)) {
                        onPairingPortDetected(host, port)
                    }
                }
            }
            activeInfoCallback = callback
            runCatching {
                nsd.registerServiceInfoCallback(info, AdbPorts.safeNsdExecutor, callback)
            }
            return
        }
        synchronized(queueLock) {
            resolveQueue.add(info)
        }
        resolveNextLegacy()
    }

    @Suppress("DEPRECATION")
    private fun resolveNextLegacy() {
        val next: NsdServiceInfo
        val nsd: NsdManager
        synchronized(queueLock) {
            if (resolving || resolveQueue.isEmpty()) return
            nsd = nsdManager ?: return
            next = resolveQueue.poll() ?: return
            resolving = true
        }
        runCatching {
            nsd.resolveService(
                next,
                object : NsdManager.ResolveListener {
                    override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {
                        synchronized(queueLock) { resolving = false }
                        mainHandler.postDelayed(::resolveNextLegacy, 250L)
                    }

                    override fun onServiceResolved(resolved: NsdServiceInfo) {
                        val port = resolved.port
                        val host = AdbPorts.preferIpv4Address(listOfNotNull(resolved.host)) ?: "127.0.0.1"
                        if (AdbPorts.isValidPort(port)) {
                            onPairingPortDetected(host, port)
                        }
                        synchronized(queueLock) { resolving = false }
                        resolveNextLegacy()
                    }
                },
            )
        }.onFailure {
            synchronized(queueLock) { resolving = false }
        }
    }

    private fun onPairingPortDetected(host: String, port: Int) {
        val changed = detectedPort != port
        detectedPort = port
        detectedHost = host
        AdbPairClient.setDiscoveredPairingEndpoint(host, port)
        if (!isVerifying) {
            notifyForeground(buildFoundNotification(port, host, errorMessage = null, alert = changed))
        }
    }

    private fun handleSubmittedCode(code: String, host: String, port: Int) {
        if (!tryBeginVerification(verifying)) return
        val parsed = AdbPorts.parsePairingInput(code)
        if (parsed == null) {
            verifying.set(false)
            isVerifyingCode = false
            val errMsg = localizedString(
                CommonR.string.adb_err_invalid_code_or_port,
                "Invalid code — enter 6 digits, or PORT CODE (e.g. 34547 684442)",
            )
            recordOutcome(ok = false, message = errMsg)
            val retryPort = detectedPort.takeIf(AdbPorts::isValidPort)
                ?: port.takeIf(AdbPorts::isValidPort)
            val notif = if (retryPort != null) {
                buildFoundNotification(retryPort, host.ifBlank { detectedHost }, errorMessage = errMsg, alert = true)
            } else {
                buildRetrySearchingNotification(errMsg)
            }
            notifyForeground(notif)
            scheduleAutoTimeout()
            return
        }
        val cleanCode = parsed.code
        val cleanHost = parsed.host ?: host
        isVerifyingCode = true
        runCatching {
            serviceScope.launch {
                try {
                    val effectivePort = parsed.port ?: when {
                        AdbPorts.isValidPort(detectedPort) -> detectedPort
                        AdbPorts.isValidPort(port) -> port
                        else -> AdbPairClient.latestDiscoveredPairingPort
                    }
                    val res = if (AdbPorts.isValidPort(effectivePort)) {
                        val primaryHost = AdbPairClient.pickReachablePairHost(cleanHost, effectivePort)
                        val firstTry = AdbPairClient.pair(applicationContext, primaryHost, effectivePort, cleanCode)
                        val altHost = AdbPairClient.orderedPairHosts(cleanHost).firstOrNull { it != primaryHost }
                        if (firstTry.ok || firstTry.rejected || altHost == null) {
                            firstTry
                        } else {
                            AdbPairClient.pair(applicationContext, altHost, effectivePort, cleanCode)
                        }
                    } else {
                        AdbPairClient.pairWithAutoDiscovery(applicationContext, cleanCode)
                    }

                    if (res.ok) {
                        verifying.set(false)
                        isVerifyingCode = false
                        recordOutcome(ok = true, message = res.message)
                        val grantRes = runCatching {
                            AdbShellGrant.grantWriteSecureSettingsViaAdb(
                                applicationContext,
                                postPairDelayMs = 400L,
                            )
                        }.getOrNull()
                        AdbTetherLauncher.resetWarmCooldown()
                        AdbTetherLauncher.ensureDaemonWarmAsync(applicationContext)
                        BankModeTileService.requestSync(applicationContext)
                        VpnWidgetController.refreshNow(applicationContext)
                        postSuccessNotification(permissionGranted = grantRes?.granted == true)
                        mainHandler.post { stopAndDismiss() }
                    } else {
                        verifying.set(false)
                        isVerifyingCode = false
                        recordOutcome(ok = false, message = res.message)
                        val retryPort = detectedPort.takeIf(AdbPorts::isValidPort)
                            ?: effectivePort.takeIf(AdbPorts::isValidPort)
                        val notif = if (retryPort != null) {
                            buildFoundNotification(retryPort, cleanHost.ifBlank { detectedHost }, errorMessage = res.message, alert = true)
                        } else {
                            buildRetrySearchingNotification(res.message)
                        }
                        notifyForeground(notif)
                        scheduleAutoTimeout()
                    }
                } finally {
                    verifying.set(false)
                    isVerifyingCode = false
                }
            }
        }.onFailure {
            verifying.set(false)
            isVerifyingCode = false
        }
    }

    private fun unregisterActiveInfoCallback(nsd: NsdManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val cb = activeInfoCallback as? NsdManager.ServiceInfoCallback
            if (cb != null) {
                runCatching { nsd.unregisterServiceInfoCallback(cb) }
            }
        }
        activeInfoCallback = null
    }

    private fun cleanupDiscovery() {
        val nsd = nsdManager
        if (nsd != null) {
            unregisterActiveInfoCallback(nsd)
            discoveryListener?.let { listener ->
                runCatching { nsd.stopServiceDiscovery(listener) }
            }
        }
        discoveryListener = null
        nsdManager = null
        synchronized(queueLock) {
            resolveQueue.clear()
            resolving = false
        }
        releaseMulticastLock()
    }

    @SuppressLint("MissingPermission")
    private fun notifyForeground(notification: Notification) {
        if (!hasNotificationPermission(this)) return
        NotificationManagerCompat.from(this).notify(NOTIFICATION_ID, notification)
    }

    @SuppressLint("MissingPermission")
    private fun postSuccessNotification(permissionGranted: Boolean) {
        if (!hasNotificationPermission(this)) return
        ensureChannel(this)
        val title = localizedString(CommonR.string.adb_pair_success_title, "Wireless ADB paired!")
        val body = if (permissionGranted) {
            localizedString(
                CommonR.string.adb_pair_success_granted_body,
                "Paired and granted Bank Privacy permission automatically.",
            )
        } else {
            localizedString(
                CommonR.string.adb_pair_success_body,
                "Ready for 1-tap Bank Privacy permission grant on this device.",
            )
        }
        val notif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build()
        NotificationManagerCompat.from(this).notify(NOTIFICATION_SUCCESS_ID, notif)
    }

    private fun buildReplyAction(
        host: String,
        port: Int,
        portDetected: Boolean,
    ): NotificationCompat.Action {
        val replyIntent = Intent(this, AdbPairInputReceiver::class.java).apply {
            action = AdbPairInputReceiver.ACTION_SUBMIT_CODE
            putExtra(AdbPairInputReceiver.EXTRA_HOST, host)
            if (portDetected && AdbPorts.isValidPort(port)) {
                putExtra(AdbPairInputReceiver.EXTRA_PORT, port)
            }
        }
        val replyFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val replyPending = PendingIntent.getBroadcast(this, REQ_REPLY, replyIntent, replyFlags)

        val hint = if (portDetected) {
            localizedString(CommonR.string.adb_pair_input_hint, "Enter 6-digit pairing code")
        } else {
            localizedString(
                CommonR.string.adb_pair_input_port_code_hint,
                "6-digit code, or: port code (e.g. 34547 684442)",
            )
        }
        val actionLabel = if (portDetected) {
            localizedString(CommonR.string.adb_pair_action_enter_code, "Enter 6-digit code")
        } else {
            localizedString(CommonR.string.adb_pair_action_enter_port_code, "Enter port & code")
        }
        val remoteInput = RemoteInput.Builder(AdbPairInputReceiver.KEY_PAIR_CODE)
            .setLabel(hint)
            .build()
        return NotificationCompat.Action.Builder(
            android.R.drawable.ic_menu_send,
            actionLabel,
            replyPending,
        )
            .addRemoteInput(remoteInput)
            .build()
    }

    private fun buildSearchingNotification(): Notification {
        val title = localizedString(
            CommonR.string.adb_pair_searching_title,
            "Searching for Wireless Debugging pairing code…",
        )
        val body = localizedString(
            CommonR.string.adb_pair_searching_body,
            "Open Wireless Debugging and tap Pair device with pairing code. If port scan is blocked, tap Enter port & code and type PORT CODE (e.g. 34547 684442).",
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(buildReplyAction(detectedHost, -1, portDetected = false))
            .addAction(
                0,
                localizedString(CommonR.string.adb_pair_action_open_settings, "Open Wireless Debugging"),
                buildOpenSettingsPendingIntent(),
            )
            .addAction(
                0,
                localizedString(CommonR.string.adb_pair_action_stop, "Stop"),
                buildStopPendingIntent(),
            )
            .build()
    }

    private fun buildFoundNotification(
        port: Int,
        host: String,
        errorMessage: String?,
        alert: Boolean,
    ): Notification {
        val replyAction = buildReplyAction(host, port, portDetected = true)

        val title = if (errorMessage.isNullOrBlank()) {
            localizedString(CommonR.string.adb_pair_found_title, "Pairing code detected! (Port %1\$d)", port)
        } else {
            localizedString(CommonR.string.adb_pair_retry_title, "Pairing failed — try again")
        }
        val body = if (errorMessage.isNullOrBlank()) {
            localizedString(
                CommonR.string.adb_pair_found_body,
                "Tap Enter 6-digit code below and type the 6 digits shown on screen.",
            )
        } else {
            localizedString(
                CommonR.string.adb_pair_retry_body,
                "%1\$s. Check the 6-digit pairing code and enter it again.",
                errorMessage,
            )
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setOngoing(true)
            .setOnlyAlertOnce(!alert)
            .addAction(replyAction)
            .addAction(
                0,
                localizedString(CommonR.string.adb_pair_action_stop, "Stop"),
                buildStopPendingIntent(),
            )
            .build()
    }

    private fun buildRetrySearchingNotification(errorMessage: String): Notification {
        val title = localizedString(CommonR.string.adb_pair_retry_title, "Pairing failed — try again")
        val body = localizedString(
            CommonR.string.adb_pair_retry_body,
            "%1\$s. Check the 6-digit pairing code and enter it again.",
            errorMessage,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setOngoing(true)
            .setOnlyAlertOnce(false)
            .addAction(buildReplyAction(detectedHost, -1, portDetected = false))
            .addAction(
                0,
                localizedString(CommonR.string.adb_pair_action_open_settings, "Open Wireless Debugging"),
                buildOpenSettingsPendingIntent(),
            )
            .addAction(
                0,
                localizedString(CommonR.string.adb_pair_action_stop, "Stop"),
                buildStopPendingIntent(),
            )
            .build()
    }

    private fun buildWorkingNotification(): Notification {
        val title = localizedString(CommonR.string.adb_pair_working_title, "Verifying ADB pairing code…")
        val body = localizedString(
            CommonR.string.adb_pair_working_body,
            "Please keep the Wireless Debugging screen open for a moment…",
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(CommonR.drawable.ic_alert_shield)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setProgress(0, 0, true)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    private fun buildOpenSettingsPendingIntent(): PendingIntent {
        val intent = com.follow.clash.common.QuickActionAuth.attach(
            this,
            Components.quickActionActivity.intent.apply {
                action = Components.ACTION_OPEN_WIRELESS_DEBUGGING
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            },
        )
        return PendingIntent.getActivity(
            this,
            REQ_OPEN_SETTINGS,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun buildStopPendingIntent(): PendingIntent {
        val intent = Intent(this, AdbPairInputReceiver::class.java).apply {
            action = AdbPairInputReceiver.ACTION_STOP
        }
        return PendingIntent.getBroadcast(
            this,
            REQ_STOP,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    companion object {
        private const val NSD_PAIRING_TYPE = "_adb-tls-pairing._tcp"
        private const val CHANNEL_ID = "flclash_adb_pair_v2"
        private const val NOTIFICATION_ID = 9332
        private const val NOTIFICATION_SUCCESS_ID = 9333
        private const val REQ_REPLY = 9340
        private const val REQ_OPEN_SETTINGS = 9341
        private const val REQ_STOP = 9342
        private const val AUTO_TIMEOUT_MS = 300_000L

        const val ACTION_START = "com.follow.clash.adbpair.SERVICE_START"
        const val ACTION_STOP = "com.follow.clash.adbpair.SERVICE_STOP"
        const val ACTION_OPEN_SETTINGS = "com.follow.clash.adbpair.SERVICE_OPEN_SETTINGS"
        const val ACTION_SUBMIT_CODE = "com.follow.clash.adbpair.SERVICE_SUBMIT_CODE"
        const val EXTRA_CODE = "extra_code"
        const val EXTRA_HOST = "extra_host"
        const val EXTRA_PORT = "extra_port"

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var isVerifyingCode: Boolean = false
            private set

        @Volatile
        var lastMessage: String = ""
            private set

        @Volatile
        var lastError: String = ""
            private set

        internal fun tryBeginVerification(flag: AtomicBoolean): Boolean =
            flag.compareAndSet(false, true)

        internal fun recordOutcome(ok: Boolean, message: String) {
            if (ok) {
                lastMessage = message
                lastError = ""
            } else {
                lastError = message
            }
        }

        fun hasNotificationPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
            return ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }

        fun start(context: Context): Boolean {
            if (!hasNotificationPermission(context)) return false
            val app = context.applicationContext
            ensureChannel(app)
            val intent = Intent(app, AdbPairingService::class.java).apply {
                action = ACTION_START
            }
            return runCatching {
                ContextCompat.startForegroundService(app, intent)
                isRunning = true
                isVerifyingCode = false
                lastError = ""
                true
            }.getOrElse {
                isRunning = false
                false
            }
        }

        fun submitCode(context: Context, code: String, host: String?, port: Int) {
            if (!hasNotificationPermission(context)) return
            val app = context.applicationContext
            ensureChannel(app)
            val intent = Intent(app, AdbPairingService::class.java).apply {
                action = ACTION_SUBMIT_CODE
                putExtra(EXTRA_CODE, code)
                if (!host.isNullOrBlank()) putExtra(EXTRA_HOST, host)
                if (AdbPorts.isValidPort(port)) putExtra(EXTRA_PORT, port)
            }
            runCatching {
                ContextCompat.startForegroundService(app, intent)
            }
        }

        fun stop(context: Context) {
            val app = context.applicationContext
            isRunning = false
            isVerifyingCode = false
            runCatching { NotificationManagerCompat.from(app).cancel(NOTIFICATION_ID) }
            runCatching { app.stopService(Intent(app, AdbPairingService::class.java)) }
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(NotificationManager::class.java) ?: return
            val name = context.localizedString(CommonR.string.adb_pair_channel_name, "Wireless ADB Pairing")
            val desc = context.localizedString(
                CommonR.string.adb_pair_channel_desc,
                "Auto-detect Wireless Debugging pairing port and enter 6-digit code",
            )
            val channel = NotificationChannel(
                CHANNEL_ID,
                name,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = desc
                enableVibration(true)
            }
            nm.createNotificationChannel(channel)
        }
    }
}
