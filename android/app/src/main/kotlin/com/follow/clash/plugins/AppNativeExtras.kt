package com.follow.clash.plugins

import android.content.Context
import com.follow.clash.BankGuardService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.RootHotspotManager
import com.follow.clash.ServiceState
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPairingService
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.carrier.CarrierPlanProbe
import com.follow.clash.common.postAlertNotification
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.HotspotClientStore
import com.follow.clash.tether.ShizukuTetherManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.net.Inet4Address
import java.net.NetworkInterface
import kotlin.coroutines.resume

internal class AppNativeExtras(
    private val application: Context,
    private val requestNotificationPermission: ((Boolean) -> Unit) -> Unit,
    private val reply: (Result, suspend () -> Any?) -> Unit,
    private val onMainThread: (() -> Unit) -> Unit,
) {
    fun handle(call: MethodCall, result: Result): Boolean {
        when (call.method) {
            "probeCarrierPlans" -> reply(result) {
                CarrierPlanProbe.probe(application)
            }

            "probeCustomCarrierHost" -> reply(result) {
                CarrierPlanProbe.probeCustomHost(
                    application,
                    call.argument<String>("host").orEmpty(),
                )
            }

            "getOemCompatInfo", "getOemCompatStatus" -> reply(result) {
                OemCompatHelper.getDeviceCompatStatus(application)
            }

            "openOemBackgroundSettings" -> onMainThread {
                result.success(OemCompatHelper.openOemBackgroundSettings(application))
            }

            "openAccessibilitySettings" -> onMainThread {
                result.success(OemCompatHelper.openAccessibilitySettings(application))
            }

            "openUsageAccessSettings" -> onMainThread {
                result.success(OemCompatHelper.openUsageAccessSettings(application))
            }

            "setRootHotspotShare" -> reply(result) {
                if (call.argument<Boolean>("enabled") == true) {
                    RootHotspotManager.enable(application)
                } else {
                    RootHotspotManager.disable(application)
                    false
                }
            }

            "isRootHotspotActive", "getRootHotspotStatus" -> {
                result.success(RootHotspotManager.isActive)
            }

            "showAlertNotification" -> {
                val id = call.argument<Number>("id")?.toInt() ?: 2100
                val title = call.argument<String>("title").orEmpty()
                val body = call.argument<String>("body").orEmpty()
                result.success(
                    if (title.isNotEmpty() || body.isNotEmpty()) {
                        application.postAlertNotification(id, title, body)
                    } else {
                        false
                    },
                )
            }

            "getShizukuTetherStatus" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.getStatus(application)
                }
            }

            "requestShizukuPermission" -> reply(result) {
                suspendCancellableCoroutine { cont ->
                    ShizukuTetherManager.requestPermission { granted ->
                        if (cont.isActive) cont.resume(granted)
                    }
                }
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
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.stop(application)
                }
            }

            "setAdbTcpMode" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    AdbPairClient.setTcpMode(application, enabled)
                    call.argument<Number>("port")?.toInt()?.let { port ->
                        AdbPairClient.setTcpPort(application, port)
                    }
                    AdbTetherLauncher.resetWarmCooldown()
                    ShizukuTetherManager.getStatus(application)
                }
            }

            "syncAutoShareOnVpn" -> reply(result) {
                withContext(Dispatchers.IO) {
                    call.argument<Boolean>("autoShareOnVpn")?.let {
                        ShizukuTetherManager.setAutoShareOnVpn(application, it)
                    }
                    call.argument<Boolean>("includeUsb")?.let {
                        ShizukuTetherManager.setIncludeUsb(application, it)
                    }
                    ShizukuTetherManager.getStatus(application)
                }
            }

            "setTetherStrictKillSwitch" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    ShizukuTetherManager.setStrictKillSwitch(application, enabled)
                    ShizukuTetherManager.getStatus(application)
                }
            }

            "prepareHotspotForVpnRestart" -> {
                ShizukuTetherManager.prepareForVpnRestart()
                result.success(true)
            }

            "setHotspotClientLimit" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val mac = call.argument<String>("mac").orEmpty()
                    val timeLimitMinutes = call.argument<Number>("timeLimitMinutes")?.toInt() ?: 0
                    val dataLimitMb = call.argument<Number>("dataLimitMb")?.toInt() ?: 0
                    val nickname = call.argument<String>("nickname")
                    ShizukuTetherManager.setClientLimit(
                        application,
                        mac = mac,
                        timeLimitMinutes = timeLimitMinutes,
                        dataLimitMb = dataLimitMb,
                        nickname = nickname,
                    )
                }
            }

            "setHotspotClientBlocked" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val mac = call.argument<String>("mac").orEmpty()
                    val blocked = call.argument<Boolean>("blocked") ?: false
                    val resetTodayQuota = call.argument<Boolean>("resetTodayQuota") ?: false
                    ShizukuTetherManager.setClientBlocked(
                        application,
                        mac = mac,
                        blocked = blocked,
                        resetTodayQuota = resetTodayQuota,
                    )
                }
            }

            "clearHotspotClientHistory" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val dayKey = call.argument<String>("dayKey")
                    HotspotClientStore.clearHistory(application, dayKey)
                    ShizukuTetherManager.getStatus(application)
                }
            }

            "setHotspotAutomationConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val cfg = com.follow.clash.tether.HotspotAutomationConfig(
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
            }

            "getSoftApConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.getSoftApConfig(application)
                }
            }

            "updateSoftApConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val ssid = call.argument<String>("ssid").orEmpty()
                    val passphrase = call.argument<String>("passphrase").orEmpty()
                    val hidden = call.argument<Boolean>("hidden") ?: false
                    ShizukuTetherManager.updateSoftApConfig(
                        application,
                        ssid = ssid,
                        passphrase = passphrase,
                        hidden = hidden,
                    )
                }
            }

            "runAdbDiagnostic" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.runAdbDiagnostic(application)
                }
            }

            "exportHotspotState" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.exportHotspotState(application)
                }
            }

            "importHotspotState" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val raw = call.argument<String>("raw").orEmpty()
                    ShizukuTetherManager.importHotspotState(application, raw)
                }
            }

            "resetCellularIp" -> reply(result) {
                val airplaneMode = call.argument<Boolean>("airplaneMode") ?: false
                val holdMs = call.argument<Int>("holdMs") ?: 1800
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.resetCellularIp(
                        application,
                        airplaneMode = airplaneMode,
                        holdMs = holdMs,
                    )
                }
            }

            "getHotspotLanGatewayIp" -> reply(result) {
                withContext(Dispatchers.IO) {
                    getHotspotLanGatewayIp()
                }
            }

            "getDeveloperPrivacyStatus" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.getStatusMap(application)
                }
            }

            "setBankStealthMode" -> reply(result) {
                val hide = call.argument<Boolean>("hide") ?: false
                val mode = call.argument<String>("mode")
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setBankStealthMode(application, hide, mode)
                }
            }

            "setBankStealthModePreference" -> reply(result) {
                val mode = call.argument<String>("mode").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setStealthModePreference(application, mode)
                }
            }

            "setDeveloperPrivacyFlag" -> reply(result) {
                val flag = call.argument<String>("flag").orEmpty()
                val enabled = call.argument<Boolean>("enabled") ?: false
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setSingleFlag(application, flag, enabled)
                }
            }

            "setBankAutoRestoreMinutes" -> reply(result) {
                val minutes = call.argument<Number>("minutes")?.toInt() ?: 0
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setAutoRestoreMinutes(application, minutes)
                }
            }

            "launchBankAppWithStealth" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val label = call.argument<String>("label").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.launchBankAppWithStealth(
                        application,
                        packageName,
                        label,
                    )
                }
            }

            "pinSafeBankShortcut" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val label = call.argument<String>("label").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.pinSafeBankShortcut(
                        application,
                        packageName,
                        label,
                    )
                }
            }

            "setBankCustomSafeApp" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val added = call.argument<Boolean>("added") ?: false
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setCustomSafeApp(
                        application,
                        packageName,
                        added,
                    )
                }
            }

            "setBankPersistentGuard" -> reply(result) {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled && !BankGuardService.hasNotificationPermission(application)) {
                    suspendCancellableCoroutine<Boolean> { cont ->
                        requestNotificationPermission { ok ->
                            if (cont.isActive) cont.resume(ok)
                        }
                    }
                }
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setPersistentGuardEnabled(application, enabled)
                }
            }

            "grantBankUsageAccess" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.grantUsageStatsPermission(application)
                }
            }

            "startAdbPairing", "startAdbPairNotification" -> reply(result) {
                val granted = if (AdbPairingService.hasNotificationPermission(application)) {
                    true
                } else {
                    suspendCancellableCoroutine { cont ->
                        requestNotificationPermission { ok ->
                            if (cont.isActive) cont.resume(ok)
                        }
                    }
                }
                val started = if (granted) AdbPairingService.start(application) else false
                AdbShellGrant.getPairingStatusMap(application, shown = started) + mapOf(
                    "shown" to started,
                    "isVpnActive" to ServiceState.isVpnActive,
                )
            }

            "cancelAdbPairing", "stopAdbPairNotification" -> {
                AdbPairingService.stop(application)
                result.success(true)
            }

            "submitAdbPairingCode", "pairAdbManual" -> reply(result) {
                AdbShellGrant.submitPairingCode(
                    context = application,
                    code = call.argument<String>("code").orEmpty(),
                    host = call.argument<String>("host")?.takeIf { it.isNotBlank() },
                    port = call.argument<Number>("port")?.toInt(),
                )
            }

            "getAdbPairingStatus" -> reply(result) {
                AdbShellGrant.getPairingStatusMap(application)
            }

            "autoGrantBankPermissionViaAdb", "grantDeveloperPrivacyPermission" -> reply(result) {
                DeveloperPrivacyManager.grantPermission(application)
            }

            "openWirelessDebuggingSettings" -> onMainThread {
                result.success(AdbPairClient.openWirelessDebuggingSettings(application))
            }

            else -> return false
        }
        return true
    }

    private fun getHotspotLanGatewayIp(): String {
        val candidates = mutableListOf<Pair<Int, String>>()
        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val iface = ifaces.nextElement()
                val up = runCatching { iface.isUp && !iface.isLoopback }.getOrDefault(false)
                if (!up) continue
                val name = iface.name.orEmpty().lowercase()
                if (name.startsWith("tun") ||
                    name.startsWith("rmnet") ||
                    name.startsWith("ccmni") ||
                    name.startsWith("dummy")
                ) {
                    continue
                }
                val priority = when {
                    name.startsWith("swlan") || name.startsWith("softap") || name.startsWith("ap") -> 4
                    name == "wlan1" || name == "wlan2" || name.startsWith("rndis") || name.startsWith("usb") -> 3
                    name.startsWith("wlan") || name.startsWith("eth") -> 1
                    else -> 0
                }
                if (priority == 0) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress && addr.isSiteLocalAddress) {
                        val ip = addr.hostAddress?.trim().orEmpty()
                        if (ip.isNotEmpty()) {
                            candidates.add(priority to ip)
                        }
                    }
                }
            }
        }
        return candidates.maxByOrNull { it.first }?.second.orEmpty()
    }
}
