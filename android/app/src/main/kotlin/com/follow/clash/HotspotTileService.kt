package com.follow.clash

import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.quicksettings.Tile
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class HotspotTileService : android.service.quicksettings.TileService() {
    private var scope: CoroutineScope? = null

    override fun onStartListening() {
        super.onStartListening()
        scope?.cancel()
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Main).also { sc ->
            sc.launch {
                combine(
                    RootHotspotManager.activeStateFlow,
                    ServiceState.runState,
                ) { active, runState ->
                    active to runState
                }.collect { (active, runState) ->
                    updateTile(active, runState)
                }
            }
        }
    }

    override fun onClick() {
        super.onClick()
        val appCtx = applicationContext
        GlobalState.launch(Dispatchers.IO) {
            val message = if (RootHotspotManager.isActive) {
                RootHotspotManager.disable(appCtx)
                appCtx.localizedString(
                    CommonR.string.hotspot_tile_toast_disabled,
                    "Root VPN hotspot sharing disabled",
                )
            } else if (ServiceState.runState.value != RunState.STARTED) {
                appCtx.localizedString(
                    CommonR.string.hotspot_tile_toast_need_vpn,
                    "Start VPN first before sharing hotspot",
                )
            } else if (RootHotspotManager.enable(appCtx)) {
                appCtx.localizedString(
                    CommonR.string.hotspot_tile_toast_enabled,
                    "Root VPN hotspot sharing enabled",
                )
            } else {
                appCtx.localizedString(
                    CommonR.string.hotspot_tile_toast_need_root,
                    "Root access (su) and active VPN tunnel are required",
                )
            }
            withContext(Dispatchers.Main.immediate) {
                updateTile(RootHotspotManager.isActive, ServiceState.runState.value)
                GlobalState.application.showToast(message)
            }
        }
    }

    override fun onStopListening() {
        scope?.cancel()
        scope = null
        super.onStopListening()
    }

    private fun updateTile(active: Boolean, runState: RunState) {
        qsTile?.apply {
            state = when {
                active -> Tile.STATE_ACTIVE
                runState == RunState.STARTING || runState == RunState.STOPPING -> Tile.STATE_UNAVAILABLE
                else -> Tile.STATE_INACTIVE
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                subtitle = if (active) {
                    applicationContext.localizedString(
                        CommonR.string.hotspot_tile_subtitle_active,
                        "Sharing via Root",
                    )
                } else {
                    applicationContext.localizedString(
                        CommonR.string.hotspot_tile_subtitle_ready,
                        "Ready",
                    )
                }
            }
            updateTile()
        }
    }

    companion object {
        fun requestSync(context: Context) {
            val app = context.applicationContext
            runCatching {
                requestListeningState(
                    app,
                    ComponentName(app, HotspotTileService::class.java),
                )
            }
        }
    }
}
