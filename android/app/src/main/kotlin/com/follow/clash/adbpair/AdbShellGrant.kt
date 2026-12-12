package com.follow.clash.adbpair

import android.content.Context
import android.os.Build
import com.follow.clash.BankModeTileService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.tether.RootTetherLauncher
import com.follow.clash.widget.VpnWidgetController
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.concurrent.TimeUnit

internal data class AdbGrantResult(
    val ok: Boolean,
    val granted: Boolean,
    val alreadyGranted: Boolean,
    val needsPairing: Boolean,
    val message: String,
)

/**
 * On-device Android 11+ Wireless ADB pairing coordinator and privileged
 * `WRITE_SECURE_SETTINGS` / `GET_USAGE_STATS` grant + `settings put global` shell helper.
 */
object AdbShellGrant {
    private val SAFE_PACKAGE_REGEX = Regex("^[a-zA-Z0-9._]+$")
    private val SAFE_SETTING_KEY_REGEX = Regex("^[a-zA-Z0-9_]+$")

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
        val validPort = discoveredPort.takeIf(AdbPorts::isValidPort)
        return mapOf(
            "supported" to supported,
            "sdkInt" to Build.VERSION.SDK_INT,
            "paired" to paired,
            "pairingServiceRunning" to serviceRunning,
            "shown" to (shown ?: serviceRunning),
            "host" to validPort?.let { discoveredHost },
            "port" to validPort,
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
        val parsed = AdbPorts.parsePairingInput(code)
            ?: return mapOf(
                "ok" to false,
                "message" to app.localizedString(
                    CommonR.string.adb_err_invalid_code_or_port,
                    "Invalid code — enter 6 digits, or PORT CODE (e.g. 34547 684442)",
                ),
                "host" to null,
                "port" to null,
                "paired" to AdbPairClient.isPaired(app),
                "permissionGranted" to DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app),
                "status" to getPairingStatusMap(app),
            ).also { AdbPairingService.recordOutcome(false, it["message"] as String) }
        val effectivePort = port?.takeIf(AdbPorts::isValidPort) ?: parsed.port
        val rawHost = host?.trim()?.takeIf { it.isNotEmpty() } ?: parsed.host
        val pairResult = if (effectivePort != null) {
            val baseHost = rawHost ?: "127.0.0.1"
            val primaryHost = AdbPairClient.pickReachablePairHost(baseHost, effectivePort)
            val first = AdbPairClient.pair(app, primaryHost, effectivePort, parsed.code)
            val altHost = AdbPairClient.orderedPairHosts(baseHost).firstOrNull { it != primaryHost }
            if (first.ok || first.rejected || altHost == null) {
                first
            } else {
                AdbPairClient.pair(app, altHost, effectivePort, parsed.code)
            }
        } else {
            AdbPairClient.pairWithAutoDiscovery(app, parsed.code)
        }
        AdbPairingService.recordOutcome(pairResult.ok, pairResult.message)
        var permissionGranted = DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)
        if (pairResult.ok) {
            AdbPairingService.stop(app)
            if (!permissionGranted) {
                val grant = grantWriteSecureSettingsViaAdb(app, postPairDelayMs = 350L)
                permissionGranted = grant.granted
            }
            AdbTetherLauncher.resetWarmCooldown()
            AdbTetherLauncher.ensureDaemonWarmAsync(app)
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

    internal fun grantPermissionsViaRoot(context: Context): Boolean {
        val app = context.applicationContext
        val pkg = app.packageName
        if (!SAFE_PACKAGE_REGEX.matches(pkg)) return false
        if (!RootTetherLauncher.canUseRoot()) return false
        val script = "pm grant $pkg android.permission.WRITE_SECURE_SETTINGS 2>&1; " +
            "(cmd appops set $pkg GET_USAGE_STATS allow 2>/dev/null || appops set $pkg GET_USAGE_STATS allow 2>/dev/null || true)"
        runCatching {
            val proc = ProcessBuilder("su", "-c", script).redirectErrorStream(true).start()
            if (!proc.waitFor(4000L, TimeUnit.MILLISECONDS)) {
                proc.destroyForcibly()
            }
        }
        return DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)
    }

    internal fun grantWriteSecureSettingsViaAdb(
        context: Context,
        postPairDelayMs: Long = 0L,
    ): AdbGrantResult {
        val app = context.applicationContext
        val pkg = app.packageName
        if (DeveloperPrivacyManager.hasWriteSecureSettingsPermission(app)) {
            if (!DeveloperPrivacyManager.hasUsageStatsPermission(app)) {
                grantUsageStatsViaAdb(app)
            }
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
        if (grantPermissionsViaRoot(app)) {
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

        val shellCmd = if (SAFE_PACKAGE_REGEX.matches(pkg)) {
            "${DeveloperPrivacyManager.grantCommand(pkg)} && " +
                "(cmd appops set $pkg GET_USAGE_STATS allow 2>/dev/null || appops set $pkg GET_USAGE_STATS allow 2>/dev/null || true)"
        } else {
            DeveloperPrivacyManager.grantCommand(pkg)
        }
        val commandError = runCatching {
            client.use { adb -> adb.execShell(shellCmd) }
            AdbPairClient.markPaired(app, true)
            null
        }.exceptionOrNull()?.also { err ->
            if (AdbTetherLauncher.isAuthRejected(err)) {
                AdbPairClient.markPaired(app, false)
            }
        }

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
            if (attempt < 3) runCatching { Thread.sleep(100L) }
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

    internal fun grantUsageStatsViaAdb(context: Context): Boolean {
        val app = context.applicationContext
        if (DeveloperPrivacyManager.hasUsageStatsPermission(app)) return true
        val pkg = app.packageName
        if (!SAFE_PACKAGE_REGEX.matches(pkg)) return false
        if (RootTetherLauncher.canUseRoot()) {
            runCatching {
                val proc = ProcessBuilder(
                    "su",
                    "-c",
                    "cmd appops set $pkg GET_USAGE_STATS allow 2>/dev/null || appops set $pkg GET_USAGE_STATS allow 2>/dev/null",
                ).redirectErrorStream(true).start()
                if (!proc.waitFor(3000L, TimeUnit.MILLISECONDS)) proc.destroyForcibly()
            }
            if (DeveloperPrivacyManager.hasUsageStatsPermission(app)) return true
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || !AdbPairClient.isPaired(app)) return false
        val identity = AdbPairClient.loadOrCreateIdentity(app) ?: return false
        val client = connectToLocalAdb(app, identity.first, identity.second) ?: return false
        runCatching {
            client.use { adb ->
                adb.execShell("cmd appops set $pkg GET_USAGE_STATS allow 2>/dev/null || appops set $pkg GET_USAGE_STATS allow 2>/dev/null")
            }
        }
        return DeveloperPrivacyManager.hasUsageStatsPermission(app)
    }

    internal fun applyGlobalSettingsViaShell(
        context: Context,
        writes: List<Pair<String, Int>>,
    ): Boolean {
        val safeWrites = writes.filter { (key, _) -> SAFE_SETTING_KEY_REGEX.matches(key) }
        if (safeWrites.isEmpty()) return false
        val cmd = safeWrites.joinToString(" && ") { (key, value) ->
            "settings put global $key ${if (value == 0) 0 else 1}"
        }
        if (RootTetherLauncher.canUseRoot()) {
            val ok = runCatching {
                val proc = ProcessBuilder("su", "-c", cmd).redirectErrorStream(true).start()
                if (!proc.waitFor(3000L, TimeUnit.MILLISECONDS)) {
                    proc.destroyForcibly()
                    false
                } else {
                    proc.exitValue() == 0
                }
            }.getOrDefault(false)
            if (ok) return true
        }
        val app = context.applicationContext
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || !AdbPairClient.isPaired(app)) return false
        val identity = AdbPairClient.loadOrCreateIdentity(app) ?: return false
        val client = connectToLocalAdb(app, identity.first, identity.second) ?: return false
        return runCatching {
            client.use { adb -> adb.execShell(cmd) }
            true
        }.getOrDefault(false)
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
                val conn = try {
                    AdbProtocolClient.connect(
                        host = "127.0.0.1",
                        port = port,
                        privateKey = privateKey,
                        certificate = certificate,
                        timeoutMs = 4500,
                    )
                } catch (_: AdbAuthRejectedException) {
                    AdbPairClient.markPaired(app, false)
                    return null
                } catch (_: Throwable) {
                    null
                }
                if (conn != null) {
                    AdbPairClient.setActiveTcpPortThisBoot(app, port)
                    return conn
                }
            }
        }

        val tlsEndpoint = AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = 5000L) ?: return null
        return try {
            AdbProtocolClient.connect(
                host = tlsEndpoint.host,
                port = tlsEndpoint.port,
                privateKey = privateKey,
                certificate = certificate,
                timeoutMs = 6000,
            )
        } catch (_: AdbAuthRejectedException) {
            AdbPairClient.markPaired(app, false)
            null
        } catch (_: Throwable) {
            if (tlsEndpoint.host == "127.0.0.1") {
                null
            } else {
                try {
                    AdbProtocolClient.connect(
                        host = "127.0.0.1",
                        port = tlsEndpoint.port,
                        privateKey = privateKey,
                        certificate = certificate,
                        timeoutMs = 6000,
                    )
                } catch (_: AdbAuthRejectedException) {
                    AdbPairClient.markPaired(app, false)
                    null
                } catch (_: Throwable) {
                    null
                }
            }
        }
    }
}
