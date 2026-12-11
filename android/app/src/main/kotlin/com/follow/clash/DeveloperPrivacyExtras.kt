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

import com.follow.clash.DeveloperPrivacySupport.normalizeStealthMode
import com.follow.clash.DeveloperPrivacySupport.normalizeAutoRestoreMinutes
import com.follow.clash.DeveloperPrivacySupport.parseEnabledAccessibilityPackages
import com.follow.clash.DeveloperPrivacySupport.prefs

internal object DeveloperPrivacyExtras {
    @Volatile
    private var cachedCustomSafeApps: List<String>? = null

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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val targetMode = if (DeveloperPrivacyManager.resolveStealthMode(app) == STEALTH_MODE_FULL) {
            STEALTH_MODE_FULL
        } else {
            STEALTH_MODE_DEBUG_ONLY
        }
        val dev = DeveloperPrivacyManager.readGlobalBool(app, SETTING_DEV_OPTIONS)
        val usb = DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_USB)
        val wifi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            DeveloperPrivacyManager.readGlobalBool(app, SETTING_ADB_WIFI)
        } else {
            false
        }
        val alreadyHidden = if (targetMode == STEALTH_MODE_FULL) {
            !dev && !usb && !wifi
        } else {
            !usb && !wifi
        }
        if (!alreadyHidden) {
            if (!DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
                runCatching { ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app) }
            }
            val res = DeveloperPrivacyManager.setBankStealthMode(app, hide = true, modeOverride = targetMode)
            if (res["ok"] != true) {
                return res
            }
        }
        BankGuardService.cancelBankAlert(app)
        val deadlineMs = prefs(app).getLong(KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        DeveloperPrivacyGuard.showStealthRestoreNotification(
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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to "",
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun grantPermission(context: Context): Map<String, Any?> {
        val app = context.applicationContext
        if (DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to true,
                "needsPairing" to false,
                "grantCommand" to DeveloperPrivacyManager.grantCommand(app.packageName),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(app.packageName),
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Hide Developer Mode anytime.",
                ),
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        val granted = ShizukuTetherManager.grantSecureSettingsViaPrivilegedBackend(app)
        if (granted) {
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
            return mapOf(
                "ok" to true,
                "permissionRequired" to false,
                "alreadyGranted" to false,
                "needsPairing" to false,
                "grantCommand" to DeveloperPrivacyManager.grantCommand(app.packageName),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(app.packageName),
                "message" to app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Hide Developer Mode anytime.",
                ),
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return autoGrantPermissionViaAdb(app)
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
                "grantCommand" to DeveloperPrivacyManager.grantCommand(app.packageName),
                "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(app.packageName),
                "message" to grantResult.message,
                "error" to "",
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to false,
            "permissionRequired" to true,
            "alreadyGranted" to false,
            "needsPairing" to grantResult.needsPairing,
            "grantCommand" to DeveloperPrivacyManager.grantCommand(app.packageName),
            "adbGrantCommand" to DeveloperPrivacyManager.adbGrantCommand(app.packageName),
            "message" to "",
            "error" to grantResult.message,
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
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
            "status" to DeveloperPrivacyManager.getStatusMap(app),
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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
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
                "status" to DeveloperPrivacyManager.getStatusMap(app),
            )
        }
        return mapOf(
            "ok" to true,
            "message" to app.localizedString(
                CommonR.string.bank_mode_pin_sent,
                "Shortcut sent for %1\$s. Confirm Add on your home screen if prompted.",
                resolvedLabel,
            ),
            "status" to DeveloperPrivacyManager.getStatusMap(app),
        )
    }

    fun exportPreferencesJson(context: Context): String {
        val app = context.applicationContext
        val p = prefs(app)
        val obj = JSONObject().apply {
            put("v", 1)
            put("stealthMode", DeveloperPrivacyManager.resolveStealthMode(app))
            put("autoRestoreMinutes", normalizeAutoRestoreMinutes(p.getInt(KEY_AUTO_RESTORE_MINUTES, 0)))
            put("persistentGuardEnabled", DeveloperPrivacyGuard.isPersistentGuardEnabled(app))
            put("customSafeApps", JSONArray(getCustomSafeApps(app)))
        }
        return obj.toString()
    }

    internal fun exportPreferencesJson(host: BankPrivacyHost): String {
        val obj = JsonObject()
        obj.addProperty("v", 1)
        obj.addProperty("stealthMode", DeveloperPrivacyManager.resolveStealthMode(host))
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
            true
        }.getOrDefault(false)
    }

    internal fun saveCustomSafeApps(context: Context, packages: Collection<String>) {
        val clean = packages.map { it.trim() }.filter(::isValidPackageName).distinct().take(MAX_CUSTOM_SAFE_APPS)
        cachedCustomSafeApps = clean
        prefs(context.applicationContext).edit()
            .putString(KEY_CUSTOM_SAFE_APPS, JSONArray(clean).toString())
            .apply()
    }

    internal fun isValidPackageName(pkg: String): Boolean =
        pkg.isNotEmpty() && pkg.length <= 160 && !pkg.any { it.isWhitespace() || it == '/' || it == ':' }

}
