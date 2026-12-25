package com.follow.clash.tether

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.SystemClock
import androidx.core.content.ContextCompat
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.HotspotTileService
import com.follow.clash.RootHotspotManager
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.service.VpnService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

/**
 * Coordinates the 4-state "Wait for System Wi-Fi Hotspot" (Auto-Hook) lifecycle
 * across both ADB/Shizuku (`auto_testtun`) and Root (`root_iptables`):
 *
 *   OFF -> WAITING <-> SHARING
 *            \            /
 *             -> PAUSED_BANK (when Bank Privacy hides debugging)
 *             <- WAITING     (when debugging is restored, NEVER auto-starting Wi-Fi)
 */
object HotspotAutoHookController {
    const val MODE_NONE = ""
    const val MODE_AUTO_TESTTUN = "auto_testtun"
    const val MODE_ROOT_IPTABLES = "root_iptables"

    const val STATE_OFF = "off"
    const val STATE_WAITING = "waiting"
    const val STATE_WAITING_PERMISSION = "waiting_permission"
    const val STATE_SHARING = "sharing"
    const val STATE_PAUSED_BANK = "paused_bank"

    private const val PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_ARMED = "wait_hotspot_armed"
    internal const val KEY_MODE = "wait_hotspot_mode"
    internal const val KEY_PAUSED_BANK = "wait_hotspot_paused_bank"

    private const val ACTION_WIFI_AP_STATE_CHANGED = "android.net.wifi.WIFI_AP_STATE_CHANGED"
    private const val ACTION_TETHER_STATE_CHANGED = "android.net.conn.TETHER_STATE_CHANGED"
    private const val EXTRA_WIFI_AP_STATE = "wifi_state"
    private const val WIFI_AP_STATE_DISABLED = 11
    private const val WIFI_AP_STATE_ENABLING = 12
    private const val WIFI_AP_STATE_ENABLED = 13

    private const val ATTACH_DEBOUNCE_MS = 250L
    private const val DETACH_DEBOUNCE_MS = 500L
    private const val POST_ATTACH_GRACE_MS = 4_000L

    private val lock = Any()
    private val executor = Executors.newSingleThreadScheduledExecutor { r ->
        Thread(r, "flclash-hotspot-autohook").apply { isDaemon = true }
    }

    private var receiver: BroadcastReceiver? = null
    private var registeredApp: Context? = null
    private var pendingTask: ScheduledFuture<*>? = null

    @Volatile
    private var attaching = false

    @Volatile
    private var lastAttachElapsedMs = 0L

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    internal fun normalizeMode(raw: String?): String = when (raw?.trim()?.lowercase()) {
        MODE_AUTO_TESTTUN, "autotesttun" -> MODE_AUTO_TESTTUN
        MODE_ROOT_IPTABLES, "rootiptables" -> MODE_ROOT_IPTABLES
        else -> MODE_NONE
    }

    internal fun resolveUiState(
        armed: Boolean,
        pausedByBank: Boolean,
        mode: String,
        shizukuActive: Boolean,
        rootActive: Boolean,
        hasAdbOrShizuku: Boolean,
        hasRoot: Boolean,
    ): String {
        if (pausedByBank) return STATE_PAUSED_BANK
        if (!armed || mode == MODE_NONE) return STATE_OFF
        val sharing = when (mode) {
            MODE_AUTO_TESTTUN -> shizukuActive
            MODE_ROOT_IPTABLES -> rootActive
            else -> false
        }
        if (sharing) return STATE_SHARING
        val hasPriv = when (mode) {
            MODE_AUTO_TESTTUN -> hasAdbOrShizuku
            MODE_ROOT_IPTABLES -> hasRoot
            else -> false
        }
        return if (hasPriv) STATE_WAITING else STATE_WAITING_PERMISSION
    }

    internal enum class ApEventAction { NONE, ATTACH, DETACH }

