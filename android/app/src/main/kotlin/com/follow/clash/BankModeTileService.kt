package com.follow.clash

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class BankModeTileService : android.service.quicksettings.TileService() {
    private var scope: CoroutineScope? = null

    override fun onStartListening() {
        super.onStartListening()
        scope?.cancel()
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
        refreshTileState()
    }

    override fun onStopListening() {
        scope?.cancel()
        scope = null
        super.onStopListening()
    }

    override fun onClick() {
        super.onClick()
        val appCtx = applicationContext
        if (!DeveloperPrivacyManager.hasWriteSecureSettings(appCtx)) {
            val intent = Components.mainActivity.intent.apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            launchAndCollapse(intent)
            GlobalState.application.showToast(
                appCtx.localizedString(
                    CommonR.string.bank_mode_toast_need_perm,
                    "Open FlClash → Bank Privacy to grant 1-time permission",
                ),
            )
            return
        }
        GlobalState.launch {
            val (result, tileState) = withContext(Dispatchers.IO) {
                val toggleRes = DeveloperPrivacyManager.toggleBankStealth(appCtx)
                toggleRes to DeveloperPrivacyManager.readTileState(appCtx)
            }
            val msg = (result["message"] as? String)?.takeIf { it.isNotBlank() }
                ?: (result["error"] as? String).orEmpty()
            withContext(Dispatchers.Main.immediate) {
                applyTileState(appCtx, tileState)
                if (msg.isNotEmpty()) {
                    GlobalState.application.showToast(msg)
                }
            }
        }
    }

    private fun refreshTileState() {
        val appCtx = applicationContext
        val targetScope = scope ?: GlobalState
        targetScope.launch {
            val tileState = withContext(Dispatchers.IO) {
                DeveloperPrivacyManager.readTileState(appCtx)
            }
            withContext(Dispatchers.Main.immediate) {
                applyTileState(appCtx, tileState)
            }
        }
    }

    private fun applyTileState(appCtx: Context, tileState: BankTileState) {
        qsTile?.apply {
            state = if (tileState.hasWriteSecureSettings && tileState.isActiveForCurrentMode) {
                Tile.STATE_ACTIVE
            } else {
                Tile.STATE_INACTIVE
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                subtitle = when {
                    !tileState.hasWriteSecureSettings -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_setup,
                        "Grant once in app",
                    )
                    !tileState.isActiveForCurrentMode -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_exposed,
                        "Exposed · %1\$d on",
                        tileState.exposedCount,
                    )
                    tileState.isBankSafe -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_safe,
                        "Hidden · Bank safe",
                    )
                    tileState.debugOnlyHidden -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_debug_only,
                        "Debugging hidden · Bank safe",
                    )
                    tileState.hotspotSafeHidden -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_keep_hotspot,
                        "USB Debug kept · Hotspot",
                    )
                    else -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_exposed,
                        "Exposed · %1\$d on",
                        tileState.exposedCount,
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
        private const val REQUEST_CODE = 9336

        fun requestSync(context: Context) {
            val app = context.applicationContext
            runCatching {
                requestListeningState(
                    app,
                    ComponentName(app, BankModeTileService::class.java),
                )
            }
        }
    }
}
