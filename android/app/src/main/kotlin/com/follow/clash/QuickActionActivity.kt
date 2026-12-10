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
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class QuickActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            handle(intent)
        }
        finish()
    }

    // A caller that repeats an action before this instance is gone reaches it here, not onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handle(intent)
    }

    private fun handle(intent: Intent) {
        if (intent.action == Components.ACTION_OPEN_WIRELESS_DEBUGGING) {
            AdbPairClient.openWirelessDebuggingSettings(this)
            return
        }
        if (intent.action == Components.ACTION_TOGGLE_HOTSPOT ||
            intent.action == "${applicationContext.packageName}.action.TOGGLE_HOTSPOT"
        ) {
            val appCtx = applicationContext
            GlobalState.launch(Dispatchers.IO) {
                if (RootHotspotManager.isActive) {
                    RootHotspotManager.disable(appCtx)
                } else {
                    RootHotspotManager.enable(appCtx)
                }
            }
            return
        }
        val action = QuickAction.entries.firstOrNull { it.action == intent.action } ?: return
        ShortcutManagerCompat.reportShortcutUsed(this, action.shortcutId)
        GlobalState.launch {
            when (action) {
                QuickAction.START -> ServiceState.handleStartAction()
                QuickAction.STOP -> ServiceState.handleStopAction()
                QuickAction.TOGGLE -> ServiceState.handleToggleAction()
            }
        }
    }
}
