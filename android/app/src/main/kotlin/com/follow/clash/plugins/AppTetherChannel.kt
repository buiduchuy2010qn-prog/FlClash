package com.follow.clash.plugins

import android.content.Context
import com.follow.clash.AutoVpnController
import com.follow.clash.HotspotTileService
import com.follow.clash.RootHotspotManager
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.service.VpnService
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.HotspotAutomationConfig
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.tether.ShizukuTetherPrefs
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Handles MethodChannel actions for the VPN Wi-Fi Hotspot / Tether engine
 * (Shizuku / Wireless ADB / Root) and LAN gateway/tethering utilities.
 */
internal class AppTetherChannel(
    private val application: Context,
    private val systemActions: AppSystemActions,
    private val reply: (Result, suspend () -> Any?) -> Unit,
    private val onMainThread: (() -> Unit) -> Unit,
    private val hotspotOps: HotspotOps = DefaultHotspotOps,
) {
    internal interface HotspotOps {
        fun prepareShizukuForVpnRestart()
        fun prepareRootForVpnRestart(context: Context)
        fun isShizukuActive(): Boolean
        fun stopShizuku(context: Context)
        fun isStandbyActive(): Boolean
        suspend fun resumeFromStandby(): Boolean
        fun notifyManualVpnAction() = Unit
        fun beginRootEnableTransition() = Unit
        fun endRootEnableTransition() = Unit
        fun enableRootHotspot(context: Context): Boolean
        fun disableRootHotspot(context: Context): Boolean
        fun isRootHotspotActive(): Boolean
    }

    private object DefaultHotspotOps : HotspotOps {
        override fun prepareShizukuForVpnRestart() = ShizukuTetherManager.prepareForVpnRestart()
        override fun prepareRootForVpnRestart(context: Context) = RootHotspotManager.prepareForVpnRestart(context)
        override fun isShizukuActive(): Boolean = ShizukuTetherManager.isActive()
        override fun stopShizuku(context: Context) {
            ShizukuTetherManager.stop(context)
        }
        override fun isStandbyActive(): Boolean = VpnService.isStandbyActive
        override suspend fun resumeFromStandby(): Boolean = ServiceState.resumeFromStandby()
        override fun notifyManualVpnAction() = AutoVpnController.notifyManualAction()
        override fun beginRootEnableTransition() = RootHotspotManager.beginEnableTransition()
        override fun endRootEnableTransition() = RootHotspotManager.endEnableTransition()
        override fun enableRootHotspot(context: Context): Boolean = RootHotspotManager.enable(context)
        override fun disableRootHotspot(context: Context): Boolean = RootHotspotManager.disable(context)
        override fun isRootHotspotActive(): Boolean = RootHotspotManager.isActive
    }
    fun handle(call: MethodCall, result: Result): Boolean {
        when (call.method) {
            "getShizukuTetherStatus" -> reply(result) {
                ShizukuTetherManager.getStatus(application)
            }

            "requestShizukuPermission" -> reply(result) {
                suspendCancellableCoroutine { cont ->
                    ShizukuTetherManager.requestPermission { granted ->
                        if (cont.isActive) cont.resume(granted)
                    }
                }
            }

            "requestTetherRootAccess" -> reply(result) {
                RootTetherLauncher.checkRootAccess(application, prompt = true)
            }

            "setPreferredShareMode" -> reply(result) {
                val mode = call.argument<String>("mode").orEmpty()
                val committed = ShizukuTetherPrefs.writePreferredShareModeSync(application, mode)
                if (committed) {
                    HotspotTileService.requestSync(application)
                }
                committed
            }

            "isVpnReadyForTether" -> reply(result) {
                ShizukuTetherManager.isVpnReadyForTether()
            }

            "openShizukuApp" -> onMainThread {
                result.success(ShizukuTetherManager.openShizukuApp(application))
            }

            "startShizukuTether" -> reply(result) {
                val includeUsb = call.argument<Boolean>("includeUsb")
                    ?: ShizukuTetherManager.isIncludeUsb(application)
                ShizukuTetherManager.startWithAutoVpn(application, includeUsb)
            }

            "stopShizukuTether" -> reply(result) {
                ShizukuTetherManager.stop(application)
            }

            "setWaitHotspotMode" -> reply(result) {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val mode = call.argument<String>("mode").orEmpty()
                com.follow.clash.tether.HotspotAutoHookController.setWaitMode(application, enabled, mode)
            }

            "startSystemHotspotNow" -> reply(result) {
                com.follow.clash.tether.HotspotAutoHookController.startSystemHotspotNow(application)
            }

            "setAdbTcpMode" -> reply(result) {
                val enabled = call.argument<Boolean>("enabled") ?: true
                AdbPairClient.setTcpMode(application, enabled)
                call.argument<Number>("port")?.toInt()?.let { port ->
                    AdbPairClient.setTcpPort(application, port)
                }
                AdbTetherLauncher.resetWarmCooldown()
                ShizukuTetherManager.getStatus(application)
            }

            "syncAutoShareOnVpn" -> reply(result) {
                call.argument<Boolean>("autoShareOnVpn")?.let {
                    ShizukuTetherManager.setAutoShareOnVpn(application, it)
                }
                call.argument<Boolean>("includeUsb")?.let {
                    ShizukuTetherManager.setIncludeUsb(application, it)
                }
                HotspotTileService.requestSync(application)
                ShizukuTetherManager.getStatus(application)
            }

            "setTetherStrictKillSwitch" -> reply(result) {
                val enabled = call.argument<Boolean>("enabled") ?: false
                ShizukuTetherManager.setStrictKillSwitch(application, enabled)
                ShizukuTetherManager.getStatus(application)
            }

            "prepareHotspotForVpnRestart" -> {
                hotspotOps.prepareShizukuForVpnRestart()
                hotspotOps.prepareRootForVpnRestart(application)
                result.success(true)
            }

            "setHotspotClientLimit" -> reply(result) {
                ShizukuTetherManager.setClientLimit(
                    context = application,
                    mac = call.argument<String>("mac").orEmpty(),
                    timeLimitMinutes = call.argument<Number>("timeLimitMinutes")?.toInt() ?: 0,
                    dataLimitMb = call.argument<Number>("dataLimitMb")?.toInt() ?: 0,
                    nickname = call.argument<String>("nickname"),
                )
            }

            "setHotspotClientBlocked" -> reply(result) {
                ShizukuTetherManager.setClientBlocked(
                    context = application,
                    mac = call.argument<String>("mac").orEmpty(),
                    blocked = call.argument<Boolean>("blocked") ?: false,
                    resetTodayQuota = call.argument<Boolean>("resetTodayQuota") ?: false,
                )
            }

            "clearHotspotClientHistory" -> reply(result) {
                ShizukuTetherManager.clearClientHistory(
                    context = application,
                    dayKey = call.argument<String>("dayKey"),
                )
            }

            "setHotspotAutomationConfig" -> reply(result) {
                val cfg = HotspotAutomationConfig(
                    notifyNewClient = call.argument<Boolean>("notifyNewClient") ?: true,
                    guestTimeLimitMinutes = call.argument<Number>("guestTimeLimitMinutes")?.toInt() ?: 0,
                    guestDataLimitMb = call.argument<Number>("guestDataLimitMb")?.toInt() ?: 0,
                    warnAt80Percent = call.argument<Boolean>("warnAt80Percent") ?: true,
                    batteryGuardPercent = call.argument<Number>("batteryGuardPercent")?.toInt() ?: 0,
                    sleepTimerEndMs = call.argument<Number>("sleepTimerEndMs")?.toLong() ?: 0L,
                    idleAutoStopMinutes = call.argument<Number>("idleAutoStopMinutes")?.toInt() ?: 0,
                )
                ShizukuTetherManager.setAutomationConfig(application, cfg)
            }

            "getSoftApConfig" -> reply(result) {
                ShizukuTetherManager.getSoftApConfig(application)
            }

            "updateSoftApConfig" -> reply(result) {
                ShizukuTetherManager.updateSoftApConfig(
                    context = application,
                    ssid = call.argument<String>("ssid").orEmpty(),
                    passphrase = call.argument<String>("passphrase").orEmpty(),
                    hidden = call.argument<Boolean>("hidden") ?: false,
                    band = call.argument<Number>("band")?.toInt() ?: -1,
                    securityType = call.argument<Number>("securityType")?.toInt() ?: -1,
                    wifi6Mode = call.argument<Boolean>("wifi6Enabled")?.let { if (it) 1 else 0 } ?: -1,
                )
            }

            "runAdbDiagnostic" -> reply(result) {
                ShizukuTetherManager.runAdbDiagnostic(application)
            }

            "exportHotspotState" -> reply(result) {
                ShizukuTetherManager.exportHotspotState(application)
            }

            "importHotspotState" -> reply(result) {
                ShizukuTetherManager.importHotspotState(
                    context = application,
                    raw = call.argument<String>("raw").orEmpty(),
                )
            }

            "resetCellularIp" -> reply(result) {
                ShizukuTetherManager.resetCellularIp(
                    context = application,
                    airplaneMode = call.argument<Boolean>("airplaneMode") ?: true,
                    holdMs = call.argument<Number>("holdMs")?.toInt() ?: 3200,
                )
            }

            "startIpHunter" -> reply(result) {
                com.follow.clash.tether.CellularIpHunter.start(
                    context = application,
                    prefixesRaw = call.argument<String>("prefixes").orEmpty(),
                    maxRounds = call.argument<Number>("maxRounds")?.toInt()
                        ?: com.follow.clash.tether.CellularIpHunter.DEFAULT_MAX_ROUNDS,
                    useRootRadioRestart = call.argument<Boolean>("useRootRadioRestart") ?: false,
                    airplaneMode = call.argument<Boolean>("airplaneMode") ?: false,
                    fallbackReset = { airplane, holdMs ->
                        ShizukuTetherManager.resetCellularIp(
                            context = application,
                            airplaneMode = airplane,
                            holdMs = holdMs,
                        )
                    },
                )
            }

            "stopIpHunter" -> reply(result) {
                com.follow.clash.tether.CellularIpHunter.stop(application)
            }

            "getIpHunterStatus" -> reply(result) {
                com.follow.clash.tether.CellularIpHunter.status(application)
            }

            "openTetheringSettings" -> onMainThread {
                result.success(systemActions.openTetheringSettings())
            }

            "getHotspotLanGatewayIp" -> reply(result) {
                systemActions.getHotspotLanGatewayIp()
            }

            "setRootHotspotShare" -> reply(result) {
                if (call.argument<Boolean>("enabled") == true) {
                    hotspotOps.beginRootEnableTransition()
                    try {
                        if (hotspotOps.isShizukuActive()) {
                            hotspotOps.stopShizuku(application)
                        }
                        if (hotspotOps.isStandbyActive()) {
                            hotspotOps.notifyManualVpnAction()
                            hotspotOps.resumeFromStandby()
                            if (hotspotOps.isStandbyActive()) {
                                return@reply false
                            }
                        }
                        hotspotOps.enableRootHotspot(application)
                    } finally {
                        hotspotOps.endRootEnableTransition()
                    }
                } else {
                    hotspotOps.disableRootHotspot(application)
                    false
                }
            }

            "isRootHotspotActive", "getRootHotspotStatus" -> {
                result.success(hotspotOps.isRootHotspotActive())
            }

            else -> return false
        }
        return true
    }
}
