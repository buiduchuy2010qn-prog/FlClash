package com.follow.clash

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.provider.Settings
import androidx.core.content.pm.ShortcutManagerCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

internal object DeveloperPrivacyBankOps {
    private const val DEFAULT_NO_PERM_ERROR =
        "One-time WRITE_SECURE_SETTINGS permission is required to toggle Developer Options automatically."
    private const val DEFAULT_OEM_BLOCKED_ERROR =
        "Your ROM blocked automatic change of Developer settings. Open Developer Options to toggle manually."
    private const val DEFAULT_HIDDEN_FULL =
        "Developer & debugging hidden — safe for banking"
    private const val DEFAULT_HIDDEN_DEBUG_ONLY =
        "USB & Wireless Debugging hidden — Developer Options kept"
    private const val DEFAULT_HIDDEN_KEEP_HOTSPOT =
        "Dev Options hidden — USB Debugging kept for Hotspot (strict banks may block)"
    private const val DEFAULT_RESTORED =
        "Developer Options restored"

    fun setStealthModePreference(context: Context, mode: String): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = DeveloperPrivacyManager.normalizeStealthMode(mode) ?: return mapOf(
            "ok" to false,
            "error" to "Invalid mode",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
        DeveloperPrivacyManager.prefs(app).edit().putString(DeveloperPrivacyManager.KEY_STEALTH_MODE, normalized).apply()
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
        BankGuardService.sync(app)
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    /**
     * Privileged grant priority chain:
     * 1) Already granted (also tries Usage Access silently)
     * 2) Shizuku / ADB helper or Root via ShizukuTetherManager
     * 3) Root su / Wireless ADB via AdbShellGrant
     */
    fun grantPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val pkg = app.packageName
        if (DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
            if (!DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
                runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
                if (!DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
                    runCatching { AdbShellGrant.grantUsageStatsViaAdb(app) }
                }
            }
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to true,
                "needsPairing" to false,
                "grantCommand" to DeveloperPrivacyManager.grantCommand(pkg),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(pkg),
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Bank Privacy anytime.",
                ),
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }

