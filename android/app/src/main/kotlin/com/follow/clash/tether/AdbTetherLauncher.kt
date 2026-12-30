package com.follow.clash.tether

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.adbpair.AdbAuthRejectedException
import com.follow.clash.adbpair.AdbEndpoint
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPorts
import com.follow.clash.adbpair.AdbProtocolClient
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

object AdbTetherLauncher {
    private const val LOG_FILE = "/data/local/tmp/flclash_tether.log"
    private const val BINDER_TIMEOUT_SECONDS = 14L
    private const val WARM_FAILURE_COOLDOWN_MS = 25_000L
    private val warming = AtomicBoolean(false)
    private val wifiObserverRegistered = AtomicBoolean(false)
    @Volatile
    private var lastWarmFailureAtMs: Long = 0L

    internal fun shouldAutoPromoteTcpOnWifi(
        tcpModeEnabled: Boolean,
        hasWifi: Boolean,
        hotspotActive: Boolean,
        tcpPortListening: Boolean,
        bankPrivacyActive: Boolean,
    ): Boolean = tcpModeEnabled && hasWifi && !hotspotActive && !tcpPortListening && !bankPrivacyActive

    fun registerWifiReconnectObserver(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        if (!wifiObserverRegistered.compareAndSet(false, true)) return
        val app = context.applicationContext
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: run {
            wifiObserverRegistered.set(false)
            return
        }
        val req = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .build()
        runCatching {
            cm.registerNetworkCallback(
                req,
                object : ConnectivityManager.NetworkCallback() {
                    override fun onAvailable(network: Network) {
                        if (!AdbPairClient.isPaired(app) || DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(app)) {
                            return
                        }
                        if (ShizukuTetherManager.isActive()) return
                        resetWarmCooldown()
                        thread(name = "flclash-adb-wifi-rearm", isDaemon = true) {
                            runCatching { Thread.sleep(1500L) }
                            if (!ShizukuTetherManager.isActive() &&
                                !DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(app)
                            ) {
                                ensureDaemonWarmAsync(app)
                            }
                        }
                    }
                },
            )
        }.onFailure {
            wifiObserverRegistered.set(false)
        }
    }

    fun resetWarmCooldown() {
        lastWarmFailureAtMs = 0L
    }

    fun isDaemonReachable(context: Context): Boolean {
        if (AdbHelperRegistry.live() != null) return true
        return AdbHelperRegistry.isDaemonWakePortAlive(context)
    }

    internal fun shouldWarmAdbDaemon(
        preferredMode: String,
        sdkInt: Int,
        paired: Boolean,
        bankPrivacyActive: Boolean,
    ): Boolean = preferredMode == ShizukuTetherPrefs.MODE_AUTO_TESTTUN &&
        sdkInt >= Build.VERSION_CODES.R &&
        paired &&
        !bankPrivacyActive

