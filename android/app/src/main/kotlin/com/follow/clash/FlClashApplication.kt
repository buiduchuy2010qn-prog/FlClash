package com.follow.clash

import android.app.Application
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.TetherLifecycleListener
import com.follow.clash.tether.HotspotAutoHookController
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.tether.ShizukuTetherPrefs
import com.follow.clash.widget.VpnWidgetController
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

internal enum class VpnStartTetherAction {
    NONE,
    RESUME_OR_HEAL_SHIZUKU,
    AUTO_START_SHIZUKU,
    RESTORE_ROOT,
}

internal fun decideVpnStartTetherAction(
    vpnRunning: Boolean,
    standbyActive: Boolean,
    rootEnableInProgress: Boolean,
    shizukuSessionActive: Boolean,
    shizukuActive: Boolean,
    autoShareOnVpn: Boolean,
    shouldRestoreShizuku: Boolean,
    rootActive: Boolean,
    rootPendingRestartRestore: Boolean,
    waitPausedByBank: Boolean = false,
    bankPrivacyActive: Boolean = false,
    preferredShareMode: String = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
    hasRoot: Boolean = false,
): VpnStartTetherAction {
    val bankActive = !hasRoot && (waitPausedByBank || bankPrivacyActive)
    if (!vpnRunning || standbyActive || rootEnableInProgress) {
        return VpnStartTetherAction.NONE
    }
    if (preferredShareMode == ShizukuTetherPrefs.MODE_PROXY_LAN) {
        return VpnStartTetherAction.NONE
    }
    if (!bankActive && shizukuSessionActive && preferredShareMode != ShizukuTetherPrefs.MODE_ROOT_IPTABLES) {
        return VpnStartTetherAction.RESUME_OR_HEAL_SHIZUKU
    }
    if (rootPendingRestartRestore || rootActive) {
        return VpnStartTetherAction.RESTORE_ROOT
    }
    if (!bankActive &&
        preferredShareMode == ShizukuTetherPrefs.MODE_AUTO_TESTTUN &&
        (autoShareOnVpn || shouldRestoreShizuku) &&
        !shizukuActive
    ) {
        return VpnStartTetherAction.AUTO_START_SHIZUKU
    }
    return VpnStartTetherAction.NONE
}

class FlClashApplication : Application() {
    private val tetherLifecycleMutex = Mutex()

    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        ServiceRuntimeHooks.isBankPrivacyActiveProvider = {
            DeveloperPrivacyManager.isBankPrivacyActive(this)
        }
        ServiceRuntimeHooks.hasSuBinaryProvider = {
            RootHotspotManager.hasSuBinary()
        }
        ServiceRuntimeHooks.tetherListener = object : TetherLifecycleListener {
            override fun onVpnStarted(context: Context) {
                val appCtx = context.applicationContext
                BankGuardService.sync(appCtx)
                GlobalState.launch(Dispatchers.IO) {
                    tetherLifecycleMutex.withLock {
                        if (!ServiceState.isVpnRunning || com.follow.clash.service.VpnService.isStandbyActive) {
                            return@withLock
                        }
                        val waitMode = HotspotAutoHookController.getMode(appCtx)
                        val waitPausedByBank = HotspotAutoHookController.isPausedByBankPrivacy(appCtx)
                        val bankPrivacyBlocking = DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(appCtx)
                        val bankTriggered = waitPausedByBank || bankPrivacyBlocking
                        val hasRoot = bankTriggered &&
                            com.follow.clash.tether.RootTetherLauncher.checkRootAccessIfGrantedBefore(appCtx)
                        val bankActive = bankTriggered && !hasRoot
                        if (HotspotAutoHookController.isArmed(appCtx)) {
                            if (waitMode == HotspotAutoHookController.MODE_ROOT_IPTABLES || !bankActive) {
                                HotspotAutoHookController.onVpnStarted(appCtx)
                            }
                            return@withLock
                        }
                        when (
                            decideVpnStartTetherAction(
                                vpnRunning = ServiceState.isVpnRunning,
                                standbyActive = com.follow.clash.service.VpnService.isStandbyActive,
                                rootEnableInProgress = RootHotspotManager.isEnableInProgress,
                                shizukuSessionActive = ShizukuTetherManager.isSessionActiveFlag(appCtx),
                                shizukuActive = ShizukuTetherManager.isActive(),
                                autoShareOnVpn = ShizukuTetherManager.isAutoShareOnVpn(appCtx),
                                shouldRestoreShizuku = ShizukuTetherManager.shouldRestoreSession(appCtx),
                                rootActive = RootHotspotManager.isActive,
                                rootPendingRestartRestore = RootHotspotManager.isPendingRestartRestore,
                                waitPausedByBank = waitPausedByBank,
                                bankPrivacyActive = bankPrivacyBlocking,
                                preferredShareMode = ShizukuTetherPrefs.readPreferredShareMode(appCtx),
                                hasRoot = hasRoot,
                            )
                        ) {
                            VpnStartTetherAction.RESUME_OR_HEAL_SHIZUKU ->
                                ShizukuTetherManager.resumeOrHealAfterVpnStart(appCtx)
                            VpnStartTetherAction.AUTO_START_SHIZUKU ->
                                ShizukuTetherManager.start(appCtx, vpnRunning = true)
                            VpnStartTetherAction.RESTORE_ROOT ->
                                RootHotspotManager.restoreAfterVpnRestartIfNeeded(appCtx)
                            VpnStartTetherAction.NONE -> Unit
                        }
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
                        if (HotspotAutoHookController.isArmed(appCtx)) {
                            HotspotAutoHookController.onVpnStopped(appCtx)
                            return@withLock
                        }
                        if (ShizukuTetherManager.isInVpnRestartGrace()) {
                            ShizukuTetherManager.stopForVpnRestart(appCtx)
                        } else {
                            ShizukuTetherManager.stopIfActive(appCtx)
                        }
                        if (RootHotspotManager.isPendingRestartRestore) {
                            RootHotspotManager.disableKeepPendingRestore(appCtx)
                        } else {
                            RootHotspotManager.disableIfActive(appCtx)
                        }
                    }
                }
            }

            override fun onVpnRevoked(context: Context) {
                val appCtx = context.applicationContext
                GlobalState.launch(Dispatchers.IO) {
                    tetherLifecycleMutex.withLock {
                        if (HotspotAutoHookController.isArmed(appCtx)) {
                            HotspotAutoHookController.onVpnRevoked(appCtx)
                            return@withLock
                        }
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
        com.follow.clash.tether.RootTetherLauncher.refreshRootConfirmedOnLaunchAsync(this)
        HotspotAutoHookController.onAppLaunch(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            com.follow.clash.tether.AdbTetherLauncher.registerWifiReconnectObserver(this)
            if (ShizukuTetherPrefs.readPreferredShareMode(this) == ShizukuTetherPrefs.MODE_AUTO_TESTTUN &&
                com.follow.clash.adbpair.AdbPairClient.isPaired(this) &&
                !DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(this)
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
