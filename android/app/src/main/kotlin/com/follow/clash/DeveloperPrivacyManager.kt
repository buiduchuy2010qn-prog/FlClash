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
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject

object DeveloperPrivacyManager {
    internal const val PREFS_NAME = "flclash_dev_privacy"
    internal const val KEY_STEALTH_ACTIVE = "stealth_active"
    internal const val KEY_STEALTH_MODE = "stealth_mode"
    internal const val KEY_SNAPSHOT_SAVED = "snapshot_saved"
    internal const val KEY_SAVED_DEV = "saved_dev"
    internal const val KEY_SAVED_USB = "saved_usb"
    internal const val KEY_SAVED_WIFI = "saved_wifi"
    internal const val KEY_AUTO_RESTORE_MINUTES = "auto_restore_minutes"
    internal const val KEY_AUTO_RESTORE_DEADLINE_MS = "auto_restore_deadline_ms"
    internal const val KEY_CUSTOM_SAFE_APPS = "custom_safe_apps"
    internal const val KEY_PERSISTENT_GUARD_ENABLED = "persistent_guard_enabled"
    internal const val MAX_CUSTOM_SAFE_APPS = 100
    internal const val MIN_BOOT_RESCHEDULE_MS = 15_000L

    internal const val CHANNEL_ID_BANK_PRIVACY = "flclash_bank_privacy"
    internal const val NOTIF_ID_BANK_PRIVACY = BankGuardService.NOTIFICATION_ID
    internal const val NOTIF_ID_BANK_STEALTH = BankGuardService.NOTIFICATION_ID
    internal const val ALARM_REQ_AUTO_RESTORE = 9342
    internal const val NOTIF_REQ_OPEN_APP = 9343
    internal const val NOTIF_REQ_RESTORE_ACTION = 9344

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

    internal const val DEFAULT_NO_PERM_ERROR =
        "One-time WRITE_SECURE_SETTINGS permission is required to toggle Developer Options automatically."
    internal const val DEFAULT_OEM_BLOCKED_ERROR =
        "Your ROM blocked automatic change of Developer settings. Open Developer Options to toggle manually."
    internal const val DEFAULT_HIDDEN_FULL =
        "Developer & debugging hidden — safe for banking"
    internal const val DEFAULT_HIDDEN_DEBUG_ONLY =
        "USB & Wireless Debugging hidden — Developer Options kept"
    internal const val DEFAULT_RESTORED =
        "Developer Options restored"


    fun grantCommand(packageName: String): String =
        "pm grant $packageName android.permission.WRITE_SECURE_SETTINGS"

    fun adbGrantCommand(packageName: String): String =
        "adb shell ${grantCommand(packageName)}"


