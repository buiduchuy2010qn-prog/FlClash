package com.follow.clash

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.widget.VpnWidgetController
import com.google.gson.JsonObject
import com.google.gson.JsonParser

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

    fun onSyncGuard(active: Boolean)

    fun onCancelGuardNotification()

    fun onRefreshExternalUi()

    fun string(resId: Int, fallback: String): String

    fun isAdbPaired(): Boolean = false

    fun detectOem(): String = "standard"
}

object DeveloperPrivacyManager {
    private const val PREFS_NAME = "flclash_dev_privacy"
    private const val KEY_STEALTH_ACTIVE = "stealth_active"
    private const val KEY_STEALTH_MODE = "stealth_mode"
    private const val KEY_SNAPSHOT_SAVED = "snapshot_saved"
    private const val KEY_SAVED_DEV = "saved_dev"
    private const val KEY_SAVED_USB = "saved_usb"
    private const val KEY_SAVED_WIFI = "saved_wifi"

    internal const val NOTIF_ID_BANK_PRIVACY = BankGuardService.NOTIFICATION_ID

    const val STEALTH_MODE_DEBUG_ONLY = "debug_only"
    const val STEALTH_MODE_FULL = "full"

    internal const val SETTING_DEV_OPTIONS = "development_settings_enabled"
    internal const val SETTING_ADB_USB = "adb_enabled"
    internal const val SETTING_ADB_WIFI = "adb_wifi_enabled"
    internal const val SETTING_WAIT_DEBUGGER = "wait_for_debugger"

    private const val DEFAULT_NO_PERM_ERROR =
        "One-time WRITE_SECURE_SETTINGS permission is required to toggle Developer Options automatically."
    private const val DEFAULT_OEM_BLOCKED_ERROR =
        "Your ROM blocked automatic change of Developer settings. Open Developer Options to toggle manually."
    private const val DEFAULT_HIDDEN_FULL =
        "Developer & debugging hidden — safe for banking"
    private const val DEFAULT_HIDDEN_DEBUG_ONLY =
        "USB & Wireless Debugging hidden — Developer Options kept"
    private const val DEFAULT_RESTORED =
        "Developer Options restored"

    fun grantCommand(packageName: String): String =
        "pm grant $packageName android.permission.WRITE_SECURE_SETTINGS"

    fun adbGrantCommand(packageName: String): String =
        "adb shell ${grantCommand(packageName)}"

    internal fun normalizeStealthMode(raw: String?): String? = when (raw?.trim()) {
        STEALTH_MODE_DEBUG_ONLY -> STEALTH_MODE_DEBUG_ONLY
        STEALTH_MODE_FULL -> STEALTH_MODE_FULL
        else -> null
    }

