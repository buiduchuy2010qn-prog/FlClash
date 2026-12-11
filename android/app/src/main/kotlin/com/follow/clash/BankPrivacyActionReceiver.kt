package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class BankPrivacyActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        val app = context?.applicationContext ?: return
        val action = intent?.action ?: return
        if (action !in SUPPORTED_ACTIONS) return
        val pendingResult = goAsync()
        GlobalState.launch(Dispatchers.IO) {
            try {
                val result = when (action) {
                    Components.ACTION_HIDE_BANK_PRIVACY -> {
                        if (!DeveloperPrivacyManager.hasWriteSecureSettings(app)) {
                            DeveloperPrivacyManager.grantPermission(app)
                        }
                        val targetMode =
                            if (DeveloperPrivacyManager.resolveStealthMode(app) ==
                                DeveloperPrivacyManager.STEALTH_MODE_FULL
                            ) {
                                DeveloperPrivacyManager.STEALTH_MODE_FULL
                            } else {
                                DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY
                            }
                        val hideRes = DeveloperPrivacyManager.setBankStealthMode(
                            app,
                            hide = true,
                            modeOverride = targetMode,
                        )
                        BankGuardService.cancelBankAlert(app)
                        BankGuardService.sync(app)
                        hideRes
                    }
                    Components.ACTION_RESTORE_BANK_PRIVACY,
                    Components.ACTION_AUTO_RESTORE_BANK_PRIVACY ->
                        DeveloperPrivacyManager.setBankStealthMode(app, hide = false)
                    Components.ACTION_TOGGLE_BANK_PRIVACY ->
                        DeveloperPrivacyManager.toggleBankStealth(app)
                    else -> null
                }
                val toastText = (result?.get("message") as? String)?.takeIf { it.isNotBlank() }
                    ?: (result?.get("error") as? String)?.takeIf { it.isNotBlank() }
                if (toastText != null) {
                    GlobalState.application.showToast(toastText)
                }
                VpnWidgetController.refreshNow(app)
            } catch (error: Exception) {
                GlobalState.log("BankPrivacyActionReceiver failed: $error")
            } finally {
                runCatching { pendingResult.finish() }
            }
        }
    }

    private companion object {
        val SUPPORTED_ACTIONS = setOf(
            Components.ACTION_HIDE_BANK_PRIVACY,
            Components.ACTION_RESTORE_BANK_PRIVACY,
            Components.ACTION_AUTO_RESTORE_BANK_PRIVACY,
            Components.ACTION_TOGGLE_BANK_PRIVACY,
        )
    }
}