    fun ensureDaemonWarmAsync(context: Context) {
        val app = context.applicationContext
        if (!shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.readPreferredShareMode(app),
                sdkInt = Build.VERSION.SDK_INT,
                paired = AdbPairClient.isPaired(app),
                bankPrivacyActive = DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(app),
            )
        ) {
            return
        }
        val tcpModeEnabled = AdbPairClient.isTcpMode(app)
        val daemonAlreadyLive = AdbHelperRegistry.live() != null
        if (daemonAlreadyLive && !tcpModeEnabled) return
        if (!warming.compareAndSet(false, true)) return
        thread(name = "flclash-adb-warm", isDaemon = true) {
            try {
                if (DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(app)) return@thread
                val configuredTcp = AdbPairClient.getTcpPort(app)
                val hasWifi = hasWifiTransport(app)
                val tcpListening = AdbPorts.isPortListening(configuredTcp, 150)
                val needTcpPromote = shouldAutoPromoteTcpOnWifi(
                    tcpModeEnabled = tcpModeEnabled,
                    hasWifi = hasWifi,
                    hotspotActive = ShizukuTetherManager.isActive(),
                    tcpPortListening = tcpListening,
                    bankPrivacyActive = DeveloperPrivacyManager.isBankPrivacyActive(app),
                )
                if (AdbHelperRegistry.live() != null && !needTcpPromote) return@thread
                if (AdbHelperRegistry.live() == null && AdbHelperRegistry.isDaemonWakePortAlive(app)) {
                    AdbHelperRegistry.wakeExistingDaemon(app, 3500L)
                    lastWarmFailureAtMs = 0L
                    if (!needTcpPromote) return@thread
                }
                val hasTcpPort = tcpListening ||
                    AdbPairClient.getActiveTcpPortThisBoot(app) > 0
                if (!hasTcpPort) {
                    val lastFail = lastWarmFailureAtMs
                    if (lastFail > 0L && SystemClock.elapsedRealtime() - lastFail < WARM_FAILURE_COOLDOWN_MS) {
                        return@thread
                    }
                }
                if (needTcpPromote && AdbHelperRegistry.live() != null && !ShizukuTetherManager.isActive()) {
                    promoteTcpModeIfTlsAvailable(app, configuredTcp, tcpPortListening = tcpListening)
                    return@thread
                }
                if (hasWifi || hasTcpPort) {
                    runCatching { launchOrAttach(app, backgroundWarm = true) }
                        .onSuccess { lastWarmFailureAtMs = 0L }
                        .onFailure { err ->
                            handleAuthRejectedIfPresent(app, err)
                            lastWarmFailureAtMs = SystemClock.elapsedRealtime()
                        }
                }
            } finally {
                warming.set(false)
            }
        }
    }

    internal fun waitForTcpPortReady(
        checkPort: () -> Boolean,
        sleepMs: (Long) -> Unit = { Thread.sleep(it) },
        maxAttempts: Int = 12,
        intervalMs: Long = 150L,
    ): Boolean {
        for (attempt in 0 until maxAttempts) {
            if (checkPort()) return true
            if (attempt + 1 < maxAttempts) {
                runCatching { sleepMs(intervalMs) }
            }
        }
        return false
    }

    private fun promoteTcpModeIfTlsAvailable(
        app: Context,
        configuredTcp: Int,
        tcpPortListening: Boolean = AdbPorts.isPortListening(configuredTcp, 150),
    ) {
        if (ShizukuTetherManager.isActive() || tcpPortListening) return
        val identity = AdbPairClient.loadOrCreateIdentity(app) ?: return
        val tlsEndpoint = AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = 1400L) ?: return
        val opened = runCatching {
            val wireless = connectEndpointWithLoopbackFallback(
                host = tlsEndpoint.host,
                port = tlsEndpoint.port,
                privateKey = identity.first,
                certificate = identity.second,
                timeoutMs = 5000,
            )
            try {
                wireless.enableTcpip(configuredTcp)
            } finally {
                runCatching { wireless.close() }
            }
        }.onFailure { err ->
            handleAuthRejectedIfPresent(app, err)
            lastWarmFailureAtMs = SystemClock.elapsedRealtime()
        }.getOrDefault(false)
        if (opened) {
            AdbPairClient.setActiveTcpPortThisBoot(app, configuredTcp)
            lastWarmFailureAtMs = 0L
            // Wait for adbd async restart to bind TCP 5555 before checking helper survival / re-warming.
            waitForTcpPortReady(
                checkPort = {
                    ShizukuTetherManager.isActive() || AdbPorts.isPortListening(configuredTcp, 150)
                },
            )
            if (ShizukuTetherManager.isActive()) return
            val liveBinder = AdbHelperRegistry.live()
            val helperAlive = (liveBinder != null && runCatching { liveBinder.asBinder().pingBinder() }.getOrDefault(false)) ||
                AdbHelperRegistry.isDaemonWakePortAlive(app)
            if (!helperAlive) {
                runCatching { launchOrAttach(app, backgroundWarm = true) }
            }
        }
    }

    fun launchOrAttach(context: Context, backgroundWarm: Boolean = false): ITetherService =
        synchronized(AdbHelperRegistry.binderLaunchLock) {
            if (!backgroundWarm) {
                resetWarmCooldown()
            }
            val app = context.applicationContext
            AdbHelperRegistry.live()?.let { existing ->
                if (isCurrentContract(existing)) return@synchronized existing
                retireAndRespawn(app, existing)?.let { return@synchronized it }
            }
            AdbHelperRegistry.wakeExistingDaemon(app, 3500L)?.let { woken ->
                if (isCurrentContract(woken)) return@synchronized woken
                retireAndRespawn(app, woken)?.let { return@synchronized it }
            }
            if (AdbPairClient.wasHelperLaunchedThisBoot(app)) {
                AdbHelperRegistry.awaitExisting(1500L)?.let { existing ->
                    if (isCurrentContract(existing)) return@synchronized existing
                    retireAndRespawn(app, existing)?.let { return@synchronized it }
                }
            }

            val identity = AdbPairClient.loadOrCreateIdentity(app)
                ?: error(app.localizedString(CommonR.string.adb_err_identity_failed, "Failed to load ADB RSA identity"))
            val secret = AdbHelperRegistry.secret(app)
            val pkg = app.packageName
            if (!TetherLaunchCommands.isValidPackageName(pkg) || !TetherLaunchCommands.isValidSecret(secret)) {
                error("Invalid package name or helper secret format")
            }
            val (apk, libs, appProc) = buildLaunchPaths(app)
            val cmd = TetherLaunchCommands.buildAdbLaunchCommand(
                apkPath = apk,
                libPath = libs,
                appProc = appProc,
                packageName = pkg,
                secret = secret,
                logFile = LOG_FILE,
            ) ?: error("Invalid ADB helper launch parameters")
            val binderFuture = AdbHelperRegistry.expectNew(clearLatest = false)

            var client: AdbProtocolClient? = null
            try {
                client = connectForLaunch(app, identity.first, identity.second, backgroundWarm)
                val reply = client.execShell(cmd)
                if (reply.contains("uid=") && !reply.contains("uid=2000") && !reply.contains("uid=0")) {
                    error(
                        app.localizedString(
                            CommonR.string.adb_err_unexpected_uid,
                            "Unexpected shell UID from ADB: %1\$s",
                            reply.trim(),
                        ),
                    )
                }
            } catch (err: Throwable) {
                handleAuthRejectedIfPresent(app, err)
                AdbHelperRegistry.cancelWaiting(binderFuture)
                throw err
            } finally {
                runCatching { client?.close() }
            }

            try {
                val binder = AdbHelperRegistry.waitForBinder(app, binderFuture, BINDER_TIMEOUT_SECONDS)
                    ?: error(
                        app.localizedString(
                            CommonR.string.adb_err_daemon_no_reply,
                            "ADB helper launched but did not report back",
                        ),
                    )
                AdbPairClient.markHelperLaunchedThisBoot(app)
                AdbPairClient.markPaired(app, true)
                ITetherService.Stub.asInterface(binder)
            } finally {
                AdbHelperRegistry.cancelWaiting(binderFuture)
            }
        }

    internal fun buildLaunchPaths(app: Context): Triple<String, String, String> {
        val apk = app.applicationInfo.sourceDir
        val abi = if (Process.is64Bit()) {
            Build.SUPPORTED_64_BIT_ABIS.firstOrNull() ?: "arm64-v8a"
        } else {
            Build.SUPPORTED_32_BIT_ABIS.firstOrNull() ?: "armeabi-v7a"
        }
        val appProc = if (Process.is64Bit()) "app_process64" else "app_process32"
        val libs = "$apk!/lib/$abi:${app.applicationInfo.nativeLibraryDir}"
        return Triple(apk, libs, appProc)
    }

    @Suppress("DEPRECATION")
    private fun hasWifiTransport(app: Context): Boolean {
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        return runCatching {
            cm.allNetworks.any { net ->
                cm.getNetworkCapabilities(net)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
            }
        }.getOrDefault(false)
    }

    private fun connectForLaunch(
        app: Context,
        privateKey: PrivateKey,
        certificate: X509Certificate,
        backgroundWarm: Boolean = false,
    ): AdbProtocolClient {
        val activeTcp = AdbPairClient.getActiveTcpPortThisBoot(app)
        val configuredTcp = AdbPairClient.getTcpPort(app)
        val tcpCandidates = listOf(activeTcp, configuredTcp).filter { it in 1024..65535 }.distinct()
        for (port in tcpCandidates) {
            if (AdbPorts.isPortListening(port, 150)) {
                tryConnect(port, privateKey, certificate, attempts = 2)?.let { conn ->
                    AdbPairClient.setActiveTcpPortThisBoot(app, port)
                    return conn
                }
            }
        }

        val hasWifi = hasWifiTransport(app)
        val tlsWaitMs = when {
            backgroundWarm -> 1600L
            hasWifi -> 5000L
            else -> 1200L
        }
        val tlsEndpoint = AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = tlsWaitMs)
            ?: if (
                canAutoReenableWirelessDebugging(
                    sdkInt = Build.VERSION.SDK_INT,
                    hasWriteSecureSettings = DeveloperPrivacyManager.hasWriteSecureSettings(app),
                    bankPrivacyActive = DeveloperPrivacyManager.isBankPrivacyActive(app),
                    hasWifi = hasWifi,
                    backgroundWarm = backgroundWarm,
                )
            ) {
                tryReenableWirelessDebugging(app)
            } else {
                null
            }
            ?: if (!hasWifi && !OemCompatHelper.isUsbDebuggingEnabled(app)) {
                error(
                    app.localizedString(
                        CommonR.string.adb_err_offline_need_usb_debug,
                        "Wi-Fi is off and USB Debugging is disabled, so Android stopped the background ADB service (TCP %1\$d). Keep USB Debugging ON in Developer Options, then briefly connect to Wi-Fi once to re-open TCP %1\$d for offline 4G hotspot.",
                        configuredTcp,
                    ),
                )
            } else {
                error(
                    app.localizedString(
                        CommonR.string.adb_err_connect_port_missing,
                        "Wireless Debugging port not found. Enable Wireless Debugging on Wi-Fi once after boot, or open TCP %1\$d.",
                        configuredTcp,
                    ),
                )
            }
        val wireless = connectEndpointWithLoopbackFallback(
            host = tlsEndpoint.host,
            port = tlsEndpoint.port,
            privateKey = privateKey,
            certificate = certificate,
            timeoutMs = 6000,
        )
        if (!AdbPairClient.isTcpMode(app)) {
            return wireless
        }

        val opened = runCatching { wireless.enableTcpip(configuredTcp) }.getOrDefault(false)
        runCatching { wireless.close() }
        if (opened) {
            AdbPairClient.setActiveTcpPortThisBoot(app, configuredTcp)
            tryConnect(configuredTcp, privateKey, certificate, attempts = 8)?.let { return it }
        }
        val refreshedEndpoint = AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = 3500L)
            ?: error(
                app.localizedString(
                    CommonR.string.adb_err_tcp_reconnect_failed,
                    "adbd restarted for TCP %1\$d but did not reconnect",
                    configuredTcp,
                ),
            )
        return connectEndpointWithLoopbackFallback(
            host = refreshedEndpoint.host,
            port = refreshedEndpoint.port,
            privateKey = privateKey,
            certificate = certificate,
            timeoutMs = 6000,
        )
    }

    private fun connectEndpointWithLoopbackFallback(
        host: String,
        port: Int,
        privateKey: PrivateKey,
        certificate: X509Certificate,
        timeoutMs: Int,
    ): AdbProtocolClient {
        return try {
            AdbProtocolClient.connect(
                host = host,
                port = port,
                privateKey = privateKey,
                certificate = certificate,
                timeoutMs = timeoutMs,
            )
        } catch (authErr: AdbAuthRejectedException) {
            throw authErr
        } catch (err: Throwable) {
            if (host == "127.0.0.1") throw err
            AdbProtocolClient.connect(
                host = "127.0.0.1",
                port = port,
                privateKey = privateKey,
                certificate = certificate,
                timeoutMs = timeoutMs,
            )
        }
    }

    private fun tryConnect(
        port: Int,
        privateKey: PrivateKey,
        certificate: X509Certificate,
        attempts: Int,
    ): AdbProtocolClient? {
        repeat(attempts) {
            try {
                return AdbProtocolClient.connect(
                    host = "127.0.0.1",
                    port = port,
                    privateKey = privateKey,
                    certificate = certificate,
                    timeoutMs = 4000,
                )
            } catch (authErr: AdbAuthRejectedException) {
                throw authErr
            } catch (_: Throwable) {
            }
            runCatching { Thread.sleep(350L) }
        }
        return null
    }

    // Never touch ADB_ENABLED (USB debugging); only recover adb_wifi_enabled on explicit Wi-Fi launch.
    internal fun canAutoReenableWirelessDebugging(
        sdkInt: Int,
        hasWriteSecureSettings: Boolean,
        bankPrivacyActive: Boolean,
        hasWifi: Boolean,
        backgroundWarm: Boolean,
    ): Boolean = sdkInt >= Build.VERSION_CODES.R &&
        !backgroundWarm &&
        hasWifi &&
        hasWriteSecureSettings &&
        !bankPrivacyActive

    private fun tryReenableWirelessDebugging(app: Context): AdbEndpoint? {
        val wrote = runCatching {
            Settings.Global.putInt(app.contentResolver, "adb_wifi_enabled", 1)
        }.getOrDefault(false)
        if (!wrote) return null
        runCatching { Thread.sleep(250L) }
        return AdbPorts.findWirelessConnectEndpoint(app, timeoutMs = 4500L)
    }

    internal fun isAuthRejected(error: Throwable?): Boolean {
        var cur = error
        var depth = 0
        while (cur != null && depth < 6) {
            if (cur is AdbAuthRejectedException) return true
            cur = cur.cause
            depth++
        }
        return false
    }

    internal fun handleAuthRejectedIfPresent(context: Context, error: Throwable?): Boolean {
        if (!isAuthRejected(error)) return false
        AdbPairClient.markPaired(context.applicationContext, false)
        return true
    }

    private fun isCurrentContract(service: ITetherService): Boolean {
        return runCatching { service.contractVersion == TetherUserService.CONTRACT_VERSION }
            .getOrDefault(false)
    }

    internal fun retireAndRespawn(app: Context, service: ITetherService): ITetherService? {
        val (apk, libs, _) = buildLaunchPaths(app)
        val secret = AdbHelperRegistry.secret(app)
        val future = AdbHelperRegistry.expectNew(clearLatest = false)
        val respawned = runCatching {
            service.respawnFromApk(apk, libs, app.packageName, secret)
        }.getOrDefault(false)
        if (respawned) {
            val upgraded = runCatching { future.get(8L, TimeUnit.SECONDS) }.getOrNull()
            AdbHelperRegistry.cancelWaiting(future)
            if (upgraded != null) {
                AdbPairClient.markHelperLaunchedThisBoot(app)
                val iface = ITetherService.Stub.asInterface(upgraded)
                if (isCurrentContract(iface)) return iface
            }
        } else {
            AdbHelperRegistry.cancelWaiting(future)
        }
        val canRelaunch = hasWifiTransport(app) ||
            AdbPairClient.getActiveTcpPortThisBoot(app) > 0 ||
            AdbPorts.isPortListening(AdbPairClient.getTcpPort(app), 150)
        if (!canRelaunch && runCatching { service.asBinder().pingBinder() }.getOrDefault(false)) {
            return service
        }
        runCatching { service.destroyService() }
        runCatching { Thread.sleep(450L) }
        return null
    }
}