        val backendOk = runCatching {
            ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app)
        }.getOrDefault(false)
        if (backendOk || DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to false,
                "needsPairing" to false,
                "grantCommand" to DeveloperPrivacyManager.grantCommand(pkg),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(pkg),
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Bank Privacy anytime.",
                ),
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }

        val adbRes = AdbShellGrant.grantWriteSecureSettingsViaAdb(app)
        if (adbRes.granted) {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to adbRes.alreadyGranted,
                "needsPairing" to false,
                "grantCommand" to DeveloperPrivacyManager.grantCommand(pkg),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(pkg),
                "message" to adbRes.message,
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }

        return mapOf(
            "ok" to false,
            "permissionRequired" to true,
            "alreadyGranted" to false,
            "needsPairing" to adbRes.needsPairing,
            "grantCommand" to DeveloperPrivacyManager.grantCommand(pkg),
            "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(pkg),
            "message" to "",
            "error" to adbRes.message.ifEmpty {
                app.localizedString(CommonR.string.bank_mode_err_no_perm, DEFAULT_NO_PERM_ERROR)
            },
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    private fun syncGuardOnUsageGranted(app: Context) {
        if (!DeveloperPrivacyManager.isPersistentGuardEnabled(app) &&
            BankGuardService.hasNotificationPermission(app)
        ) {
            DeveloperPrivacyManager.prefs(app).edit()
                .putBoolean(DeveloperPrivacyManager.KEY_PERSISTENT_GUARD_ENABLED, true)
                .apply()
        }
        BankGuardService.sync(app)
    }

    fun grantUsageStatsPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        if (DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
            syncGuardOnUsageGranted(app)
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
        if (!DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
            runCatching { AdbShellGrant.grantUsageStatsViaAdb(app) }
        }
        if (DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
            syncGuardOnUsageGranted(app)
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

    fun setPersistentGuardEnabled(context: Context, enabled: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        if (enabled && !BankGuardService.hasNotificationPermission(app)) {
            DeveloperPrivacyManager.prefs(app).edit()
                .putBoolean(DeveloperPrivacyManager.KEY_PERSISTENT_GUARD_ENABLED, false)
                .apply()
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
        DeveloperPrivacyManager.prefs(app).edit()
            .putBoolean(DeveloperPrivacyManager.KEY_PERSISTENT_GUARD_ENABLED, enabled)
            .apply()
        if (enabled && !DeveloperPrivacyManager.hasUsageStatsPermission(app) &&
            ShizukuTetherManager.currentLiveHelper() != null
        ) {
            runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
        }
        BankGuardService.sync(app)
        if (!enabled) {
            val p = DeveloperPrivacyManager.prefs(app)
            val stealthActive = p.getBoolean(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            val mode = DeveloperPrivacyManager.resolveEffectiveStealthMode(app)
            val deadlineMs = DeveloperPrivacyManager.readAutoRestoreDeadlineMs(app)
            val usb = DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_USB)
            val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                DeveloperPrivacyManager.readGlobalBool(app, DeveloperPrivacyManager.SETTING_ADB_WIFI)
            } else {
                false
            }
            if (stealthActive && !usb && !wifi && mode != DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT) {
                DeveloperPrivacyAutoRestore.showStealthRestoreNotification(app, mode, deadlineMs = deadlineMs)
            }
        }
        val msg = if (enabled) {
            app.localizedString(CommonR.string.bank_guard_toast_enabled, "Continuous Bank Guard notification enabled.")
        } else {
            app.localizedString(CommonR.string.bank_guard_toast_disabled, "Continuous Bank Guard notification turned off.")
        }
        return mapOf(
            "ok" to true,
            "message" to msg,
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun enableBankPrivacy(
        host: BankPrivacyHost,
        modeOverride: String? = null,
        persistMode: Boolean = true,
    ): Map<String, Any?> {
        val explicitMode = DeveloperPrivacyManager.normalizeStealthMode(modeOverride)
        if (explicitMode != null && persistMode) {
            host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, explicitMode)
        }
        val effectiveMode = explicitMode ?: DeveloperPrivacyManager.resolveStealthMode(host)
        val keepHotspot = effectiveMode == DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT
        val hideDevOptions = effectiveMode != DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY

        val curDev = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
        val curUsb = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
        val curWifi = DeveloperPrivacyManager.readWifiDebugSafe(host)

        val plan = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
            keepHotspot = keepHotspot,
            hideDevOptions = hideDevOptions,
        )

        var canWriteDirect = host.hasWriteSecureSettings()
        if (!canWriteDirect && host.hasPrivilegedAutoGrantBackend()) {
            host.tryGrantWriteSecureSettings()
            canWriteDirect = host.hasWriteSecureSettings()
        }
        if (!canWriteDirect && !host.hasPrivilegedAutoGrantBackend()) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }

        snapshotCurrentFlags(host, curDev, curUsb, curWifi)
        host.onPauseHotspotWaitMode(keepHotspot)
        if (!keepHotspot && host.isHotspotActive()) {
            host.onStopHotspotIfActive()
        }

        val applyOk = executePlan(host, plan, clearWaitDebugger = true)
        if (!applyOk) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return if (!canWriteDirect) permissionRequiredResult(host) else oemBlockedResult(host)
        }

        val devOff = !hideDevOptions || !DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
        val wifiOff = host.sdkInt < Build.VERSION_CODES.R ||
            !DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_WIFI)
        val usbOff = keepHotspot || !DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
        val waitOff = !DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
        if (!devOff || !wifiOff || !usbOff || !waitOff) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return oemBlockedResult(host)
        }

        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, true)
        host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, effectiveMode)
        if (!keepHotspot) {
            val autoMin = DeveloperPrivacyManager.normalizeAutoRestoreMinutes(
                host.getIntPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, 0),
            )
            val deadlineMs = if (autoMin > 0) {
                host.onScheduleAutoRestore(autoMin)
            } else {
                host.onCancelAutoRestore()
                0L
            }
            host.onShowStealthNotification(effectiveMode, "", deadlineMs)
            host.onCancelBankAlert()
        } else {
            host.onCancelAutoRestore()
            host.onCancelStealthNotification()
        }
        host.onSyncGuard(true)
        host.onRefreshExternalUi()
        val msg = when {
            keepHotspot -> host.string(CommonR.string.bank_mode_toast_hidden_keep_hotspot, DEFAULT_HIDDEN_KEEP_HOTSPOT)
            !hideDevOptions -> host.string(CommonR.string.bank_mode_toast_hidden_debug_only, DEFAULT_HIDDEN_DEBUG_ONLY)
            else -> host.string(CommonR.string.bank_mode_toast_hidden, DEFAULT_HIDDEN_FULL)
        }
        return mapOf(
            "ok" to true,
            "permissionRequired" to false,
            "grantCommand" to DeveloperPrivacyManager.grantCommand(host.packageName),
            "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(host.packageName),
            "message" to msg,
            "error" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(host),
        )
    }

    fun disableBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        val canWriteDirect = host.hasWriteSecureSettings()
        if (!canWriteDirect && !host.hasPrivilegedAutoGrantBackend()) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }
        val curUsb = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
        val needsAdbRewarm = !curUsb && host.isAdbPaired() && !host.isDaemonReachable()
        val plan = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
            rewarmAdbWifiOnRestore = needsAdbRewarm,
        )
        val applyOk = executePlan(host, plan, clearWaitDebugger = false)
        val verified = applyOk && DeveloperPrivacyManager.verifyRestoreResult(
            plan = plan,
            devEnabledNow = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS),
            usbEnabledNow = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB),
        )
        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
        host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
        if (verified) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false)
        }
        host.onCancelAutoRestore()
        host.onCancelStealthNotification()
        host.onSyncGuard(false)
        host.onCancelGuardNotification()
        host.onRefreshExternalUi()
        if (!verified) {
            return if (!canWriteDirect) permissionRequiredResult(host) else oemBlockedResult(host)
        }
        if (host.isAdbPaired() && !host.isDaemonReachable()) {
            host.onRewarmAdbDaemonAsync()
        }
        host.onResumeHotspotWaitMode()
        return mapOf(
            "ok" to true,
            "permissionRequired" to false,
            "grantCommand" to DeveloperPrivacyManager.grantCommand(host.packageName),
            "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(host.packageName),
            "message" to host.string(CommonR.string.bank_mode_toast_restored, DEFAULT_RESTORED),
            "error" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(host),
        )
    }

    fun toggleBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        if (!host.hasWriteSecureSettings() && !host.hasPrivilegedAutoGrantBackend()) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
            host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, "")
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }
        val savedMode = DeveloperPrivacyManager.resolveStealthMode(host)
        val effectiveMode = DeveloperPrivacyManager.resolveEffectiveStealthMode(host)
        val dev = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
        val wifi = DeveloperPrivacyManager.readWifiDebugSafe(host)
        fun isHiddenFor(mode: String): Boolean = when (mode) {
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi
            DeveloperPrivacyManager.STEALTH_MODE_FULL -> !dev && !usb && !wifi
            else -> !usb && !wifi
        }
        val currentlyHidden = DeveloperPrivacyManager.isBankPrivacyActive(host) ||
            isHiddenFor(effectiveMode) ||
            isHiddenFor(savedMode)
        return if (currentlyHidden) disableBankPrivacy(host) else enableBankPrivacy(host, modeOverride = savedMode)
    }

    fun setSingleFlag(context: Context, flag: String, enabled: Boolean): Map<String, Any?> =
        setSingleFlag(AndroidBankPrivacyHost(context.applicationContext), flag, enabled)

    internal fun setSingleFlag(host: BankPrivacyHost, flag: String, enabled: Boolean): Map<String, Any?> {
        val plan = DeveloperPrivacyManager.computeSingleFlagPlan(flag, enabled, host.sdkInt)
        if (plan.isEmpty()) {
            return mapOf(
                "ok" to false,
                "error" to host.string(
                    CommonR.string.bank_mode_err_oem_blocked,
                    "Cannot change this setting on this Android version.",
                ),
                "status" to DeveloperPrivacyManager.getStatusMap(host),
            )
        }
        if (!enabled && !host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false)) {
            val curDev = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
            val curUsb = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
            val curWifi = DeveloperPrivacyManager.readWifiDebugSafe(host)
            snapshotCurrentFlags(host, curDev, curUsb, curWifi)
        }
        if (!host.hasWriteSecureSettings() && host.hasPrivilegedAutoGrantBackend()) {
            host.tryGrantWriteSecureSettings()
        }
        if (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING && !enabled && host.isHotspotActive()) {
            host.onStopHotspotIfActive()
        }
        val applyOk = executePlan(
            host = host,
            plan = plan,
            clearWaitDebugger = (flag == DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS && !enabled),
            requireWifiDebugEnable = (flag == DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING && enabled),
        )
        if (!applyOk) {
            return if (!host.hasWriteSecureSettings()) permissionRequiredResult(host) else oemBlockedResult(host)
        }
        val targetKey = when (flag) {
            DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS -> DeveloperPrivacyManager.SETTING_DEV_OPTIONS
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING -> DeveloperPrivacyManager.SETTING_ADB_USB
            DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING -> DeveloperPrivacyManager.SETTING_ADB_WIFI
            else -> DeveloperPrivacyManager.SETTING_DEV_OPTIONS
        }
        if (DeveloperPrivacyManager.readBoolSafe(host, targetKey) != enabled) {
            return oemBlockedResult(host)
        }
        val dev = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_ADB_USB)
        val wifi = DeveloperPrivacyManager.readWifiDebugSafe(host)
        val savedMode = DeveloperPrivacyManager.resolveStealthMode(host)
        val effectiveMode = if (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING && !enabled) {
            if (!dev) DeveloperPrivacyManager.STEALTH_MODE_FULL else DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
        } else {
            DeveloperPrivacyManager.resolveEffectiveStealthMode(host)
        }
        val stealthNow = when (effectiveMode) {
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi
            DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY -> !usb && !wifi
            else -> !dev && !usb && !wifi
        }
        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, stealthNow)
        host.putStringPref(
            DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE,
            if (stealthNow) effectiveMode else "",
        )
        if (enabled && !stealthNow &&
            host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false)
        ) {
            val savedDev = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_DEV, false)
            val savedUsb = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, false)
            val savedWifi = host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_WIFI, false)
            if ((!savedDev || dev) && (!savedUsb || usb) && (!savedWifi || wifi)) {
                host.putBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false)
            }
        }
        if (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING && enabled) {
            host.onCancelAutoRestore()
            host.onCancelStealthNotification()
        } else if (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING && !enabled) {
            val autoMin = DeveloperPrivacyManager.normalizeAutoRestoreMinutes(
                host.getIntPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, 0),
            )
            val deadlineMs = if (autoMin > 0) host.onScheduleAutoRestore(autoMin) else 0L
            host.onShowStealthNotification(
                if (effectiveMode == DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT) {
                    DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
                } else {
                    effectiveMode
                },
                "",
                deadlineMs,
            )
        }
        if (enabled && !stealthNow && savedMode == DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT &&
            flag == DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS
        ) {
            host.onCancelAutoRestore()
            host.onCancelStealthNotification()
        }
        if (enabled &&
            (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING || flag == DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING) &&
            host.isAdbPaired() &&
            !host.isDaemonReachable()
        ) {
            host.onRewarmAdbDaemonImmediate()
        }
        host.onRefreshExternalUi()
        if (DeveloperPrivacyManager.isDebugOnlyHidden(
                usb,
                wifi,
                DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER),
            )
        ) {
            host.onCancelBankAlert()
        }
        host.onSyncGuard(stealthNow)
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(host),
        )
    }

    private fun executePlan(
        host: BankPrivacyHost,
        plan: List<Pair<String, Int>>,
        clearWaitDebugger: Boolean,
        requireWifiDebugEnable: Boolean = false,
    ): Boolean {
        val effectivePlan = if (clearWaitDebugger &&
            plan.none { it.first == DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER }
        ) {
            listOf(DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER to 0) + plan
        } else {
            plan
        }
        val canWriteDirect = host.hasWriteSecureSettings()
        if (canWriteDirect) {
            for ((key, value) in effectivePlan) {
                DeveloperPrivacyManager.writeIntSafe(host, key, value)
            }
        }
        val requiredPlan = if (clearWaitDebugger || requireWifiDebugEnable) {
            effectivePlan
        } else {
            effectivePlan.filterNot { it.first == DeveloperPrivacyManager.SETTING_ADB_WIFI && it.second == 1 }
        }
        val matchesDirect = canWriteDirect && requiredPlan.all { (key, value) ->
            DeveloperPrivacyManager.readBoolSafe(host, key) == (value != 0)
        }
        if (matchesDirect) return true
        return host.tryPrivilegedWrite(effectivePlan)
    }

    private fun snapshotCurrentFlags(
        host: BankPrivacyHost,
        curDev: Boolean,
        curUsb: Boolean,
        curWifi: Boolean,
    ) {
        val hasExisting = host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false)
        if (!hasExisting) {
            host.putBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, true)
            host.putBooleanPref(DeveloperPrivacyManager.KEY_SAVED_DEV, curDev || curUsb || curWifi)
            host.putBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, curUsb || host.isAdbPaired())
            host.putBooleanPref(DeveloperPrivacyManager.KEY_SAVED_WIFI, curWifi)
        } else if (curDev || curUsb || curWifi) {
            host.putBooleanPref(
                DeveloperPrivacyManager.KEY_SAVED_DEV,
                curDev || host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_DEV, true),
            )
            host.putBooleanPref(
                DeveloperPrivacyManager.KEY_SAVED_USB,
                curUsb || host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, true),
            )
            host.putBooleanPref(
                DeveloperPrivacyManager.KEY_SAVED_WIFI,
                curWifi || host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_WIFI, false),
            )
        }
    }

    private fun permissionRequiredResult(host: BankPrivacyHost): Map<String, Any?> = mapOf(
        "ok" to false,
        "permissionRequired" to true,
        "grantCommand" to DeveloperPrivacyManager.grantCommand(host.packageName),
        "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(host.packageName),
        "message" to "",
        "error" to host.string(CommonR.string.bank_mode_err_no_perm, DEFAULT_NO_PERM_ERROR),
        "status" to DeveloperPrivacyManager.getStatusMap(host),
    )

    private fun oemBlockedResult(host: BankPrivacyHost): Map<String, Any?> = mapOf(
        "ok" to false,
        "permissionRequired" to false,
        "grantCommand" to DeveloperPrivacyManager.grantCommand(host.packageName),
        "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(host.packageName),
        "message" to "",
        "error" to host.string(CommonR.string.bank_mode_err_oem_blocked, DEFAULT_OEM_BLOCKED_ERROR),
        "status" to DeveloperPrivacyManager.getStatusMap(host),
    )
}

