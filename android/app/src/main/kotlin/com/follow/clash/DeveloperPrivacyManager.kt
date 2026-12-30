package com.follow.clash

import android.Manifest
import android.app.AppOpsManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.core.content.ContextCompat
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser

internal enum class BootRecoveryAction {
    NONE,
    RESTORE_NOW,
    RESCHEDULE_ALARM,
    REPOST_NOTIFICATION,
}

internal data class BankTileState(
    val hasWriteSecureSettings: Boolean,
    val isBankSafe: Boolean,
    val debugOnlyHidden: Boolean,
    val hotspotSafeHidden: Boolean,
    val isActiveForCurrentMode: Boolean,
    val exposedCount: Int,
)

internal interface BankPrivacyHost {
    val packageName: String
    val sdkInt: Int

    fun hasWriteSecureSettings(): Boolean

    fun readGlobalInt(key: String): Int

    fun writeGlobalInt(key: String, value: Int)

    fun hasWifiTransport(): Boolean

    fun getBooleanPref(key: String, defaultValue: Boolean): Boolean

    fun putBooleanPref(key: String, value: Boolean)

    fun getStringPref(key: String): String?

    fun putStringPref(key: String, value: String)

    fun getIntPref(key: String, defaultValue: Int): Int = defaultValue

    fun putIntPref(key: String, value: Int) = Unit

    fun getLongPref(key: String, defaultValue: Long): Long = defaultValue

    fun putLongPref(key: String, value: Long) = Unit

    fun onSyncGuard(active: Boolean)

    fun onCancelGuardNotification()

    fun onRefreshExternalUi()

    fun string(resId: Int, fallback: String): String

    fun isAdbPaired(): Boolean = false

    fun detectOem(): String = "standard"

    fun hasPrivilegedAutoGrantBackend(): Boolean = false

    fun isHotspotActive(): Boolean = false

    fun isDaemonReachable(): Boolean = false

    fun hasUsageStatsPermission(): Boolean = false

    fun hasNotificationPermission(): Boolean = true

    fun canPinShortcuts(): Boolean = false

    fun readEnabledAccessibilityServices(): List<Map<String, String>> = emptyList()

    fun tryPrivilegedWrite(plan: List<Pair<String, Int>>): Boolean = false

    fun tryGrantWriteSecureSettings(): Boolean = false

    fun onStopHotspotIfActive() = Unit

    fun onPauseHotspotWaitMode(keepHotspot: Boolean) = Unit

    fun onResumeHotspotWaitMode() = Unit

    fun onScheduleAutoRestore(minutes: Int): Long = 0L

    fun onCancelAutoRestore() = Unit

    fun onShowStealthNotification(mode: String, bankLabel: String = "", deadlineMs: Long = 0L) = Unit

    fun onCancelStealthNotification() = Unit

    fun onCancelBankAlert() = Unit

    fun onRewarmAdbDaemonAsync() = Unit

    fun onRewarmAdbDaemonImmediate() = onRewarmAdbDaemonAsync()
}

object DeveloperPrivacyManager {
    internal const val PREFS_NAME = "flclash_dev_privacy"
    internal const val KEY_STEALTH_ACTIVE = "stealth_active"
    internal const val KEY_STEALTH_MODE = "stealth_mode"
    internal const val KEY_ACTIVE_STEALTH_MODE = "active_stealth_mode"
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

    internal const val NOTIF_ID_BANK_PRIVACY = BankGuardService.NOTIFICATION_ID
    internal const val NOTIF_ID_BANK_STEALTH = 9341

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

    fun grantCommand(packageName: String): String =
        "pm grant $packageName android.permission.WRITE_SECURE_SETTINGS"

    fun adbGrantCommand(packageName: String): String =
        "adb shell ${grantCommand(packageName)}"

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

