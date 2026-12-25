package com.follow.clash.tether

import android.os.Process
import com.follow.clash.RootHotspotManager
import com.follow.clash.adbpair.AdbAuthRejectedException
import com.follow.clash.adbpair.AdbPacket
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbProtocolClient
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.DataInputStream
import java.io.File
import java.io.IOException
import java.net.InetAddress
import java.net.ServerSocket
import java.security.KeyPairGenerator
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import kotlin.concurrent.thread

class TetherSecurityAndWatchdogTest {

    @Test
    fun softKillSwitchGraceTerminatesAtBounded24PollsUnlessVpnStarting() {
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 10,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 23,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 24,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = true,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 24,
                strictKillSwitch = false,
            ),
        )
    }

    @Test
    fun automationIdleTimeoutUsesMonotonicClockIndependentOfWallClockJumps() {
        // Wall clock jumped forward 10 hours, but monotonic elapsed is only 30s -> must NOT idle-stop
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.NONE,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 1_750_036_000_000L,
                sleepTimerEndMs = 0L,
                batteryGuardPercent = 0,
                batteryPercent = 80,
                isCharging = false,
                idleAutoStopMinutes = 5,
                clientCount = 0,
                zeroClientsSinceMs = 100_000L,
                monotonicNowMs = 130_000L,
            ),
        )
        // Monotonic elapsed reaches 5 minutes -> stops even if wall clock jumped backward
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 1_000L,
                sleepTimerEndMs = 0L,
                batteryGuardPercent = 0,
                batteryPercent = 80,
                isCharging = false,
                idleAutoStopMinutes = 5,
                clientCount = 0,
                zeroClientsSinceMs = 100_000L,
                monotonicNowMs = 400_000L,
            ),
        )
    }

    @Test
    fun readCommandOutputCapturesMergedOutputAndNeverHangsBeyondTimeout() {
        val isWindows = System.getProperty("os.name").orEmpty().lowercase().contains("win")
        val fastCmd = if (isWindows) {
            listOf("cmd", "/c", "echo hello-out && echo hello-err 1>&2")
        } else {
            listOf("sh", "-c", "echo hello-out; echo hello-err >&2")
        }
        val fastOut = TetherClientDiscovery.readCommandOutput(fastCmd, timeoutMs = 1500L)
        assertTrue(fastOut.contains("hello-out"))
        assertTrue(fastOut.contains("hello-err"))

        val javaBin = File(System.getProperty("java.home"), if (isWindows) "bin/java.exe" else "bin/java").absolutePath
        val hangCmd = listOf(javaBin, "-version")
        assertTrue(TetherClientDiscovery.readCommandOutput(hangCmd, timeoutMs = 1500L).isNotBlank())

        // Spawn a process that sleeps 10 seconds and verify readCommandOutput returns in < 2.2s
        val slowCmd = if (isWindows) {
            listOf("powershell", "-NoProfile", "-Command", "Write-Output 'partial'; Start-Sleep -Seconds 10")
        } else {
            listOf("sh", "-c", "echo partial; sleep 10")
        }
        val startNanos = System.nanoTime()
        TetherClientDiscovery.readCommandOutput(slowCmd, timeoutMs = 400L)
        val elapsedMs = (System.nanoTime() - startNanos) / 1_000_000L
        assertTrue("Expected non-blocking timeout < 2200ms, got ${elapsedMs}ms", elapsedMs < 2200L)
    }

    @Test
    fun shizukuUnbindRaceHelperDetectsStaleEpochAndInactiveSession() {
        assertTrue(
            ShizukuTetherManager.shouldUnbindAfterAsyncBind(
                entryEpoch = 3L,
                currentEpoch = 4L,
                isSessionActive = false,
                requireActive = false,
                isVpnRunning = true,
            ),
        )
        assertTrue(
            ShizukuTetherManager.shouldUnbindAfterAsyncBind(
                entryEpoch = 3L,
                currentEpoch = 3L,
                isSessionActive = false,
                requireActive = true,
                isVpnRunning = true,
            ),
        )
        assertFalse(
            ShizukuTetherManager.shouldUnbindAfterAsyncBind(
                entryEpoch = 3L,
                currentEpoch = 3L,
                isSessionActive = true,
                requireActive = true,
                isVpnRunning = true,
            ),
        )
    }

    @Test
    fun tetherBinderProviderAllowsOnlyShellRootAndSelfUid() {
        assertTrue(TetherBinderProvider.isAuthorizedCallerUid(Process.SHELL_UID, 10245))
        assertTrue(TetherBinderProvider.isAuthorizedCallerUid(Process.ROOT_UID, 10245))
        assertTrue(TetherBinderProvider.isAuthorizedCallerUid(10245, 10245))
        assertFalse(TetherBinderProvider.isAuthorizedCallerUid(10999, 10245))
        assertFalse(TetherBinderProvider.isAuthorizedCallerUid(1000, 10245))
        assertFalse(TetherBinderProvider.isAuthorizedCallerUid(-1, -1))
    }

    @Test
    fun launchCommandsStrictlyValidateInputsAndSingleQuoteHazardousPaths() {
        assertTrue(TetherLaunchCommands.isValidPackageName("com.follow.clash.dev"))
        assertFalse(TetherLaunchCommands.isValidPackageName("com.follow.clash;id"))
        assertFalse(TetherLaunchCommands.isValidPackageName("com.follow.clash\$(id)"))
        assertFalse(TetherLaunchCommands.isValidPackageName(""))

        val validSecret = "0123456789abcdef0123456789abcdef"
        assertTrue(TetherLaunchCommands.isValidSecret(validSecret))
        assertFalse(TetherLaunchCommands.isValidSecret("0123456789abcde")) // < 16 chars
        assertFalse(TetherLaunchCommands.isValidSecret("0123456789abcdef_not_hex"))

        assertNull(
            TetherLaunchCommands.buildRespawnCommand(
                apkPath = "/data/app/base.apk",
                libPath = "/data/app/lib/arm64",
                appProc = "app_process64",
                packageName = "com.follow.clash;rm",
                secret = validSecret,
            ),
        )

        val trickyApk = "/data/app/~~a'b\$HOME`id`\"c==/com.follow.clash/base.apk"
        val trickyLibs = "$trickyApk!/lib/arm64-v8a:/data/app/lib's"
        assertEquals(
            "'/data/app/~~a'\\''b\$HOME`id`\"c==/com.follow.clash/base.apk'",
            TetherLaunchCommands.posixSingleQuote(trickyApk),
        )

        val respawn = TetherLaunchCommands.buildRespawnCommand(
            apkPath = trickyApk,
            libPath = trickyLibs,
            appProc = "app_process64",
            packageName = "com.follow.clash",
            secret = validSecret,
        )
        val adbCmd = TetherLaunchCommands.buildAdbLaunchCommand(
            apkPath = trickyApk,
            libPath = trickyLibs,
            appProc = "app_process64",
            packageName = "com.follow.clash",
            secret = validSecret,
            logFile = "/data/local/tmp/flclash_tether.log",
        )
        val rootScript = TetherLaunchCommands.buildRootLaunchScript(
            apkPath = trickyApk,
            libPath = trickyLibs,
            appProc = "app_process64",
            packageName = "com.follow.clash",
            secret = validSecret,
            logFile = "/data/local/tmp/flclash_tether.log",
        )
        assertNotNull(respawn)
        assertNotNull(adbCmd)
        assertNotNull(rootScript)
        assertFalse("Must not use outer double-quoted sh -c", respawn!!.contains("sh -c \""))
        assertFalse("Must not use outer double-quoted sh -c", adbCmd!!.contains("sh -c \""))
        assertFalse("Must not use outer double-quoted su 2000 -c", rootScript!!.contains("su 2000 -c \""))
    }

    @Test
    fun rootHotspotExcludesUpstreamWlan0DefaultRouteAndHonorsPersistedCleanupFlag() {
        val routeTableAll = """
            default via 192.168.1.1 dev wlan0 table 1022 proto static mtu 1500
            default via 10.64.0.1 dev rmnet_data1 table 1015 proto static
            192.168.43.0/24 dev swlan0 proto kernel scope link src 192.168.43.1
            default dev tun0 table 1030 proto static scope link
        """.trimIndent()
        val upstreams = RootHotspotManager.parseUpstreamDefaultRouteIfaces(routeTableAll)
        assertEquals(setOf("wlan0", "rmnet_data1"), upstreams)

        val filtered = RootHotspotManager.filterDownstreamInterfaces(
            candidateIfaces = listOf("wlan0", "swlan0", "rndis0", "tun0"),
            tunIface = "tun0",
            upstreamDefaultIfaces = upstreams,
        )
        assertEquals(listOf("swlan0", "rndis0"), filtered)

        val enableScript = RootHotspotManager.buildEnableScript()
        assertTrue(enableScript.contains("ip -4 route show table all"))
        assertTrue(enableScript.contains("UPSTREAM_IFACES"))

        assertTrue(RootHotspotManager.shouldCleanupOnDisableIfActive(inMemoryActive = false, persistedActive = true))
        assertTrue(RootHotspotManager.shouldCleanupOnDisableIfActive(inMemoryActive = true, persistedActive = false))
        assertFalse(RootHotspotManager.shouldCleanupOnDisableIfActive(inMemoryActive = false, persistedActive = false))
    }

    @Test
    fun softApTimeoutControllerPersistsBeforeZeroWriteAndRecoversOrphanedCrashState() {
        var globalTimeout: Int? = 1
        var persistedTimeout: Int? = null
        val storage = object : TetherSoftApHelper.TimeoutStorage {
            override fun readGlobalTimeout(): Int? = globalTimeout
            override fun writeGlobalTimeout(value: Int): Boolean {
                globalTimeout = value
                return true
            }
            override fun readPersistedTimeout(): Int? = persistedTimeout
            override fun writePersistedTimeout(value: Int) {
                persistedTimeout = value
            }
            override fun clearPersistedTimeout() {
                persistedTimeout = null
            }
        }

        val firstSession = TetherSoftApHelper.KeepAwakeAndTimeoutController()
        firstSession.disableIdleTimeoutWithStorage(storage)
        assertEquals(0, globalTimeout)
        assertEquals("Must persist original timeout=1 before writing 0", 1, persistedTimeout)

        // Simulate crash + restarted controller calling disableIdleTimeout again while global is still 0
        val secondSessionAfterCrash = TetherSoftApHelper.KeepAwakeAndTimeoutController()
        secondSessionAfterCrash.disableIdleTimeoutWithStorage(storage)
        assertEquals("Must not clobber persisted timeout=1 with crashed 0", 1, persistedTimeout)

        // Simulate another crash, then hotspot confirmed inactive -> restoreOrphanedTimeoutIfNeeded
        assertTrue(TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(storage))
        assertEquals(1, globalTimeout)
        assertNull(persistedTimeout)
        assertFalse(TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(storage))
    }

    @Test
    fun adbProtocolClientThrowsAdbAuthRejectedExceptionWhenDeviceRejectsPublicKey() {
        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val kp = kpg.generateKeyPair()
        val certDer = AdbPairClient.buildSelfSignedX509Der(kp)
        val cert = CertificateFactory.getInstance("X.509")
            .generateCertificate(ByteArrayInputStream(certDer)) as X509Certificate

        val server = ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))
        val token = ByteArray(20) { (it + 7).toByte() }
        val serverThread = thread {
            server.use { srv ->
                srv.accept().use { sock ->
                    val input = DataInputStream(sock.inputStream)
                    val output = sock.outputStream
                    assertEquals(AdbProtocolClient.A_CNXN, AdbProtocolClient.readPacket(input).command)
                    // 1. Challenge -> expect AUTH_SIGNATURE
                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(AdbProtocolClient.A_AUTH, AdbProtocolClient.AUTH_TOKEN, 0, token),
                    )
                    val sigPkt = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.AUTH_SIGNATURE, sigPkt.arg0)
                    // 2. Reject signature -> expect AUTH_RSAPUBLICKEY
                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(AdbProtocolClient.A_AUTH, AdbProtocolClient.AUTH_TOKEN, 0, token),
                    )
                    val pubPkt = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.AUTH_RSAPUBLICKEY, pubPkt.arg0)
                    // 3. Reject RSA public key -> client must throw AdbAuthRejectedException
                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(AdbProtocolClient.A_AUTH, AdbProtocolClient.AUTH_TOKEN, 0, token),
                    )
                }
            }
        }

        try {
            AdbProtocolClient.connect(
                host = "127.0.0.1",
                port = server.localPort,
                privateKey = kp.private,
                certificate = cert,
                timeoutMs = 4000,
            )
            fail("Expected AdbAuthRejectedException")
        } catch (rejected: AdbAuthRejectedException) {
            assertTrue(rejected.message.orEmpty().contains("ADB authentication rejected by device"))
            assertTrue(AdbTetherLauncher.isAuthRejected(rejected))
            assertTrue(AdbTetherLauncher.isAuthRejected(IOException("wrap", rejected)))
        }
        serverThread.join(4000)
    }

    @Test
    fun manifestAndBackupXmlRulesEnforceSecurityInvariants() {
        val manifestText = File("src/main/AndroidManifest.xml").readText()
        assertFalse(
            "QuickActionActivity must not expose TOGGLE_HOTSPOT intent-filter",
            manifestText.contains(".action.TOGGLE_HOTSPOT"),
        )

        val expectedExclusions = listOf(
            """domain="file" path="adbpair"""",
            """domain="sharedpref" path="flclash_adb_helper.xml"""",
            """domain="sharedpref" path="flclash_shizuku_tether.xml"""",
            """domain="sharedpref" path="flclash_dev_privacy.xml"""",
            """domain="sharedpref" path="flclash_quick_action_auth.xml"""",
        )
        val backupXml = File("src/main/res/xml/backup_rules.xml").readText()
        val extractionXml = File("src/main/res/xml/data_extraction_rules.xml").readText()
        val cloudSection = extractionXml.substringAfter("<cloud-backup>").substringBefore("</cloud-backup>")
        val transferSection = extractionXml.substringAfter("<device-transfer>").substringBefore("</device-transfer>")

        for (rule in expectedExclusions) {
            assertTrue("backup_rules.xml missing $rule", backupXml.contains(rule))
            assertTrue("data_extraction_rules.xml cloud-backup missing $rule", cloudSection.contains(rule))
            assertTrue("data_extraction_rules.xml device-transfer missing $rule", transferSection.contains(rule))
        }
    }

    @Test
    fun autoReenableWirelessDebuggingRequiresExplicitWifiLaunchPermissionAndNoBankPrivacy() {
        assertTrue(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 34,
                hasWriteSecureSettings = true,
                bankPrivacyActive = false,
                hasWifi = true,
                backgroundWarm = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 34,
                hasWriteSecureSettings = true,
                bankPrivacyActive = true,
                hasWifi = true,
                backgroundWarm = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 34,
                hasWriteSecureSettings = true,
                bankPrivacyActive = false,
                hasWifi = true,
                backgroundWarm = true,
            ),
        )
        assertFalse(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 34,
                hasWriteSecureSettings = true,
                bankPrivacyActive = false,
                hasWifi = false,
                backgroundWarm = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 34,
                hasWriteSecureSettings = false,
                bankPrivacyActive = false,
                hasWifi = true,
                backgroundWarm = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.canAutoReenableWirelessDebugging(
                sdkInt = 29,
                hasWriteSecureSettings = true,
                bankPrivacyActive = false,
                hasWifi = true,
                backgroundWarm = false,
            ),
        )
    }

    @Test
    fun upstreamLeakTrackerDebouncesTransientLeaksWithSoftRelockBeforeRequiringHeal() {
        val tracker = UpstreamLeakTracker(
            startupGraceMs = 6_000L,
            leakStrikeLimit = 3,
            minStrikeIntervalMs = 1_500L,
        )
        tracker.markReady(10_000L)

        assertEquals(
            UpstreamHealthDecision.HEALTHY,
            tracker.evaluate("testtun0", "rmnet_data0", 15_999L),
        )
        assertEquals(
            UpstreamHealthDecision.RELOCK_PREFER_TEST,
            tracker.evaluate("testtun0", "rmnet_data0", 16_000L),
        )
        assertEquals(
            UpstreamHealthDecision.HOLD_COOLDOWN,
            tracker.evaluate("testtun0", "rmnet_data0", 16_150L),
        )
        assertEquals(
            UpstreamHealthDecision.HOLD_COOLDOWN,
            tracker.evaluate("testtun0", "rmnet_data0", 17_499L),
        )
        assertEquals(
            UpstreamHealthDecision.RELOCK_PREFER_TEST,
            tracker.evaluate("testtun0", "rmnet_data0", 17_500L),
        )
        assertEquals(
            UpstreamHealthDecision.HOLD_COOLDOWN,
            tracker.evaluate("testtun0", "rmnet_data0", 18_000L),
        )
        assertEquals(
            UpstreamHealthDecision.HEAL_REQUIRED,
            tracker.evaluate("testtun0", "rmnet_data0", 19_000L),
        )
        assertEquals(
            UpstreamHealthDecision.HEAL_REQUIRED,
            tracker.evaluate("testtun0", "rmnet_data0", 19_005L),
        )

        assertEquals(
            UpstreamHealthDecision.HEALTHY,
            tracker.evaluate("testtun0", "testtun0", 22_000L),
        )
        assertEquals(
            UpstreamHealthDecision.RELOCK_PREFER_TEST,
            tracker.evaluate("testtun0", "rmnet_data0", 24_000L),
        )

        assertEquals(
            UpstreamHealthDecision.HEALTHY,
            tracker.evaluate("testtun0", "", 25_000L),
        )
        assertEquals(
            UpstreamHealthDecision.RELOCK_PREFER_TEST,
            tracker.evaluate("testtun0", "rmnet_data0", 27_000L),
        )
    }

    @Test
    fun watchdogHelperBinderLivenessChecksNullSafely() {
        assertFalse(ShizukuTetherWatchdog.isHelperBinderAlive(null))
    }

    @Test
    fun softApBounceGuardAndBlocklistDiffPreventUnnecessaryApDisruptions() {
        assertFalse(TetherNetworkBridge.shouldBounceSoftApAfterUpstreamWait("testtun0", null))
        assertFalse(TetherNetworkBridge.shouldBounceSoftApAfterUpstreamWait("testtun0", ""))
        assertFalse(TetherNetworkBridge.shouldBounceSoftApAfterUpstreamWait("testtun0", "testtun0"))
        assertTrue(TetherNetworkBridge.shouldBounceSoftApAfterUpstreamWait("testtun0", "rmnet_data0"))

        assertFalse(TetherSoftApHelper.shouldApplySoftApBlockedMacs(emptySet(), emptySet()))
        assertFalse(
            TetherSoftApHelper.shouldApplySoftApBlockedMacs(
                setOf("aa:bb:cc:dd:ee:01"),
                setOf("aa:bb:cc:dd:ee:01"),
            ),
        )
        assertTrue(
            TetherSoftApHelper.shouldApplySoftApBlockedMacs(
                emptySet(),
                setOf("aa:bb:cc:dd:ee:01"),
            ),
        )
        assertTrue(TetherSoftApHelper.shouldApplySoftApBlockedMacs(null, emptySet()))
    }

    @Test
    fun tetherQuicMatchesMainTunAndRootHotspotAvoidsNetdRule18000() {
        assertFalse(ShizukuTetherStatusAndDiag.shouldAllowTetherQuic(optimize4gPreset = true))
        assertTrue(ShizukuTetherStatusAndDiag.shouldAllowTetherQuic(optimize4gPreset = false))
        assertEquals("17900", RootHotspotManager.RULE_PREF)
        assertTrue(RootHotspotManager.buildEnableScript().contains("pref 17900"))
        assertFalse(RootHotspotManager.buildEnableScript().contains("pref 18000"))

        assertTrue(
            AdbTetherLauncher.shouldAutoPromoteTcpOnWifi(
                tcpModeEnabled = true,
                hasWifi = true,
                hotspotActive = false,
                tcpPortListening = false,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldAutoPromoteTcpOnWifi(
                tcpModeEnabled = true,
                hasWifi = true,
                hotspotActive = true,
                tcpPortListening = false,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldAutoPromoteTcpOnWifi(
                tcpModeEnabled = true,
                hasWifi = true,
                hotspotActive = false,
                tcpPortListening = true,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldAutoPromoteTcpOnWifi(
                tcpModeEnabled = true,
                hasWifi = true,
                hotspotActive = false,
                tcpPortListening = false,
                bankPrivacyActive = true,
            ),
        )
    }

    @Test
    fun waitForTcpPortReadyPollsAsyncAdbdRestartBeforeReturning() {
        var polls = 0
        val sleeps = mutableListOf<Long>()
        val ready = AdbTetherLauncher.waitForTcpPortReady(
            checkPort = {
                polls++
                polls >= 4
            },
            sleepMs = { sleeps += it },
            maxAttempts = 10,
            intervalMs = 150L,
        )
        assertTrue(ready)
        assertEquals(4, polls)
        assertEquals(listOf(150L, 150L, 150L), sleeps)

        var timeoutPolls = 0
        val timedOut = AdbTetherLauncher.waitForTcpPortReady(
            checkPort = {
                timeoutPolls++
                false
            },
            sleepMs = {},
            maxAttempts = 5,
            intervalMs = 150L,
        )
        assertFalse(timedOut)
        assertEquals(5, timeoutPolls)
    }

    @Test
    fun watchdogDelayBacksOffOnlyWhenScreenOffAndSteadilyHealthy() {
        assertEquals(
            ShizukuTetherWatchdog.WATCHDOG_INTERVAL_MS,
            ShizukuTetherWatchdog.computeWatchdogDelayMs(
                screenInteractive = true,
                action = ShizukuTetherManager.WatchdogAction.HEALTHY,
                hotspotUp = true,
                consecutiveHealthyTicks = 10,
            ),
        )
        assertEquals(
            ShizukuTetherWatchdog.WATCHDOG_INTERVAL_MS,
            ShizukuTetherWatchdog.computeWatchdogDelayMs(
                screenInteractive = false,
                action = ShizukuTetherManager.WatchdogAction.HEALTHY,
                hotspotUp = true,
                consecutiveHealthyTicks = ShizukuTetherWatchdog.WATCHDOG_HEALTHY_BACKOFF_TICKS - 1,
            ),
        )
        assertEquals(
            ShizukuTetherWatchdog.WATCHDOG_SCREEN_OFF_INTERVAL_MS,
            ShizukuTetherWatchdog.computeWatchdogDelayMs(
                screenInteractive = false,
                action = ShizukuTetherManager.WatchdogAction.HEALTHY,
                hotspotUp = true,
                consecutiveHealthyTicks = ShizukuTetherWatchdog.WATCHDOG_HEALTHY_BACKOFF_TICKS,
            ),
        )
        assertEquals(
            ShizukuTetherWatchdog.WATCHDOG_INTERVAL_MS,
            ShizukuTetherWatchdog.computeWatchdogDelayMs(
                screenInteractive = false,
                action = ShizukuTetherManager.WatchdogAction.HEAL,
                hotspotUp = true,
                consecutiveHealthyTicks = 10,
            ),
        )
    }

    @Test
    fun batteryCacheRefreshHonorsFortyFiveSecondTtl() {
        assertTrue(
            ShizukuTetherWatchdog.shouldRefreshBatteryCache(
                lastReadMonoMs = 0L,
                nowMonoMs = 5_000L,
                cachedPercent = -1,
            ),
        )
        assertFalse(
            ShizukuTetherWatchdog.shouldRefreshBatteryCache(
                lastReadMonoMs = 10_000L,
                nowMonoMs = 54_999L,
                cachedPercent = 65,
            ),
        )
        assertTrue(
            ShizukuTetherWatchdog.shouldRefreshBatteryCache(
                lastReadMonoMs = 10_000L,
                nowMonoMs = 55_000L,
                cachedPercent = 65,
            ),
        )
    }

    @Test
    fun newClientAlertCooldownSuppressesReconnectSpamPerMac() {
        val cooldowns = mutableMapOf<String, Long>()
        assertTrue(
            ShizukuTetherWatchdog.shouldEmitNewClientAlert(
                mac = "AA:BB:CC:DD:EE:FF",
                nowMonoMs = 10_000L,
                lastAlertByMac = cooldowns,
            ),
        )
        assertFalse(
            ShizukuTetherWatchdog.shouldEmitNewClientAlert(
                mac = "aa:bb:cc:dd:ee:ff",
                nowMonoMs = 10_000L + ShizukuTetherWatchdog.NEW_CLIENT_ALERT_COOLDOWN_MS - 1L,
                lastAlertByMac = cooldowns,
            ),
        )
        assertTrue(
            ShizukuTetherWatchdog.shouldEmitNewClientAlert(
                mac = "11:22:33:44:55:66",
                nowMonoMs = 20_000L,
                lastAlertByMac = cooldowns,
            ),
        )
        assertTrue(
            ShizukuTetherWatchdog.shouldEmitNewClientAlert(
                mac = "aa:bb:cc:dd:ee:ff",
                nowMonoMs = 10_000L + ShizukuTetherWatchdog.NEW_CLIENT_ALERT_COOLDOWN_MS,
                lastAlertByMac = cooldowns,
            ),
        )
    }

    @Test
    fun upstreamLeakTrackerRecoversFromSustainedDroppedEmptyUpstream() {
        val tracker = UpstreamLeakTracker(
            startupGraceMs = 6_000L,
            leakStrikeLimit = 3,
            minStrikeIntervalMs = 1_500L,
            missingStrikeLimit = 4,
        )
        tracker.markReady(10_000L)

        // Strike 1 absorbs a single transient empty blip
        assertEquals(UpstreamHealthDecision.HEALTHY, tracker.evaluate("testtun0", "", 16_000L))
        // Within cooldown -> HOLD_COOLDOWN
        assertEquals(UpstreamHealthDecision.HOLD_COOLDOWN, tracker.evaluate("testtun0", "", 16_500L))
        // Strike 2 & 3 softly relock setPreferTestNetworks without dropping Wi-Fi
        assertEquals(UpstreamHealthDecision.RELOCK_PREFER_TEST, tracker.evaluate("testtun0", null, 17_500L))
        assertEquals(UpstreamHealthDecision.RELOCK_PREFER_TEST, tracker.evaluate("testtun0", "", 19_000L))
        // Strike 4 escalates to HEAL_REQUIRED so laptop escapes No-internet deadlock
        assertEquals(UpstreamHealthDecision.HEAL_REQUIRED, tracker.evaluate("testtun0", "", 20_500L))
        // Recovering back onto testtun0 clears missing strike history
        assertEquals(UpstreamHealthDecision.HEALTHY, tracker.evaluate("testtun0", "testtun0", 22_000L))
        assertEquals(UpstreamHealthDecision.HEALTHY, tracker.evaluate("testtun0", "", 24_000L))
    }

    @Test
    fun watchdogToleratesSingleTransientSvcIpcHiccupWhenBinderAlive() {
        // First transient miss with live binder stays HEALTHY instead of ripping down Core.stopTetherTun
        assertEquals(
            ShizukuTetherManager.WatchdogAction.HEALTHY,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
                strictKillSwitch = true,
                transientSvcMisses = 0,
                transientSvcGraceLimit = ShizukuTetherWatchdog.WATCHDOG_SVC_TRANSIENT_GRACE,
            ),
        )
        // Second consecutive miss escalates to REATTACH_HELPER
        assertEquals(
            ShizukuTetherManager.WatchdogAction.REATTACH_HELPER,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
                strictKillSwitch = true,
                transientSvcMisses = 1,
                transientSvcGraceLimit = ShizukuTetherWatchdog.WATCHDOG_SVC_TRANSIENT_GRACE,
            ),
        )
        // Dead binder (graceLimit = 0) escalates immediately
        assertEquals(
            ShizukuTetherManager.WatchdogAction.REATTACH_HELPER,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
                strictKillSwitch = true,
                transientSvcMisses = 0,
                transientSvcGraceLimit = 0,
            ),
        )
    }

    @Test
    fun rootHotspotIncludesDnsDnatKillSwitchIpv6DropMssClampAndMacBlocking() {
        val blocked = listOf("AA:BB:CC:DD:EE:01", "not-a-mac; rm -rf /", "00:00:00:00:00:00")
        assertEquals(listOf("aa:bb:cc:dd:ee:01"), RootHotspotManager.sanitizeBlockedMacs(blocked))

        val enable = RootHotspotManager.buildEnableScript(blockedMacs = blocked)
        assertTrue(enable.contains("FLCLASH_HOTSPOT_DNS"))
        assertTrue(enable.contains("--dport 53 -j DNAT --to-destination 1.1.1.1:53"))
        assertTrue(enable.contains("FLCLASH_HOTSPOT_FWD"))
        assertTrue(enable.contains("! -o \"\$TUN_IF\""))
        assertTrue(enable.contains("FLCLASH_HOTSPOT_FWD6"))
        assertTrue(enable.contains("ip6tables"))
        assertTrue(enable.contains("FLCLASH_HOTSPOT_MSS"))
        assertTrue(enable.contains("--clamp-mss-to-pmtu"))
        assertTrue(enable.contains("-m mac --mac-source \"aa:bb:cc:dd:ee:01\" -j DROP"))
        assertFalse(enable.contains("rm -rf"))

        val disable = RootHotspotManager.buildDisableScript()
        assertTrue(disable.contains("FLCLASH_HOTSPOT_DNS"))
        assertTrue(disable.contains("FLCLASH_HOTSPOT_NAT"))
        assertTrue(disable.contains("FLCLASH_HOTSPOT_FWD"))
        assertTrue(disable.contains("FLCLASH_HOTSPOT_MSS"))
        assertTrue(disable.contains("FLCLASH_HOTSPOT_FWD6"))

        val rawClients = """
            ===UPSTREAM===
            wlan0
            rmnet_data1
            ===NEIGH===
            wlan0 192.168.1.50 lladdr 11:22:33:44:55:66 REACHABLE
            swlan0 192.168.43.1 lladdr aa:aa:aa:aa:aa:01 REACHABLE
            swlan0 192.168.43.25 lladdr aa:bb:cc:dd:ee:10 REACHABLE
            swlan0 192.168.43.26 lladdr aa:bb:cc:dd:ee:11 FAILED
            rndis0 192.168.42.99 lladdr aa:bb:cc:dd:ee:12 STALE
            ===LEASES===
            1730000000 aa:bb:cc:dd:ee:10 192.168.43.25 Huy-Laptop 01:aa:bb
            1730000000 aa:bb:cc:dd:ee:12 192.168.42.99 * 01:aa:bb
        """.trimIndent()
        val clients = RootHotspotManager.parseRootClientsOutput(rawClients)
        assertEquals(2, clients.size)
        assertEquals(
            mapOf("ip" to "192.168.43.25", "mac" to "aa:bb:cc:dd:ee:10", "hostname" to "Huy-Laptop"),
            clients[0],
        )
        assertEquals(
            mapOf("ip" to "192.168.42.99", "mac" to "aa:bb:cc:dd:ee:12", "hostname" to ""),
            clients[1],
        )
    }

    @Test
    fun rootHotspotColdLaunchCleanupTunTableParsingAndIptablesIpv6Teardown() {
        assertTrue(
            RootHotspotManager.shouldCleanupOnAppLaunch(
                inMemoryActive = false,
                persistedActive = true,
                isVpnRunning = false,
            ),
        )
        assertFalse(
            RootHotspotManager.shouldCleanupOnAppLaunch(
                inMemoryActive = false,
                persistedActive = true,
                isVpnRunning = true,
            ),
        )
        assertFalse(
            RootHotspotManager.shouldCleanupOnAppLaunch(
                inMemoryActive = true,
                persistedActive = true,
                isVpnRunning = false,
            ),
        )
        assertFalse(
            RootHotspotManager.shouldCleanupOnAppLaunch(
                inMemoryActive = false,
                persistedActive = false,
                isVpnRunning = false,
            ),
        )

        val routeTableAll = """
            local 198.18.0.1 dev tun0 table local proto kernel scope host src 198.18.0.1
            198.18.0.0/30 dev tun0 table main proto kernel scope link src 198.18.0.1
            default dev tun01 table 1099 proto static scope link
            10.0.0.0/8 dev tun0 table 1020 proto static scope link
            default dev tun0 table 1030 proto static scope link
        """.trimIndent()
        assertEquals("1030", RootHotspotManager.parseTunRouteTable(routeTableAll, "tun0"))
        assertEquals("1099", RootHotspotManager.parseTunRouteTable(routeTableAll, "tun01"))

        val splitRouteOnly = """
            local 198.18.0.1 dev tun0 table local proto kernel scope host
            0.0.0.0/1 dev tun0 table 1042 proto static scope link
        """.trimIndent()
        assertEquals("1042", RootHotspotManager.parseTunRouteTable(splitRouteOnly, "tun0"))
        assertNull(
            RootHotspotManager.parseTunRouteTable(
                "local 198.18.0.1 dev tun0 table local proto kernel scope host",
                "tun0",
            ),
        )

        val enableScript = RootHotspotManager.buildEnableScript()
        assertFalse(enableScript.contains("\$0 ~ (\"dev \" dev)"))
        assertTrue(enableScript.contains("\$(i+1)==dev"))
        assertTrue(enableScript.contains("t!=\"local\" && t!=\"main\""))
        assertTrue(enableScript.contains("FLCLASH_NO_HOTSPOT_IFACE"))
        assertTrue(enableScript.contains("APPLIED_COUNT"))
        assertTrue(enableScript.contains("softap"))
        assertTrue(enableScript.contains("ap_br_"))
        assertTrue(RootHotspotManager.CLIENT_CACHE_MS >= 20_000L)
        assertEquals(
            listOf("softap0", "ap_br_wlan0", "ap_br_softap0", "swlan0"),
            RootHotspotManager.filterDownstreamInterfaces(
                candidateIfaces = listOf("wlan0", "softap0", "ap_br_wlan0", "ap_br_softap0", "swlan0", "tun0", "rmnet_data0"),
                tunIface = "tun0",
                upstreamDefaultIfaces = setOf("wlan0", "rmnet_data0"),
            ),
        )

        val blockCmd = TetherSoftApHelper.buildApplyIptablesBlockCmd(
            setOf("AA:BB:CC:DD:EE:01", "not-a-mac; id"),
        )
        assertTrue(blockCmd.contains("iptables -w 2 -N FLCLASH_CLIENT_BLOCK"))
        assertTrue(blockCmd.contains("iptables -w 2 -A FLCLASH_CLIENT_BLOCK -m mac --mac-source 'aa:bb:cc:dd:ee:01' -j DROP"))
        assertTrue(blockCmd.contains("ip6tables -w 2 -N FLCLASH_CLIENT_BLOCK"))
        assertTrue(blockCmd.contains("ip6tables -w 2 -A FLCLASH_CLIENT_BLOCK -m mac --mac-source 'aa:bb:cc:dd:ee:01' -j DROP 2>/dev/null || true"))
        assertTrue(blockCmd.contains("rc=\$?"))
        assertTrue(blockCmd.endsWith("exit \$rc"))
        assertFalse(blockCmd.contains("not-a-mac"))

        val clearCmd = TetherSoftApHelper.buildClearIptablesBlockCmd()
        assertTrue(clearCmd.contains("iptables -w 2 -D FORWARD -j FLCLASH_CLIENT_BLOCK"))
        assertTrue(clearCmd.contains("iptables -w 2 -F FLCLASH_CLIENT_BLOCK"))
        assertTrue(clearCmd.contains("iptables -w 2 -X FLCLASH_CLIENT_BLOCK"))
        assertTrue(clearCmd.contains("ip6tables -w 2 -D FORWARD -j FLCLASH_CLIENT_BLOCK"))
        assertTrue(clearCmd.contains("ip6tables -w 2 -F FLCLASH_CLIENT_BLOCK"))
        assertTrue(clearCmd.contains("ip6tables -w 2 -X FLCLASH_CLIENT_BLOCK"))

        val appManifest = File("src/main/AndroidManifest.xml").readText()
        val serviceManifest = File("../service/src/main/AndroidManifest.xml").readText()
        assertTrue(appManifest.contains("android.permission.FOREGROUND_SERVICE_SYSTEM_EXEMPTED"))
        assertTrue(serviceManifest.contains("android:foregroundServiceType=\"systemExempted\""))
        assertFalse(serviceManifest.contains("android:value=\"vpn\""))
        assertTrue(serviceManifest.contains("android:value=\"proxy\""))
    }
}
