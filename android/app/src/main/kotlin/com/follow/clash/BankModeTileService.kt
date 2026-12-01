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
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class BankModeTileService : android.service.quicksettings.TileService() {

    override fun onStartListening() {
        super.onStartListening()
        refreshTileState()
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
            val result = withContext(Dispatchers.IO) {
                DeveloperPrivacyManager.toggleBankStealth(appCtx)
            }
            val msg = (result["message"] as? String)?.takeIf { it.isNotBlank() }
                ?: (result["error"] as? String).orEmpty()
            withContext(Dispatchers.Main.immediate) {
                refreshTileState()
                if (msg.isNotEmpty()) {
                    GlobalState.application.showToast(msg)
                }
            }
        }
    }

    private fun refreshTileState() {
        val appCtx = applicationContext
        val status = DeveloperPrivacyManager.getStatusMap(appCtx)
        val hasPerm = status["hasWriteSecureSettings"] == true
        val isBankSafe = status["isBankSafe"] == true
        val debugOnlyHidden = status["debugOnlyHidden"] == true
        val hotspotSafeHidden = status["hotspotSafeHidden"] == true
        val exposedCount = (status["exposedCount"] as? Int) ?: 0
        qsTile?.apply {
            state = if (hasPerm && (isBankSafe || debugOnlyHidden || hotspotSafeHidden)) {
                Tile.STATE_ACTIVE
            } else {
                Tile.STATE_INACTIVE
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                subtitle = when {
                    !hasPerm -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_setup,
                        "Grant once in app",
                    )
                    isBankSafe -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_safe,
                        "Hidden · Bank safe",
                    )
                    debugOnlyHidden -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_debug_only,
                        "Debugging hidden · Bank safe",
                    )
                    hotspotSafeHidden -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_keep_hotspot,
                        "USB Debug kept · Hotspot",
                    )
                    else -> appCtx.localizedString(
                        CommonR.string.bank_mode_tile_exposed,
                        "Exposed · %1\$d on",
                        exposedCount,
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