    fun hasWriteSecureSettingsPermission(context: Context): Boolean {
        val app = context.applicationContext
        return runCatching {
            ContextCompat.checkSelfPermission(
                app,
                Manifest.permission.WRITE_SECURE_SETTINGS,
            ) == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
    }

    fun hasWriteSecureSettings(context: Context): Boolean =
        hasWriteSecureSettingsPermission(context)

    fun readGlobalBool(context: Context, key: String): Boolean {
        val app = context.applicationContext
        return runCatching {
            Settings.Global.getInt(app.contentResolver, key, 0) == 1
        }.getOrDefault(false)
    }

    fun resolveStealthMode(context: Context): String =
        resolveStealthMode(DeveloperPrivacySupport.AndroidBankPrivacyHost(context.applicationContext))

    internal fun resolveStealthMode(host: BankPrivacyHost): String {
        val raw = host.getStringPref(KEY_STEALTH_MODE)
        return DeveloperPrivacySupport.normalizeStealthMode(raw) ?: STEALTH_MODE_DEBUG_ONLY
    }

    fun setStealthModePreference(context: Context, mode: String): Map<String, Any?> {
        val app = context.applicationContext
        val normalized = DeveloperPrivacySupport.normalizeStealthMode(mode) ?: return mapOf(
            "ok" to false,
            "error" to "Invalid mode",
            "status" to getStatusMap(app),
        )
        DeveloperPrivacySupport.prefs(app).edit().putString(KEY_STEALTH_MODE, normalized).apply()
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
        val p = DeveloperPrivacySupport.prefs(app)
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

    fun isBankPrivacyActive(context: Context): Boolean =
        isBankPrivacyActive(DeveloperPrivacySupport.AndroidBankPrivacyHost(context.applicationContext))

    internal fun isBankPrivacyActive(host: BankPrivacyHost): Boolean {
        if (!host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) return false
        val usb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val wifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        val dev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val waitDbg = DeveloperPrivacySupport.readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        return when (resolveStealthMode(host)) {
            STEALTH_MODE_FULL -> !dev && !usb && !wifi
            STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi && !waitDbg
            else -> !usb && !wifi
        }
    }

    internal fun readWidgetBankState(context: Context): Pair<Boolean, Boolean> {
        val host = DeveloperPrivacySupport.AndroidBankPrivacyHost(context.applicationContext)
        if (!host.hasWriteSecureSettings()) return false to false
        val dev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val wifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        val waitDbg = DeveloperPrivacySupport.readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val isBankSafe = DeveloperPrivacySupport.computeExposedCount(dev, usb, wifi, waitDbg) == 0
        val hidden = when (resolveStealthMode(host)) {
            STEALTH_MODE_KEEP_HOTSPOT -> isBankSafe || DeveloperPrivacySupport.isHotspotSafeHidden(dev, usb, wifi, waitDbg)
            STEALTH_MODE_DEBUG_ONLY -> DeveloperPrivacySupport.isDebugOnlyHidden(usb, wifi, waitDbg)
            else -> isBankSafe
        }
        return true to hidden
    }

    internal fun getStatusMap(host: BankPrivacyHost): Map<String, Any?> {
        val dev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val wifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        val waitDbg = DeveloperPrivacySupport.readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val exposedCount = DeveloperPrivacySupport.computeExposedCount(dev, usb, wifi, waitDbg)
        val isBankSafe = exposedCount == 0
        val debugOnlyHidden = DeveloperPrivacySupport.isDebugOnlyHidden(usb, wifi, waitDbg)
        val hotspotSafeHidden = DeveloperPrivacySupport.isHotspotSafeHidden(dev, usb, wifi, waitDbg)
        val stealthMode = resolveStealthMode(host)
        val hiddenForMode = when (stealthMode) {
            STEALTH_MODE_KEEP_HOTSPOT -> isBankSafe || hotspotSafeHidden
            STEALTH_MODE_DEBUG_ONLY -> debugOnlyHidden
            else -> isBankSafe
        }
        val storedActive = host.getBooleanPref(KEY_STEALTH_ACTIVE, false)
        if (storedActive && !isBankSafe && !debugOnlyHidden && !hotspotSafeHidden) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
        }
        val stealthActive = hiddenForMode && host.getBooleanPref(KEY_STEALTH_ACTIVE, false)
        val adbPaired = host.isAdbPaired()
        return mapOf(
            "supported" to true,
            "sdkInt" to host.sdkInt,
            "hasWriteSecureSettings" to host.hasWriteSecureSettings(),
            "developerOptionsEnabled" to dev,
            "usbDebuggingEnabled" to usb,
            "wirelessDebuggingEnabled" to wifi,
            "waitForDebuggerEnabled" to waitDbg,
            "exposedCount" to exposedCount,
            "isBankSafe" to isBankSafe,
            "debugOnlyHidden" to debugOnlyHidden,
            "hotspotSafeHidden" to hotspotSafeHidden,
            "stealthMode" to stealthMode,
            "stealthActive" to stealthActive,
            "hasSnapshot" to host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            "savedUsbDebugging" to host.getBooleanPref(KEY_SAVED_USB, true),
            "savedWirelessDebugging" to host.getBooleanPref(KEY_SAVED_WIFI, false),
            "hasWifi" to host.hasWifiTransport(),
            "adbPaired" to adbPaired,
            "canAutoGrant" to (host.sdkInt >= Build.VERSION_CODES.R && adbPaired),
            "oem" to host.detectOem(),
            "grantCommand" to grantCommand(host.packageName),
            "adbGrantCommand" to adbGrantCommand(host.packageName),
        )
    }

    fun getStatusMap(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val p = DeveloperPrivacySupport.prefs(app)
        val host = DeveloperPrivacySupport.AndroidBankPrivacyHost(app)
        val dev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val wifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        val waitDbg = DeveloperPrivacySupport.readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val exposedCount = DeveloperPrivacySupport.computeExposedCount(dev, usb, wifi, waitDbg)
        val isBankSafe = exposedCount == 0
        val debugOnlyHidden = DeveloperPrivacySupport.isDebugOnlyHidden(usb, wifi, waitDbg)
        val hotspotSafeHidden = DeveloperPrivacySupport.isHotspotSafeHidden(dev, usb, wifi, waitDbg)
        val stealthMode = resolveStealthMode(host)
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
        val adbPaired = AdbPairClient.isPaired(app)
        val canAutoGrant = ShizukuTetherManager.isShizukuUsable() ||
            RootTetherLauncher.hasSuBinary() ||
            adbPaired ||
            AdbTetherLauncher.isDaemonReachable(app) ||
            ShizukuTetherManager.currentLiveHelper() != null
        return getStatusMap(host) + mapOf(
            "hotspotActive" to (ShizukuTetherManager.isActive() || RootHotspotManager.isActive),
            "canAutoGrant" to canAutoGrant,
            "autoRestoreMinutes" to autoRestoreMinutes,
            "autoRestoreDeadlineMs" to autoRestoreDeadlineMs,
            "enabledAccessibilityServices" to readEnabledAccessibilityServices(app),
            "customSafeApps" to getCustomSafeApps(app),
            "canPinShortcuts" to ShortcutManagerCompat.isRequestPinShortcutSupported(app),
            "persistentGuardEnabled" to isPersistentGuardEnabled(app),
            "hasUsageStatsPermission" to hasUsageStatsPermission(app),
            "hasNotificationPermission" to BankGuardService.hasNotificationPermission(app),
        )
    }

    fun enableBankPrivacy(
        context: Context,
        modeOverride: String? = null,
    ): Map<String, Any?> = setBankStealthMode(context, hide = true, modeOverride = modeOverride)

    internal fun enableBankPrivacy(
        host: BankPrivacyHost,
        modeOverride: String? = null,
    ): Map<String, Any?> {
        val explicitMode = DeveloperPrivacySupport.normalizeStealthMode(modeOverride)
        if (explicitMode != null) {
            host.putStringPref(KEY_STEALTH_MODE, explicitMode)
        }
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return DeveloperPrivacySupport.permissionRequiredResult(host)
        }
        val effectiveMode = explicitMode ?: resolveStealthMode(host)
        val keepHotspot = effectiveMode == STEALTH_MODE_KEEP_HOTSPOT
        val hideDevOptions = effectiveMode != STEALTH_MODE_DEBUG_ONLY

        val curDev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val curUsb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val curWifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        DeveloperPrivacySupport.snapshotCurrentFlags(host, curDev, curUsb, curWifi)

        DeveloperPrivacySupport.writeIntSafe(host, SETTING_WAIT_DEBUGGER, 0)
        val plan = DeveloperPrivacySupport.computeWritePlan(
            enableStealth = true,
            savedDev = host.getBooleanPref(KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
            hideDevOptions = hideDevOptions,
            keepHotspot = keepHotspot,
        )
        for ((key, value) in plan) {
            DeveloperPrivacySupport.writeIntSafe(host, key, value)
        }

        val devOff = !hideDevOptions || !DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usbOff = keepHotspot || !DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        if (!devOff || !usbOff) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return mapOf(
                "ok" to false,
                "permissionRequired" to false,
                "grantCommand" to grantCommand(host.packageName),
                "adbGrantCommand" to adbGrantCommand(host.packageName),
                "message" to "",
                "error" to host.string(CommonR.string.bank_mode_err_oem_blocked, DEFAULT_OEM_BLOCKED_ERROR),
                "status" to getStatusMap(host),
            )
        }

        host.putBooleanPref(KEY_STEALTH_ACTIVE, true)
        host.onSyncGuard(true)
        host.onRefreshExternalUi()
        val msg = if (hideDevOptions) {
            host.string(CommonR.string.bank_mode_toast_hidden, DEFAULT_HIDDEN_FULL)
        } else {
            host.string(CommonR.string.bank_mode_toast_hidden_debug_only, DEFAULT_HIDDEN_DEBUG_ONLY)
        }
        return mapOf(
            "ok" to true,
            "permissionRequired" to false,
            "grantCommand" to grantCommand(host.packageName),
            "adbGrantCommand" to adbGrantCommand(host.packageName),
            "message" to msg,
            "error" to "",
            "status" to getStatusMap(host),
        )
    }

