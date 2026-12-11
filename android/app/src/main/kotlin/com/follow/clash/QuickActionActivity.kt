package com.follow.clash

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Bundle
import androidx.core.content.pm.ShortcutManagerCompat
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.QuickAction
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
        if (intent.action == Components.ACTION_TOGGLE_HOTSPOT ||
            intent.action == "${applicationContext.packageName}${HotspotTileService.ACTION_SUFFIX}"
        ) {
            val appCtx = applicationContext
            if (RootHotspotManager.isActive && !ShizukuTetherManager.isActive()) {
                GlobalState.launch(Dispatchers.IO) {
                    RootHotspotManager.disable(appCtx)
                }
                return true
            }
            if (!ShizukuTetherManager.isActive()) {
                val prepare = VpnService.prepare(this)
                if (prepare != null) {
                    runCatching { startActivityForResult(prepare, REQUEST_VPN_FOR_HOTSPOT) }
                        .onFailure { finish() }
                    return false
                }
            }
            GlobalState.launch {
                ShizukuTetherManager.toggleFromTile(appCtx)
                VpnWidgetController.refreshNow(appCtx)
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

    companion object {
        private const val REQUEST_VPN_FOR_HOTSPOT = 4091
    }
}
