package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.follow.clash.common.GlobalState
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class UpdateCleanupReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) {
            return
        }
        val appCtx = context.applicationContext
        val pending = goAsync()
        GlobalState.launch(Dispatchers.IO) {
            try {
                val freed = UpdateStorageCleaner.clean(appCtx)
                if (freed > 0L) {
                    UpdateStorageCleaner.recordCleanedBytes(appCtx, freed)
                }
            } catch (error: Throwable) {
                GlobalState.log("UpdateCleanupReceiver failed: $error")
            } finally {
                runCatching { pending.finish() }
            }
        }
    }
}
