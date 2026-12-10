package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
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
                    Components.ACTION_HIDE_BANK_PRIVACY ->
                        DeveloperPrivacyManager.enableBankPrivacy(app)
                    Components.ACTION_RESTORE_BANK_PRIVACY ->
                        DeveloperPrivacyManager.disableBankPrivacy(app)
                    Components.ACTION_TOGGLE_BANK_PRIVACY ->
                        DeveloperPrivacyManager.toggleBankPrivacy(app)
                    else -> null
                }
                val toastText = (result?.get("message") as? String)?.takeIf { it.isNotBlank() }
                    ?: (result?.get("error") as? String)?.takeIf { it.isNotBlank() }
                if (toastText != null) {
                    GlobalState.application.showToast(toastText)
                }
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
            Components.ACTION_TOGGLE_BANK_PRIVACY,
        )
    }
}
