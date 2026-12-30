package com.follow.clash.tether

import android.os.Build
import com.follow.clash.common.R as CommonR

internal object HotspotAutoHookPolicy {
    private const val WIFI_AP_STATE_DISABLED = 11
    private const val WIFI_AP_STATE_ENABLING = 12
    private const val WIFI_AP_STATE_ENABLED = 13
    private const val POST_ATTACH_GRACE_MS = 4_000L

    fun normalizeMode(raw: String?): String = when (raw?.trim()?.lowercase()) {
        HotspotAutoHookController.MODE_AUTO_TESTTUN, "autotesttun" -> HotspotAutoHookController.MODE_AUTO_TESTTUN
        HotspotAutoHookController.MODE_ROOT_IPTABLES, "rootiptables" -> HotspotAutoHookController.MODE_ROOT_IPTABLES
        HotspotAutoHookController.MODE_PROXY_LAN, "proxylan" -> HotspotAutoHookController.MODE_PROXY_LAN
        else -> HotspotAutoHookController.MODE_NONE
    }

    fun isVpnReadyForWaitMode(
        vpnRunning: Boolean,
        standbyActive: Boolean,
        allowStandby: Boolean,
    ): Boolean = if (allowStandby) vpnRunning else (vpnRunning && !standbyActive)

    fun isBankBlockedForMode(
        mode: String,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        hasRoot: Boolean = false,
    ): Boolean = mode != HotspotAutoHookController.MODE_ROOT_IPTABLES &&
        !hasRoot &&
        (pausedByBank || bankPrivacyActive)

    fun startBlockReasonFor(
        mode: String,
        preferred: String?,
        sdk: Int,
        startWifi: Boolean,
        bankPaused: Boolean,
        vpnReady: () -> Boolean,
        hasAdbOrShizuku: () -> Boolean,
        hasRoot: () -> Boolean,
    ): Int? = when {
        (mode != HotspotAutoHookController.MODE_AUTO_TESTTUN && mode != HotspotAutoHookController.MODE_ROOT_IPTABLES) ||
            (preferred != null && preferred != mode) -> CommonR.string.tether_open_sharing
        bankPaused && (mode == HotspotAutoHookController.MODE_AUTO_TESTTUN && !hasRoot()) ->
            CommonR.string.hotspot_tile_toast_bank_paused
        sdk in 1 until Build.VERSION_CODES.R && (startWifi || mode == HotspotAutoHookController.MODE_AUTO_TESTTUN) ->
            CommonR.string.tether_err_android11_required
        mode == HotspotAutoHookController.MODE_ROOT_IPTABLES && !hasRoot() ->
            CommonR.string.hotspot_tile_toast_need_root
        mode == HotspotAutoHookController.MODE_AUTO_TESTTUN && !hasAdbOrShizuku() && !hasRoot() ->
            CommonR.string.tether_err_need_privilege
        !vpnReady() -> CommonR.string.tether_err_vpn_not_running
        else -> null
    }

    fun resolveUiState(
        armed: Boolean,
        pausedByBank: Boolean,
        mode: String,
        shizukuActive: Boolean,
        rootActive: Boolean,
        hasAdbOrShizuku: Boolean,
        hasRoot: Boolean,
    ): String {
        if (pausedByBank && mode != HotspotAutoHookController.MODE_ROOT_IPTABLES) {
            return HotspotAutoHookController.STATE_PAUSED_BANK
        }
        if (!armed || mode == HotspotAutoHookController.MODE_NONE) {
            return HotspotAutoHookController.STATE_OFF
        }
        val sharing = when (mode) {
            HotspotAutoHookController.MODE_AUTO_TESTTUN -> shizukuActive
            HotspotAutoHookController.MODE_ROOT_IPTABLES -> rootActive
            else -> false
        }
        if (sharing) return HotspotAutoHookController.STATE_SHARING
        val hasPriv = when (mode) {
            HotspotAutoHookController.MODE_AUTO_TESTTUN -> hasAdbOrShizuku
            HotspotAutoHookController.MODE_ROOT_IPTABLES -> hasRoot
            else -> false
        }
        return if (hasPriv) {
            HotspotAutoHookController.STATE_WAITING
        } else {
            HotspotAutoHookController.STATE_WAITING_PERMISSION
        }
    }

