package com.follow.clash.plugins

import android.content.Context
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.RootHotspotManager
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPairingService
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.carrier.CarrierPlanProbe
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Handles Wave D Android-native MethodChannel actions (carrier diagnostics,
 * OEM compatibility helpers, root hotspot sharing, and on-device Wireless ADB
 * pairing + 1-tap Bank Privacy permission grant).
 */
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
                AdbShellGrant.getPairingStatusMap(application, shown = started)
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
                DeveloperPrivacyManager.autoGrantPermissionViaAdb(application)
            }

            "openWirelessDebuggingSettings" -> onMainThread {
                result.success(AdbPairClient.openWirelessDebuggingSettings(application))
            }

            else -> return false
        }
        return true
    }
}
