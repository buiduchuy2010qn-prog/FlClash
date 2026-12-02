package com.follow.clash.adbpair

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.RemoteInput

class AdbPairInputReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_STOP -> AdbPairingService.stop(context)
            ACTION_SUBMIT_CODE -> {
                val results = RemoteInput.getResultsFromIntent(intent) ?: return
                val code = results.getCharSequence(KEY_PAIR_CODE)?.toString()?.trim().orEmpty()
                val extraHost = intent.getStringExtra(EXTRA_HOST)?.takeIf { it.isNotBlank() }
                val extraPort = intent.getIntExtra(EXTRA_PORT, -1)
                AdbPairingService.submitCode(context, code, extraHost, extraPort)
            }
        }
    }

    companion object {
        const val ACTION_SUBMIT_CODE = "com.follow.clash.adbpair.SUBMIT_CODE"
        const val ACTION_STOP = "com.follow.clash.adbpair.STOP"
        const val KEY_PAIR_CODE = "key_adb_pair_code"
        const val EXTRA_HOST = "extra_host"
        const val EXTRA_PORT = "extra_port"
    }
}
