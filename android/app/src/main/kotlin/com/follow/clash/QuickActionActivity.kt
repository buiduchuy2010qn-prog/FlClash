package com.follow.clash

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.os.Process
import androidx.core.content.pm.ShortcutManagerCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.QuickAction
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.action
import com.follow.clash.common.shortcutId
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class QuickActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            return
        }
        if (handle(intent)) {
            finish()
        }
    }

    // A caller that repeats an action before this instance is gone reaches it here, not onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (handle(intent)) {
            finish()
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_VPN_FOR_HOTSPOT) {
            if (resultCode == RESULT_OK) {
                val appCtx = applicationContext
                GlobalState.launch {
                    ShizukuTetherManager.toggleFromTile(appCtx)
                    VpnWidgetController.refreshNow(appCtx)
                }
            }
            finish()
        }
    }

    @Suppress("DEPRECATION")
    private fun handle(intent: Intent): Boolean {
        if (!isAuthorizedCaller(intent)) {
            GlobalState.log("QuickActionActivity rejected unauthorized caller for action=${intent.action}")
            return true
        }
        if (intent.action == Components.ACTION_LAUNCH_BANK_SAFE ||
            intent.action == "${applicationContext.packageName}.action.LAUNCH_BANK_SAFE"
        ) {
            val pkg = intent.getStringExtra(Components.EXTRA_BANK_PACKAGE)?.trim().orEmpty()
            if (pkg.isEmpty()) return true
            val appCtx = applicationContext
            GlobalState.launch(Dispatchers.IO) {
                try {
                    val res = DeveloperPrivacyManager.launchBankAppWithStealth(appCtx, pkg)
                    if (res["ok"] != true) {
                        val err = (res["error"] as? String).orEmpty()
                        if (err.isNotEmpty()) {
                            GlobalState.application.showToast(err)
                        }
                    }
                } finally {
                    withContext(Dispatchers.Main.immediate) {
                        finish()
                    }
                }
            }
            return false
        }
        if (intent.action == Components.ACTION_OPEN_WIRELESS_DEBUGGING) {
            AdbPairClient.openWirelessDebuggingSettings(this)
            return true
        }
        if (intent.action == Components.ACTION_TOGGLE_HOTSPOT ||
            intent.action == "${applicationContext.packageName}${HotspotTileService.ACTION_SUFFIX}"
        ) {
            val appCtx = applicationContext
            if (!ShizukuTetherManager.isAnyHotspotActive()) {
                val preferred = com.follow.clash.tether.ShizukuTetherPrefs.readPreferredShareMode(appCtx)
                if (preferred != com.follow.clash.tether.ShizukuTetherPrefs.MODE_PROXY_LAN) {
                    val prepare = VpnService.prepare(this)
                    if (prepare != null) {
                        runCatching { startActivityForResult(prepare, REQUEST_VPN_FOR_HOTSPOT) }
                            .onFailure { finish() }
                        return false
                    }
                }
            }
            GlobalState.launch {
                val outcome = ShizukuTetherManager.toggleFromTile(appCtx)
                VpnWidgetController.refreshNow(appCtx)
                if (outcome == ShizukuTetherManager.TileToggleResult.OPEN_GUIDE) {
                    val msg = ShizukuTetherManager.getLastError(appCtx)
                    if (msg.isNotBlank()) GlobalState.application.showToast(msg)
                    runCatching {
                        val launch = appCtx.packageManager.getLaunchIntentForPackage(appCtx.packageName)
                            ?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                        if (launch != null) appCtx.startActivity(launch)
                    }
                }
            }
            return true
        }
        val action = QuickAction.entries.firstOrNull { it.action == intent.action } ?: return true
        ShortcutManagerCompat.reportShortcutUsed(this, action.shortcutId)
        AutoVpnController.notifyManualAction()
        GlobalState.launch {
            when (action) {
                QuickAction.START -> ServiceState.handleStartAction()
                QuickAction.STOP -> ServiceState.handleStopAction()
                QuickAction.TOGGLE -> ServiceState.handleToggleAction()
            }
        }
        return true
    }

    private fun isAuthorizedCaller(intent: Intent): Boolean {
        val callerUid = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            launchedFromUid
        } else {
            -1
        }
        val callerPkg = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            launchedFromPackage
        } else {
            callingPackage ?: runCatching {
                val hasIntentReferrer = intent.hasExtra(Intent.EXTRA_REFERRER) ||
                    intent.hasExtra(Intent.EXTRA_REFERRER_NAME)
                if (hasIntentReferrer) null else referrer?.takeIf { it.scheme == "android-app" }?.host
            }.getOrNull()
        }
        val intentToken = runCatching {
            intent.getStringExtra(QuickActionAuth.EXTRA_QUICK_ACTION_TOKEN)
        }.getOrNull()
        return QuickActionAuth.isCallerAuthorized(
            sdkInt = Build.VERSION.SDK_INT,
            myUid = Process.myUid(),
            launchedFromUid = callerUid,
            expectedToken = QuickActionAuth.token(applicationContext),
            intentToken = intentToken,
            launchedFromPackage = callerPkg,
            defaultHomePackage = QuickActionAuth.resolveDefaultHomePackage(applicationContext),
        )
    }

    companion object {
        private const val REQUEST_VPN_FOR_HOTSPOT = 4091
    }
}