    internal fun decideApEventAction(
        apState: Int,
        armed: Boolean,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        attachingNow: Boolean,
        elapsedSinceAttachMs: Long,
    ): ApEventAction {
        if (!armed || pausedByBank || bankPrivacyActive) return ApEventAction.NONE
        return when (apState) {
            WIFI_AP_STATE_ENABLING, WIFI_AP_STATE_ENABLED -> ApEventAction.ATTACH
            WIFI_AP_STATE_DISABLED -> {
                if (attachingNow || elapsedSinceAttachMs in 0L until POST_ATTACH_GRACE_MS) {
                    ApEventAction.NONE
                } else {
                    ApEventAction.DETACH
                }
            }
            else -> ApEventAction.NONE
        }
    }

    internal data class BankTransitionResult(
        val nextArmed: Boolean,
        val nextPausedByBank: Boolean,
        val shouldStopActiveSession: Boolean,
        val shouldRegisterReceiver: Boolean,
        val shouldWarmAdb: Boolean,
    )

    internal fun computeBankPrivacyTransition(
        hidingForBank: Boolean,
        keepHotspotMode: Boolean,
        currentlyArmed: Boolean,
        currentlyPausedByBank: Boolean,
        mode: String,
    ): BankTransitionResult {
        if (hidingForBank) {
            if (keepHotspotMode) {
                return BankTransitionResult(
                    nextArmed = currentlyArmed,
                    nextPausedByBank = currentlyPausedByBank,
                    shouldStopActiveSession = false,
                    shouldRegisterReceiver = currentlyArmed,
                    shouldWarmAdb = false,
                )
            }
            val shouldPause = currentlyArmed || currentlyPausedByBank
            return BankTransitionResult(
                nextArmed = false,
                nextPausedByBank = shouldPause && mode != MODE_NONE,
                shouldStopActiveSession = true,
                shouldRegisterReceiver = false,
                shouldWarmAdb = false,
            )
        }
        if (!currentlyPausedByBank || mode == MODE_NONE) {
            return BankTransitionResult(
                nextArmed = currentlyArmed,
                nextPausedByBank = false,
                shouldStopActiveSession = false,
                shouldRegisterReceiver = currentlyArmed,
                shouldWarmAdb = false,
            )
        }
        return BankTransitionResult(
            nextArmed = true,
            nextPausedByBank = false,
            shouldStopActiveSession = false,
            shouldRegisterReceiver = true,
            shouldWarmAdb = mode == MODE_AUTO_TESTTUN,
        )
    }

    fun isArmed(context: Context): Boolean = prefs(context).getBoolean(KEY_ARMED, false)

    fun isPausedByBankPrivacy(context: Context): Boolean =
        prefs(context).getBoolean(KEY_PAUSED_BANK, false)

    fun getMode(context: Context): String =
        normalizeMode(prefs(context).getString(KEY_MODE, MODE_NONE))

    fun currentUiState(
        context: Context,
        shizukuActive: Boolean,
        rootActive: Boolean,
        hasAdbOrShizuku: Boolean,
        hasRoot: Boolean,
    ): String = resolveUiState(
        armed = isArmed(context),
        pausedByBank = isPausedByBankPrivacy(context),
        mode = getMode(context),
        shizukuActive = shizukuActive,
        rootActive = rootActive,
        hasAdbOrShizuku = hasAdbOrShizuku,
        hasRoot = hasRoot,
    )

    fun setWaitMode(context: Context, enabled: Boolean, rawMode: String): Map<String, Any?> {
        val app = context.applicationContext
        val mode = normalizeMode(rawMode)
        if (!enabled || mode == MODE_NONE) {
            disarm(app)
            return ShizukuTetherManager.getStatus(app)
        }
        arm(app, mode)
        return ShizukuTetherManager.getStatus(app)
    }

    fun arm(context: Context, rawMode: String) {
        val app = context.applicationContext
        val mode = normalizeMode(rawMode)
        if (mode == MODE_NONE) return
        val prevMode = getMode(app)
        prefs(app).edit()
            .putBoolean(KEY_ARMED, true)
            .putString(KEY_MODE, mode)
            .putBoolean(KEY_PAUSED_BANK, false)
            .apply()
        if (prevMode != mode) {
            if (mode == MODE_ROOT_IPTABLES && ShizukuTetherManager.isActive()) {
                ShizukuTetherManager.detachKeepHotspot(app)
            } else if (mode == MODE_AUTO_TESTTUN && RootHotspotManager.isActive) {
                RootHotspotManager.disable(app, stopSystemHotspot = false)
            }
        }
        ensureReceiverRegistered(app)
        if (mode == MODE_AUTO_TESTTUN &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            AdbPairClient.isPaired(app) &&
            !DeveloperPrivacyManager.isBankPrivacyActive(app)
        ) {
            AdbTetherLauncher.ensureDaemonWarmAsync(app)
        }
        if (isSystemHotspotCurrentlyActive(app) &&
            !DeveloperPrivacyManager.isBankPrivacyActive(app)
        ) {
            scheduleAttach(app, delayMs = 0L)
        }
        HotspotTileService.requestSync(app)
    }

