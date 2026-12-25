package com.follow.clash.tether

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import com.follow.clash.HotspotTileService
import com.follow.clash.common.BroadcastLease
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.launch
import java.util.Locale

class HotspotActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        val action = intent?.action ?: return
        val appCtx = context?.applicationContext ?: GlobalState.application
        when (action) {
            Components.ACTION_TOGGLE_HOTSPOT_BG -> {
                val wasActive = ShizukuTetherManager.isAnyHotspotActive()
                if (shouldLaunchVpnConsentForToggle(wasActive, VpnService.prepare(appCtx) != null)) {
                    val quick = QuickActionAuth.attach(
                        appCtx,
                        Components.quickActionActivity.intent.apply {
                            this.action = "${appCtx.packageName}${HotspotTileService.ACTION_SUFFIX}"
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
                        },
                    )
                    val started = runCatching {
                        appCtx.startActivity(quick)
                        true
                    }.getOrDefault(false)
                    VpnWidgetController.refreshNow(appCtx)
                    if (!started) {
                        mainHandler.post {
                            Toast.makeText(
                                appCtx,
                                appCtx.localizedString(
                                    CommonR.string.tether_err_vpn_not_running,
                                    "VPN must be connected before starting hotspot sharing.",
                                ),
                                Toast.LENGTH_SHORT,
                            ).show()
                        }
                    }
                    return
                }
                val pendingResult = goAsync()
                val lease = BroadcastLease { runCatching { pendingResult.finish() } }
                val timeout = Runnable {
                    lease.release { GlobalState.log("HotspotActionReceiver timed out: $action") }
                }
                mainHandler.postDelayed(timeout, BROADCAST_TIMEOUT_MILLIS)
                GlobalState.launch {
                    try {
                        val outcome = ShizukuTetherManager.toggleFromTile(appCtx)
                        if (outcome == ShizukuTetherManager.TileToggleResult.START_FAILED ||
                            outcome == ShizukuTetherManager.TileToggleResult.OPEN_GUIDE
                        ) {
                            val err = ShizukuTetherManager.getLastError(appCtx)
                            if (shouldShowStartErrorToast(outcome, err)) {
                                mainHandler.post {
                                    Toast.makeText(appCtx, err, Toast.LENGTH_LONG).show()
                                }
                            }
                            if (outcome == ShizukuTetherManager.TileToggleResult.OPEN_GUIDE) {
                                runCatching {
                                    val launch = appCtx.packageManager.getLaunchIntentForPackage(appCtx.packageName)
                                        ?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                                    if (launch != null) appCtx.startActivity(launch)
                                }
                            }
                        }
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        mainHandler.removeCallbacks(timeout)
                        lease.release()
                    }
                }
            }

            Components.ACTION_BLOCK_HOTSPOT_CLIENT -> {
                val mac = intent.getStringExtra(Components.EXTRA_CLIENT_MAC).orEmpty().trim()
                val notifId = intent.getIntExtra(Components.EXTRA_NOTIFICATION_ID, 0)
                if (mac.isEmpty()) return
                val pendingResult = goAsync()
                val lease = BroadcastLease { runCatching { pendingResult.finish() } }
                val timeout = Runnable {
                    lease.release { GlobalState.log("HotspotActionReceiver timed out: $action") }
                }
                mainHandler.postDelayed(timeout, BROADCAST_TIMEOUT_MILLIS)
                GlobalState.launch {
                    try {
                        ShizukuTetherManager.setClientBlocked(
                            appCtx,
                            mac = mac,
                            blocked = true,
                            resetTodayQuota = false,
                        )
                        if (notifId != 0) {
                            runCatching {
                                appCtx.getSystemService(NotificationManager::class.java)?.cancel(notifId)
                            }
                        }
                        val msg = appCtx.localizedString(
                            CommonR.string.tether_client_blocked_toast,
                            "Blocked %1\$s from hotspot",
                            mac.uppercase(Locale.ROOT),
                        )
                        mainHandler.post {
                            Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                        }
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        mainHandler.removeCallbacks(timeout)
                        lease.release()
                    }
                }
            }
        }
    }

    internal companion object {
        const val BROADCAST_TIMEOUT_MILLIS = 8_500L
        val mainHandler: Handler by lazy { Handler(Looper.getMainLooper()) }

        internal fun shouldLaunchVpnConsentForToggle(
            wasHotspotActive: Boolean,
            vpnConsentRequired: Boolean,
        ): Boolean = !wasHotspotActive && vpnConsentRequired

        internal fun shouldShowStartErrorToast(
            outcome: ShizukuTetherManager.TileToggleResult,
            lastError: String,
        ): Boolean = (outcome == ShizukuTetherManager.TileToggleResult.START_FAILED ||
            outcome == ShizukuTetherManager.TileToggleResult.OPEN_GUIDE) && lastError.isNotBlank()
    }
}