    internal fun isDebugOnlyHidden(
        usb: Boolean,
        wifi: Boolean,
        waitForDebugger: Boolean = false,
    ): Boolean = !usb && !wifi && !waitForDebugger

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
        hideDevOptions: Boolean = true,
    ): List<Pair<String, Int>> {
        if (enableStealth) {
            return buildList {
                if (apiLevel >= Build.VERSION_CODES.R) {
                    add(SETTING_ADB_WIFI to 0)
                }
                add(SETTING_ADB_USB to 0)
                if (hideDevOptions) {
                    add(SETTING_DEV_OPTIONS to 0)
                }
            }
        }
        val restoreUsb = if (hasSnapshot) savedUsb else true
        val restoreWifi = if (hasSnapshot) savedWifi else false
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

    fun isBankPrivacyActive(context: Context): Boolean =
        isBankPrivacyActive(AndroidBankPrivacyHost(context.applicationContext))

    internal fun isBankPrivacyActive(host: BankPrivacyHost): Boolean {
        if (!host.getBooleanPref(KEY_STEALTH_ACTIVE, false)) return false
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        return when (resolveStealthMode(host)) {
            STEALTH_MODE_FULL -> !dev && !usb && !wifi
            else -> !usb && !wifi
        }
    }

    internal fun readWidgetBankState(context: Context): Pair<Boolean, Boolean> {
        val host = AndroidBankPrivacyHost(context.applicationContext)
        if (!host.hasWriteSecureSettings()) return false to false
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val waitDbg = readBoolSafe(host, SETTING_WAIT_DEBUGGER)
        val isBankSafe = computeExposedCount(dev, usb, wifi, waitDbg) == 0
        val hidden = when (resolveStealthMode(host)) {
            STEALTH_MODE_DEBUG_ONLY -> isDebugOnlyHidden(usb, wifi, waitDbg)
            else -> isBankSafe
        }
        return true to hidden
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
        val stealthMode = resolveStealthMode(host)
        val hiddenForMode = when (stealthMode) {
            STEALTH_MODE_DEBUG_ONLY -> debugOnlyHidden
            else -> isBankSafe
        }
        val storedActive = host.getBooleanPref(KEY_STEALTH_ACTIVE, false)
        if (storedActive && !isBankSafe && !debugOnlyHidden) {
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
            "stealthMode" to stealthMode,
            "stealthActive" to stealthActive,
            "hasSnapshot" to host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            "adbPaired" to adbPaired,
            "canAutoGrant" to (host.sdkInt >= Build.VERSION_CODES.R && adbPaired),
            "oem" to host.detectOem(),
            "grantCommand" to grantCommand(host.packageName),
            "adbGrantCommand" to adbGrantCommand(host.packageName),
        )
    }

    fun autoGrantPermissionViaAdb(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        val grantResult = AdbShellGrant.grantWriteSecureSettingsViaAdb(app)
        if (grantResult.granted) {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to grantResult.alreadyGranted,
                "needsPairing" to false,
                "grantCommand" to grantCommand(app.packageName),
                "adbGrantCommand" to adbGrantCommand(app.packageName),
                "message" to grantResult.message,
                "error" to "",
                "status" to getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to false,
            "permissionRequired" to true,
            "alreadyGranted" to false,
            "needsPairing" to grantResult.needsPairing,
            "grantCommand" to grantCommand(app.packageName),
            "adbGrantCommand" to adbGrantCommand(app.packageName),
            "message" to "",
            "error" to grantResult.message,
            "status" to getStatusMap(app),
        )
    }

    fun enableBankPrivacy(
        context: Context,
        modeOverride: String? = null,
    ): Map<String, Any?> =
        enableBankPrivacy(AndroidBankPrivacyHost(context.applicationContext), modeOverride)

    internal fun enableBankPrivacy(
        host: BankPrivacyHost,
        modeOverride: String? = null,
    ): Map<String, Any?> {
        val explicitMode = normalizeStealthMode(modeOverride)
        if (explicitMode != null) {
            host.putStringPref(KEY_STEALTH_MODE, explicitMode)
        }
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }
        val effectiveMode = explicitMode ?: resolveStealthMode(host)
        val hideDevOptions = effectiveMode == STEALTH_MODE_FULL

        val curDev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val curUsb = readBoolSafe(host, SETTING_ADB_USB)
        val curWifi = readWifiDebugSafe(host)
        snapshotCurrentFlags(host, curDev, curUsb, curWifi)

        writeIntSafe(host, SETTING_WAIT_DEBUGGER, 0)
        val plan = computeWritePlan(
            enableStealth = true,
            savedDev = host.getBooleanPref(KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
            hideDevOptions = hideDevOptions,
        )
        for ((key, value) in plan) {
            writeIntSafe(host, key, value)
        }

        val devOff = !hideDevOptions || !readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usbOff = !readBoolSafe(host, SETTING_ADB_USB)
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
        disableBankPrivacy(AndroidBankPrivacyHost(context.applicationContext))

    internal fun disableBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }
        val plan = computeWritePlan(
            enableStealth = false,
            savedDev = host.getBooleanPref(KEY_SAVED_DEV, true),
            savedUsb = host.getBooleanPref(KEY_SAVED_USB, true),
            savedWifi = host.getBooleanPref(KEY_SAVED_WIFI, false),
            hasSnapshot = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false),
            apiLevel = host.sdkInt,
            wifiConnected = host.hasWifiTransport(),
        )
        for ((key, value) in plan) {
            writeIntSafe(host, key, value)
        }
        val verified = verifyRestoreResult(
            plan = plan,
            devEnabledNow = readBoolSafe(host, SETTING_DEV_OPTIONS),
            usbEnabledNow = readBoolSafe(host, SETTING_ADB_USB),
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
        toggleBankPrivacy(AndroidBankPrivacyHost(context.applicationContext))

    internal fun toggleBankPrivacy(host: BankPrivacyHost): Map<String, Any?> {
        if (!host.hasWriteSecureSettings()) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            return permissionRequiredResult(host)
        }
        val mode = resolveStealthMode(host)
        val dev = readBoolSafe(host, SETTING_DEV_OPTIONS)
        val usb = readBoolSafe(host, SETTING_ADB_USB)
        val wifi = readWifiDebugSafe(host)
        val currentlyHidden = when (mode) {
            STEALTH_MODE_FULL -> !dev && !usb && !wifi
            else -> !usb && !wifi
        }
        return if (currentlyHidden) {
            disableBankPrivacy(host)
        } else {
            enableBankPrivacy(host, modeOverride = mode)
        }
    }

    fun reconcileExternalChange(context: Context) {
        val app = context.applicationContext
        val host = AndroidBankPrivacyHost(app)
        if (!isBankPrivacyActive(host)) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onSyncGuard(false)
            host.onCancelGuardNotification()
            host.onRefreshExternalUi()
        }
    }

    fun handleDeviceBoot(context: Context) {
        val app = context.applicationContext
        val host = AndroidBankPrivacyHost(app)
        val active = isBankPrivacyActive(host)
        if (!active) {
            host.putBooleanPref(KEY_STEALTH_ACTIVE, false)
            host.onCancelGuardNotification()
        }
        host.onSyncGuard(active)
        host.onRefreshExternalUi()
    }

    fun exportPreferencesJson(context: Context): String =
        exportPreferencesJson(AndroidBankPrivacyHost(context.applicationContext))

    internal fun exportPreferencesJson(host: BankPrivacyHost): String {
        val obj = JsonObject()
        obj.addProperty("v", 1)
        obj.addProperty("stealthMode", resolveStealthMode(host))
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
            host.onRefreshExternalUi()
            true
        }.getOrDefault(false)
    }

    private fun permissionRequiredResult(host: BankPrivacyHost): Map<String, Any?> = mapOf(
        "ok" to false,
        "permissionRequired" to true,
        "grantCommand" to grantCommand(host.packageName),
        "adbGrantCommand" to adbGrantCommand(host.packageName),
        "message" to "",
        "error" to host.string(CommonR.string.bank_mode_err_no_perm, DEFAULT_NO_PERM_ERROR),
        "status" to getStatusMap(host),
    )

    private fun resolveStealthMode(host: BankPrivacyHost): String =
        normalizeStealthMode(host.getStringPref(KEY_STEALTH_MODE)) ?: STEALTH_MODE_DEBUG_ONLY

    private fun snapshotCurrentFlags(
        host: BankPrivacyHost,
        curDev: Boolean,
        curUsb: Boolean,
        curWifi: Boolean,
    ) {
        val hasExisting = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false)
        if (!hasExisting) {
            host.putBooleanPref(KEY_SNAPSHOT_SAVED, true)
            host.putBooleanPref(KEY_SAVED_DEV, curDev || curUsb || curWifi)
            host.putBooleanPref(KEY_SAVED_USB, curUsb)
            host.putBooleanPref(KEY_SAVED_WIFI, curWifi)
        } else if (curDev || curUsb || curWifi) {
            host.putBooleanPref(KEY_SAVED_DEV, curDev || host.getBooleanPref(KEY_SAVED_DEV, true))
            host.putBooleanPref(KEY_SAVED_USB, curUsb || host.getBooleanPref(KEY_SAVED_USB, true))
            host.putBooleanPref(KEY_SAVED_WIFI, curWifi || host.getBooleanPref(KEY_SAVED_WIFI, false))
        }
    }

    private fun readBoolSafe(host: BankPrivacyHost, key: String): Boolean =
        try {
            host.readGlobalInt(key) == 1
        } catch (_: SecurityException) {
            false
        } catch (_: RuntimeException) {
            false
        }

    private fun readWifiDebugSafe(host: BankPrivacyHost): Boolean {
        if (host.sdkInt < Build.VERSION_CODES.R) return false
        return readBoolSafe(host, SETTING_ADB_WIFI)
    }

    private fun writeIntSafe(host: BankPrivacyHost, key: String, value: Int): Boolean =
        try {
            host.writeGlobalInt(key, value)
            true
        } catch (_: SecurityException) {
            false
        } catch (_: RuntimeException) {
            false
        }

    private class AndroidBankPrivacyHost(
        private val app: Context,
    ) : BankPrivacyHost {
        private val prefs = app.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        override val packageName: String
            get() = app.packageName

        override val sdkInt: Int
            get() = Build.VERSION.SDK_INT

        override fun hasWriteSecureSettings(): Boolean = hasWriteSecureSettingsPermission(app)

        override fun readGlobalInt(key: String): Int =
            Settings.Global.getInt(app.contentResolver, key, 0)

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

        override fun getBooleanPref(key: String, defaultValue: Boolean): Boolean =
            prefs.getBoolean(key, defaultValue)

        override fun putBooleanPref(key: String, value: Boolean) {
            prefs.edit().putBoolean(key, value).apply()
        }

        override fun getStringPref(key: String): String? = prefs.getString(key, null)

        override fun putStringPref(key: String, value: String) {
            prefs.edit().putString(key, value).apply()
        }

        override fun onSyncGuard(active: Boolean) {
            BankGuardService.sync(app)
        }

        override fun onCancelGuardNotification() {
            BankGuardService.cancelNotification(app)
        }

        override fun onRefreshExternalUi() {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
        }

        override fun string(resId: Int, fallback: String): String =
            app.localizedString(resId, fallback)

        override fun isAdbPaired(): Boolean = AdbPairClient.isPaired(app)

        override fun detectOem(): String = OemCompatHelper.detectOem()
    }
}
