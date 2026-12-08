package com.follow.clash

import android.app.Application
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import com.follow.clash.common.GlobalState
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController

class FlClashApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        AutoVpnController.start(this)
        VpnWidgetController.start(this)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            OemCompatHelper.isBatteryUnrestricted(this)
        ) {
            BankGuardService.sync(this)
        }
        ShizukuTetherManager.reconcileOnAppLaunchAsync(this)
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        VpnWidgetController.refreshNow(this)
    }
}
