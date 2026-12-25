package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.os.UserManager
import com.follow.clash.common.BroadcastLease
import com.follow.clash.common.GlobalState
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        val ctx = context?.applicationContext ?: return
        val action = intent?.action ?: return
        if (action !in SUPPORTED_ACTIONS) return
        val userManager = ctx.getSystemService(UserManager::class.java)
        if (userManager != null && !userManager.isUserUnlocked) {
            return
        }
        val pendingResult = goAsync()
        val lease = BroadcastLease { runCatching { pendingResult.finish() } }
        val timeout = Runnable {
            lease.release { GlobalState.log("BootReceiver timed out: $action") }
        }
        mainHandler.postDelayed(timeout, BROADCAST_TIMEOUT_MILLIS)
        GlobalState.launch {
            try {
                runCatching { DeveloperPrivacyManager.handleDeviceBoot(ctx) }
                    .onFailure { GlobalState.log("BootReceiver bank recovery failed: $it") }
                runCatching { com.follow.clash.tether.HotspotAutoHookController.onAppLaunch(ctx) }
                    .onFailure { GlobalState.log("BootReceiver hotspot auto-hook restore failed: $it") }
                if (!com.follow.clash.tether.ShizukuTetherManager.isActive()) {
                    runCatching { com.follow.clash.tether.TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(ctx) }
                }
                if (action != Intent.ACTION_MY_PACKAGE_REPLACED &&
                    AutoVpnController.shouldStartOnBoot(ctx) &&
                    VpnService.prepare(ctx) == null
                ) {
                    delay(BOOT_START_DELAY_MS)
                    if (AutoVpnController.shouldStartOnBoot(ctx) &&
                        VpnService.prepare(ctx) == null &&
                        !ServiceState.isRunRequested
                    ) {
                        ServiceState.handleStartAction()
                    }
                }
            } catch (error: Exception) {
                GlobalState.log("BootReceiver failed: $error")
            } finally {
                mainHandler.removeCallbacks(timeout)
                lease.release()
            }
        }
    }

    private companion object {
        const val BOOT_START_DELAY_MS = 3_000L
        const val BROADCAST_TIMEOUT_MILLIS = 8_500L
        val mainHandler = Handler(Looper.getMainLooper())
        val SUPPORTED_ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
        )
    }
}
