package com.follow.clash.tether

import android.content.Context
import android.os.Build
import android.os.Process
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPorts
import com.follow.clash.adbpair.AdbProtocolClient
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.concurrent.TimeUnit

object AdbTetherLauncher {
    private const val LOG_FILE = "/data/local/tmp/flclash_tether.log"
    private const val BINDER_TIMEOUT_SECONDS = 18L

    fun launchOrAttach(context: Context): ITetherService {
        val app = context.applicationContext
        AdbHelperRegistry.live()?.let { existing ->
            if (isCurrentContract(existing)) return existing
            retireStale(existing)
        }
        if (AdbPairClient.wasHelperLaunchedThisBoot(app)) {
            AdbHelperRegistry.awaitExisting(3000L)?.let { existing ->
                if (isCurrentContract(existing)) return existing
                retireStale(existing)
            }
        }

        val identity = AdbPairClient.loadOrCreateIdentity(app)
            ?: error("Failed to load ADB RSA identity")
        val secret = AdbHelperRegistry.secret(app)
        val binderFuture = AdbHelperRegistry.expectNew()

        var client: AdbProtocolClient? = null
        try {
            client = connectForLaunch(app, identity.first, identity.second)
            val apk = app.applicationInfo.sourceDir
            val abi = if (Process.is64Bit()) {
                Build.SUPPORTED_64_BIT_ABIS.firstOrNull() ?: "arm64-v8a"
            } else {
                Build.SUPPORTED_32_BIT_ABIS.firstOrNull() ?: "armeabi-v7a"
            }
            val appProc = if (Process.is64Bit()) "app_process64" else "app_process32"
            val libs = "$apk!/lib/$abi:${app.applicationInfo.nativeLibraryDir}"
            val cmd = "(CLASSPATH='$apk' setsid $appProc -Djava.library.path='$libs' /system/bin " +
                "--nice-name=${app.packageName}:adb ${TetherMain::class.java.name} " +
                "${app.packageName} $secret >$LOG_FILE 2>&1 </dev/null &); " +
                "echo launched uid=\$(id -u)"
            val reply = client.execShell(cmd)
            if (reply.contains("uid=") && !reply.contains("uid=2000") && !reply.contains("uid=0")) {
                error("Unexpected shell UID from ADB: ${reply.trim()}")
            }
        } finally {
            runCatching { client?.close() }
        }

        return try {
            val binder = binderFuture.get(BINDER_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            AdbPairClient.markHelperLaunchedThisBoot(app)
            AdbPairClient.markPaired(app, true)
            ITetherService.Stub.asInterface(binder)
        } catch (_: Throwable) {
            error("ADB helper launched but did not report back (check $LOG_FILE)")
        } finally {
            AdbHelperRegistry.cancelWaiting()
        }
    }

    private fun connectForLaunch(
        app: Context,
        privateKey: PrivateKey,
        certificate: X509Certificate,
    ): AdbProtocolClient {
        val activeTcp = AdbPairClient.getActiveTcpPortThisBoot(app)
        val configuredTcp = AdbPairClient.getTcpPort(app)
        val tcpCandidates = listOf(activeTcp, configuredTcp).filter { it in 1024..65535 }.distinct()
        for (port in tcpCandidates) {
            if (AdbPorts.isPortListening(port)) {
                tryConnect(port, privateKey, certificate, attempts = 2)?.let { conn ->
                    AdbPairClient.setActiveTcpPortThisBoot(app, port)
                    return conn
                }
            }
        }

        val tlsPort = AdbPorts.findWirelessConnectPort(app, timeoutMs = 8000L)
        if (tlsPort !in 1..65535) {
            error("Wireless Debugging port not found. Enable Wireless Debugging on Wi-Fi once after boot, or open TCP $configuredTcp.")
        }
        val wireless = AdbProtocolClient.connect(
            host = "127.0.0.1",
            port = tlsPort,
            privateKey = privateKey,
            certificate = certificate,
            timeoutMs = 8000,
        )
        if (!AdbPairClient.isTcpMode(app)) {
            return wireless
        }

        val opened = wireless.enableTcpip(configuredTcp)
        if (opened) {
            AdbPairClient.setActiveTcpPortThisBoot(app, configuredTcp)
            tryConnect(configuredTcp, privateKey, certificate, attempts = 6)?.let { return it }
        }
        val refreshedTlsPort = AdbPorts.findWirelessConnectPort(app, timeoutMs = 5000L)
        if (refreshedTlsPort !in 1..65535) {
            error("adbd restarted for TCP $configuredTcp but did not reconnect")
        }
        return AdbProtocolClient.connect(
            host = "127.0.0.1",
            port = refreshedTlsPort,
            privateKey = privateKey,
            certificate = certificate,
            timeoutMs = 8000,
        )
    }

    private fun tryConnect(
        port: Int,
        privateKey: PrivateKey,
        certificate: X509Certificate,
        attempts: Int,
    ): AdbProtocolClient? {
        repeat(attempts) {
            runCatching {
                return AdbProtocolClient.connect(
                    host = "127.0.0.1",
                    port = port,
                    privateKey = privateKey,
                    certificate = certificate,
                    timeoutMs = 5000,
                )
            }
            runCatching { Thread.sleep(450L) }
        }
        return null
    }

    private fun isCurrentContract(service: ITetherService): Boolean {
        return runCatching { service.contractVersion == TetherUserService.CONTRACT_VERSION }
            .getOrDefault(false)
    }

    private fun retireStale(service: ITetherService) {
        runCatching { service.destroyService() }
        AdbHelperRegistry.expectNew()
        AdbHelperRegistry.cancelWaiting()
        runCatching { Thread.sleep(450L) }
    }
}