    internal fun isHotspotSafeHidden(
        dev: Boolean,
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean = !dev && !wifi && !waitForDebugger && usb

    internal fun isHiddenForMode(
        mode: String,
        dev: Boolean,
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean = when (mode) {
        STEALTH_MODE_FULL -> !dev && !usb && !wifi && !waitForDebugger
        STEALTH_MODE_KEEP_HOTSPOT -> !dev && !wifi && !waitForDebugger
        else -> !usb && !wifi && !waitForDebugger
    }

    internal fun isHiddenForToggle(
        savedMode: String,
        effectiveMode: String,
        dev: Boolean,
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean =
        isHiddenForMode(effectiveMode, dev, usb, wifi, waitForDebugger) ||
            isHiddenForMode(savedMode, dev, usb, wifi, waitForDebugger)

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
            if (restoreDev) add(SETTING_DEV_OPTIONS to 1)
            if (restoreUsb) add(SETTING_ADB_USB to 1)
            if (restoreWifi && apiLevel >= Build.VERSION_CODES.R && wifiConnected) {
                add(SETTING_ADB_WIFI to 1)
            }
        }
    }

    internal fun computeSingleFlagPlan(
        flag: String,
        enabled: Boolean,
        apiLevel: Int,
    ): List<Pair<String, Int>> = when (flag) {
        FLAG_DEVELOPER_OPTIONS -> listOf(SETTING_DEV_OPTIONS to if (enabled) 1 else 0)
        FLAG_USB_DEBUGGING -> if (enabled) {
            listOf(SETTING_DEV_OPTIONS to 1, SETTING_ADB_USB to 1)
        } else {
            listOf(SETTING_ADB_USB to 0)
        }
        FLAG_WIRELESS_DEBUGGING -> when {
            apiLevel < Build.VERSION_CODES.R -> emptyList()
            enabled -> listOf(SETTING_DEV_OPTIONS to 1, SETTING_ADB_WIFI to 1)
            else -> listOf(SETTING_ADB_WIFI to 0)
        }
        else -> emptyList()
    }

    internal fun isValidPackageName(pkg: String): Boolean =
        pkg.isNotEmpty() && pkg.length <= 160 && !pkg.any { it.isWhitespace() || it == '/' || it == ':' }

    fun hasWriteSecureSettingsPermission(context: Context): Boolean {
        val app = context.applicationContext
        return runCatching {
            ContextCompat.checkSelfPermission(
                app,
                Manifest.permission.WRITE_SECURE_SETTINGS,
            ) == PackageManager.PERMISSION_GRANTED
        }.getOrDefault(false)
    }

    fun hasWriteSecureSettings(context: Context): Boolean = hasWriteSecureSettingsPermission(context)

    fun readGlobalBool(context: Context, key: String): Boolean {
        val app = context.applicationContext
        return runCatching {
            Settings.Global.getInt(app.contentResolver, key, 0) == 1
        }.getOrDefault(false)
    }

    fun resolveStealthMode(context: Context): String =
        normalizeStealthMode(prefs(context).getString(KEY_STEALTH_MODE, null)) ?: STEALTH_MODE_DEBUG_ONLY

    internal fun resolveStealthMode(host: BankPrivacyHost): String =
        normalizeStealthMode(host.getStringPref(KEY_STEALTH_MODE)) ?: STEALTH_MODE_DEBUG_ONLY

    fun resolveEffectiveStealthMode(context: Context): String {
        val p = prefs(context)
        if (p.getBoolean(KEY_STEALTH_ACTIVE, false)) {
            normalizeStealthMode(p.getString(KEY_ACTIVE_STEALTH_MODE, null))?.let { return it }
        }
        return resolveStealthMode(context)
    }

    internal fun resolveEffectiveStealthMode(host: BankPrivacyHost): String {
        if (host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) {
            normalizeStealthMode(host.getStringPref(KEY_ACTIVE_STEALTH_MODE))?.let { return it }
        }
        return resolveStealthMode(host)
    }

    fun isFullStealthHidden(context: Context): Boolean =
        isFullStealthHidden(AndroidBankPrivacyHost(context.applicationContext))

    internal fun isFullStealthHidden(host: BankPrivacyHost): Boolean {
        if (!host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) return false
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        return isHiddenForMode(STEALTH_MODE_FULL, dev, usb, wifi, waitDbg)
    }

    fun isStealthHidden(context: Context): Boolean = isFullStealthHidden(context)

    fun isBankPrivacyActive(context: Context): Boolean =
        isBankPrivacyActive(AndroidBankPrivacyHost(context.applicationContext))

    internal fun isBankPrivacyActive(host: BankPrivacyHost): Boolean {
        if (!host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) return false
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        return isHiddenForMode(resolveEffectiveStealthMode(host), dev, usb, wifi, waitDbg)
    }

    fun isBankPrivacyBlockingHotspot(context: Context): Boolean =
        isBankPrivacyBlockingHotspot(AndroidBankPrivacyHost(context.applicationContext))

    internal fun isBankPrivacyBlockingHotspot(host: BankPrivacyHost): Boolean {
        if (!host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) return false
        val mode = resolveEffectiveStealthMode(host)
        if (mode == STEALTH_MODE_KEEP_HOTSPOT) return false
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        return isHiddenForMode(mode, dev, usb, wifi, waitDbg)
    }

    internal fun readTileState(context: Context): BankTileState =
        readTileState(AndroidBankPrivacyHost(context.applicationContext))

    internal fun readTileState(host: BankPrivacyHost): BankTileState {
        val hasPerm = host.hasWriteSecureSettings()
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val exposedCount = computeExposedCount(dev, usb, wifi, waitDbg)
        val savedMode = resolveStealthMode(host)
        val effectiveMode = resolveEffectiveStealthMode(host)
        return BankTileState(
            hasWriteSecureSettings = hasPerm,
            isBankSafe = exposedCount == 0,
            debugOnlyHidden = isDebugOnlyHidden(usb, wifi, waitDbg),
            hotspotSafeHidden = isHotspotSafeHidden(dev, usb, wifi, waitDbg),
            isActiveForCurrentMode = isHiddenForToggle(
                savedMode = savedMode,
                effectiveMode = effectiveMode,
                dev = dev,
                usb = usb,
                wifi = wifi,
                waitForDebugger = waitDbg,
            ),
            exposedCount = exposedCount,
        )
    }

    internal fun readWidgetBankState(context: Context): Pair<Boolean, Boolean> {
        val app = context.applicationContext
        if (!hasWriteSecureSettings(app)) return false to false
        val dev = readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) readGlobalBool(app, SETTING_ADB_WIFI) else false
        val waitDbg = readGlobalBool(app, SETTING_WAIT_DEBUGGER)
        val hidden = isHiddenForMode(resolveEffectiveStealthMode(app), dev, usb, wifi, waitDbg)
        return true to hidden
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
        if (mode == AppOpsManager.MODE_ALLOWED) return true
        return mode == AppOpsManager.MODE_DEFAULT &&
            ContextCompat.checkSelfPermission(app, Manifest.permission.PACKAGE_USAGE_STATS) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun getStatusMap(context: Context): Map<String, Any?> =
        getStatusMap(AndroidBankPrivacyHost(context.applicationContext))

    internal fun getStatusMap(host: BankPrivacyHost): Map<String, Any?> {
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val exposedCount = computeExposedCount(dev, usb, wifi, waitDbg)
        val isBankSafe = exposedCount == 0
        val debugOnlyHidden = isDebugOnlyHidden(usb, wifi, waitDbg)
        val hotspotSafeHidden = isHotspotSafeHidden(dev, usb, wifi, waitDbg)
        val stealthMode = resolveStealthMode(host)
        val activeMode = resolveEffectiveStealthMode(host)
        val hiddenForActiveMode = isHiddenForMode(activeMode, dev, usb, wifi, waitDbg)
        if (host.getBooleanPref(KEY_STEALTH_ACTIVE, false) && !hiddenForActiveMode) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.putStringPref(KEY_ACTIVE_STEALTH_MODE, "")
        }
        val stealthActive = hiddenForActiveMode && host.getBooleanPref(KEY_STEALTH_ACTIVE, false)
        val autoRestoreMinutes = normalizeAutoRestoreMinutes(host.getIntPref(KEY_AUTO_RESTORE_MINUTES, 0))
        var autoRestoreDeadlineMs = host.getLongPref(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        val nowMs = System.currentTimeMillis()
        if (autoRestoreDeadlineMs > 0L && !stealthActive) {
            host.putLongPref(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
            autoRestoreDeadlineMs = 0L
        }
        val displayedAutoRestoreDeadlineMs =
            if (autoRestoreDeadlineMs > nowMs) autoRestoreDeadlineMs else 0L
        val adbPaired = host.isAdbPaired()
        val canAutoGrant = (host.sdkInt >= Build.VERSION_CODES.R && adbPaired) ||
            host.hasPrivilegedAutoGrantBackend()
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
            "activeStealthMode" to if (stealthActive) activeMode else stealthMode,
            "hasWifi" to host.hasWifiTransport(),
            "stealthActive" to stealthActive,
            "hasSnapshot" to host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            "savedUsbDebugging" to host.getBooleanPref(KEY_SAVED_USB, true),
            "savedWirelessDebugging" to host.getBooleanPref(KEY_SAVED_WIFI, false),
            "hotspotActive" to host.isHotspotActive(),
            "adbPaired" to adbPaired,
            "canAutoGrant" to canAutoGrant,
            "oem" to host.detectOem(),
            "autoRestoreMinutes" to autoRestoreMinutes,
            "autoRestoreDeadlineMs" to displayedAutoRestoreDeadlineMs,
            "enabledAccessibilityServices" to host.readEnabledAccessibilityServices(),
            "customSafeApps" to parseCustomSafeApps(host.getStringPref(KEY_CUSTOM_SAFE_APPS)),
            "canPinShortcuts" to host.canPinShortcuts(),
            "persistentGuardEnabled" to host.getBooleanPref(KEY_PERSISTENT_GUARD_ENABLED, false),
            "hasUsageStatsPermission" to host.hasUsageStatsPermission(),
            "hasNotificationPermission" to host.hasNotificationPermission(),
            "grantCommand" to grantCommand(host.packageName),
            "adbGrantCommand" to adbGrantCommand(host.packageName),
        )
    }

    fun exportPreferencesJson(context: Context): String =
        exportPreferencesJson(AndroidBankPrivacyHost(context.applicationContext))

    internal fun exportPreferencesJson(host: BankPrivacyHost): String {
        val obj = JsonObject()
        obj.addProperty("v", 1)
        obj.addProperty("stealthMode", resolveStealthMode(host))
        obj.addProperty(
            "autoRestoreMinutes",
            normalizeAutoRestoreMinutes(host.getIntPref(KEY_AUTO_RESTORE_MINUTES, 0)),
        )
        obj.addProperty("persistentGuardEnabled", host.getBooleanPref(KEY_PERSISTENT_GUARD_ENABLED, false))
        val appsArr = JsonArray()
        for (pkg in parseCustomSafeApps(host.getStringPref(KEY_CUSTOM_SAFE_APPS))) {
            appsArr.add(pkg)
        }
        obj.add("customSafeApps", appsArr)
        return obj.toString()
    }

    fun importPreferencesJson(context: Context, rawJson: String): Boolean =
        importPreferencesJson(AndroidBankPrivacyHost(context.applicationContext), rawJson)

    internal fun importPreferencesJson(host: BankPrivacyHost, rawJson: String): Boolean {
        val trimmed = rawJson.trim()
        if (trimmed.isEmpty()) return false
        return runCatching {
            val element = JsonParser.parseString(trimmed)
            if (!element.isJsonObject) return false
            val obj = element.asJsonObject
            val modeRaw = obj.get("stealthMode")?.takeUnless { it.isJsonNull }?.asString
            normalizeStealthMode(modeRaw)?.let { mode ->
                host.putStringPref(KEY_STEALTH_MODE, mode)
            }
            obj.get("autoRestoreMinutes")?.takeUnless { it.isJsonNull }?.let { el ->
                runCatching { el.asInt }.getOrNull()?.let { mins ->
                    host.putIntPref(KEY_AUTO_RESTORE_MINUTES, normalizeAutoRestoreMinutes(mins))
                }
            }
            obj.get("persistentGuardEnabled")?.takeUnless { it.isJsonNull }?.let { el ->
                runCatching { el.asBoolean }.getOrNull()?.let { enabled ->
                    host.putBooleanPref(KEY_PERSISTENT_GUARD_ENABLED, enabled)
                }
            }
            obj.get("customSafeApps")?.takeIf { it.isJsonArray }?.asJsonArray?.let { arr ->
                val list = linkedSetOf<String>()
                for (item in arr) {
                    if (!item.isJsonPrimitive) continue
                    val pkg = runCatching { item.asString.trim() }.getOrDefault("")
                    if (isValidPackageName(pkg)) list.add(pkg)
                    if (list.size >= MAX_CUSTOM_SAFE_APPS) break
                }
                val encoded = encodeCustomSafeApps(list.toList())
                host.putStringPref(KEY_CUSTOM_SAFE_APPS, encoded)
                DeveloperPrivacyAutoRestore.invalidateCustomSafeAppsCache()
            }
            host.onSyncGuard(host.getBooleanPref(KEY_PERSISTENT_GUARD_ENABLED, false))
            host.onRefreshExternalUi()
            true
        }.getOrDefault(false)
    }

    fun setStealthModePreference(context: Context, mode: String): Map<String, Any?> =
        DeveloperPrivacyBankOps.setStealthModePreference(context, mode)

    fun grantPermission(context: Context): Map<String, Any?> =
        DeveloperPrivacyBankOps.grantPermission(context)

    fun autoGrantPermissionViaAdb(context: Context): Map<String, Any?> =
        DeveloperPrivacyBankOps.grantPermission(context)

    fun grantUsageStatsPermission(context: Context): Map<String, Any?> =
        DeveloperPrivacyBankOps.grantUsageStatsPermission(context)

    fun setPersistentGuardEnabled(context: Context, enabled: Boolean): Map<String, Any?> =
        DeveloperPrivacyBankOps.setPersistentGuardEnabled(context, enabled)

    fun setBankStealthMode(
        context: Context,
        hide: Boolean,
        modeOverride: String? = null,
        persistMode: Boolean = true,
    ): Map<String, Any?> =
        if (hide) {
            DeveloperPrivacyBankOps.enableBankPrivacy(
                AndroidBankPrivacyHost(context.applicationContext),
                modeOverride,
                persistMode = persistMode,
            )
        } else {
            DeveloperPrivacyBankOps.disableBankPrivacy(AndroidBankPrivacyHost(context.applicationContext))
        }

    fun enableBankPrivacy(
        context: Context,
        modeOverride: String? = null,
        persistMode: Boolean = true,
    ): Map<String, Any?> =
        DeveloperPrivacyBankOps.enableBankPrivacy(
            AndroidBankPrivacyHost(context.applicationContext),
            modeOverride,
            persistMode = persistMode,
        )

    internal fun enableBankPrivacy(
        host: BankPrivacyHost,
        modeOverride: String? = null,
        persistMode: Boolean = true,
    ): Map<String, Any?> =
        DeveloperPrivacyBankOps.enableBankPrivacy(host, modeOverride, persistMode = persistMode)

    fun disableBankPrivacy(context: Context): Map<String, Any?> =
        DeveloperPrivacyBankOps.disableBankPrivacy(AndroidBankPrivacyHost(context.applicationContext))

    internal fun disableBankPrivacy(host: BankPrivacyHost): Map<String, Any?> =
        DeveloperPrivacyBankOps.disableBankPrivacy(host)

    fun toggleBankPrivacy(context: Context): Map<String, Any?> =
        DeveloperPrivacyBankOps.toggleBankPrivacy(AndroidBankPrivacyHost(context.applicationContext))

    fun toggleBankStealth(context: Context): Map<String, Any?> = toggleBankPrivacy(context)

    internal fun toggleBankPrivacy(host: BankPrivacyHost): Map<String, Any?> =
        DeveloperPrivacyBankOps.toggleBankPrivacy(host)

    fun setSingleFlag(context: Context, flag: String, enabled: Boolean): Map<String, Any?> =
        DeveloperPrivacyBankOps.setSingleFlag(context, flag, enabled)

    internal fun setSingleFlag(host: BankPrivacyHost, flag: String, enabled: Boolean): Map<String, Any?> =
        DeveloperPrivacyBankOps.setSingleFlag(host, flag, enabled)

    fun setAutoRestoreMinutes(context: Context, minutes: Int): Map<String, Any?> =
        DeveloperPrivacyAutoRestore.setAutoRestoreMinutes(context, minutes)

    fun launchBankAppWithStealth(context: Context, packageName: String, bankLabel: String = ""): Map<String, Any?> =
        DeveloperPrivacyAutoRestore.launchBankAppWithStealth(context, packageName, bankLabel)

    fun pinSafeBankShortcut(context: Context, packageName: String, label: String): Map<String, Any?> =
        DeveloperPrivacyAutoRestore.pinSafeBankShortcut(context, packageName, label)

    fun getCustomSafeApps(context: Context): List<String> =
        DeveloperPrivacyAutoRestore.getCustomSafeApps(context)

    fun setCustomSafeApp(context: Context, packageName: String, added: Boolean): Map<String, Any?> =
        DeveloperPrivacyAutoRestore.setCustomSafeApp(context, packageName, added)

    fun readEnabledAccessibilityServices(context: Context): List<Map<String, String>> =
        DeveloperPrivacyAutoRestore.readEnabledAccessibilityServices(context)

    fun reconcileExternalChange(context: Context) =
        DeveloperPrivacyAutoRestore.reconcileExternalChange(context)

    fun handleDeviceBoot(context: Context) =
        DeveloperPrivacyAutoRestore.handleDeviceBoot(context)

    internal fun parseCustomSafeApps(raw: String?): List<String> {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isEmpty()) return emptyList()
        return runCatching {
            val elem = JsonParser.parseString(trimmed)
            if (!elem.isJsonArray) return emptyList()
            val out = linkedSetOf<String>()
            for (item in elem.asJsonArray) {
                if (!item.isJsonPrimitive) continue
                val pkg = runCatching { item.asString.trim() }.getOrDefault("")
                if (isValidPackageName(pkg)) out.add(pkg)
                if (out.size >= MAX_CUSTOM_SAFE_APPS) break
            }
            out.toList()
        }.getOrDefault(emptyList())
    }

    internal fun encodeCustomSafeApps(packages: List<String>): String {
        val arr = JsonArray()
        for (pkg in packages) arr.add(pkg)
        return arr.toString()
    }

    internal fun readBoolSafe(host: BankPrivacyHost, key: String): Boolean =
        try {
            host.readGlobalInt(key) == 1
        } catch (_: SecurityException) {
            false
        } catch (_: RuntimeException) {
            false
        }

    internal fun readWifiDebugSafe(host: BankPrivacyHost): Boolean {
        if (host.sdkInt < Build.VERSION_CODES.R) return false
        return readBoolSafe(host, SETTING_ADB_WIFI)
    }

    internal fun writeIntSafe(host: BankPrivacyHost, key: String, value: Int): Boolean =
        try {
            host.writeGlobalInt(key, value)
            true
        } catch (_: SecurityException) {
            false
        } catch (_: RuntimeException) {
            false
        }

    internal fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
