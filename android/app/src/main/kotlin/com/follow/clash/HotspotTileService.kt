package com.follow.clash

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.service.quicksettings.Tile
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.tether.HotspotAutoHookController
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.tether.ShizukuTetherPrefs
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch

class HotspotTileService : android.service.quicksettings.TileService() {
    private var scope: CoroutineScope? = null

    override fun onStartListening() {
        super.onStartListening()
        scope?.cancel()
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate).also { sc ->
            sc.launch {
                combine(
                    ShizukuTetherManager.activeStateFlow,
                    RootHotspotManager.activeStateFlow,
                    LiveTelemetry.hotspotClientCount,
                ) { tetherActive, rootActive, clients ->
                    Triple(tetherActive, rootActive, clients)
                }.collect { (tetherActive, rootActive, clients) ->
                    updateTile(tetherActive, rootActive, clients)
                }
            }
        }
    }

    override fun onClick() {
        super.onClick()
        val appCtx = applicationContext
        val canToggleBg = ShizukuTetherManager.isAnyHotspotActive() ||
            (VpnService.prepare(appCtx) == null && ShizukuTetherManager.canToggleInBackground(appCtx))
        if (canToggleBg) {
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
            return
        }
        val intent = QuickActionAuth.attach(
            appCtx,
            Components.quickActionActivity.intent.apply {
                action = "${appCtx.packageName}$ACTION_SUFFIX"
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
            },
        )
        launchAndCollapse(intent)
    }

    override fun onStopListening() {
        scope?.cancel()
        scope = null
        super.onStopListening()
    }

    private fun updateTile(tetherActive: Boolean, rootActive: Boolean, clients: Int) {
        val app = applicationContext
        val active = tetherActive || rootActive
        val waitArmed = HotspotAutoHookController.isArmed(app)
        val preferred = ShizukuTetherPrefs.readPreferredShareMode(app)
        qsTile?.apply {
            state = if (active) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                subtitle = when {
                    tetherActive -> app.localizedString(
                        CommonR.string.hotspot_status_prefix,
                        "Hotspot: %1\$d",
                        clients,
                    )
                    rootActive -> app.localizedString(
                        CommonR.string.hotspot_tile_subtitle_active,
                        "Sharing via Root",
                    )
                    waitArmed -> app.localizedString(
                        CommonR.string.hotspot_tile_subtitle_waiting,
                        "Waiting for Hotspot",
                    )
                    preferred == ShizukuTetherPrefs.MODE_PROXY_LAN -> app.localizedString(
                        CommonR.string.hotspot_tile_subtitle_proxy,
                        "Proxy LAN",
                    )
                    !ShizukuTetherManager.canToggleInBackground(app) -> app.localizedString(
                        CommonR.string.hotspot_tile_subtitle_setup,
                        "Setup required",
                    )
                    else -> app.localizedString(
                        CommonR.string.hotspot_tile_subtitle_ready,
                        "Ready",
                    )
                }
            }
            updateTile()
        }
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    private fun launchAndCollapse(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pi = PendingIntent.getActivity(
                this,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    companion object {
        const val ACTION_SUFFIX = ".action.TOGGLE_HOTSPOT"
        private const val REQUEST_CODE = 9335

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
