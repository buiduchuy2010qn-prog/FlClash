package com.follow.clash.tether

import android.content.ContextWrapper
import android.os.IBinder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.File
import java.lang.reflect.Proxy
import java.nio.file.Files

class TetherStabilityHardeningTest {

    @Test
    fun aidlTransactionIdsPreserveExistingSlotsAndMatchShizukuDestroy() {
        val stubClass = ITetherService.Stub::class.java
        fun txCode(fieldName: String): Int {
            val field = stubClass.getDeclaredField(fieldName)
            field.isAccessible = true
            return field.getInt(null)
        }
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 0, txCode("TRANSACTION_bindParentDeath"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 6, txCode("TRANSACTION_getContractVersion"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 8, txCode("TRANSACTION_destroyService"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 9, txCode("TRANSACTION_respawnFromApk"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 21, txCode("TRANSACTION_prepareTestTun"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 22, txCode("TRANSACTION_activateTetherHotspot"))
        assertEquals(IBinder.FIRST_CALL_TRANSACTION + 23, txCode("TRANSACTION_updateSoftApConfigEx"))
        assertEquals(16777115, txCode("TRANSACTION_destroy"))
    }

    @Test
    fun parseDumpsysUpstreamsHandlesAllFivePatternsMultiLineAndIgnoresHistoryLogs() {
        val dump = """
            Tethering:
              Upstream wanted: true
              Current upstream interface(s): [testtun16]
              Current upstream interface(s): [rmnet_data0]
              Upstream interface: wlan0
              mCurrentUpstreamIfaceSet=InterfaceSet[testtun18, rmnet_data1]
              Current upstream: NetworkStateSnapshot{network=105, linkProperties={InterfaceName: testtun12 LinkAddresses: [10.129.0.1/24]}}
              Selected upstream: ccmni0
              Active upstream: [testtun19]
              Current upstream: CustomAgent{no_iface_here=1}
              upstreamIface=testtun7
              upstreamIfaceName: rmnet_data2
              Upstream: InterfaceParams{name=testtun9, index=42}
              Upstream: 44 (testtun11)
              preferredUpstreamIfaceTypes: [WIFI, MOBILE]
            Log:
              2026-12-24T10:15:32.123 - chooseUpstreamType: upstream=rmnet_legacy0
              12-24 10:15:32.123 chooseUpstreamType: upstream=rmnet_legacy1
              Rec[0]: time=1000 upstream=rmnet_legacy2
        """.trimIndent()

        val parsed = TetherUpstreamInspector.parseDumpsysCurrentUpstreams(dump)
        assertEquals(
            listOf(
                "testtun16",
                "rmnet_data0",
                "wlan0",
                "testtun18",
                "rmnet_data1",
                "testtun12",
                "ccmni0",
                "testtun19",
                "testtun7",
                "rmnet_data2",
                "testtun9",
                "testtun11",
            ),
            parsed,
        )
        assertFalse(parsed.contains("CustomAgent"))
        assertFalse(parsed.contains("rmnet_legacy0"))
        assertFalse(parsed.contains("rmnet_legacy1"))
        assertFalse(parsed.contains("rmnet_legacy2"))
        assertFalse(parsed.contains("true"))
        assertFalse(parsed.contains("WIFI"))
    }

    @Test
    fun liveSysClassNetFilterAndAllMatchUpstreamCheckEliminateBlindSpots() {
        val sysDir = Files.createTempDirectory("flclash-sysnet").toFile()
        try {
            File(sysDir, "lo").mkdir()
            File(sysDir, "testtun16").mkdir()
            File(sysDir, "testtun16/flags").writeText("0x1091\n")
            File(sysDir, "rmnet_data0").mkdir()
            File(sysDir, "rmnet_data0/flags").writeText("0x1090\n")

            val live = TetherUpstreamInspector.parseDumpsysCurrentUpstreams(
                "Current upstream interface(s): [testtun16, stale99, rmnet_data0]",
                liveIfaceFilter = { iface -> TetherUpstreamInspector.isSysClassNetPresent(iface, sysDir) },
            )
            assertEquals(listOf("testtun16", "rmnet_data0"), live)
            assertFalse(TetherUpstreamInspector.areAllUpstreamsLockedToExpected("testtun16", live))
            assertEquals("rmnet_data0", TetherUpstreamInspector.selectPrimaryObservedUpstream("testtun16", live))

            assertTrue(TetherUpstreamInspector.areAllUpstreamsLockedToExpected("testtun16", listOf("testtun16")))
            assertTrue(TetherUpstreamInspector.areAllUpstreamsLockedToExpected("testtun16", listOf("TESTTUN16")))
            assertFalse(TetherUpstreamInspector.areAllUpstreamsLockedToExpected("testtun16", emptyList()))
            assertNull(TetherUpstreamInspector.selectPrimaryObservedUpstream("testtun16", emptyList()))

            assertEquals(true, TetherUpstreamInspector.isSysClassNetUp("testtun16", sysDir))
            assertEquals(false, TetherUpstreamInspector.isSysClassNetUp("rmnet_data0", sysDir))
            assertEquals(false, TetherUpstreamInspector.isSysClassNetUp("missing0", sysDir))

            for (emptyDump in listOf(
                "Current upstream interface(s): []\n",
                "Current upstream interface(s): [null]\n",
                "Current upstream interface(s): [none]\n",
                "Current upstream interface(s): null\n",
                "Current upstream interface(s): none\n",
            )) {
                val emptyProbe = TetherUpstreamInspector.probeDumpsysUpstreams(emptyDump)
                assertTrue("Expected empty upstreams for $emptyDump", emptyProbe.upstreams.isEmpty())
                assertTrue("Expected explicitEmptyReported for $emptyDump", emptyProbe.explicitEmptyReported)
            }
            val activeProbe = TetherUpstreamInspector.probeDumpsysUpstreams("Current upstream interface(s): [testtun16]\n")
            assertEquals(listOf("testtun16"), activeProbe.upstreams)
            assertFalse(activeProbe.explicitEmptyReported)
        } finally {
            sysDir.deleteRecursively()
        }
    }

    @Test
    fun activateHotspotFailsClosedWhenUpstreamDoesNotLockAcrossColdReuseAndNullObserved() {
        var starts = 0
        try {
            TetherDownstreamController.activateHotspotWithVerification(
                reusedActiveSession = false,
                apAlreadyActive = false,
                stopConflicting = {},
                startSoftApAndDownstreams = { starts++ },
                markWifiActiveAndStartExtras = {},
                verifyUpstream = { false },
                queryObservedUpstreams = { listOf("testtun0", "rmnet_data0") },
                expectedIface = "testtun0",
                onObservedPrimary = {},
            )
            fail("Expected fail-closed error on dual upstream leak")
        } catch (err: IllegalStateException) {
            assertTrue(err.message.orEmpty().contains("Upstream failed to lock"))
            assertTrue(err.message.orEmpty().contains("rmnet_data0"))
            assertEquals(1, starts)
        }

        var reuseStarts = 0
        var lastObserved: String? = "initial"
        try {
            TetherDownstreamController.activateHotspotWithVerification(
                reusedActiveSession = false,
                apAlreadyActive = true,
                stopConflicting = {},
                startSoftApAndDownstreams = { reuseStarts++ },
                markWifiActiveAndStartExtras = {},
                verifyUpstream = { false },
                queryObservedUpstreams = { emptyList() },
                expectedIface = "testtun0",
                onObservedPrimary = { lastObserved = it },
            )
            fail("Expected fail-closed error when apAlreadyActive and observed is empty")
        } catch (err: IllegalStateException) {
            assertEquals(1, reuseStarts)
            assertNull(lastObserved)
            assertTrue(err.message.orEmpty().contains("observed=none"))
        }

        var lockedReuseStarts = 0
        var markedWifi = false
        TetherDownstreamController.activateHotspotWithVerification(
            reusedActiveSession = false,
            apAlreadyActive = true,
            stopConflicting = {},
            startSoftApAndDownstreams = { lockedReuseStarts++ },
            markWifiActiveAndStartExtras = { markedWifi = true },
            verifyUpstream = { true },
            queryObservedUpstreams = { listOf("testtun0") },
            expectedIface = "testtun0",
            onObservedPrimary = {},
        )
        assertEquals(0, lockedReuseStarts)
        assertTrue(markedWifi)

        var bounceRecoveredStarts = 0
        var verifyCalls = 0
        TetherDownstreamController.activateHotspotWithVerification(
            reusedActiveSession = true,
            apAlreadyActive = true,
            stopConflicting = {},
            startSoftApAndDownstreams = { bounceRecoveredStarts++ },
            markWifiActiveAndStartExtras = {},
            verifyUpstream = {
                verifyCalls++
                verifyCalls >= 2
            },
            queryObservedUpstreams = { listOf("testtun0") },
            expectedIface = "testtun0",
            onObservedPrimary = {},
        )
        assertEquals(1, bounceRecoveredStarts)
        assertEquals(2, verifyCalls)
    }

    @Test
    fun watchdogDoesNotLoopBetweenHealthyAndReattachWhenHealFailuresActive() {
        assertEquals(
            ShizukuTetherManager.WatchdogAction.HEAL,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 1,
                vpnGraceWaits = 0,
                strictKillSwitch = true,
                transientSvcMisses = 0,
                transientSvcGraceLimit = ShizukuTetherWatchdog.WATCHDOG_SVC_TRANSIENT_GRACE,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = ShizukuTetherWatchdog.WATCHDOG_HEAL_MAX_ATTEMPTS,
                vpnGraceWaits = 0,
                strictKillSwitch = false,
                transientSvcMisses = 0,
                transientSvcGraceLimit = ShizukuTetherWatchdog.WATCHDOG_SVC_TRANSIENT_GRACE,
            ),
        )
    }

    @Test
    fun shizukuServiceVersionTagRetryHealthAndPredecessorGuardWorkCleanly() {
        assertEquals("flclash_tether", ShizukuTetherBinder.SHIZUKU_USER_SERVICE_TAG)
        val v19 = ShizukuTetherBinder.computeShizukuServiceVersion(2026124408, 19)
        val v20 = ShizukuTetherBinder.computeShizukuServiceVersion(2026124408, 20)
        val v20NextApk = ShizukuTetherBinder.computeShizukuServiceVersion(2026124409, 20)
        assertTrue(v19 > 0)
        assertTrue(v20 > 0)
        assertNotEquals(v19, v20)
        assertNotEquals(v20, v20NextApk)

        fun fakeService(label: String): ITetherService = Proxy.newProxyInstance(
            ITetherService::class.java.classLoader,
            arrayOf(ITetherService::class.java),
        ) { proxy, method, args ->
            when (method.name) {
                "equals" -> proxy === args?.firstOrNull()
                "hashCode" -> System.identityHashCode(proxy)
                "toString" -> label
                else -> null
            }
        } as ITetherService

        val unhealthy1 = fakeService("unhealthy1")
        val unhealthy2 = fakeService("unhealthy2")
        val healthy = fakeService("healthy")
        val retired = mutableListOf<ITetherService>()

        var attempt = 0
        val failedBoth = ShizukuTetherBinder.resolveHealthyBoundService(
            bindOnce = {
                attempt++
                if (attempt == 1) unhealthy1 else unhealthy2
            },
            isHealthy = { false },
            onUnhealthy = { retired += it },
        )
        assertNull(failedBoth)
        assertEquals(listOf<ITetherService>(unhealthy1, unhealthy2), retired)

        retired.clear()
        attempt = 0
        val recovered = ShizukuTetherBinder.resolveHealthyBoundService(
            bindOnce = {
                attempt++
                if (attempt == 1) unhealthy1 else healthy
            },
            isHealthy = { it === healthy },
            onUnhealthy = { retired += it },
        )
        assertNotNull(recovered)
        assertTrue(recovered === healthy)
        assertEquals(listOf<ITetherService>(unhealthy1), retired)

        assertTrue(TetherUpstreamInspector.hasSuccessorTestTunUpstream("testtun0", listOf("testtun1")))
        assertFalse(TetherUpstreamInspector.hasSuccessorTestTunUpstream("testtun0", listOf("testtun0")))
        assertFalse(TetherUpstreamInspector.hasSuccessorTestTunUpstream("testtun0", listOf("rmnet_data0")))

        assertEquals(
            ParentDeathAction.IGNORE,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = false,
                ownsSession = true,
                successorOwnsUpstream = false,
                generationChanged = true,
                parentAlive = false,
            ),
        )
        assertEquals(
            ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_EXIT,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = false,
                ownsSession = true,
                successorOwnsUpstream = true,
                generationChanged = false,
                parentAlive = false,
            ),
        )
        assertEquals(
            ParentDeathAction.STOP_AND_EXIT,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = false,
                ownsSession = true,
                successorOwnsUpstream = false,
                generationChanged = false,
                parentAlive = false,
            ),
        )
        assertEquals(
            ParentDeathAction.EXIT_ONLY,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = false,
                ownsSession = false,
                successorOwnsUpstream = false,
                generationChanged = false,
                parentAlive = false,
            ),
        )
        assertEquals(
            ParentDeathAction.STOP_AND_KEEP_ALIVE,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = true,
                ownsSession = true,
                successorOwnsUpstream = false,
                generationChanged = false,
                parentAlive = false,
            ),
        )
    }

    @Test
    fun stopDownstreamsRetriesUpToThreeTimesAndWaitsForReleaseBeforeTestTunTeardown() {
        var attempts = 0
        var clearedPreferTestCount = 0
        var downstreamChecks = 0
        var upstreamChecks = 0
        val released = TetherUpstreamInspector.stopDownstreamsAndWaitForRelease(
            maxAttempts = 3,
            pollsPerAttempt = 3,
            pollIntervalMs = 1L,
            issueStop = { attempts = it },
            isDownstreamActive = {
                downstreamChecks++
                attempts < 2
            },
            onDownstreamStopped = { clearedPreferTestCount++ },
            isUpstreamStillOnTestTun = {
                upstreamChecks++
                upstreamChecks < 2
            },
            sleepMs = {},
        )
        assertTrue(released)
        assertEquals(2, attempts)
        assertEquals(1, clearedPreferTestCount)

        var stuckAttempts = 0
        val stuck = TetherUpstreamInspector.stopDownstreamsAndWaitForRelease(
            maxAttempts = 3,
            pollsPerAttempt = 2,
            pollIntervalMs = 1L,
            issueStop = { stuckAttempts++ },
            isDownstreamActive = { true },
            onDownstreamStopped = {},
            isUpstreamStillOnTestTun = { true },
            sleepMs = {},
        )
        assertFalse(stuck)
        assertEquals(3, stuckAttempts)
    }

    @Test
    fun p1TimeoutsBandFallbackConflictingDownstreamsNetlinkGuardAndErrorSanitizer() {
        assertEquals(15_000L, TetherNetworkBridge.START_TETHERING_CALLBACK_TIMEOUT_MS)

        assertFalse(TetherSoftApBandFallback.shouldFallbackBandTo2Ghz(TetherSoftApHelper.BAND_2GHZ))
        assertTrue(TetherSoftApBandFallback.shouldFallbackBandTo2Ghz(TetherSoftApHelper.BAND_5GHZ))
        assertTrue(TetherSoftApBandFallback.shouldFallbackBandTo2Ghz(TetherSoftApHelper.BAND_DUAL))
        assertTrue(TetherSoftApBandFallback.shouldFallbackBandTo2Ghz(TetherSoftApHelper.BAND_6GHZ))

        assertEquals(
            listOf(TetherUserService.TETHERING_USB, TetherUserService.TETHERING_ETHERNET),
            TetherUpstreamInspector.resolveConflictingDownstreamTypesToStop(
                includeUsb = false,
                activeTetheredIfaces = setOf("swlan0", "rndis0"),
                hasUsbOrEthUp = true,
                restartAllNonWifiDownstreams = false,
            ),
        )
        assertEquals(
            emptyList<Int>(),
            TetherUpstreamInspector.resolveConflictingDownstreamTypesToStop(
                includeUsb = true,
                activeTetheredIfaces = setOf("swlan0", "rndis0"),
                hasUsbOrEthUp = false,
                restartAllNonWifiDownstreams = false,
            ),
        )
        assertEquals(
            listOf(TetherUserService.TETHERING_ETHERNET),
            TetherUpstreamInspector.resolveConflictingDownstreamTypesToStop(
                includeUsb = true,
                activeTetheredIfaces = setOf("swlan0", "eth1"),
                hasUsbOrEthUp = false,
                restartAllNonWifiDownstreams = false,
            ),
        )

        val withApi = object {
            @Suppress("unused")
            fun setPreferTestNetworks(prefer: Boolean) = Unit
        }
        val withoutApi = Any()
        assertTrue(TetherNetworkBridge.isPreferTestNetworksAvailable(withApi, withoutApi))
        assertTrue(TetherNetworkBridge.isPreferTestNetworksAvailable(withoutApi, withApi))
        assertFalse(TetherNetworkBridge.isPreferTestNetworksAvailable(withoutApi, withoutApi))

        assertTrue(TetherNetworkBridge.canMutateNetlink(0))
        assertFalse(TetherNetworkBridge.canMutateNetlink(2000))

        val ctx = ContextWrapper(null)
        val preferErr = ShizukuTetherManager.sanitizeErrorMessage(
            ctx,
            "setPreferTestNetworks API unavailable on this ROM (Android 30)",
            oemOverride = "xiaomi",
        )
        assertTrue(preferErr.contains("setPreferTestNetworks"))
        assertTrue(preferErr.contains("Root", ignoreCase = true))

        val lockErr = ShizukuTetherManager.sanitizeErrorMessage(
            ctx,
            "Upstream failed to lock onto testtun0 (observed=rmnet_data0)",
        )
        assertTrue(lockErr.contains("4G/Wi-Fi", ignoreCase = true))

        val apiErr = ShizukuTetherManager.sanitizeErrorMessage(
            ctx,
            "Shizuku tethering requires Android 11+",
        )
        assertTrue(apiErr.contains("Android 11"))
    }

    @Test
    fun dumpsysParserSkipsLowercaseRecTimeLogsAndHistoricalSectionsWithoutDroppingRealFormats() {
        val realAospDump = """
            Tethering:
              Upstream wanted: true
              Current upstream interface(s): InterfaceSet[testtun16]
              UpstreamNetworkMonitor:
                Upstream networks:
                  100 -> NetworkStateSnapshot{linkProperties={InterfaceName: rmnet_data0}}
                  101 -> NetworkStateSnapshot{linkProperties={InterfaceName: wlan0}}
                  upstream=rmnet_data0
              BpfCoordinator:
                Stats:
                  Upstream: 12 (rmnet_data0) rxBytes=999
              OffloadController:
                Current upstream: 105 (testtun16)
              TetherMainSM:
                rec[0]: time=12-24 14:05:00.000 upstream=rmnet_data0
                14:05:32.123 - chooseUpstreamType: upstream=rmnet_data0
              Log:
                un-timestamped historical line upstream=rmnet_data0
                14:05:33.000 - upstream=wlan0
        """.trimIndent()
        assertEquals(listOf("testtun16"), TetherUpstreamInspector.parseDumpsysCurrentUpstreams(realAospDump))

        val structuredHeaders = """
            Current upstream: InterfaceParams{name=testtun17, index=42}
            Selected upstream: 108 (testtun18)
            Current upstream: testtun16, rmnet_data0
            Upstream: testtun19, rmnet_data1
        """.trimIndent()
        assertEquals(
            listOf("testtun17", "testtun18", "testtun16", "rmnet_data0", "testtun19", "rmnet_data1"),
            TetherUpstreamInspector.parseDumpsysCurrentUpstreams(structuredHeaders),
        )

        for (emptyDump in listOf(
            "Upstream wanted: false\n",
            "mCurrentUpstreamIfaceSet=InterfaceSet[]\n",
            "mCurrentUpstreamIfaceSet: null\n",
            "Current upstream: null\n",
            "Current upstream: none\n",
            "Current upstream interface(s): InterfaceSet[]\n",
        )) {
            val probe = TetherUpstreamInspector.probeDumpsysUpstreams(emptyDump)
            assertTrue("Expected empty upstreams for $emptyDump", probe.upstreams.isEmpty())
            assertTrue("Expected explicitEmptyReported for $emptyDump", probe.explicitEmptyReported)
        }
    }

    @Test
    fun forcedDumpPreservesValidCallbackOnSilentDumpsysAndClearsStaleNetworkOnLeak() {
        val (kept, clearKept) = TetherNetworkBridge.resolveForcedDumpUpstream(
            expectedIface = "testtun0",
            probe = DumpsysUpstreamProbe(emptyList(), explicitEmptyReported = false),
            callbackIface = "testtun0",
            isCallbackIfaceLive = { it == "testtun0" },
        )
        assertEquals("testtun0", kept)
        assertFalse(clearKept)

        val (emptied, clearEmpty) = TetherNetworkBridge.resolveForcedDumpUpstream(
            expectedIface = "testtun0",
            probe = DumpsysUpstreamProbe(emptyList(), explicitEmptyReported = true),
            callbackIface = "testtun0",
            isCallbackIfaceLive = { true },
        )
        assertNull(emptied)
        assertTrue(clearEmpty)

        val (leaked, clearLeak) = TetherNetworkBridge.resolveForcedDumpUpstream(
            expectedIface = "testtun0",
            probe = DumpsysUpstreamProbe(listOf("testtun0", "rmnet_data0"), explicitEmptyReported = false),
            callbackIface = "testtun0",
            isCallbackIfaceLive = { true },
        )
        assertEquals("rmnet_data0", leaked)
        assertTrue(clearLeak)
    }

    @Test
    fun extraTetheringUsesShortTimeoutAndDoesNotDoubleHangAfterTimeout() {
        assertEquals(3_000L, TetherNetworkBridge.EXTRA_TETHERING_CALLBACK_TIMEOUT_MS)
        val calls = mutableListOf<Pair<Boolean, Long>>()
        val timedOutResult = TetherDownstreamController.startExtraTetheringType(
            invokeStart = { exempt, timeout ->
                calls += exempt to timeout
                "timed out"
            },
        )
        assertFalse(timedOutResult)
        assertEquals(listOf(true to 3_000L), calls)

        calls.clear()
        val retriedResult = TetherDownstreamController.startExtraTetheringType(
            invokeStart = { exempt, timeout ->
                calls += exempt to timeout
                if (exempt) "onTetheringFailed(error=4)" else null
            },
        )
        assertTrue(retriedResult)
        assertEquals(listOf(true to 3_000L, false to 3_000L), calls)
    }

    @Test
    fun stopWaitDoesNotReissueStopOnceDownstreamStoppedAndDetectsLiveSiblingTestTun() {
        var stopCalls = 0
        var upstreamPolls = 0
        val released = TetherUpstreamInspector.stopDownstreamsAndWaitForRelease(
            maxAttempts = 3,
            pollsPerAttempt = 2,
            pollIntervalMs = 1L,
            issueStop = { stopCalls++ },
            isDownstreamActive = { false },
            onDownstreamStopped = {},
            isUpstreamStillOnTestTun = { ++upstreamPolls < 4 },
            sleepMs = {},
        )
        assertTrue(released)
        assertEquals(1, stopCalls)

        val sysDir = Files.createTempDirectory("flclash-sibling-tun").toFile()
        try {
            File(sysDir, "lo").mkdir()
            File(sysDir, "testtun0").mkdir()
            File(sysDir, "testtun0/flags").writeText("0x1091\n")
            File(sysDir, "testtun2").mkdir()
            File(sysDir, "testtun2/flags").writeText("0x1090\n")
            assertFalse(TetherUpstreamInspector.hasLiveSiblingTestTunInterface("testtun0", sysDir))

            File(sysDir, "testtun1").mkdir()
            File(sysDir, "testtun1/flags").writeText("0x1091\n")
            assertTrue(TetherUpstreamInspector.hasLiveSiblingTestTunInterface("testtun0", sysDir))
            assertTrue(TetherUpstreamInspector.hasLiveSiblingTestTunInterface("testtun1", sysDir))

            File(sysDir, "testtun0/flags").writeText("0x1090\n")
            assertFalse(TetherUpstreamInspector.hasLiveSiblingTestTunInterface("testtun1", sysDir))
        } finally {
            sysDir.deleteRecursively()
        }
    }

    @Test
    fun bandFallbackBuilderHandlesSetBandSetBandsFailureAndBinderRetireCallsDestroy() {
        val setBandOnly = object {
            var applied = -1
            @Suppress("unused")
            fun setBand(band: Int) {
                applied = band
            }
        }
        assertTrue(TetherSoftApBandFallback.apply2GhzBandToBuilder(setBandOnly.javaClass, setBandOnly, allowSetBands = true))
        assertEquals(TetherSoftApHelper.BAND_2GHZ, setBandOnly.applied)

        val setBandsOnly = object {
            var applied: IntArray? = null
            @Suppress("unused")
            fun setBands(bands: IntArray) {
                applied = bands
            }
        }
        assertTrue(TetherSoftApBandFallback.apply2GhzBandToBuilder(setBandsOnly.javaClass, setBandsOnly, allowSetBands = true))
        assertEquals(listOf(TetherSoftApHelper.BAND_2GHZ), setBandsOnly.applied?.toList())
        assertFalse(TetherSoftApBandFallback.apply2GhzBandToBuilder(setBandsOnly.javaClass, setBandsOnly, allowSetBands = false))

        val brokenBuilder = Any()
        assertFalse(TetherSoftApBandFallback.apply2GhzBandToBuilder(brokenBuilder.javaClass, brokenBuilder, allowSetBands = true))

        var destroyed = 0
        val fakeShizuku = Proxy.newProxyInstance(
            ITetherService::class.java.classLoader,
            arrayOf(ITetherService::class.java),
        ) { proxy, method, args ->
            when (method.name) {
                "destroy" -> {
                    destroyed++
                    null
                }
                "equals" -> proxy === args?.firstOrNull()
                "hashCode" -> System.identityHashCode(proxy)
                else -> null
            }
        } as ITetherService

        val binder = ShizukuTetherBinder()
        binder.isAdbBound = false
        binder.service = fakeShizuku
        binder.retireUnhealthyService(fakeShizuku)
        assertNull(binder.service)
        assertEquals(1, destroyed)

        binder.retireUnhealthyService(fakeShizuku)
        assertEquals(2, destroyed)

        val ctx = ContextWrapper(null)
        assertEquals(
            "custom upstream lock error",
            ShizukuTetherPrefs.resolveVpnLostErrorMessage(ctx, vpnRunning = true, lastHealError = "custom upstream lock error"),
        )
        assertTrue(
            ShizukuTetherPrefs.resolveVpnLostErrorMessage(ctx, vpnRunning = false, lastHealError = "custom upstream lock error")
                .contains("leak", ignoreCase = true),
        )
    }
}
