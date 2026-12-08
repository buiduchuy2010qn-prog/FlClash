package com.follow.clash

import android.Manifest
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.Components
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
import org.json.JSONArray
import org.json.JSONObject

internal enum class BootRecoveryAction {
    NONE,
    RESTORE_NOW,
    RESCHEDULE_ALARM,
    REPOST_NOTIFICATION,
}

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
    private const val KEY_CUSTOM_SAFE_APPS = "custom_safe_apps"
    private const val KEY_PERSISTENT_GUARD_ENABLED = "persistent_guard_enabled"
    private const val MAX_CUSTOM_SAFE_APPS = 100
    private const val MIN_BOOT_RESCHEDULE_MS = 15_000L

    private const val CHANNEL_ID_BANK_PRIVACY = "flclash_bank_privacy"
    internal const val NOTIF_ID_BANK_STEALTH = 9341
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

    @Volatile
    private var cachedCustomSafeApps: List<String>? = null

    /** Fast widget-only bank status (permission + Settings.Global reads; no TCP/PM/Shizuku). */
    internal fun readWidgetBankState(context: Context): Pair<Boolean, Boolean> {
        val app = context.applicationContext
        val hasPerm = hasWriteSecureSettings(app)
        if (!hasPerm) return false to false
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val waitDbg = readGlobalBool(app, SETTING_WAIT_DEBUGGER)
        val isBankSafe = computeExposedCount(dev, usb, wifi, waitDbg) == 0
        val hidden = when (resolveStealthMode(app)) {
            STEALTH_MODE_KEEP_HOTSPOT -> isBankSafe || isHotspotSafeHidden(dev, usb, wifi, waitDbg)
            STEALTH_MODE_DEBUG_ONLY -> isDebugOnlyHidden(usb, wifi, waitDbg)
            else -> isBankSafe
        }
        return true to hidden
    }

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

    internal fun decideBootRecoveryAction(
        stealthActive: Boolean,
        usbDebuggingEnabled: Boolean,
        deadlineMs: Long,
        nowMs: Long,
        wifiDebuggingEnabled: Boolean = false,
    ): BootRecoveryAction {
        if (usbDebuggingEnabled || wifiDebuggingEnabled) return BootRecoveryAction.NONE
        if (deadlineMs > 0L) {
            return if (nowMs >= deadlineMs) {
                BootRecoveryAction.RESTORE_NOW
            } else {
                BootRecoveryAction.RESCHEDULE_ALARM
            }
        }
        if (stealthActive) return BootRecoveryAction.REPOST_NOTIFICATION
        return BootRecoveryAction.NONE
    }

    internal fun parseEnabledAccessibilityPackages(
        accessibilityEnabled: Int,
        rawEnabledServices: String?,
        selfPackage: String,
    ): List<String> {
        if (accessibilityEnabled != 1 || rawEnabledServices.isNullOrBlank()) {
            return emptyList()
        }
        val seen = linkedSetOf<String>()
        for (entry in rawEnabledServices.split(':')) {
            val trimmed = entry.trim()
            if (trimmed.isEmpty()) continue
            val pkg = trimmed.substringBefore('/').trim()
            if (pkg.isEmpty() || pkg == selfPackage) continue
            seen.add(pkg)
        }
        return seen.toList()
    }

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

    internal fun verifyRestoreResult(
        plan: List<Pair<String, Int>>,
        devEnabledNow: Boolean,
        usbEnabledNow: Boolean,
    ): Boolean {
        if (plan.isEmpty()) return true
        val wantedDev = plan.any { it.first == SETTING_DEV_OPTIONS && it.second == 1 }
        val wantedUsb = plan.any { it.first == SETTING_ADB_USB && it.second == 1 }
        if (!wantedDev && !wantedUsb) {
            return devEnabledNow || usbEnabledNow
        }
        val devOk = !wantedDev || devEnabledNow
        val usbOk = !wantedUsb || usbEnabledNow
        return devOk && usbOk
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
        VpnWidgetController.refreshNow(app)
        BankGuardService.sync(app)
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
            "enabledAccessibilityServices" to readEnabledAccessibilityServices(app),
            "customSafeApps" to getCustomSafeApps(app),
            "canPinShortcuts" to ShortcutManagerCompat.isRequestPinShortcutSupported(app),
            "persistentGuardEnabled" to isPersistentGuardEnabled(app),
            "hasUsageStatsPermission" to hasUsageStatsPermission(app),
            "hasNotificationPermission" to BankGuardService.hasNotificationPermission(app),
            "adbGrantCommand" to "adb shell pm grant ${app.packageName} android.permission.WRITE_SECURE_SETTINGS",
        )
    }

    internal fun readAutoRestoreDeadlineMs(context: Context): Long =
        prefs(context.applicationContext).getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)

    fun isPersistentGuardEnabled(context: Context): Boolean =
        prefs(context.applicationContext).getBoolean(KEY_PERSISTENT_GUARD_ENABLED, false)

    fun hasUsageStatsPermission(context: Context): Boolean {
        val app = context.applicationContext
        val appOps = app.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val uid = Process.myUid()
        val mode = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, uid, app.packageName)
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, uid, app.packageName)
            }
        }.getOrDefault(AppOpsManager.MODE_DEFAULT)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun setPersistentGuardEnabled(context: Context, enabled: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        if (enabled && !BankGuardService.hasNotificationPermission(app)) {
            prefs(app).edit().putBoolean(KEY_PERSISTENT_GUARD_ENABLED, false).apply()
            BankGuardService.sync(app)
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_guard_err_no_notif_perm,
                    "Allow notifications for FlClash to keep the Bank Guard alert pinned.",
                ),
                "status" to getStatusMap(app),
            )
        }
        prefs(app).edit().putBoolean(KEY_PERSISTENT_GUARD_ENABLED, enabled).apply()
        if (enabled && !hasUsageStatsPermission(app) && ShizukuTetherManager.currentLiveHelper() != null) {
            runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
        }
        BankGuardService.sync(app)
        if (!enabled) {
            val stealthActive = prefs(app).getBoolean(KEY_STEALTH_ACTIVE, false)
            val mode = resolveStealthMode(app)
            val deadlineMs = readAutoRestoreDeadlineMs(app)
            val usb = readGlobalBool(app, SETTING_ADB_USB)
            val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                readGlobalBool(app, SETTING_ADB_WIFI)
            } else {
                false
            }
            if (stealthActive && !usb && !wifi && mode != STEALTH_MODE_KEEP_HOTSPOT) {
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = deadlineMs,
                )
            }
        }
        val msg = if (enabled) {
            app.localizedString(
                CommonR.string.bank_guard_toast_enabled,
                "Continuous Bank Guard notification enabled.",
            )
        } else {
            app.localizedString(
                CommonR.string.bank_guard_toast_disabled,
                "Continuous Bank Guard notification turned off.",
            )
        }
        return mapOf(
            "ok" to true,
            "message" to msg,
            "status" to getStatusMap(app),
        )
    }

    fun grantUsageStatsPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        if (hasUsageStatsPermission(app)) {
            BankGuardService.sync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_guard_usage_granted_ok,
                    "Usage Access is ready — FlClash will alert automatically when you open a banking app.",
                ),
                "status" to getStatusMap(app),
            )
        }
        runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
        if (hasUsageStatsPermission(app)) {
            BankGuardService.sync(app)
            return mapOf(
                "ok" to true,
                "message" to app.localizedString(
                    CommonR.string.bank_guard_usage_granted_ok,
                    "Usage Access is ready — FlClash will alert automatically when you open a banking app.",
                ),
                "status" to getStatusMap(app),
            )
        }
        OemCompatHelper.openUsageAccessSettings(app)
        return mapOf(
            "ok" to false,
            "error" to app.localizedString(
                CommonR.string.bank_guard_usage_open_settings,
                "Opened Usage Access settings — enable FlClash so it detects when you open banking apps.",
            ),
            "status" to getStatusMap(app),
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
            if (!hasWriteSecureSettings(app)) {
                runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
            }
            val res = setBankStealthMode(app, hide = true, modeOverride = targetMode)
            if (res["ok"] != true) {
                return res
            }
        }
        BankGuardService.cancelBankAlert(app)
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
            VpnWidgetController.refreshNow(app)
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
            VpnWidgetController.refreshNow(app)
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
            verifyRestoreResult(
                plan = plan,
                devEnabledNow = readGlobalBool(app, SETTING_DEV_OPTIONS),
                usbEnabledNow = readGlobalBool(app, SETTING_ADB_USB),
            )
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
            GlobalState.launch(Dispatchers.IO) {
                runCatching {
                    delay(650L)
                    AdbTetherLauncher.resetWarmCooldown()
                    AdbTetherLauncher.ensureDaemonWarmAsync(app)
                }
            }
        }
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
        if (hide && !keepHotspot) {
            BankGuardService.cancelBankAlert(app)
        }
        BankGuardService.sync(app)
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
        VpnWidgetController.refreshNow(app)
        if (isDebugOnlyHidden(usb, wifi, readGlobalBool(app, SETTING_WAIT_DEBUGGER))) {
            BankGuardService.cancelBankAlert(app)
        }
        BankGuardService.sync(app)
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
        if (canWriteDirect) {
            val cr = app.contentResolver
            if (clearWaitDebugger) {
                runCatching { Settings.Global.putInt(cr, SETTING_WAIT_DEBUGGER, 0) }
            }
            for ((key, value) in plan) {
                runCatching { Settings.Global.putInt(cr, key, value) }
            }
        }

        // On restore (!clearWaitDebugger), adb_wifi_enabled=1 can be refused by OEM
        // AdbService while on captive/VPN Wi-Fi; treat it as best-effort so a
        // successful Dev Options + USB Debugging restore is not falsely aborted.
        val requiredPlan = if (clearWaitDebugger) {
            plan
        } else {
            plan.filterNot { it.first == SETTING_ADB_WIFI && it.second == 1 }
        }
        val matchesDirect = canWriteDirect &&
            requiredPlan.all { (key, value) -> readGlobalBool(app, key) == (value != 0) }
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

    fun handleDeviceBoot(context: Context) {
        val app = context.applicationContext
        val p = prefs(app)
        val stealthActive = p.getBoolean(KEY_STEALTH_ACTIVE, false)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val nowMs = System.currentTimeMillis()
        val deadlineMs = p.getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        val action = decideBootRecoveryAction(
            stealthActive = stealthActive,
            usbDebuggingEnabled = usb,
            deadlineMs = deadlineMs,
            nowMs = nowMs,
            wifiDebuggingEnabled = wifi,
        )
        val mode = resolveStealthMode(app)
        when (action) {
            BootRecoveryAction.NONE -> {
                if (deadlineMs > 0L && (usb || wifi)) {
                    p.edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                }
            }
            BootRecoveryAction.RESTORE_NOW -> {
                if (hasWriteSecureSettings(app)) {
                    setBankStealthMode(app, hide = false, modeOverride = mode)
                } else {
                    p.edit().putLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L).apply()
                    showStealthRestoreNotification(
                        context = app,
                        mode = mode,
                        deadlineMs = 0L,
                    )
                }
            }
            BootRecoveryAction.RESCHEDULE_ALARM -> {
                val targetMs = (deadlineMs).coerceAtLeast(nowMs + MIN_BOOT_RESCHEDULE_MS)
                scheduleAutoRestoreAtMs(app, targetMs)
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = targetMs,
                )
            }
            BootRecoveryAction.REPOST_NOTIFICATION -> {
                showStealthRestoreNotification(
                    context = app,
                    mode = mode,
                    deadlineMs = 0L,
                )
            }
        }
        BankModeTileService.requestSync(app)
        VpnWidgetController.refreshNow(app)
        BankGuardService.sync(app)
    }

    fun readEnabledAccessibilityServices(context: Context): List<Map<String, String>> {
        val app = context.applicationContext
        val enabled = runCatching {
            Settings.Secure.getInt(app.contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED, 0)
        }.getOrDefault(0)
        val raw = runCatching {
            Settings.Secure.getString(app.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
        }.getOrNull()
        val packages = parseEnabledAccessibilityPackages(enabled, raw, app.packageName)
        if (packages.isEmpty()) return emptyList()
        val pm = app.packageManager
        return packages.map { pkg ->
            val label = runCatching {
                val info = pm.getApplicationInfo(pkg, 0)
                pm.getApplicationLabel(info).toString().trim()
            }.getOrNull()?.takeIf { it.isNotEmpty() } ?: pkg
            mapOf("package" to pkg, "label" to label)
        }
    }

    fun getCustomSafeApps(context: Context): List<String> {
        cachedCustomSafeApps?.let { return it }
        val raw = prefs(context.applicationContext).getString(KEY_CUSTOM_SAFE_APPS, null)
            ?.trim()
            .orEmpty()
        if (raw.isEmpty()) {
            return emptyList<String>().also { cachedCustomSafeApps = it }
        }
        val parsed = runCatching {
            val arr = JSONArray(raw)
            val out = linkedSetOf<String>()
            for (i in 0 until arr.length()) {
                val item = arr.optString(i).trim()
                if (isValidPackageName(item)) {
                    out.add(item)
                }
                if (out.size >= MAX_CUSTOM_SAFE_APPS) break
            }
            out.toList()
        }.getOrDefault(emptyList())
        cachedCustomSafeApps = parsed
        return parsed
    }

    fun setCustomSafeApp(context: Context, packageName: String, added: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        val cleanPkg = packageName.trim()
        if (!isValidPackageName(cleanPkg)) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Invalid package name.",
                ),
                "status" to getStatusMap(app),
            )
        }
        val current = getCustomSafeApps(app).toMutableSet()
        if (added) {
            if (current.size < MAX_CUSTOM_SAFE_APPS) {
                current.add(cleanPkg)
            }
        } else {
            current.remove(cleanPkg)
        }
        saveCustomSafeApps(app, current)
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to getStatusMap(app),
        )
    }

    fun pinSafeBankShortcut(context: Context, packageName: String, label: String): Map<String, Any?> {
        val app = context.applicationContext
        val cleanPkg = packageName.trim()
        if (!ShortcutManagerCompat.isRequestPinShortcutSupported(app)) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_pin_unsupported,
                    "Your launcher does not support pinned shortcuts.",
                ),
                "status" to getStatusMap(app),
            )
        }
        val launchIntent = if (cleanPkg.isEmpty()) {
            null
        } else {
            runCatching { app.packageManager.getLaunchIntentForPackage(cleanPkg) }.getOrNull()
        }
        if (launchIntent == null) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_app_not_found,
                    "Could not find selected app on this device.",
                ),
                "status" to getStatusMap(app),
            )
        }
        val resolvedLabel = label.trim().ifEmpty {
            runCatching {
                val info = app.packageManager.getApplicationInfo(cleanPkg, 0)
                app.packageManager.getApplicationLabel(info).toString().trim()
            }.getOrNull().orEmpty().ifEmpty { cleanPkg }
        }
        val icon = runCatching {
            val drawable = app.packageManager.getApplicationIcon(cleanPkg)
            val bmp = Bitmap.createBitmap(128, 128, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            IconCompat.createWithBitmap(bmp)
        }.getOrElse {
            IconCompat.createWithResource(app, R.mipmap.ic_launcher)
        }
        val shortcutIntent = Intent(Components.ACTION_LAUNCH_BANK_SAFE).apply {
            component = Components.quickActionActivity
            putExtra(Components.EXTRA_BANK_PACKAGE, cleanPkg)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        }
        val shortcut = ShortcutInfoCompat.Builder(app, "bank_safe_$cleanPkg")
            .setShortLabel(resolvedLabel)
            .setLongLabel("$resolvedLabel · Bank")
            .setIcon(icon)
            .setIntent(shortcutIntent)
            .build()
        val requested = runCatching {
            ShortcutManagerCompat.requestPinShortcut(app, shortcut, null)
        }.getOrDefault(false)
        if (!requested) {
            return mapOf(
                "ok" to false,
                "error" to app.localizedString(
                    CommonR.string.bank_mode_pin_unsupported,
                    "Your launcher does not support pinned shortcuts.",
                ),
                "status" to getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to app.localizedString(
                CommonR.string.bank_mode_pin_sent,
                "Shortcut sent for %1\$s. Confirm Add on your home screen if prompted.",
                resolvedLabel,
            ),
            "status" to getStatusMap(app),
        )
    }

    fun exportPreferencesJson(context: Context): String {
        val app = context.applicationContext
        val p = prefs(app)
        val obj = JSONObject().apply {
            put("v", 1)
            put("stealthMode", resolveStealthMode(app))
            put("autoRestoreMinutes", normalizeAutoRestoreMinutes(p.getInt(KEY_AUTO_RESTORE_MINUTES, 0)))
            put("persistentGuardEnabled", isPersistentGuardEnabled(app))
            put("customSafeApps", JSONArray(getCustomSafeApps(app)))
        }
        return obj.toString()
    }

    fun importPreferencesJson(context: Context, rawJson: String): Boolean {
        val app = context.applicationContext
        val trimmed = rawJson.trim()
        if (trimmed.isEmpty()) return false
        return runCatching {
            val obj = JSONObject(trimmed)
            val editor = prefs(app).edit()
            normalizeStealthMode(obj.optString("stealthMode", ""))?.let { mode ->
                editor.putString(KEY_STEALTH_MODE, mode)
            }
            if (obj.has("autoRestoreMinutes")) {
                val mins = normalizeAutoRestoreMinutes(obj.optInt("autoRestoreMinutes", 0))
                editor.putInt(KEY_AUTO_RESTORE_MINUTES, mins)
            }
            if (obj.has("persistentGuardEnabled")) {
                editor.putBoolean(
                    KEY_PERSISTENT_GUARD_ENABLED,
                    obj.optBoolean("persistentGuardEnabled", false),
                )
            }
            obj.optJSONArray("customSafeApps")?.let { arr ->
                val list = linkedSetOf<String>()
                for (i in 0 until arr.length()) {
                    val pkg = arr.optString(i).trim()
                    if (isValidPackageName(pkg)) {
                        list.add(pkg)
                    }
                    if (list.size >= MAX_CUSTOM_SAFE_APPS) break
                }
                val cleanList = list.toList()
                cachedCustomSafeApps = cleanList
                editor.putString(KEY_CUSTOM_SAFE_APPS, JSONArray(cleanList).toString())
            }
            editor.apply()
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            BankGuardService.sync(app)
            true
        }.getOrDefault(false)
    }

    private fun saveCustomSafeApps(context: Context, packages: Collection<String>) {
        val clean = packages.map { it.trim() }.filter(::isValidPackageName).distinct().take(MAX_CUSTOM_SAFE_APPS)
        cachedCustomSafeApps = clean
        prefs(context.applicationContext).edit()
            .putString(KEY_CUSTOM_SAFE_APPS, JSONArray(clean).toString())
            .apply()
    }

    private fun isValidPackageName(pkg: String): Boolean =
        pkg.isNotEmpty() && pkg.length <= 160 && !pkg.any { it.isWhitespace() || it == '/' || it == ':' }

    private fun scheduleAutoRestore(context: Context, minutes: Int): Long {
        val triggerAtMs = System.currentTimeMillis() + minutes * 60_000L
        return scheduleAutoRestoreAtMs(context, triggerAtMs)
    }

    private fun scheduleAutoRestoreAtMs(context: Context, triggerAtMs: Long): Long {
        val app = context.applicationContext
        val am = app.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return 0L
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
        if (isPersistentGuardEnabled(app) && BankGuardService.hasNotificationPermission(app)) {
            if (BankGuardService.sync(app)) {
                return
            }
        }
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
        val app = context.applicationContext
        val nm = app.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        runCatching { nm?.cancel(NOTIF_ID_BANK_STEALTH) }
        if (isPersistentGuardEnabled(app) && BankGuardService.hasNotificationPermission(app)) {
            BankGuardService.sync(app)
        }
    }

    private fun hasWifiTransport(context: Context): Boolean {
        val cm = context.getSystemService(ConnectivityManager::class.java) ?: return false
        @Suppress("DEPRECATION")
        return cm.allNetworks.any { network ->
            val caps = cm.getNetworkCapabilities(network) ?: return@any false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        }
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