    fun disarm(context: Context) {
        val app = context.applicationContext
        prefs(app).edit()
            .putBoolean(KEY_ARMED, false)
            .putString(KEY_MODE, MODE_NONE)
            .putBoolean(KEY_PAUSED_BANK, false)
            .apply()
        cancelPendingTask()
        unregisterReceiver()
        if (ShizukuTetherManager.isActive()) {
            ShizukuTetherManager.detachKeepHotspot(app)
        }
        if (RootHotspotManager.isActive) {
            RootHotspotManager.disable(app, stopSystemHotspot = false)
        }
        HotspotTileService.requestSync(app)
    }

    fun onAppLaunch(context: Context) {
        val app = context.applicationContext
        if (isPausedByBankPrivacy(app) && !DeveloperPrivacyManager.isBankPrivacyActive(app)) {
            onBankPrivacyDisabled(app)
            return
        }
        if (isArmed(app) && !isPausedByBankPrivacy(app)) {
            ensureReceiverRegistered(app)
            if (isSystemHotspotCurrentlyActive(app) &&
                ServiceState.isVpnRunning &&
                !VpnService.isStandbyActive
            ) {
                scheduleAttach(app, delayMs = 300L)
            }
        }
    }

    fun onVpnStarted(context: Context) {
        val app = context.applicationContext
        if (!isArmed(app) || isPausedByBankPrivacy(app) || DeveloperPrivacyManager.isBankPrivacyActive(app)) {
            return
        }
        ensureReceiverRegistered(app)
        if (isSystemHotspotCurrentlyActive(app)) {
            scheduleAttach(app, delayMs = 150L)
        }
    }

    fun onVpnStopped(context: Context) {
        val app = context.applicationContext
        if (!isArmed(app)) return
        cancelPendingTask()
        detachActiveTunnelKeepArmed(app)
    }

    fun onBankPrivacyEnabled(context: Context, keepHotspot: Boolean) {
        val app = context.applicationContext
        val mode = getMode(app)
        val result = computeBankPrivacyTransition(
            hidingForBank = true,
            keepHotspotMode = keepHotspot,
            currentlyArmed = isArmed(app),
            currentlyPausedByBank = isPausedByBankPrivacy(app),
            mode = mode,
        )
        prefs(app).edit()
            .putBoolean(KEY_ARMED, result.nextArmed)
            .putBoolean(KEY_PAUSED_BANK, result.nextPausedByBank)
            .apply()
        if (!result.shouldRegisterReceiver) {
            cancelPendingTask()
            unregisterReceiver()
        }
        if (result.shouldStopActiveSession) {
            detachActiveTunnelKeepArmed(app)
        }
        HotspotTileService.requestSync(app)
    }

    fun onBankPrivacyDisabled(context: Context) {
        val app = context.applicationContext
        val mode = getMode(app)
        val result = computeBankPrivacyTransition(
            hidingForBank = false,
            keepHotspotMode = false,
            currentlyArmed = isArmed(app),
            currentlyPausedByBank = isPausedByBankPrivacy(app),
            mode = mode,
        )
        prefs(app).edit()
            .putBoolean(KEY_ARMED, result.nextArmed)
            .putBoolean(KEY_PAUSED_BANK, result.nextPausedByBank)
            .apply()
        if (result.shouldRegisterReceiver) {
            ensureReceiverRegistered(app)
        }
        if (result.shouldWarmAdb &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            AdbPairClient.isPaired(app)
        ) {
            GlobalState.launch(Dispatchers.IO) {
                runCatching {
                    delay(650L)
                    AdbTetherLauncher.resetWarmCooldown()
                    AdbTetherLauncher.ensureDaemonWarmAsync(app)
                }
            }
        }
        HotspotTileService.requestSync(app)
    }

