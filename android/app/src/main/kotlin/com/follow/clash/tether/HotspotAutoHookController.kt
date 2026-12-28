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
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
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
import java.util.concurrent.atomic.AtomicLong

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
    const val MODE_PROXY_LAN = "proxy_lan"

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
    private const val ATTACH_FAILURE_COOLDOWN_MS = 4_000L

    private val lock = Any()
    private val armGeneration = AtomicLong(0L)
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

    @Volatile
    private var lastAttachFailureElapsedMs = 0L

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    internal fun normalizeMode(raw: String?): String = when (raw?.trim()?.lowercase()) {
        MODE_AUTO_TESTTUN, "autotesttun" -> MODE_AUTO_TESTTUN
        MODE_ROOT_IPTABLES, "rootiptables" -> MODE_ROOT_IPTABLES
        MODE_PROXY_LAN, "proxylan" -> MODE_PROXY_LAN
        else -> MODE_NONE
    }

    internal fun isVpnReadyForWaitMode(
        vpnRunning: Boolean,
        standbyActive: Boolean,
        allowStandby: Boolean,
    ): Boolean = if (allowStandby) vpnRunning else (vpnRunning && !standbyActive)

    internal fun startBlockReason(
        context: Context,
        mode: String,
        startWifi: Boolean = false,
        requireVpn: Boolean = true,
        allowStandby: Boolean = false,
        enforcePreferredMatch: Boolean = true,
    ): Int? = startBlockReasonFor(
        mode = mode,
        preferred = if (enforcePreferredMatch) {
            ShizukuTetherPrefs.readExplicitPreferredShareMode(context)?.let(::normalizeMode)
        } else {
            null
        },
        sdk = Build.VERSION.SDK_INT,
        startWifi = startWifi,
        bankPaused = mode != MODE_ROOT_IPTABLES &&
            (isPausedByBankPrivacy(context) || DeveloperPrivacyManager.isBankPrivacyActive(context)),
        vpnReady = {
            !requireVpn || isVpnReadyForWaitMode(
                vpnRunning = ServiceState.isVpnRunning,
                standbyActive = VpnService.isStandbyActive,
                allowStandby = allowStandby,
            )
        },
        hasAdbOrShizuku = { ShizukuTetherManager.isShizukuUsable() || ShizukuTetherManager.isAdbReady(context) },
        hasRoot = {
            if (mode == MODE_ROOT_IPTABLES) RootTetherLauncher.checkRootAccess(context, prompt = false)
            else RootTetherLauncher.checkRootAccessIfGrantedBefore(context)
        },
    )

    internal fun startBlockReasonFor(
        mode: String,
        preferred: String?,
        sdk: Int,
        startWifi: Boolean,
        bankPaused: Boolean,
        vpnReady: () -> Boolean,
        hasAdbOrShizuku: () -> Boolean,
        hasRoot: () -> Boolean,
    ): Int? = when {
        (mode != MODE_AUTO_TESTTUN && mode != MODE_ROOT_IPTABLES) ||
            (preferred != null && preferred != mode) -> CommonR.string.tether_open_sharing
        bankPaused && (mode == MODE_AUTO_TESTTUN && !hasRoot()) -> CommonR.string.hotspot_tile_toast_bank_paused
        sdk in 1 until Build.VERSION_CODES.R && (startWifi || mode == MODE_AUTO_TESTTUN) ->
            CommonR.string.tether_err_android11_required
        mode == MODE_ROOT_IPTABLES && !hasRoot() -> CommonR.string.hotspot_tile_toast_need_root
        mode == MODE_AUTO_TESTTUN && !hasAdbOrShizuku() && !hasRoot() -> CommonR.string.tether_err_need_privilege
        !vpnReady() -> CommonR.string.tether_err_vpn_not_running
        else -> null
    }

    private fun blockedStatus(app: Context, reason: Int): Map<String, Any?> {
        val msg = app.localizedString(reason, "Complete hotspot prerequisites first.")
        ShizukuTetherManager.recordControlError(msg)
        return ShizukuTetherManager.getStatus(app) + mapOf("ok" to false, "lastError" to msg)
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
        if (pausedByBank && mode != MODE_ROOT_IPTABLES) return STATE_PAUSED_BANK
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

    internal enum class ApEventAction { NONE, ATTACH, DETACH, DETACH_DEFERRED }

    internal fun decideApEventAction(
        apState: Int,
        armed: Boolean,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        attachingNow: Boolean,
        elapsedSinceAttachMs: Long,
        mode: String = MODE_AUTO_TESTTUN,
    ): ApEventAction {
        val blockedByBank = mode != MODE_ROOT_IPTABLES && (pausedByBank || bankPrivacyActive)
        if (!armed || blockedByBank) return ApEventAction.NONE
        return when (apState) {
            WIFI_AP_STATE_ENABLING, WIFI_AP_STATE_ENABLED -> ApEventAction.ATTACH
            WIFI_AP_STATE_DISABLED -> {
                if (attachingNow || elapsedSinceAttachMs in 0L until POST_ATTACH_GRACE_MS) {
                    ApEventAction.DETACH_DEFERRED
                } else {
                    ApEventAction.DETACH
                }
            }
            else -> ApEventAction.NONE
        }
    }

    internal fun shouldKeepAttachedAfterAsync(
        entryGeneration: Long,
        currentGeneration: Long,
        armed: Boolean,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        expectedMode: String,
        currentMode: String,
    ): Boolean {
        val blockedByBank = currentMode != MODE_ROOT_IPTABLES && (pausedByBank || bankPrivacyActive)
        return entryGeneration == currentGeneration &&
            armed &&
            !blockedByBank &&
            expectedMode == currentMode &&
            currentMode != MODE_NONE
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
            if (keepHotspotMode || mode == MODE_ROOT_IPTABLES) {
                return BankTransitionResult(
                    nextArmed = currentlyArmed,
                    nextPausedByBank = if (mode == MODE_ROOT_IPTABLES) false else currentlyPausedByBank,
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
        if (mode == MODE_AUTO_TESTTUN || mode == MODE_ROOT_IPTABLES) {
            startBlockReason(app, mode, allowStandby = true, enforcePreferredMatch = false)
                ?.let { return blockedStatus(app, it) }
            if (!ShizukuTetherPrefs.writePreferredShareModeSync(app, mode))
                return blockedStatus(app, CommonR.string.tether_notif_hotspot_failed)
        } else {
            startBlockReason(app, mode, allowStandby = true)?.let { return blockedStatus(app, it) }
        }
        arm(app, mode)
        return ShizukuTetherManager.getStatus(app)
    }

    fun arm(context: Context, rawMode: String) {
        val app = context.applicationContext
        val mode = normalizeMode(rawMode)
        if (mode == MODE_NONE) return
        armGeneration.incrementAndGet()
        lastAttachFailureElapsedMs = 0L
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
        val bankBlocked = mode != MODE_ROOT_IPTABLES && DeveloperPrivacyManager.isBankPrivacyActive(app)
        if (isSystemHotspotCurrentlyActive(app) && !bankBlocked) {
            scheduleAttach(app, delayMs = 0L)
        }
        HotspotTileService.requestSync(app)
    }

    fun disarm(context: Context) {
        val app = context.applicationContext
        armGeneration.incrementAndGet()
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
        val mode = getMode(app)
        if (isPausedByBankPrivacy(app) &&
            (mode == MODE_ROOT_IPTABLES || !DeveloperPrivacyManager.isBankPrivacyActive(app))
        ) {
            onBankPrivacyDisabled(app)
            return
        }
        val bankBlocked = mode != MODE_ROOT_IPTABLES && isPausedByBankPrivacy(app)
        if (isArmed(app) && !bankBlocked) {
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
        val mode = getMode(app)
        val bankBlocked = mode != MODE_ROOT_IPTABLES &&
            (isPausedByBankPrivacy(app) || DeveloperPrivacyManager.isBankPrivacyActive(app))
        if (!isArmed(app) || bankBlocked) {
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
        armGeneration.incrementAndGet()
        cancelPendingTask()
        detachActiveTunnelKeepArmed(app)
    }

    fun onVpnRevoked(context: Context) {
        val app = context.applicationContext
        if (!isArmed(app)) return
        armGeneration.incrementAndGet()
        cancelPendingTask()
        if (ShizukuTetherManager.isActive()) {
            ShizukuTetherManager.stopForVpnLoss(app)
        }
        if (RootHotspotManager.isActive) {
            RootHotspotManager.disable(app, stopSystemHotspot = false)
        }
        if (!ShizukuTetherManager.isActive() && !RootHotspotManager.isActive) {
            LiveTelemetry.updateHotspot(false, 0)
        }
        HotspotTileService.requestSync(app)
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
        if (!result.nextArmed) armGeneration.incrementAndGet()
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
            ShizukuTetherPrefs.readPreferredShareMode(app) == ShizukuTetherPrefs.MODE_AUTO_TESTTUN &&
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
        val generation = armGeneration.get()
        if (!isArmed(app)) return blockedStatus(app, CommonR.string.tether_open_sharing)
        startBlockReason(app, mode, startWifi = true, allowStandby = true)?.let { return blockedStatus(app, it) }
        if (VpnService.isStandbyActive) {
            com.follow.clash.AutoVpnController.notifyManualAction()
            val resumed = runCatching { runBlocking { ServiceState.resumeFromStandby() } }.getOrDefault(false)
            if (!resumed || VpnService.isStandbyActive) {
                return blockedStatus(app, CommonR.string.tether_err_vpn_not_running)
            }
        }
        if (generation != armGeneration.get() || !isArmed(app) || getMode(app) != mode) {
            return blockedStatus(app, CommonR.string.tether_open_sharing)
        }
        if (isSystemHotspotCurrentlyActive(app)) {
            scheduleAttach(app, delayMs = 0L)
            return ShizukuTetherManager.getStatus(app) + ("ok" to true)
        }
        var launchErr = ""
        val helper = runCatching {
            if (mode == MODE_ROOT_IPTABLES) RootTetherLauncher.launchOrAttach(app)
            else ShizukuTetherManager.resolveHelperForControl(app)
        }.onFailure { err ->
            launchErr = ShizukuTetherManager.sanitizeErrorMessage(
                app,
                TetherUserService.unwrapThrowableMessage(err),
            )
        }.getOrNull()
        if (helper == null) {
            val specific = launchErr.ifBlank { ShizukuTetherManager.getLastError(app).trim() }
            return if (specific.isNotBlank()) {
                ShizukuTetherManager.recordControlError(specific)
                ShizukuTetherManager.getStatus(app) + mapOf("ok" to false, "lastError" to specific)
            } else {
                blockedStatus(app, CommonR.string.tether_err_bind_timeout)
            }
        }
        if (generation != armGeneration.get() || !isArmed(app) || getMode(app) != mode) {
            return blockedStatus(app, CommonR.string.tether_open_sharing)
        }
        startBlockReason(app, mode, startWifi = true, allowStandby = false)?.let { return blockedStatus(app, it) }
        val started = runCatching { helper.startSystemWifiHotspot() }.getOrDefault(false)
        if (!started) {
            val helperErr = runCatching { helper.lastError }.getOrNull().orEmpty().trim()
            val msg = ShizukuTetherManager.sanitizeErrorMessage(
                app,
                helperErr.ifEmpty {
                    app.localizedString(CommonR.string.tether_notif_hotspot_failed, "Failed to start system Wi-Fi Hotspot.")
                },
            )
            ShizukuTetherManager.recordControlError(msg)
            return ShizukuTetherManager.getStatus(app) + mapOf("ok" to false, "lastError" to msg)
        }
        ShizukuTetherManager.recordControlError("")
        lastAttachFailureElapsedMs = 0L
        if (isArmed(app)) {
            val delay = if (getMode(app) == MODE_AUTO_TESTTUN) 0L else 350L
            scheduleAttach(app, delayMs = delay)
        }
        return ShizukuTetherManager.getStatus(app) + ("ok" to true)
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
                            val failAge = if (lastAttachFailureElapsedMs > 0L) {
                                SystemClock.elapsedRealtime() - lastAttachFailureElapsedMs
                            } else {
                                Long.MAX_VALUE
                            }
                            val mode = getMode(app)
                            val bankBlocked = mode != MODE_ROOT_IPTABLES &&
                                (isPausedByBankPrivacy(app) || DeveloperPrivacyManager.isBankPrivacyActive(app))
                            if (failAge >= ATTACH_FAILURE_COOLDOWN_MS &&
                                isArmed(app) &&
                                !bankBlocked &&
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
                mode = getMode(app),
            )
        ) {
            ApEventAction.ATTACH -> {
                lastAttachFailureElapsedMs = 0L
                val delay = if (apState == WIFI_AP_STATE_ENABLING && getMode(app) == MODE_AUTO_TESTTUN) {
                    0L
                } else {
                    ATTACH_DEBOUNCE_MS
                }
                scheduleAttach(app, delayMs = delay)
            }
            ApEventAction.DETACH -> scheduleDetach(app, delayMs = DETACH_DEBOUNCE_MS)
            ApEventAction.DETACH_DEFERRED -> scheduleDetach(app, delayMs = POST_ATTACH_GRACE_MS + DETACH_DEBOUNCE_MS)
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

    private fun scheduleDetach(app: Context, delayMs: Long = DETACH_DEBOUNCE_MS) {
        synchronized(lock) {
            pendingTask?.cancel(false)
            pendingTask = executor.schedule(
                {
                    if (!isSystemHotspotCurrentlyActive(app)) {
                        detachActiveTunnelKeepArmed(app)
                    }
                },
                delayMs,
                TimeUnit.MILLISECONDS,
            )
        }
    }

    private fun performAttach(app: Context) {
        val entryGen = armGeneration.get()
        val mode = getMode(app)
        val bankBlocked = mode != MODE_ROOT_IPTABLES &&
            (isPausedByBankPrivacy(app) || DeveloperPrivacyManager.isBankPrivacyActive(app))
        if (!isArmed(app) || bankBlocked) {
            return
        }
        startBlockReason(app, mode, requireVpn = false)?.let { reason ->
            ShizukuTetherManager.recordControlError(app.localizedString(reason, "Complete hotspot prerequisites first."))
            return
        }
        if (VpnService.isStandbyActive) {
            com.follow.clash.AutoVpnController.notifyManualAction()
            runCatching { runBlocking { ServiceState.resumeFromStandby() } }
        }
        if (entryGen != armGeneration.get() || !isArmed(app) || getMode(app) != mode) return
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
                        if (ok) {
                            lastAttachElapsedMs = SystemClock.elapsedRealtime()
                            lastAttachFailureElapsedMs = 0L
                        } else {
                            lastAttachFailureElapsedMs = SystemClock.elapsedRealtime()
                        }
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
                        if (res["ok"] == true) {
                            lastAttachElapsedMs = SystemClock.elapsedRealtime()
                            lastAttachFailureElapsedMs = 0L
                        } else {
                            lastAttachFailureElapsedMs = SystemClock.elapsedRealtime()
                        }
                    }
                }
            }
            val effectiveMode = ShizukuTetherPrefs.readExplicitPreferredShareMode(app)?.let(::normalizeMode) ?: getMode(app)
            val keepAttached = shouldKeepAttachedAfterAsync(
                entryGeneration = entryGen,
                currentGeneration = armGeneration.get(),
                armed = isArmed(app),
                pausedByBank = isPausedByBankPrivacy(app),
                bankPrivacyActive = DeveloperPrivacyManager.isBankPrivacyActive(app),
                expectedMode = mode,
                currentMode = effectiveMode,
            )
            if (!keepAttached) {
                detachActiveTunnelKeepArmed(app)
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
