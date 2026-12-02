package com.follow.clash

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.Components
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager

object DeveloperPrivacyManager {
    private const val PREFS_NAME = "flclash_dev_privacy"
    private const val KEY_STEALTH_ACTIVE = "stealth_active"
    private const val KEY_STEALTH_MODE = "stealth_mode"
    private const val KEY_SNAPSHOT_SAVED = "snapshot_saved"
    private const val KEY_SAVED_DEV = "saved_dev"
    private const val KEY_SAVED_USB = "saved_usb"
    private const val KEY_SAVED_WIFI = "saved_wifi"
    private const val KEY_AUTO_RESTORE_MINUTES = "auto_restore_minutes"
    private const val KEY_AUTO_RESTORE_DEADLINE_MS = "auto_restore_deadline_ms"

    private const val CHANNEL_ID_BANK_PRIVACY = "flclash_bank_privacy"
    private const val NOTIF_ID_BANK_STEALTH = 9341
    private const val ALARM_REQ_AUTO_RESTORE = 9342
    private const val NOTIF_REQ_OPEN_APP = 9343
    private const val NOTIF_REQ_RESTORE_ACTION = 9344

    const val STEALTH_MODE_DEBUG_ONLY = "debug_only"
    const val STEALTH_MODE_KEEP_HOTSPOT = "keep_hotspot"
    const val STEALTH_MODE_FULL = "full"

    internal const val SETTING_DEV_OPTIONS = "development_settings_enabled"
    internal const val SETTING_ADB_USB = "adb_enabled"
    internal const val SETTING_ADB_WIFI = "adb_wifi_enabled"
    internal const val SETTING_WAIT_DEBUGGER = "wait_for_debugger"

    const val FLAG_DEVELOPER_OPTIONS = "developer_options"
    const val FLAG_USB_DEBUGGING = "usb_debugging"
    const val FLAG_WIRELESS_DEBUGGING = "wireless_debugging"

    internal fun normalizeStealthMode(raw: String?): String? = when (raw?.trim()) {
        STEALTH_MODE_DEBUG_ONLY -> STEALTH_MODE_DEBUG_ONLY
        STEALTH_MODE_KEEP_HOTSPOT -> STEALTH_MODE_KEEP_HOTSPOT
        STEALTH_MODE_FULL -> STEALTH_MODE_FULL
        else -> null
    }

