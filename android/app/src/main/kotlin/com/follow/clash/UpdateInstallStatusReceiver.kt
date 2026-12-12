package com.follow.clash

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.follow.clash.plugins.AppPackageInstaller

class UpdateInstallStatusReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent == null) {
            return
        }
        AppPackageInstaller.dispatchInstallStatus(intent)
    }
}
