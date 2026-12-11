package com.follow.clash

import android.app.Application
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class FlClashApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        UsageCollector.launch()
        VpnWidgetController.start(this)
        AutoVpnController.launch()
        ServiceRuntimeHooks.onVpnStateChanged = { appCtx, vpnRunning ->
            if (vpnRunning) {
                if (ShizukuTetherManager.isSessionActiveFlag(appCtx)) {
                    ShizukuTetherManager.resumeOrHealAfterVpnStart(appCtx)
                } else if (
                    (ShizukuTetherManager.isAutoShareOnVpn(appCtx) ||
                        ShizukuTetherManager.shouldRestoreSession(appCtx)) &&
                    !ShizukuTetherManager.isActive()
                ) {
                    GlobalState.launch(Dispatchers.IO) {
                        ShizukuTetherManager.start(appCtx, vpnRunning = true)
                    }
                }
            } else {
                if (ShizukuTetherManager.isInVpnRestartGrace()) {
                    ShizukuTetherManager.stopForVpnRestart(appCtx)
                } else {
                    ShizukuTetherManager.onVpnDisconnected(appCtx)
                }
                GlobalState.launch(Dispatchers.IO) {
                    RootHotspotManager.disableIfActive(appCtx)
                }
            }
        }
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
