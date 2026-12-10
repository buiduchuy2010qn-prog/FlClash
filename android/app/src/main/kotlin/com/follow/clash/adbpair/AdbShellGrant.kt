package com.follow.clash.adbpair

import android.content.Context
import android.os.Build
import com.follow.clash.BankModeTileService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.widget.VpnWidgetController
import java.security.PrivateKey
import java.security.cert.X509Certificate

internal data class AdbGrantResult(
    val ok: Boolean,
    val granted: Boolean,
    val alreadyGranted: Boolean,
    val needsPairing: Boolean,
    val message: String,
)

/**
 * On-device Android 11+ Wireless ADB pairing coordinator and 1-tap
 * `WRITE_SECURE_SETTINGS` grant runner for Bank Privacy.
 */
object AdbShellGrant {
    internal fun classifyPairingState(
        supported: Boolean,
        paired: Boolean,
        isVerifying: Boolean,
        serviceRunning: Boolean,
        discoveredPort: Int,
    ): String = when {
        !supported -> "unsupported"
        isVerifying -> "verifying"
        AdbPorts.isValidPort(discoveredPort) -> "port_detected"
        serviceRunning -> "searching"
        paired -> "paired"
        else -> "idle"
    }

    fun getPairingStatusMap(context: Context, shown: Boolean? = null): Map<String, Any?> {
        val app = context.applicationContext
        val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        val paired = AdbPairClient.isPaired(app)
        val serviceRunning = AdbPairingService.isRunning
        val isVerifying = AdbPairingService.isVerifyingCode
        val discoveredPort = AdbPairClient.latestDiscoveredPairingPort
        val discoveredHost = if (AdbPorts.isValidPort(discoveredPort)) {
            AdbPairClient.latestDiscoveredPairingHost
        } else {
            ""
        }
        return mapOf(
            "supported" to supported,
            "sdkInt" to Build.VERSION.SDK_INT,
            "paired" to paired,
            "pairingServiceRunning" to serviceRunning,
            "shown" to (shown ?: serviceRunning),
            "state" to classifyPairingState(
                supported = supported,
                paired = paired,
                isVerifying = isVerifying,
                serviceRunning = serviceRunning,
                discoveredPort = discoveredPort,
            ),
            "discoveredHost" to discoveredHost,
            "discoveredPort" to discoveredPort,
            "hasWriteSecureSettings" to DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app),
            "lastMessage" to AdbPairingService.lastMessage,
            "lastError" to AdbPairingService.lastError,
        )
    }

    fun submitPairingCode(
        context: Context,
        code: String,
        host: String? = null,
        port: Int? = null,
    ): Map<String, Any?> {
        val app = context.applicationContext
        val pairResult = if (!host.isNullOrBlank() && port != null && AdbPorts.isValidPort(port)) {
            AdbPairClient.pair(app, host, port, code)
        } else {
            AdbPairClient.pairWithAutoDiscovery(app, code)
        }
        AdbPairingService.recordOutcome(pairResult.ok, pairResult.message)
        var permissionGranted = DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)
        if (pairResult.ok) {
            AdbPairingService.stop(app)
            if (!permissionGranted) {
                val grant = grantWriteSecureSettingsViaAdb(app, postPairDelayMs = 350L)
                permissionGranted = grant.granted
            }
            BankModeTileService.requestSync(app)
            VpnWidgetController.refreshNow(app)
        }
        return mapOf(
            "ok" to pairResult.ok,
            "message" to pairResult.message,
            "host" to pairResult.host,
            "port" to pairResult.port,
            "paired" to AdbPairClient.isPaired(app),
            "permissionGranted" to permissionGranted,
            "status" to getPairingStatusMap(app),
        )
    }

    internal fun grantWriteSecureSettingsViaAdb(
        context: Context,
        postPairDelayMs: Long = 0L,
    ): AdbGrantResult {
        val app = context.applicationContext
        if (DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)) {
            return AdbGrantResult(
                ok = true,
                granted = true,
                alreadyGranted = true,
                needsPairing = false,
                message = app.localizedString(
                    CommonR.string.bank_mode_grant_ok,
                    "One-time permission granted! You can now toggle Bank Privacy anytime.",
                ),
            )
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return AdbGrantResult(
                ok = false,
                granted = false,
                alreadyGranted = false,
                needsPairing = false,
                message = app.localizedString(
                    CommonR.string.adb_err_android11_required,
                    "Wireless ADB pairing requires Android 11 or newer.",
                ),
            )
        }
        if (postPairDelayMs > 0L) {
            runCatching { Thread.sleep(postPairDelayMs) }
        }
        val identity = AdbPairClient.loadOrCreateIdentity(app)
            ?: return AdbGrantResult(
                ok = false,
                granted = false,
                alreadyGranted = false,
                needsPairing = true,
                message = app.localizedString(
                    CommonR.string.adb_err_identity_failed,
                    "Could not initialize local ADB key pair.",
                ),
            )

        val client = connectToLocalAdb(app, identity.first, identity.second)
            ?: return AdbGrantResult(
                ok = false,
                granted = false,
                alreadyGranted = false,
                needsPairing = !AdbPairClient.isPaired(app),
                message = if (!AdbPairClient.isPaired(app)) {
                    app.localizedString(
                        CommonR.string.adb_err_not_paired,
                        "Pair Wireless Debugging once before auto-granting permission.",
                    )
                } else {
                    app.localizedString(
                        CommonR.string.adb_err_connect_port_missing,
                        "Wireless Debugging port not found. Enable Wireless Debugging on Wi-Fi and try again.",
                    )
                },
            )

        val commandError = runCatching {
            client.use { adb ->
                adb.execShell(DeveloperPrivacyManager.grantCommand(app.packageName))
            }
            AdbPairClient.markPaired(app, true)
            null
        }.exceptionOrNull()

        repeat(4) { attempt ->
            if (DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)) {
                return AdbGrantResult(
                    ok = true,
                    granted = true,
                    alreadyGranted = false,
                    needsPairing = false,
                    message = app.localizedString(
                        CommonR.string.bank_mode_grant_ok,
                        "One-time permission granted! You can now toggle Bank Privacy anytime.",
                    ),
                )
            }
            if (attempt < 3) {
                runCatching { Thread.sleep(100L) }
            }
        }

        val errMsg = commandError?.message?.takeIf { it.isNotBlank() }
            ?: app.localizedString(
                CommonR.string.bank_mode_grant_adb_failed,
                "Could not grant permission via Wireless ADB. Ensure Wireless Debugging is enabled and paired.",
            )
        return AdbGrantResult(
            ok = false,
            granted = false,
            alreadyGranted = false,
            needsPairing = !AdbPairClient.isPaired(app),
            message = errMsg,
        )
    }

    private fun connectToLocalAdb(
        app: Context,
        privateKey: PrivateKey,
        certificate: X509Certificate,
    ): AdbProtocolClient? {
        val activeTcp = AdbPairClient.getActiveTcpPortThisBoot(app)
        val configuredTcp = AdbPairClient.getTcpPort(app)
        val tcpCandidates = listOf(activeTcp, configuredTcp).filter { it in 1024..65535 }.distinct()
        for (port in tcpCandidates) {
            if (AdbPorts.isPortListening(port, 180)) {
                runCatching {
                    AdbProtocolClient.connect(
                        host = "127.0.0.1",
                        port = port,
                        privateKey = privateKey,
                        certificate = certificate,
                        timeoutMs = 4500,
                    )
                }.getOrNull()?.let { conn ->
                    AdbPairClient.setActiveTcpPortThisBoot(app, port)
                    return conn
                }
            }
        }

        val tlsEndpoint = AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = 5000L) ?: return null
        return runCatching {
            AdbProtocolClient.connect(
                host = tlsEndpoint.host,
                port = tlsEndpoint.port,
                privateKey = privateKey,
                certificate = certificate,
                timeoutMs = 6000,
            )
        }.getOrElse {
            if (tlsEndpoint.host == "127.0.0.1") {
                null
            } else {
                runCatching {
                    AdbProtocolClient.connect(
                        host = "127.0.0.1",
                        port = tlsEndpoint.port,
                        privateKey = privateKey,
                        certificate = certificate,
                        timeoutMs = 6000,
                    )
                }.getOrNull()
            }
        }
    }
}
