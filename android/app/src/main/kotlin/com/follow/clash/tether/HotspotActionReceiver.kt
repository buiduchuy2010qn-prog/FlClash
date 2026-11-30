package com.follow.clash.tether

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import com.follow.clash.HotspotTileService
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.intent
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.launch

class HotspotActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != Components.ACTION_TOGGLE_HOTSPOT_BG) return
        val appCtx = context?.applicationContext ?: GlobalState.application
        if (!ShizukuTetherManager.isActive() && VpnService.prepare(appCtx) != null) {
            val quick = Components.quickActionActivity.intent.apply {
                action = "${appCtx.packageName}${HotspotTileService.ACTION_SUFFIX}"
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
            }
            runCatching { appCtx.startActivity(quick) }
            return
        }
        val pendingResult = goAsync()
        GlobalState.launch {
            try {
                ShizukuTetherManager.toggleFromTile(appCtx)
                if (!ShizukuTetherManager.isActive()) {
                    val err = ShizukuTetherManager.getLastError(appCtx)
                    if (err.isNotBlank()) {
                        Handler(Looper.getMainLooper()).post {
                            Toast.makeText(appCtx, err, Toast.LENGTH_SHORT).show()
                        }
                    }
                }
                VpnWidgetController.refreshNow(appCtx)
            } finally {
                runCatching { pendingResult.finish() }
            }
        }
    }
}
