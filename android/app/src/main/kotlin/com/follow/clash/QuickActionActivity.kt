package com.follow.clash

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import androidx.core.content.pm.ShortcutManagerCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.QuickAction
import com.follow.clash.common.action
import com.follow.clash.common.shortcutId
import com.follow.clash.tether.ShizukuTetherManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class QuickActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
        if (intent.action == Components.ACTION_LAUNCH_BANK_SAFE) {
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
        if (intent.action == "${applicationContext.packageName}${HotspotTileService.ACTION_SUFFIX}") {
            GlobalState.launch {
                ShizukuTetherManager.toggleFromTile(applicationContext)
            }
            return true
        }
        val action = QuickAction.entries.firstOrNull { it.action == intent.action } ?: return true
        ShortcutManagerCompat.reportShortcutUsed(this, action.shortcutId)
        GlobalState.launch {
            when (action) {
                QuickAction.START -> ServiceState.handleStartAction()
                QuickAction.STOP -> ServiceState.handleStopAction()
                QuickAction.TOGGLE -> ServiceState.handleToggleAction()
            }
        }
        return true
    }
}
