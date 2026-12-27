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
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.HotspotAutoHookController
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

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
        runCatching { HotspotAutoHookController.onBankPrivacyEnabled(app, keepHotspot) }
    }

    override fun onResumeHotspotWaitMode() {
        runCatching { HotspotAutoHookController.onBankPrivacyDisabled(app) }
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
