package com.follow.clash.tether

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import com.follow.clash.BankGuardService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.HotspotTileService
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.intent
import com.follow.clash.common.localizedString
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Locale

class HotspotActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        val action = intent?.action ?: return
        val appCtx = context?.applicationContext ?: GlobalState.application
        when (action) {
            Components.ACTION_TOGGLE_HOTSPOT_BG -> {
                if (!ShizukuTetherManager.isActive() && VpnService.prepare(appCtx) != null) {
                    val quick = Components.quickActionActivity.intent.apply {
                        this.action = "${appCtx.packageName}${HotspotTileService.ACTION_SUFFIX}"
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

            Components.ACTION_BLOCK_HOTSPOT_CLIENT -> {
                val mac = intent.getStringExtra(Components.EXTRA_CLIENT_MAC).orEmpty().trim()
                val notifId = intent.getIntExtra(Components.EXTRA_NOTIFICATION_ID, 0)
                if (mac.isEmpty()) return
                val pendingResult = goAsync()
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
                        Handler(Looper.getMainLooper()).post {
                            Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                        }
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        runCatching { pendingResult.finish() }
                    }
                }
            }

            Components.ACTION_RESTORE_BANK_STEALTH,
            Components.ACTION_AUTO_RESTORE_BANK_STEALTH -> {
                val pendingResult = goAsync()
                GlobalState.launch(Dispatchers.IO) {
                    try {
                        val res = DeveloperPrivacyManager.setBankStealthMode(appCtx, hide = false)
                        val msg = (res["message"] as? String)?.takeIf { it.isNotBlank() }
                            ?: (res["error"] as? String).orEmpty()
                        if (msg.isNotEmpty()) {
                            withContext(Dispatchers.Main.immediate) {
                                Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                            }
                        }
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        runCatching { pendingResult.finish() }
                    }
                }
            }

            Components.ACTION_TOGGLE_BANK_BG -> {
                val pendingResult = goAsync()
                GlobalState.launch(Dispatchers.IO) {
                    try {
                        val res = DeveloperPrivacyManager.toggleBankStealth(appCtx)
                        val msg = (res["message"] as? String)?.takeIf { it.isNotBlank() }
                            ?: (res["error"] as? String).orEmpty()
                        if (msg.isNotEmpty()) {
                            withContext(Dispatchers.Main.immediate) {
                                Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                            }
                        }
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        runCatching { pendingResult.finish() }
                    }
                }
            }

            Components.ACTION_HIDE_BANK_STEALTH -> {
                val pendingResult = goAsync()
                GlobalState.launch(Dispatchers.IO) {
                    try {
                        if (!DeveloperPrivacyManager.hasWriteSecureSettings(appCtx)) {
                            DeveloperPrivacyManager.grantPermission(appCtx)
                        }
                        val targetMode =
                            if (DeveloperPrivacyManager.resolveStealthMode(appCtx) ==
                                DeveloperPrivacyManager.STEALTH_MODE_FULL
                            ) {
                                DeveloperPrivacyManager.STEALTH_MODE_FULL
                            } else {
                                DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
                            }
                        val res = DeveloperPrivacyManager.setBankStealthMode(
                            appCtx,
                            hide = true,
                            modeOverride = targetMode,
                        )
                        val msg = (res["message"] as? String)?.takeIf { it.isNotBlank() }
                            ?: (res["error"] as? String).orEmpty()
                        if (msg.isNotEmpty()) {
                            withContext(Dispatchers.Main.immediate) {
                                Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                            }
                        }
                        BankGuardService.cancelBankAlert(appCtx)
                        BankGuardService.sync(appCtx)
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        runCatching { pendingResult.finish() }
                    }
                }
            }

            Components.ACTION_HIDE_BANK_AND_REOPEN -> {
                val pkg = intent.getStringExtra(Components.EXTRA_BANK_PACKAGE)?.trim().orEmpty()
                val pendingResult = goAsync()
                GlobalState.launch(Dispatchers.IO) {
                    try {
                        if (!DeveloperPrivacyManager.hasWriteSecureSettings(appCtx)) {
                            DeveloperPrivacyManager.grantPermission(appCtx)
                        }
                        val res = if (pkg.isNotEmpty()) {
                            DeveloperPrivacyManager.launchBankAppWithStealth(appCtx, pkg)
                        } else {
                            DeveloperPrivacyManager.setBankStealthMode(
                                appCtx,
                                hide = true,
                                modeOverride = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
                            )
                        }
                        val msg = (res["message"] as? String)?.takeIf { it.isNotBlank() }
                            ?: (res["error"] as? String).orEmpty()
                        if (msg.isNotEmpty()) {
                            withContext(Dispatchers.Main.immediate) {
                                Toast.makeText(appCtx, msg, Toast.LENGTH_SHORT).show()
                            }
                        }
                        BankGuardService.cancelBankAlert(appCtx)
                        BankGuardService.sync(appCtx)
                        VpnWidgetController.refreshNow(appCtx)
                    } finally {
                        runCatching { pendingResult.finish() }
                    }
                }
            }
        }
    }
}