    fun disableBankPrivacy(context: Context): Map<String, Any?> =
        setBankStealthMode(context, hide = false)

    internal fun disableBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return DeveloperPrivacySupport.permissionRequiredResult(host)
        }
        val plan = DeveloperPrivacySupport.computeWritePlan(
            enableStealth = false,
            savedDev = host.getBooleanPref(KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
        )
        for ((key, value) in plan) {
            DeveloperPrivacySupport.writeIntSafe(host, key, value)
        }
        val verified = DeveloperPrivacySupport.verifyRestoreResult(
            plan = plan,
            devEnabledNow = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS),
            usbEnabledNow = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB),
        )
        host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
        host.onSyncGuard(false)
        host.onCancelGuardNotification()
        host.onRefreshExternalUi()
        if (!verified) {
            return mapOf(
                "ok" to false,
                "permissionRequired" to false,
                "grantCommand" to grantCommand(host.packageName),
                "adbGrantCommand" to adbGrantCommand(host.packageName),
                "message" to "",
                "error" to host.string(CommonR.string.bank_mode_err_oem_blocked, DEFAULT_OEM_BLOCKED_ERROR),
                "status" to getStatusMap(host),
            )
        }
        return mapOf(
            "ok" to true,
            "permissionRequired" to false,
            "grantCommand" to grantCommand(host.packageName),
            "adbGrantCommand" to adbGrantCommand(host.packageName),
            "message" to host.string(CommonR.string.bank_mode_toast_restored, DEFAULT_RESTORED),
            "error" to "",
            "status" to getStatusMap(host),
        )
    }

    fun toggleBankPrivacy(context: Context): Map<String, Any?> =
        toggleBankStealth(context)

    internal fun toggleBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return DeveloperPrivacySupport.permissionRequiredResult(host)
        }
        val mode = resolveStealthMode(host)
        val dev = DeveloperPrivacySupport.readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacySupport.readBoolSafe(host, SETTING_ADB_USB)
        val wifi = DeveloperPrivacySupport.readWifiDebugSafe(host)
        val currentlyHidden = when (mode) {
            STEALTH_MODE_FULL -> !dev && !usb && !wifi
            STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi
            else -> !usb && !wifi
        }
        return if (currentlyHidden) {
            disableBankPrivacy(host)
        } else {
            enableBankPrivacy(host, modeOverride = mode)
        }
    }

    fun setBankStealthMode(
        context: Context,
        hide: Boolean,
        modeOverride: String? = null,
    ): Map<String, Any?> {
        val app = context.applicationContext
        val p = DeveloperPrivacySupport.prefs(app)
        val explicitMode = DeveloperPrivacySupport.normalizeStealthMode(modeOverride)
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

        val wifiConnected = DeveloperPrivacySupport.hasWifiTransport(app)
        val needsAdbRewarm = !hide &&
            !curUsb &&
            AdbPairClient.isPaired(app) &&
            !AdbTetherLauncher.isDaemonReachable(app)

        val plan = DeveloperPrivacySupport.computeWritePlan(
            enableStealth = hide,
            savedDev = p.getBoolean(KEY_SAVED_DEV, true),
            savedUsb = p.getBoolean(KEY_SAVED_USB, true),
            savedWifi = p.getBoolean(KEY_SAVED_WIFI, false),
            hasSnapshot = p.getBoolean(KEY_SNAPSHOT_SAVED, false),
            apiLevel = Build.VERSION.SDK_INT,
            wifiConnected = wifiConnected,
            hideDevOptions = hideDevOptions,
            rewarmAdbWifiOnRestore = needsAdbRewarm,
            keepHotspot = keepHotspot,
        )
        val applyResult = executePlan(app, plan, clearWaitDebugger = hide)
        if (!applyResult.first) {
            return mapOf(
                "ok" to false,
                "permissionRequired" to !hasWriteSecureSettings(app),
                "grantCommand" to grantCommand(app.packageName),
                "adbGrantCommand" to adbGrantCommand(app.packageName),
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
            DeveloperPrivacySupport.verifyRestoreResult(
                plan = plan,
                devEnabledNow = readGlobalBool(app, SETTING_DEV_OPTIONS),
                usbEnabledNow = readGlobalBool(app, SETTING_ADB_USB),
            )
        }
        if (!verified) {
            return mapOf(
                "ok" to false,
                "permissionRequired" to false,
                "grantCommand" to grantCommand(app.packageName),
                "adbGrantCommand" to adbGrantCommand(app.packageName),
                "error" to app.localizedString(
                    CommonR.string.bank_mode_err_oem_blocked,
                    DEFAULT_OEM_BLOCKED_ERROR,
                ),
                "status" to getStatusMap(app),
            )
        }

        p.edit().putBoolean(KEY_STEALTH_ACTIVE, hide).apply()
        if (hide && !keepHotspot) {
            val autoMin = DeveloperPrivacySupport.normalizeAutoRestoreMinutes(p.getInt(KEY_AUTO_RESTORE_MINUTES, 0))
            val deadlineMs = if (autoMin > 0) {
                DeveloperPrivacyGuard.scheduleAutoRestore(app, autoMin)
            } else {
                DeveloperPrivacyGuard.cancelAutoRestore(app)
                0L
            }
            DeveloperPrivacyGuard.showStealthRestoreNotification(
                context = app,
                mode = effectiveMode,
                deadlineMs = deadlineMs,
            )
        } else {
            DeveloperPrivacyGuard.cancelAutoRestore(app)
            DeveloperPrivacyGuard.cancelStealthRestoreNotification(app)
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
                DEFAULT_HIDDEN_DEBUG_ONLY,
            )
            hide -> app.localizedString(
                CommonR.string.bank_mode_toast_hidden,
                DEFAULT_HIDDEN_FULL,
            )
            else -> app.localizedString(
                CommonR.string.bank_mode_toast_restored,
                DEFAULT_RESTORED,
            )
        }
        return mapOf(
            "ok" to true,
            "permissionRequired" to false,
            "grantCommand" to grantCommand(app.packageName),
            "adbGrantCommand" to adbGrantCommand(app.packageName),
            "message" to msg,
            "error" to "",
            "status" to getStatusMap(app),
        )
    }

    fun setSingleFlag(context: Context, flag: String, enabled: Boolean): Map<String, Any?> {
        val app = context.applicationContext
        val plan = DeveloperPrivacySupport.computeSingleFlagPlan(flag, enabled, Build.VERSION.SDK_INT)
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
        DeveloperPrivacySupport.prefs(app).edit().putBoolean(KEY_STEALTH_ACTIVE, stealthNow).apply()
        if (flag == FLAG_USB_DEBUGGING && enabled) {
            DeveloperPrivacyGuard.cancelAutoRestore(app)
            DeveloperPrivacyGuard.cancelStealthRestoreNotification(app)
        } else if (flag == FLAG_USB_DEBUGGING && !enabled) {
            val autoMin = DeveloperPrivacySupport.normalizeAutoRestoreMinutes(DeveloperPrivacySupport.prefs(app).getInt(KEY_AUTO_RESTORE_MINUTES, 0))
            val deadlineMs = if (autoMin > 0) DeveloperPrivacyGuard.scheduleAutoRestore(app, autoMin) else 0L
            DeveloperPrivacyGuard.showStealthRestoreNotification(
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
        if (DeveloperPrivacySupport.isDebugOnlyHidden(usb, wifi, readGlobalBool(app, SETTING_WAIT_DEBUGGER))) {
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
                DEFAULT_NO_PERM_ERROR,
            )
        }
        return false to app.localizedString(
            CommonR.string.bank_mode_err_oem_blocked,
            DEFAULT_OEM_BLOCKED_ERROR,
        )
    }

    internal fun normalizeStealthMode(raw: String?): String? = DeveloperPrivacySupport.normalizeStealthMode(raw)
    internal fun isDebugOnlyHidden(usb: Boolean, wifi: Boolean, waitForDebugger: Boolean = false): Boolean = DeveloperPrivacySupport.isDebugOnlyHidden(usb, wifi, waitForDebugger)
    internal fun isHotspotSafeHidden(dev: Boolean, usb: Boolean, wifi: Boolean, waitForDebugger: Boolean = false): Boolean = DeveloperPrivacySupport.isHotspotSafeHidden(dev, usb, wifi, waitForDebugger)
    internal fun normalizeAutoRestoreMinutes(minutes: Int): Int = DeveloperPrivacySupport.normalizeAutoRestoreMinutes(minutes)
    internal fun decideBootRecoveryAction(stealthActive: Boolean, usbDebuggingEnabled: Boolean, deadlineMs: Long, nowMs: Long, wifiDebuggingEnabled: Boolean = false): BootRecoveryAction = DeveloperPrivacySupport.decideBootRecoveryAction(stealthActive, usbDebuggingEnabled, deadlineMs, nowMs, wifiDebuggingEnabled)
    internal fun parseEnabledAccessibilityPackages(accessibilityEnabled: Int, rawEnabledServices: String?, selfPackage: String): List<String> = DeveloperPrivacySupport.parseEnabledAccessibilityPackages(accessibilityEnabled, rawEnabledServices, selfPackage)
    internal fun computeExposedCount(dev: Boolean, usb: Boolean, wifi: Boolean, waitForDebugger: Boolean = false): Int = DeveloperPrivacySupport.computeExposedCount(dev, usb, wifi, waitForDebugger)
    internal fun verifyRestoreResult(plan: List<Pair<String, Int>>, devEnabledNow: Boolean, usbEnabledNow: Boolean): Boolean = DeveloperPrivacySupport.verifyRestoreResult(plan, devEnabledNow, usbEnabledNow)
    internal fun computeWritePlan(enableStealth: Boolean, savedDev: Boolean, savedUsb: Boolean, savedWifi: Boolean, hasSnapshot: Boolean, apiLevel: Int, wifiConnected: Boolean, hideDevOptions: Boolean = true, rewarmAdbWifiOnRestore: Boolean = false, keepHotspot: Boolean = false): List<Pair<String, Int>> = DeveloperPrivacySupport.computeWritePlan(enableStealth, savedDev, savedUsb, savedWifi, hasSnapshot, apiLevel, wifiConnected, hideDevOptions, rewarmAdbWifiOnRestore, keepHotspot)
    internal fun computeSingleFlagPlan(flag: String, enabled: Boolean, apiLevel: Int): List<Pair<String, Int>> = DeveloperPrivacySupport.computeSingleFlagPlan(flag, enabled, apiLevel)
    internal fun readAutoRestoreDeadlineMs(context: Context): Long = DeveloperPrivacyGuard.readAutoRestoreDeadlineMs(context)
    fun isPersistentGuardEnabled(context: Context): Boolean = DeveloperPrivacyGuard.isPersistentGuardEnabled(context)
    fun hasUsageStatsPermission(context: Context): Boolean = DeveloperPrivacyGuard.hasUsageStatsPermission(context)
    fun setPersistentGuardEnabled(context: Context, enabled: Boolean): Map<String, Any?> = DeveloperPrivacyGuard.setPersistentGuardEnabled(context, enabled)
    fun grantUsageStatsPermission(context: Context): Map<String, Any?> = DeveloperPrivacyGuard.grantUsageStatsPermission(context)
    fun setAutoRestoreMinutes(context: Context, minutes: Int): Map<String, Any?> = DeveloperPrivacyGuard.setAutoRestoreMinutes(context, minutes)
    fun reconcileExternalChange(context: Context) = DeveloperPrivacyGuard.reconcileExternalChange(context)
    fun handleDeviceBoot(context: Context) = DeveloperPrivacyGuard.handleDeviceBoot(context)
    fun launchBankAppWithStealth(context: Context, packageName: String, bankLabel: String = ""): Map<String, Any?> = DeveloperPrivacyExtras.launchBankAppWithStealth(context, packageName, bankLabel)
    fun grantPermission(context: Context): Map<String, Any?> = DeveloperPrivacyExtras.grantPermission(context)
    fun autoGrantPermissionViaAdb(context: Context): Map<String, Any?> = DeveloperPrivacyExtras.autoGrantPermissionViaAdb(context)
    fun readEnabledAccessibilityServices(context: Context): List<Map<String, String>> = DeveloperPrivacyExtras.readEnabledAccessibilityServices(context)
    fun getCustomSafeApps(context: Context): List<String> = DeveloperPrivacyExtras.getCustomSafeApps(context)
    fun setCustomSafeApp(context: Context, packageName: String, added: Boolean): Map<String, Any?> = DeveloperPrivacyExtras.setCustomSafeApp(context, packageName, added)
    fun pinSafeBankShortcut(context: Context, packageName: String, label: String): Map<String, Any?> = DeveloperPrivacyExtras.pinSafeBankShortcut(context, packageName, label)
    fun exportPreferencesJson(context: Context): String = DeveloperPrivacyExtras.exportPreferencesJson(context)
    internal fun exportPreferencesJson(host: BankPrivacyHost): String = DeveloperPrivacyExtras.exportPreferencesJson(host)
    fun importPreferencesJson(context: Context, rawJson: String): Boolean = DeveloperPrivacyExtras.importPreferencesJson(context, rawJson)
    internal fun importPreferencesJson(host: BankPrivacyHost, rawJson: String): Boolean = DeveloperPrivacyExtras.importPreferencesJson(host, rawJson)
}