    internal fun isDebugOnlyHidden(
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean = !usb && !wifi && !waitForDebugger

    internal fun normalizeAutoRestoreMinutes(minutes: Int): Int =
        if (minutes == 5 || minutes == 10 || minutes == 15) minutes else 0

    internal fun isHotspotSafeHidden(
        dev: Boolean,
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean = !dev && !wifi && !waitForDebugger && usb

    internal fun computeExposedCount(
        dev: Boolean,
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Int {
        var count = 0
        if (dev) count++
        if (usb) count++
        if (wifi) count++
        if (waitForDebugger) count++
        return count
    }

    internal fun computeWritePlan(
        enableStealth: Boolean,
        savedDev: Boolean,
        savedUsb: Boolean,
        savedWifi: Boolean,
        hasSnapshot: Boolean,
        apiLevel: Int,
        wifiConnected: Boolean,
        keepHotspot: Boolean = false,
        hideDevOptions: Boolean = true,
        rewarmAdbWifiOnRestore: Boolean = false,
    ): List<Pair<String, Int>> {
        if (enableStealth) {
            return buildList {
                if (apiLevel >= Build.VERSION_CODES.R) {
                    add(SETTING_ADB_WIFI to 0)
                }
                if (!keepHotspot) {
                    add(SETTING_ADB_USB to 0)
                }
                if (hideDevOptions) {
                    add(SETTING_DEV_OPTIONS to 0)
                }
            }
        }
        val restoreUsb = if (hasSnapshot) savedUsb else true
        val restoreWifi = (if (hasSnapshot) savedWifi else false) || rewarmAdbWifiOnRestore
        val restoreDev = !hasSnapshot || savedDev || restoreUsb || restoreWifi
        return buildList {
            if (restoreDev) {
                add(SETTING_DEV_OPTIONS to 1)
            }
            if (restoreUsb) {
                add(SETTING_ADB_USB to 1)
            }
            if (restoreWifi && apiLevel >= Build.VERSION_CODES.R && wifiConnected) {
                add(SETTING_ADB_WIFI to 1)
            }
        }
    }

    internal fun computeSingleFlagPlan(
        flag: String,
        enabled: Boolean,
        apiLevel: Int,
    ): List<Pair<String, Int>> {
        return when (flag) {
            FLAG_DEVELOPER_OPTIONS -> {
                if (!enabled) {
                    listOf(SETTING_DEV_OPTIONS to 0)
                } else {
                    listOf(SETTING_DEV_OPTIONS to 1)
                }
            }
            FLAG_USB_DEBUGGING -> {
                if (enabled) {
                    listOf(SETTING_DEV_OPTIONS to 1, SETTING_ADB_USB to 1)
                } else {
                    listOf(SETTING_ADB_USB to 0)
                }
            }
            FLAG_WIRELESS_DEBUGGING -> {
                if (apiLevel < Build.VERSION_CODES.R) {
                    emptyList()
                } else if (enabled) {
                    listOf(SETTING_DEV_OPTIONS to 1, SETTING_ADB_WIFI to 1)
                } else {
                    listOf(SETTING_ADB_WIFI to 0)
                }
            }
            else -> emptyList()
        }
    }

    fun hasWriteSecureSettings(context: Context): Boolean {
        val app = context.applicationContext
        return runCatching {
            ContextCompat.checkSelfPermission(
                app,
                Manifest.permission.WRITE_SECURE_SETTINGS,
            ) == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
    }

    fun readGlobalBool(context: Context, key: String): Boolean {
        val app = context.applicationContext
        return runCatching {
            Settings.Global.getInt(app.contentResolver, key, 0) == 1
        }.getOrDefault(false)
    }

    fun resolveStealthMode(context: Context): String {
        val app = context.applicationContext
        val saved = normalizeStealthMode(prefs(app).getString(KEY_STEALTH_MODE, null))
        return saved ?: STEALTH_MODE_DEBUG_ONLY
    }

    fun setStealthModePreference(context: Context, mode: String): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = normalizeStealthMode(mode) ?: return mapOf(
            "ok" to false,
            "error" to "Invalid mode",
            "status" to getStatusMap(app),
        )
        prefs(app).edit().putString(KEY_STEALTH_MODE, normalized).apply()
        BankModeTileService.requestSync(app)
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to getStatusMap(app),
        )
    }

    fun isFullStealthHidden(context: Context): Boolean {
        val app = context.applicationContext
        val p = prefs(app)
        if (!p.getBoolean(KEY_STEALTH_ACTIVE, false)) return false
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        return !usb && !wifi
    }

    fun isStealthHidden(context: Context): Boolean = isFullStealthHidden(context)

    fun getStatusMap(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val p = prefs(app)
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val waitDbg = readGlobalBool(app, SETTING_WAIT_DEBUGGER)
        val exposedCount = computeExposedCount(dev, usb, wifi, waitDbg)
        val isBankSafe = exposedCount == 0
        val stealthMode = resolveStealthMode(app)
        val debugOnlyHidden = isDebugOnlyHidden(usb, wifi, waitDbg)
        val hotspotSafeHidden = isHotspotSafeHidden(dev, usb, wifi, waitDbg)
        val hiddenForCurrentMode = when (stealthMode) {
            STEALTH_MODE_KEEP_HOTSPOT -> isBankSafe || hotspotSafeHidden
            STEALTH_MODE_DEBUG_ONLY -> debugOnlyHidden
            else -> isBankSafe
        }
        if (p.getBoolean(KEY_STEALTH_ACTIVE, false) && !isBankSafe && !debugOnlyHidden && !hotspotSafeHidden) {
            p.edit().putBoolean(KEY_STEALTH_ACTIVE, false).apply()
        }
        val autoRestoreMinutes = normalizeAutoRestoreMinutes(p.getInt(KEY_AUTO_RESTORE_MINUTES, 0))
        var autoRestoreDeadlineMs = p.getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        val nowMs = System.currentTimeMillis()
        if (autoRestoreDeadlineMs > 0L &&
            (!hiddenForCurrentMode || !p.getBoolean(KEY_STEALTH_ACTIVE, false) || autoRestoreDeadlineMs <= nowMs)
        ) {
            p.edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
            autoRestoreDeadlineMs = 0L
        }
        val canAutoGrant = ShizukuTetherManager.isShizukuUsable() ||
            RootTetherLauncher.hasSuBinary() ||
            AdbPairClient.isPaired(app) ||
            AdbTetherLauncher.isDaemonReachable(app) ||
            ShizukuTetherManager.currentLiveHelper() != null

        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "developerOptionsEnabled" to dev,
            "usbDebuggingEnabled" to usb,
            "wirelessDebuggingEnabled" to wifi,
            "waitForDebuggerEnabled" to waitDbg,
            "exposedCount" to exposedCount,
            "isBankSafe" to isBankSafe,
            "debugOnlyHidden" to debugOnlyHidden,
            "hotspotSafeHidden" to hotspotSafeHidden,
            "stealthMode" to stealthMode,
            "hasWifi" to hasWifiTransport(app),
            "adbPaired" to AdbPairClient.isPaired(app),
            "hasWriteSecureSettings" to hasWriteSecureSettings(app),
            "stealthActive" to (hiddenForCurrentMode && p.getBoolean(KEY_STEALTH_ACTIVE, false)),
            "hasSnapshot" to p.getBoolean(KEY_SNAPSHOT_SAVED, false),
            "savedUsbDebugging" to p.getBoolean(KEY_SAVED_USB, true),
            "savedWirelessDebugging" to p.getBoolean(KEY_SAVED_WIFI, false),
            "hotspotActive" to ShizukuTetherManager.isActive(),
            "canAutoGrant" to canAutoGrant,
            "oem" to OemCompatHelper.detectOem(),
            "autoRestoreMinutes" to autoRestoreMinutes,
            "autoRestoreDeadlineMs" to autoRestoreDeadlineMs,
            "adbGrantCommand" to "adb shell pm grant ${app.packageName} android.permission.WRITE_SECURE_SETTINGS",
        )
    }

    fun setAutoRestoreMinutes(context: Context, minutes: Int): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = normalizeAutoRestoreMinutes(minutes)
        prefs(app).edit().putInt(KEY_AUTO_RESTORE_MINUTES, normalized).apply()
        if (isFullStealthHidden(app)) {
            val deadlineMs = if (normalized > 0) {
                scheduleAutoRestore(app, normalized)
            } else {
                cancelAutoRestore(app)
                0L
            }
            showStealthRestoreNotification(
                context = app,
                mode = resolveStealthMode(app),
                deadlineMs = deadlineMs,
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to getStatusMap(app),
        )
    }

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
                "status" to getStatusMap(app),
            )
        }
        val targetMode = if (resolveStealthMode(app) == STEALTH_MODE_FULL) {
            STEALTH_MODE_FULL
        } else {
            STEALTH_MODE_DEBUG_ONLY
        }
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val alreadyHidden = if (targetMode == STEALTH_MODE_FULL) {
            !dev && !usb && !wifi
        } else {
            !usb && !wifi
        }
        if (!alreadyHidden) {
            val res = setBankStealthMode(app, hide = true, modeOverride = targetMode)
            if (res["ok"] != true) {
                return res
            }
        }
        val deadlineMs = prefs(app).getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        showStealthRestoreNotification(
            context = app,
            mode = targetMode,
            bankLabel = bankLabel.trim(),
            deadlineMs = deadlineMs,
        )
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
                "status" to getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to getStatusMap(app),
        )
    }

    fun grantPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        if (hasWriteSecureSettings(app)) {
            BankModeTileService.requestSync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Hide Developer Mode anytime.",
                ),
                "status" to getStatusMap(app),
            )
        }
        val granted = ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app)
        if (granted) {
            BankModeTileService.requestSync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Hide Developer Mode anytime.",
                ),
                "status" to getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to false,
            "error" to app.localizedString(
                CommonR.string.bank_mode_err_no_perm,
                "One-time WRITE_SECURE_SETTINGS permission is required to toggle Developer Options automatically.",
            ),
            "status" to getStatusMap(app),
        )
    }

    fun setBankStealthMode(
        context: Context,
        hide: Boolean,
        modeOverride: String? = null,
    ): Map<String, Any?> {
        val app = context.applicationContext
        val p = prefs(app)
        val explicitMode = normalizeStealthMode(modeOverride)
        if (explicitMode != null) {
            p.edit().putString(KEY_STEALTH_MODE, explicitMode).apply()
        }
        val effectiveMode = explicitMode ?: resolveStealthMode(app)
        val keepHotspot = effectiveMode == STEALTH_MODE_KEEP_HOTSPOT
        val hideDevOptions = effectiveMode != STEALTH_MODE_DEBUG_ONLY

        val curDev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val curUsb = readGlobalBool(app, SETTING_ADB_USB)
        val curWifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val hasExistingSnapshot = p.getBoolean(KEY_SNAPSHOT_SAVED, false)
        if (hide) {
            if (!hasExistingSnapshot) {
                p.edit()
                    .putBoolean(KEY_SNAPSHOT_SAVED, true)
                    .putBoolean(KEY_SAVED_DEV, curDev || curUsb || curWifi)
                    .putBoolean(KEY_SAVED_USB, curUsb || AdbPairClient.isPaired(app))
                    .putBoolean(KEY_SAVED_WIFI, curWifi)
                    .apply()
            } else if (curDev || curUsb || curWifi) {
                p.edit()
                    .putBoolean(KEY_SAVED_DEV, curDev || p.getBoolean(KEY_SAVED_DEV, true))
                    .putBoolean(KEY_SAVED_USB, curUsb || p.getBoolean(KEY_SAVED_USB, true))
                    .putBoolean(KEY_SAVED_WIFI, curWifi || p.getBoolean(KEY_SAVED_WIFI, false))
                    .apply()
            }
        }

        if (hide && !keepHotspot && ShizukuTetherManager.isActive()) {
            runCatching { ShizukuTetherManager.stop(app) }
        }

        val wifiConnected = hasWifiTransport(app)
        val needsAdbRewarm = !hide &&
            !curUsb &&
            AdbPairClient.isPaired(app) &&
            !AdbTetherLauncher.isDaemonReachable(app)

        val plan = computeWritePlan(
            enableStealth = hide,
            savedDev = p.getBoolean(KEY_SAVED_DEV, true),
            savedUsb = p.getBoolean(KEY_SAVED_USB, true),
            savedWifi = p.getBoolean(KEY_SAVED_WIFI, false),
            hasSnapshot = p.getBoolean(KEY_SNAPSHOT_SAVED, false),
            apiLevel = Build.VERSION.SDK_INT,
            wifiConnected = wifiConnected,
            keepHotspot = keepHotspot,
            hideDevOptions = hideDevOptions,
            rewarmAdbWifiOnRestore = needsAdbRewarm,
        )
        val applyResult = executePlan(app, plan, clearWaitDebugger = hide)
        if (!applyResult.first) {
            return mapOf(
                "ok" to false,
                "error" to applyResult.second,
                "status" to getStatusMap(app),
            )
        }

        val verified = if (hide) {
            val devOff = !hideDevOptions || !readGlobalBool(app, SETTING_DEV_OPTIONS)
            val wifiOff = Build.VERSION.SDK_INT < Build.VERSION_CODES.R ||
                !readGlobalBool(app, SETTING_ADB_WIFI)
            val usbOff = keepHotspot || !readGlobalBool(app, SETTING_ADB_USB)
            devOff && wifiOff && usbOff
        } else {
            readGlobalBool(app, SETTING_DEV_OPTIONS) || readGlobalBool(app, SETTING_ADB_USB)
        }
        if (!verified) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_oem_blocked,
                    "Your ROM blocked automatic change of Developer settings. Tap Open Developer Options to toggle manually.",
                ),
                "status" to getStatusMap(app),
            )
        }

        p.edit().putBoolean(KEY_STEALTH_ACTIVE, hide).apply()
        if (hide && !keepHotspot) {
            val autoMin = normalizeAutoRestoreMinutes(p.getInt(KEY_AUTO_RESTORE_MINUTES, 0))
            val deadlineMs = if (autoMin > 0) {
                scheduleAutoRestore(app, autoMin)
            } else {
                cancelAutoRestore(app)
                0L
            }
            showStealthRestoreNotification(
                context = app,
                mode = effectiveMode,
                deadlineMs = deadlineMs,
            )
        } else {
            cancelAutoRestore(app)
            cancelStealthRestoreNotification(app)
        }
        if (!hide && AdbPairClient.isPaired(app) && !AdbTetherLauncher.isDaemonReachable(app)) {
            Thread({
                runCatching {
                    Thread.sleep(650L)
                    AdbTetherLauncher.resetWarmCooldown()
                    AdbTetherLauncher.ensureDaemonWarmAsync(app)
                }
            }, "flclash-adb-rewarm").apply {
                isDaemon = true
                start()
            }
        }
        BankModeTileService.requestSync(app)
        val msg = when {
            hide && keepHotspot -> app.localizedString(
                CommonR.string.bank_mode_toast_hidden_keep_hotspot,
                "Dev Options hidden — USB Debugging kept for Hotspot (strict banks may block)",
            )
            hide && !hideDevOptions -> app.localizedString(
                CommonR.string.bank_mode_toast_hidden_debug_only,
                "USB & Wireless Debugging hidden — Developer Options kept",
            )
            hide -> app.localizedString(
                CommonR.string.bank_mode_toast_hidden,
                "Developer & debugging hidden — safe for banking",
            )
            else -> app.localizedString(
                CommonR.string.bank_mode_toast_restored,
                "Developer Options restored",
            )
        }
        return mapOf(
            "ok" to true,
            "message" to msg,
            "status" to getStatusMap(app),
        )
    }

    fun setSingleFlag(context: Context, flag: String, enabled: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        val plan = computeSingleFlagPlan(flag, enabled, Build.VERSION.SDK_INT)
        if (plan.isEmpty()) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_oem_blocked,
                    "Cannot change this setting on this Android version.",
                ),
                "status" to getStatusMap(app),
            )
        }
        if (flag == FLAG_USB_DEBUGGING && !enabled && ShizukuTetherManager.isActive()) {
            runCatching { ShizukuTetherManager.stop(app) }
        }
        val applyResult = executePlan(app, plan, clearWaitDebugger = (flag == FLAG_DEVELOPER_OPTIONS && !enabled))
        if (!applyResult.first) {
            return mapOf(
                "ok" to false,
                "error" to applyResult.second,
                "status" to getStatusMap(app),
            )
        }
        val targetKey = when (flag) {
            FLAG_DEVELOPER_OPTIONS -> SETTING_DEV_OPTIONS
            FLAG_USB_DEBUGGING -> SETTING_ADB_USB
            FLAG_WIRELESS_DEBUGGING -> SETTING_ADB_WIFI
            else -> SETTING_DEV_OPTIONS
        }
        val readback = readGlobalBool(app, targetKey)
        if (readback != enabled) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_oem_blocked,
                    "Your ROM blocked automatic change of this setting.",
                ),
                "status" to getStatusMap(app),
            )
        }
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val mode = resolveStealthMode(app)
        val stealthNow = when (mode) {
            STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi
            STEALTH_MODE_DEBUG_ONLY -> !usb && !wifi
            else -> !dev && !usb && !wifi
        }
        prefs(app).edit().putBoolean(KEY_STEALTH_ACTIVE, stealthNow).apply()
        if (flag == FLAG_USB_DEBUGGING && enabled) {
            cancelAutoRestore(app)
            cancelStealthRestoreNotification(app)
        } else if (flag == FLAG_USB_DEBUGGING && !enabled) {
            val autoMin = normalizeAutoRestoreMinutes(prefs(app).getInt(KEY_AUTO_RESTORE_MINUTES, 0))
            val deadlineMs = if (autoMin > 0) scheduleAutoRestore(app, autoMin) else 0L
            showStealthRestoreNotification(
                context = app,
                mode = mode,
                deadlineMs = deadlineMs,
            )
        }
        if (enabled && (flag == FLAG_USB_DEBUGGING || flag == FLAG_WIRELESS_DEBUGGING) &&
            AdbPairClient.isPaired(app) &&
            !AdbTetherLauncher.isDaemonReachable(app)
        ) {
            AdbTetherLauncher.resetWarmCooldown()
            AdbTetherLauncher.ensureDaemonWarmAsync(app)
        }
        BankModeTileService.requestSync(app)
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to getStatusMap(app),
        )
    }

    fun toggleBankStealth(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val mode = resolveStealthMode(app)
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val currentlyHidden = when (mode) {
            STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi
            STEALTH_MODE_DEBUG_ONLY -> !usb && !wifi
            else -> !dev && !usb && !wifi
        }
        return setBankStealthMode(app, hide = !currentlyHidden, modeOverride = mode)
    }

    private fun executePlan(
        app: Context,
        plan: List<Pair<String, Int>>,
        clearWaitDebugger: Boolean,
    ): Pair<Boolean, String> {
        val canWriteDirect = hasWriteSecureSettings(app)
        var directOk = false
        if (canWriteDirect) {
            directOk = runCatching {
                val cr = app.contentResolver
                if (clearWaitDebugger) {
                    runCatching { Settings.Global.putInt(cr, SETTING_WAIT_DEBUGGER, 0) }
                }
                var allGood = true
                for ((key, value) in plan) {
                    if (!Settings.Global.putInt(cr, key, value)) {
                        allGood = false
                    }
                }
                allGood
            }.getOrDefault(false)
        }

        val matchesDirect = if (directOk) {
            plan.all { (key, value) -> readGlobalBool(app, key) == (value != 0) }
        } else {
            false
        }
        if (matchesDirect) return true to ""

        val helper = ShizukuTetherManager.currentLiveHelper()
        if (helper != null) {
            val devArg = plan.firstOrNull { it.first == SETTING_DEV_OPTIONS }?.second ?: -1
            val usbArg = plan.firstOrNull { it.first == SETTING_ADB_USB }?.second ?: -1
            val wifiArg = plan.firstOrNull { it.first == SETTING_ADB_WIFI }?.second ?: -1
            val helperOk = runCatching {
                helper.applyDeveloperSettings(devArg, usbArg, wifiArg)
            }.getOrDefault(false)
            if (helperOk) return true to ""
        }

        if (!canWriteDirect) {
            return false to app.localizedString(
                CommonR.string.bank_mode_err_no_perm,
                "One-time WRITE_SECURE_SETTINGS permission is required to toggle Developer Options automatically.",
            )
        }
        return false to app.localizedString(
            CommonR.string.bank_mode_err_oem_blocked,
            "Your ROM blocked automatic change of Developer settings.",
        )
    }

    private fun scheduleAutoRestore(context: Context, minutes: Int): Long {
        val app = context.applicationContext
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return 0L
        val triggerAtMs = System.currentTimeMillis() + minutes * 60_000L
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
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
        prefs(app).edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, triggerAtMs).apply()
        return triggerAtMs
    }

    private fun cancelAutoRestore(context: Context) {
        val app = context.applicationContext
        prefs(app).edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(Components.ACTION_AUTO_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
        val pi = PendingIntent.getBroadcast(
            app,
            ALARM_REQ_AUTO_RESTORE,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE,
        ) ?: return
        runCatching { am.cancel(pi) }
        runCatching { pi.cancel() }
    }

    private fun showStealthRestoreNotification(
        context: Context,
        mode: String,
        bankLabel: String = "",
        deadlineMs: Long = 0L,
    ) {
        if (mode == STEALTH_MODE_KEEP_HOTSPOT) return
        val app = context.applicationContext
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channelName = app.localizedString(
                CommonR.string.bank_mode_notif_channel,
                "Bank Privacy",
            )
            val channel = NotificationChannel(
                CHANNEL_ID_BANK_PRIVACY,
                channelName,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                setShowBadge(false)
            }
            runCatching { nm.createNotificationChannel(channel) }
        }
        val title = app.localizedString(
            CommonR.string.bank_mode_notif_title,
            "Debugging hidden for banking",
        )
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
        val restoreIntent = Intent(Components.ACTION_RESTORE_BANK_STEALTH)
            .setComponent(Components.hotspotActionReceiver)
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
        runCatching { nm.notify(NOTIF_ID_BANK_STEALTH, builder.build()) }
    }

    private fun cancelStealthRestoreNotification(context: Context) {
        val nm = context.applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        runCatching { nm.cancel(NOTIF_ID_BANK_STEALTH) }
    }

    private fun hasWifiTransport(context: Context): Boolean {
        val cm = context.getSystemService(ConnectivityManager::class.java) ?: return false
        val active = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(active) ?: return false
        return caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
