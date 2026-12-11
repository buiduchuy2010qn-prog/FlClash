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
import org.json.JSONArray
import org.json.JSONObject
import com.follow.clash.DeveloperPrivacyManager.PREFS_NAME
import com.follow.clash.DeveloperPrivacyManager.KEY_STEALTH_ACTIVE
import com.follow.clash.DeveloperPrivacyManager.KEY_STEALTH_MODE
import com.follow.clash.DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_DEV
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_USB
import com.follow.clash.DeveloperPrivacyManager.KEY_SAVED_WIFI
import com.follow.clash.DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES
import com.follow.clash.DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS
import com.follow.clash.DeveloperPrivacyManager.KEY_CUSTOM_SAFE_APPS
import com.follow.clash.DeveloperPrivacyManager.KEY_PERSISTENT_GUARD_ENABLED
import com.follow.clash.DeveloperPrivacyManager.MAX_CUSTOM_SAFE_APPS
import com.follow.clash.DeveloperPrivacyManager.MIN_BOOT_RESCHEDULE_MS
import com.follow.clash.DeveloperPrivacyManager.CHANNEL_ID_BANK_PRIVACY
import com.follow.clash.DeveloperPrivacyManager.NOTIF_ID_BANK_PRIVACY
import com.follow.clash.DeveloperPrivacyManager.NOTIF_ID_BANK_STEALTH
import com.follow.clash.DeveloperPrivacyManager.ALARM_REQ_AUTO_RESTORE
import com.follow.clash.DeveloperPrivacyManager.NOTIF_REQ_OPEN_APP
import com.follow.clash.DeveloperPrivacyManager.NOTIF_REQ_RESTORE_ACTION
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT
import com.follow.clash.DeveloperPrivacyManager.STEALTH_MODE_FULL
import com.follow.clash.DeveloperPrivacyManager.SETTING_DEV_OPTIONS
import com.follow.clash.DeveloperPrivacyManager.SETTING_ADB_USB
import com.follow.clash.DeveloperPrivacyManager.SETTING_ADB_WIFI
import com.follow.clash.DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER
import com.follow.clash.DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS
import com.follow.clash.DeveloperPrivacyManager.FLAG_USB_DEBUGGING
import com.follow.clash.DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_NO_PERM_ERROR
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_OEM_BLOCKED_ERROR
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_HIDDEN_FULL
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_HIDDEN_DEBUG_ONLY
import com.follow.clash.DeveloperPrivacyManager.DEFAULT_RESTORED

internal enum class BootRecoveryAction {
    NONE,
    RESTORE_NOW,
    RESCHEDULE_ALARM,
    REPOST_NOTIFICATION,
}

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

internal object DeveloperPrivacySupport {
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
        hideDevOptions: Boolean = true,
        rewarmAdbWifiOnRestore: Boolean = false,
        keepHotspot: Boolean = false,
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
    ): List<Pair<String, Int>> = when (flag) {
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

    internal fun permissionRequiredResult(host: BankPrivacyHost): Map<String, Any?> = mapOf(
        "ok" to false,
        "permissionRequired" to true,
        "grantCommand" to DeveloperPrivacyManager.grantCommand(host.packageName),
        "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(host.packageName),
        "message" to "",
        "error" to host.string(CommonR.string.bank_mode_err_no_perm, DEFAULT_NO_PERM_ERROR),
        "status" to DeveloperPrivacyManager.getStatusMap(host),
    )

    internal fun snapshotCurrentFlags(
        host: BankPrivacyHost,
        curDev: Boolean,
        curUsb: Boolean,
        curWifi: Boolean,
    ) {
        val hasExisting = host.getBooleanPref(KEY_SNAPSHOT_SAVED, false)
        if (!hasExisting) {
            host.putBooleanPref(KEY_SNAPSHOT_SAVED, true)
            host.putBooleanPref(KEY_SAVED_DEV, curDev || curUsb || curWifi)
            host.putBooleanPref(KEY_SAVED_USB, curUsb || host.isAdbPaired())
            host.putBooleanPref(KEY_SAVED_WIFI, curWifi)
        } else if (curDev || curUsb || curWifi) {
            host.putBooleanPref(KEY_SAVED_DEV, curDev || host.getBooleanPref(KEY_SAVED_DEV, true))
            host.putBooleanPref(KEY_SAVED_USB, curUsb || host.getBooleanPref(KEY_SAVED_USB, true))
            host.putBooleanPref(KEY_SAVED_WIFI, curWifi || host.getBooleanPref(KEY_SAVED_WIFI, false))
        }
    }

    internal fun hasWifiTransport(context: Context): Boolean {
        val cm = context.getSystemService(ConnectivityManager::class.java) ?: return false
        @Suppress("DEPRECATION")
        return cm.allNetworks.any { network ->
            val caps = cm.getNetworkCapabilities(network) ?: return@any false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        }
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

    internal class AndroidBankPrivacyHost(
        private val app: Context,
    ) : BankPrivacyHost {
        private val prefs = app.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        override val packageName: String
            get() = app.packageName

        override val sdkInt: Int
            get() = Build.VERSION.SDK_INT

        override fun hasWriteSecureSettings(): Boolean = DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)

        override fun readGlobalInt(key: String): Int =
            Settings.Global.getInt(app.contentResolver, key, 0)

        override fun writeGlobalInt(key: String, value: Int) {
            Settings.Global.putInt(app.contentResolver, key, value)
        }

        override fun hasWifiTransport(): Boolean = hasWifiTransport(app)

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