    /**
     * Explicit 1-tap user action ("Turn on Wi-Fi Hotspot now") while already in
     * Wait Mode. Never called automatically on arm/restore/boot/VPN start.
     */
    fun startSystemHotspotNow(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val mode = getMode(app)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return ShizukuTetherManager.getStatus(app)
        }
        val helper = runCatching {
            ShizukuTetherManager.currentLiveHelper()
                ?: if (mode == MODE_ROOT_IPTABLES || RootTetherLauncher.hasSuBinary()) {
                    RootTetherLauncher.launchOrAttach(app)
                } else {
                    AdbTetherLauncher.launchOrAttach(app)
                }
        }.getOrNull()
        if (helper != null) {
            val started = runCatching { helper.startSystemWifiHotspot() }.getOrDefault(false)
            if (started && isArmed(app)) {
                scheduleAttach(app, delayMs = 350L)
            }
        }
        return ShizukuTetherManager.getStatus(app)
    }

    private val localHotspotIfaceRegex = Regex("^(ap|swlan|softap|ap_br_)[a-z0-9_.-]*$|^wlan[1-9][0-9]*$")

    fun isSystemHotspotCurrentlyActive(context: Context): Boolean {
        val app = context.applicationContext
        val apState = TetherSoftApHelper.readWifiManagerApState(app, -1)
        if (apState == WIFI_AP_STATE_ENABLING || apState == WIFI_AP_STATE_ENABLED) return true
        if (apState == WIFI_AP_STATE_DISABLED || apState == 10) return false
        val stickyState = runCatching {
            app.registerReceiver(null, IntentFilter(ACTION_WIFI_AP_STATE_CHANGED))
                ?.getIntExtra(EXTRA_WIFI_AP_STATE, -1) ?: -1
        }.getOrDefault(-1)
        if (stickyState == WIFI_AP_STATE_ENABLING || stickyState == WIFI_AP_STATE_ENABLED) return true
        if (stickyState == WIFI_AP_STATE_DISABLED || stickyState == 10) return false
        val helperActive = runCatching {
            (ShizukuTetherManager.currentLiveHelper() ?: AdbHelperRegistry.live())?.isWifiHotspotActive == true
        }.getOrDefault(false)
        if (helperActive) return true
        return hasLocalHotspotInterfaceUp()
    }

    private fun hasLocalHotspotInterfaceUp(): Boolean = runCatching {
        val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching false
        while (ifaces.hasMoreElements()) {
            val nif = ifaces.nextElement()
            val name = nif.name?.lowercase() ?: continue
            if (!localHotspotIfaceRegex.matches(name) || !nif.isUp) continue
            val addrs = nif.inetAddresses
            while (addrs.hasMoreElements()) {
                val addr = addrs.nextElement()
                if (addr is Inet4Address && !addr.isLoopbackAddress) return@runCatching true
            }
        }
        false
    }.getOrDefault(false)

    private fun ensureReceiverRegistered(app: Context) {
        synchronized(lock) {
            if (receiver != null) return
            val recv = object : BroadcastReceiver() {
                override fun onReceive(ctx: Context?, intent: Intent?) {
                    val action = intent?.action ?: return
                    when (action) {
                        ACTION_WIFI_AP_STATE_CHANGED -> {
                            val apState = intent.getIntExtra(EXTRA_WIFI_AP_STATE, -1)
                            handleApStateBroadcast(app, apState)
                        }
                        ACTION_TETHER_STATE_CHANGED -> {
                            if (isArmed(app) &&
                                !isPausedByBankPrivacy(app) &&
                                !DeveloperPrivacyManager.isBankPrivacyActive(app) &&
                                isSystemHotspotCurrentlyActive(app)
                            ) {
                                scheduleAttach(app, delayMs = ATTACH_DEBOUNCE_MS)
                            }
                        }
                    }
                }
            }
            val filter = IntentFilter().apply {
                addAction(ACTION_WIFI_AP_STATE_CHANGED)
                addAction(ACTION_TETHER_STATE_CHANGED)
            }
            runCatching {
                ContextCompat.registerReceiver(app, recv, filter, ContextCompat.RECEIVER_EXPORTED)
                receiver = recv
                registeredApp = app
            }
        }
    }

    private fun unregisterReceiver() {
        synchronized(lock) {
            val recv = receiver ?: return
            val app = registeredApp
            receiver = null
            registeredApp = null
            if (app != null) {
                runCatching { app.unregisterReceiver(recv) }
            }
        }
    }

    private fun handleApStateBroadcast(app: Context, apState: Int) {
        val elapsed = if (lastAttachElapsedMs > 0L) {
            SystemClock.elapsedRealtime() - lastAttachElapsedMs
        } else {
            Long.MAX_VALUE
        }
        when (
            decideApEventAction(
                apState = apState,
                armed = isArmed(app),
                pausedByBank = isPausedByBankPrivacy(app),
                bankPrivacyActive = DeveloperPrivacyManager.isBankPrivacyActive(app),
                attachingNow = attaching,
                elapsedSinceAttachMs = elapsed,
            )
        ) {
            ApEventAction.ATTACH -> scheduleAttach(app, delayMs = ATTACH_DEBOUNCE_MS)
            ApEventAction.DETACH -> scheduleDetach(app)
            ApEventAction.NONE -> Unit
        }
    }

    private fun cancelPendingTask() {
        synchronized(lock) {
            pendingTask?.cancel(false)
            pendingTask = null
        }
    }

    private fun scheduleAttach(app: Context, delayMs: Long) {
        synchronized(lock) {
            pendingTask?.cancel(false)
            pendingTask = executor.schedule({ performAttach(app) }, delayMs, TimeUnit.MILLISECONDS)
        }
    }

    private fun scheduleDetach(app: Context) {
        synchronized(lock) {
            pendingTask?.cancel(false)
            pendingTask = executor.schedule(
                {
                    if (!isSystemHotspotCurrentlyActive(app)) {
                        detachActiveTunnelKeepArmed(app)
                    }
                },
                DETACH_DEBOUNCE_MS,
                TimeUnit.MILLISECONDS,
            )
        }
    }

    private fun performAttach(app: Context) {
        if (!isArmed(app) || isPausedByBankPrivacy(app) || DeveloperPrivacyManager.isBankPrivacyActive(app)) {
            return
        }
        val mode = getMode(app)
        if (mode == MODE_NONE) return
        if (VpnService.isStandbyActive) {
            runCatching { runBlocking { ServiceState.resumeFromStandby() } }
        }
        if (!ServiceState.isVpnRunning || VpnService.isStandbyActive) {
            GlobalState.log("HotspotAutoHookController: VPN not running; waiting for VPN before attaching $mode")
            return
        }
        attaching = true
        try {
            when (mode) {
                MODE_ROOT_IPTABLES -> {
                    if (!RootHotspotManager.isActive) {
                        val ok = RootHotspotManager.enable(app, autoStartSystemHotspot = false)
                        if (ok) lastAttachElapsedMs = SystemClock.elapsedRealtime()
                    }
                }
                MODE_AUTO_TESTTUN -> {
                    if (!ShizukuTetherManager.isActive()) {
                        val res = ShizukuTetherManager.start(
                            context = app,
                            vpnRunning = true,
                            includeUsb = ShizukuTetherManager.isIncludeUsb(app),
                            attachOnly = true,
                        )
                        if (res["ok"] == true) lastAttachElapsedMs = SystemClock.elapsedRealtime()
                    }
                }
            }
        } finally {
            attaching = false
            HotspotTileService.requestSync(app)
        }
    }

    private fun detachActiveTunnelKeepArmed(app: Context) {
        if (ShizukuTetherManager.isActive()) {
            ShizukuTetherManager.detachKeepHotspot(app)
        }
        if (RootHotspotManager.isActive) {
            RootHotspotManager.disable(app, stopSystemHotspot = false)
        }
        if (!ShizukuTetherManager.isActive() && !RootHotspotManager.isActive) {
            LiveTelemetry.updateHotspot(false, 0)
        }
        HotspotTileService.requestSync(app)
    }
}
