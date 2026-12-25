package com.follow.clash

import android.app.Application
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.TetherLifecycleListener
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

class FlClashApplication : Application() {
    private val tetherLifecycleMutex = Mutex()

    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        ServiceRuntimeHooks.tetherListener = object : TetherLifecycleListener {
            override fun onVpnStarted(context: Context) {
                val appCtx = context.applicationContext
                BankGuardService.sync(appCtx)
                GlobalState.launch(Dispatchers.IO) {
                    tetherLifecycleMutex.withLock {
                        if (!ServiceState.isVpnRunning || com.follow.clash.service.VpnService.isStandbyActive) {
                            return@withLock
                        }
                        if (ShizukuTetherManager.isSessionActiveFlag(appCtx)) {
                            ShizukuTetherManager.resumeOrHealAfterVpnStart(appCtx)
                        } else if (
                            (ShizukuTetherManager.isAutoShareOnVpn(appCtx) ||
                                ShizukuTetherManager.shouldRestoreSession(appCtx)) &&
                            !ShizukuTetherManager.isActive() &&
                            !RootHotspotManager.isActive &&
                            !RootHotspotManager.isPendingRestartRestore
                        ) {
                            ShizukuTetherManager.start(appCtx, vpnRunning = true)
                        }
                        RootHotspotManager.restoreAfterVpnRestartIfNeeded(appCtx)
                    }
                }
            }

            override fun onVpnRestarting(context: Context) {
                val appCtx = context.applicationContext
                ShizukuTetherManager.prepareForVpnRestart()
                ShizukuTetherManager.stopForVpnRestart(appCtx)
                RootHotspotManager.prepareForVpnRestart(appCtx)
            }

            override fun onVpnStopped(context: Context) {
                val appCtx = context.applicationContext
                GlobalState.launch(Dispatchers.IO) {
                    tetherLifecycleMutex.withLock {
                        if (ServiceState.isVpnRunning) return@withLock
                        if (ShizukuTetherManager.isInVpnRestartGrace()) {
                            ShizukuTetherManager.stopForVpnRestart(appCtx)
                        } else {
                            ShizukuTetherManager.stopIfActive(appCtx)
                        }
                        RootHotspotManager.disableIfActive(appCtx)
                    }
                }
            }

            override fun onVpnRevoked(context: Context) {
                val appCtx = context.applicationContext
                GlobalState.launch(Dispatchers.IO) {
                    tetherLifecycleMutex.withLock {
                        ShizukuTetherManager.stopForVpnLoss(appCtx)
                        RootHotspotManager.clearPendingRestartRestore()
                        RootHotspotManager.disableIfActive(appCtx)
                    }
                }
            }

            override fun isHotspotActive(): Boolean =
                ShizukuTetherManager.isActive() || RootHotspotManager.isActive
        }
        UsageCollector.launch()
        VpnWidgetController.launch()
        AutoVpnController.launch()
        BankGuardService.sync(this)
        ShizukuTetherManager.reconcileOnAppLaunchAsync(this)
        RootHotspotManager.reconcileOnAppLaunchAsync(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            com.follow.clash.tether.AdbTetherLauncher.registerWifiReconnectObserver(this)
            if (com.follow.clash.adbpair.AdbPairClient.isPaired(this) &&
                !DeveloperPrivacyManager.isBankPrivacyActive(this)
            ) {
                com.follow.clash.tether.AdbTetherLauncher.ensureDaemonWarmAsync(this)
            }
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        VpnWidgetController.refreshNow(this)
    }
}