    fun decideApEventAction(
        apState: Int,
        armed: Boolean,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        attachingNow: Boolean,
        elapsedSinceAttachMs: Long,
        mode: String = HotspotAutoHookController.MODE_AUTO_TESTTUN,
        hasRoot: Boolean = false,
    ): HotspotAutoHookController.ApEventAction {
        val blockedByBank = isBankBlockedForMode(mode, pausedByBank, bankPrivacyActive, hasRoot)
        if (!armed || blockedByBank) return HotspotAutoHookController.ApEventAction.NONE
        return when (apState) {
            WIFI_AP_STATE_ENABLING, WIFI_AP_STATE_ENABLED -> HotspotAutoHookController.ApEventAction.ATTACH
            WIFI_AP_STATE_DISABLED -> {
                if (attachingNow || elapsedSinceAttachMs in 0L until POST_ATTACH_GRACE_MS) {
                    HotspotAutoHookController.ApEventAction.DETACH_DEFERRED
                } else {
                    HotspotAutoHookController.ApEventAction.DETACH
                }
            }
            else -> HotspotAutoHookController.ApEventAction.NONE
        }
    }

    fun shouldKeepAttachedAfterAsync(
        entryGeneration: Long,
        currentGeneration: Long,
        armed: Boolean,
        pausedByBank: Boolean,
        bankPrivacyActive: Boolean,
        expectedMode: String,
        currentMode: String,
        hasRoot: Boolean = false,
    ): Boolean {
        val blockedByBank = isBankBlockedForMode(currentMode, pausedByBank, bankPrivacyActive, hasRoot)
        return entryGeneration == currentGeneration &&
            armed &&
            !blockedByBank &&
            expectedMode == currentMode &&
            currentMode != HotspotAutoHookController.MODE_NONE
    }

    fun computeBankPrivacyTransition(
        hidingForBank: Boolean,
        keepHotspotMode: Boolean,
        currentlyArmed: Boolean,
        currentlyPausedByBank: Boolean,
        mode: String,
    ): HotspotAutoHookController.BankTransitionResult {
        if (hidingForBank) {
            if (keepHotspotMode || mode == HotspotAutoHookController.MODE_ROOT_IPTABLES) {
                return HotspotAutoHookController.BankTransitionResult(
                    nextArmed = currentlyArmed,
                    nextPausedByBank = if (mode == HotspotAutoHookController.MODE_ROOT_IPTABLES) false else currentlyPausedByBank,
                    shouldStopActiveSession = false,
                    shouldRegisterReceiver = currentlyArmed,
                    shouldWarmAdb = false,
                )
            }
            val shouldPause = currentlyArmed || currentlyPausedByBank
            return HotspotAutoHookController.BankTransitionResult(
                nextArmed = false,
                nextPausedByBank = shouldPause && mode != HotspotAutoHookController.MODE_NONE,
                shouldStopActiveSession = true,
                shouldRegisterReceiver = false,
                shouldWarmAdb = false,
            )
        }
        if (!currentlyPausedByBank || mode == HotspotAutoHookController.MODE_NONE) {
            return HotspotAutoHookController.BankTransitionResult(
                nextArmed = currentlyArmed,
                nextPausedByBank = false,
                shouldStopActiveSession = false,
                shouldRegisterReceiver = currentlyArmed,
                shouldWarmAdb = false,
            )
        }
        return HotspotAutoHookController.BankTransitionResult(
            nextArmed = true,
            nextPausedByBank = false,
            shouldStopActiveSession = false,
            shouldRegisterReceiver = true,
            shouldWarmAdb = mode == HotspotAutoHookController.MODE_AUTO_TESTTUN,
        )
    }
}
