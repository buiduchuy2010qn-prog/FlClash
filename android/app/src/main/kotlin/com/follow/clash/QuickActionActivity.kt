package com.follow.clash

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.view.WindowManager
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
            finish()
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
            window?.addFlags(
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            )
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
                        if (!isDestroyed && !isFinishing) finish()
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
            window?.addFlags(
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            )
            GlobalState.launch(Dispatchers.IO) {
                try {
                    val outcome = try {
                        ShizukuTetherManager.toggleFromTile(appCtx, stopOnly = false)
                    } finally {
                        GlobalState.launch(Dispatchers.IO) {
                            VpnWidgetController.refreshNow(appCtx)
                        }
                    }
                    if (outcome == ShizukuTetherManager.TileToggleResult.OPEN_GUIDE) {
                        val msg = ShizukuTetherManager.getLastError(appCtx)
                        withContext(Dispatchers.Main.immediate) {
                            var launched = false
                            if (!isDestroyed && !isFinishing) {
                                launched = runCatching {
                                    startActivity(
                                        Intent(Intent.ACTION_VIEW, Uri.parse("flclash://sharing"))
                                            .setComponent(Components.mainActivity)
                                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                                    )
                                }.onFailure { err ->
                                    GlobalState.log("QuickActionActivity failed to open sharing guide: $err")
                                }.isSuccess
                            }
                            if (msg.isNotBlank()) {
                                GlobalState.application.showToast(msg)
                            } else if (!launched) {
                                GlobalState.log("QuickActionActivity OPEN_GUIDE had no message and could not launch UI")
                            }
                        }
                    }
                } catch (err: Throwable) {
                    GlobalState.log("QuickActionActivity toggleFromTile failed: $err")
                } finally {
                    withContext(Dispatchers.Main.immediate) {
                        if (!isDestroyed && !isFinishing) finish()
                    }
                }
            }
            return false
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
}
