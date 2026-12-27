package com.follow.clash

import android.content.Context
import android.os.Build
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController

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
            host.onResumeHotspotWaitMode()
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
            host.onResumeHotspotWaitMode()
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
        val waitDbg = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
        val currentlyHidden = DeveloperPrivacyManager.isHiddenForToggle(
            savedMode = savedMode,
            effectiveMode = effectiveMode,
            dev = dev,
            usb = usb,
            wifi = wifi,
            waitForDebugger = waitDbg,
        )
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
        val waitDbg = DeveloperPrivacyManager.readBoolSafe(host, DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER)
        val savedMode = DeveloperPrivacyManager.resolveStealthMode(host)
        val effectiveMode = if (flag == DeveloperPrivacyManager.FLAG_USB_DEBUGGING && !enabled) {
            if (!dev) DeveloperPrivacyManager.STEALTH_MODE_FULL else DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
        } else {
            DeveloperPrivacyManager.resolveEffectiveStealthMode(host)
        }
        val stealthNow = DeveloperPrivacyManager.isHiddenForMode(
            mode = effectiveMode,
            dev = dev,
            usb = usb,
            wifi = wifi,
            waitForDebugger = waitDbg,
        )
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
            if (stealthNow) {
                host.onPauseHotspotWaitMode(keepHotspot = false)
            }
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
        if (enabled && !stealthNow) {
            host.onResumeHotspotWaitMode()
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
        if (DeveloperPrivacyManager.isDebugOnlyHidden(usb, wifi, waitDbg)) {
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