internal class AndroidBankPrivacyHost(
    private val app: Context,
) : BankPrivacyHost {
    private val prefs = DeveloperPrivacyManager.prefs(app)

    override val packageName: String get() = app.packageName
    override val sdkInt: Int get() = Build.VERSION.SDK_INT

    override fun hasWriteSecureSettings(): Boolean = DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)

    override fun readGlobalInt(key: String): Int = Settings.Global.getInt(app.contentResolver, key, 0)

    override fun writeGlobalInt(key: String, value: Int) {
        Settings.Global.putInt(app.contentResolver, key, value)
    }

    override fun hasWifiTransport(): Boolean {
        val cm = app.getSystemService(ConnectivityManager::class.java) ?: return false
        @Suppress("DEPRECATION")
        return cm.allNetworks.any { network ->
            val caps = cm.getNetworkCapabilities(network) ?: return@any false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        }
    }

    override fun getBooleanPref(key: String, defaultValue: Boolean): Boolean = prefs.getBoolean(key, defaultValue)

    override fun putBooleanPref(key: String, value: Boolean) {
        prefs.edit().putBoolean(key, value).apply()
    }

    override fun getStringPref(key: String): String? = prefs.getString(key, null)

    override fun putStringPref(key: String, value: String) {
        prefs.edit().putString(key, value).apply()
    }

    override fun getIntPref(key: String, defaultValue: Int): Int = prefs.getInt(key, defaultValue)

    override fun putIntPref(key: String, value: Int) {
        prefs.edit().putInt(key, value).apply()
    }

    override fun getLongPref(key: String, defaultValue: Long): Long = prefs.getLong(key, defaultValue)

    override fun putLongPref(key: String, value: Long) {
        prefs.edit().putLong(key, value).apply()
    }

    override fun onSyncGuard(active: Boolean) {
        BankGuardService.sync(app)
    }

    override fun onCancelGuardNotification() {
        DeveloperPrivacyAutoRestore.cancelStealthRestoreNotification(app)
    }

    override fun onRefreshExternalUi() {
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
    }

    override fun string(resId: Int, fallback: String): String = app.localizedString(resId, fallback)

    override fun isAdbPaired(): Boolean = AdbPairClient.isPaired(app)

    override fun detectOem(): String = OemCompatHelper.detectOem()

    override fun hasPrivilegedAutoGrantBackend(): Boolean =
        ShizukuTetherManager.isShizukuUsable() ||
            RootTetherLauncher.hasSuBinary() ||
            AdbTetherLauncher.isDaemonReachable(app) ||
            ShizukuTetherManager.currentLiveHelper() != null

    override fun isHotspotActive(): Boolean = ShizukuTetherManager.isActive()

    override fun isDaemonReachable(): Boolean = AdbTetherLauncher.isDaemonReachable(app)

    override fun hasUsageStatsPermission(): Boolean = DeveloperPrivacyManager.hasUsageStatsPermission(app)

    override fun hasNotificationPermission(): Boolean = BankGuardService.hasNotificationPermission(app)

    override fun canPinShortcuts(): Boolean = ShortcutManagerCompat.isRequestPinShortcutSupported(app)

    override fun readEnabledAccessibilityServices(): List<Map<String, String>> =
        DeveloperPrivacyAutoRestore.readEnabledAccessibilityServices(app)

    override fun tryGrantWriteSecureSettings(): Boolean {
        val backendOk = runCatching {
            ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app)
        }.getOrDefault(false)
        if (backendOk || hasWriteSecureSettings()) return true
        return runCatching {
            AdbShellGrant.grantWriteSecureSettingsViaAdb(app).granted
        }.getOrDefault(false)
    }

    override fun tryPrivilegedWrite(plan: List<Pair<String, Int>>): Boolean {
        val helper = ShizukuTetherManager.currentLiveHelper()
        if (helper != null) {
            val devArg = plan.firstOrNull { it.first == DeveloperPrivacyManager.SETTING_DEV_OPTIONS }?.second ?: -1
            val usbArg = plan.firstOrNull { it.first == DeveloperPrivacyManager.SETTING_ADB_USB }?.second ?: -1
            val wifiArg = plan.firstOrNull { it.first == DeveloperPrivacyManager.SETTING_ADB_WIFI }?.second ?: -1
            val helperOk = runCatching { helper.applyDeveloperSettings(devArg, usbArg, wifiArg) }.getOrDefault(false)
            if (helperOk) return true
        }
        return AdbShellGrant.applyGlobalSettingsViaShell(app, plan)
    }

    override fun onStopHotspotIfActive() {
        runCatching { ShizukuTetherManager.stop(app) }
    }

    override fun onPauseHotspotWaitMode(keepHotspot: Boolean) {
        runCatching { com.follow.clash.tether.HotspotAutoHookController.onBankPrivacyEnabled(app, keepHotspot) }
    }

    override fun onResumeHotspotWaitMode() {
        runCatching { com.follow.clash.tether.HotspotAutoHookController.onBankPrivacyDisabled(app) }
    }

    override fun onScheduleAutoRestore(minutes: Int): Long =
        DeveloperPrivacyAutoRestore.scheduleAutoRestore(app, minutes)

    override fun onCancelAutoRestore() = DeveloperPrivacyAutoRestore.cancelAutoRestore(app)

    override fun onShowStealthNotification(mode: String, bankLabel: String, deadlineMs: Long) {
        DeveloperPrivacyAutoRestore.showStealthRestoreNotification(app, mode, bankLabel, deadlineMs)
    }

    override fun onCancelStealthNotification() {
        DeveloperPrivacyAutoRestore.cancelStealthRestoreNotification(app)
    }

    override fun onCancelBankAlert() {
        BankGuardService.cancelBankAlert(app)
    }

    override fun onRewarmAdbDaemonAsync() {
        GlobalState.launch(Dispatchers.IO) {
            runCatching {
                delay(650L)
                AdbTetherLauncher.resetWarmCooldown()
                AdbTetherLauncher.ensureDaemonWarmAsync(app)
            }
        }
    }

    override fun onRewarmAdbDaemonImmediate() {
        AdbTetherLauncher.resetWarmCooldown()
        AdbTetherLauncher.ensureDaemonWarmAsync(app)
    }
}
