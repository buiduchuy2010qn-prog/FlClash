package com.follow.clash.plugins

import android.content.Context
import com.follow.clash.OemCompatHelper
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPairingService
import com.follow.clash.adbpair.AdbShellGrant
import com.follow.clash.carrier.CarrierPlanProbe
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.postAlertNotification
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Dispatches Android-native MethodChannel actions for Tether/Hotspot, Bank Privacy,
 * Wireless ADB pairing, Carrier diagnostics, OEM helpers, alerts, and auto-failover.
 */
internal class AppNativeExtras(
    private val application: Context,
    private val systemActions: AppSystemActions,
    private val requestNotificationPermission: (Boolean, (Boolean) -> Unit) -> Unit,
    private val reply: (Result, suspend () -> Any?) -> Unit,
    private val onMainThread: (() -> Unit) -> Unit,
) {
    private val tetherChannel = AppTetherChannel(
        application = application,
        systemActions = systemActions,
        reply = reply,
        onMainThread = onMainThread,
    )

    private val bankChannel = AppBankChannel(
        application = application,
        requestNotificationPermission = requestNotificationPermission,
        reply = reply,
        onMainThread = onMainThread,
    )

    fun handle(call: MethodCall, result: Result): Boolean {
        if (tetherChannel.handle(call, result)) return true
        if (bankChannel.handle(call, result)) return true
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

            "startAdbPairing", "startAdbPairNotification" -> reply(result) {
                val granted = if (AdbPairingService.hasNotificationPermission(application)) {
                    true
                } else {
                    suspendCancellableCoroutine { cont ->
                        requestNotificationPermission(true) { ok ->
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

            "openWirelessDebuggingSettings" -> onMainThread {
                result.success(AdbPairClient.openWirelessDebuggingSettings(application))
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

            "openApnSettings" -> onMainThread {
                result.success(systemActions.openApnSettings())
            }

            "openDateSettings" -> onMainThread {
                result.success(systemActions.openDateSettings())
            }

            "setAutoFailover" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                ServiceRuntimeHooks.setAutoFailoverEnabled(application, enabled)
                result.success(true)
            }

            "saveImageToGallery" -> reply(result) {
                val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                val fileName = call.argument<String>("fileName").orEmpty()
                systemActions.saveImageToGallery(bytes, fileName)
            }

            else -> return false
        }
        return true
    }
}
