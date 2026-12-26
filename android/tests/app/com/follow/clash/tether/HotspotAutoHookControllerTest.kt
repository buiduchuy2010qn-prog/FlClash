package com.follow.clash.tether

import com.follow.clash.VpnStartTetherAction
import com.follow.clash.decideVpnStartTetherAction
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

class HotspotAutoHookControllerTest {

    @Test
    fun uiStateMachineCoversOffWaitingPermissionSharingAndBankPause() {
        assertEquals(
            HotspotAutoHookController.STATE_OFF,
            HotspotAutoHookController.resolveUiState(
                armed = false,
                pausedByBank = false,
                mode = HotspotAutoHookController.MODE_NONE,
                shizukuActive = false,
                rootActive = false,
                hasAdbOrShizuku = true,
                hasRoot = true,
            ),
        )
        assertEquals(
            HotspotAutoHookController.STATE_WAITING,
            HotspotAutoHookController.resolveUiState(
                armed = true,
                pausedByBank = false,
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                shizukuActive = false,
                rootActive = false,
                hasAdbOrShizuku = true,
                hasRoot = false,
            ),
        )
        assertEquals(
            HotspotAutoHookController.STATE_WAITING_PERMISSION,
            HotspotAutoHookController.resolveUiState(
                armed = true,
                pausedByBank = false,
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                shizukuActive = false,
                rootActive = false,
                hasAdbOrShizuku = false,
                hasRoot = false,
            ),
        )
        assertEquals(
            HotspotAutoHookController.STATE_SHARING,
            HotspotAutoHookController.resolveUiState(
                armed = true,
                pausedByBank = false,
                mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
                shizukuActive = false,
                rootActive = true,
                hasAdbOrShizuku = false,
                hasRoot = true,
            ),
        )
        assertEquals(
            HotspotAutoHookController.STATE_PAUSED_BANK,
            HotspotAutoHookController.resolveUiState(
                armed = false,
                pausedByBank = true,
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                shizukuActive = false,
                rootActive = false,
                hasAdbOrShizuku = true,
                hasRoot = false,
            ),
        )
    }

    @Test
    fun apBroadcastDecisionsAttachOnEnablingEnabledAndDetachOnDisabledAfterGrace() {
        assertEquals(
            HotspotAutoHookController.ApEventAction.ATTACH,
            HotspotAutoHookController.decideApEventAction(
                apState = 12,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.ATTACH,
            HotspotAutoHookController.decideApEventAction(
                apState = 13,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.DETACH_DEFERRED,
            HotspotAutoHookController.decideApEventAction(
                apState = 11,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                attachingNow = true,
                elapsedSinceAttachMs = 100L,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.DETACH_DEFERRED,
            HotspotAutoHookController.decideApEventAction(
                apState = 11,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                attachingNow = false,
                elapsedSinceAttachMs = 1_500L,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.DETACH,
            HotspotAutoHookController.decideApEventAction(
                apState = 11,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                attachingNow = false,
                elapsedSinceAttachMs = 10_000L,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.NONE,
            HotspotAutoHookController.decideApEventAction(
                apState = 13,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = true,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
            ),
        )
    }

    @Test
    fun bankPrivacyPausesArmedWaitModeAndRestoresToWaitingWithoutStartingWifi() {
        val paused = HotspotAutoHookController.computeBankPrivacyTransition(
            hidingForBank = true,
            keepHotspotMode = false,
            currentlyArmed = true,
            currentlyPausedByBank = false,
            mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
        )
        assertFalse(paused.nextArmed)
        assertTrue(paused.nextPausedByBank)
        assertTrue(paused.shouldStopActiveSession)
        assertFalse(paused.shouldRegisterReceiver)

        val restored = HotspotAutoHookController.computeBankPrivacyTransition(
            hidingForBank = false,
            keepHotspotMode = false,
            currentlyArmed = paused.nextArmed,
            currentlyPausedByBank = paused.nextPausedByBank,
            mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
        )
        assertTrue(restored.nextArmed)
        assertFalse(restored.nextPausedByBank)
        assertFalse(restored.shouldStopActiveSession)
        assertTrue(restored.shouldRegisterReceiver)
        assertTrue(restored.shouldWarmAdb)

        val keepHotspot = HotspotAutoHookController.computeBankPrivacyTransition(
            hidingForBank = true,
            keepHotspotMode = true,
            currentlyArmed = true,
            currentlyPausedByBank = false,
            mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
        )
        assertTrue(keepHotspot.nextArmed)
        assertFalse(keepHotspot.nextPausedByBank)
        assertFalse(keepHotspot.shouldStopActiveSession)
    }

    @Test
    fun attachOnlyVerificationNeverRestartsOrStartsSoftApWhenInactiveOrUnverified() {
        try {
            TetherDownstreamController.attachToExistingHotspotWithVerification(
                apAlreadyActive = false,
                stopConflicting = {},
                markWifiActiveAndStartExtras = {},
                verifyUpstream = { true },
                queryObservedUpstreams = { listOf("testtun0") },
                expectedIface = "testtun0",
                onObservedPrimary = {},
            )
            fail("Expected attach-only to throw when system Hotspot is off")
        } catch (err: IllegalStateException) {
            assertTrue(err.message.orEmpty().contains("not active"))
        }

        var marked = false
        TetherDownstreamController.attachToExistingHotspotWithVerification(
            apAlreadyActive = true,
            stopConflicting = {},
            markWifiActiveAndStartExtras = { marked = true },
            verifyUpstream = { true },
            queryObservedUpstreams = { listOf("testtun0") },
            expectedIface = "testtun0",
            onObservedPrimary = {},
        )
        assertTrue(marked)

        var rebindCalls = 0
        var verifyAttempt = 0
        var rebindMarked = false
        TetherDownstreamController.attachToExistingHotspotWithVerification(
            apAlreadyActive = true,
            stopConflicting = {},
            markWifiActiveAndStartExtras = { rebindMarked = true },
            verifyUpstream = { ++verifyAttempt >= 2 },
            queryObservedUpstreams = { listOf("rmnet_data2") },
            expectedIface = "testtun0",
            onObservedPrimary = {},
            isApStillActive = { true },
            rebindActiveHotspotOnce = { rebindCalls++ },
        )
        assertEquals(1, rebindCalls)
        assertTrue(rebindMarked)

        var skippedRebind = 0
        try {
            TetherDownstreamController.attachToExistingHotspotWithVerification(
                apAlreadyActive = true,
                stopConflicting = {},
                markWifiActiveAndStartExtras = {},
                verifyUpstream = { false },
                queryObservedUpstreams = { listOf("rmnet_data2") },
                expectedIface = "testtun0",
                onObservedPrimary = {},
                isApStillActive = { false },
                rebindActiveHotspotOnce = { skippedRebind++ },
            )
            fail("Must throw without rebinding when user closed Hotspot mid-attach")
        } catch (_: IllegalStateException) {
            assertEquals(0, skippedRebind)
        }
    }

    @Test
    fun v0996KillSwitchBankPauseOwnershipAndAsyncDisarmGuards() {
        assertFalse(
            ShizukuTetherManager.shouldKeepSoftApOnStop(
                keepSoftAp = false,
                attachOnly = true,
                isVpnLoss = true,
                strictKillSwitch = true,
            ),
        )
        assertTrue(
            ShizukuTetherManager.shouldKeepSoftApOnStop(
                keepSoftAp = false,
                attachOnly = true,
                isVpnLoss = true,
                strictKillSwitch = false,
            ),
        )
        assertTrue(
            ShizukuTetherManager.shouldKeepSoftApOnStop(
                keepSoftAp = false,
                attachOnly = true,
                isVpnLoss = false,
                strictKillSwitch = true,
            ),
        )

        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = false,
                waitPausedByBank = true,
                bankPrivacyActive = false,
            ),
        )
        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = false,
                waitPausedByBank = false,
                bankPrivacyActive = true,
            ),
        )

        assertEquals(
            ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_KEEP_ALIVE,
            TetherUpstreamInspector.resolveParentDeathAction(
                adbDaemonMode = true,
                ownsSession = true,
                successorOwnsUpstream = false,
                generationChanged = false,
                parentAlive = false,
                ownsHotspot = false,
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
                ownsHotspot = true,
            ),
        )

        assertFalse(
            HotspotAutoHookController.shouldKeepAttachedAfterAsync(
                entryGeneration = 3L,
                currentGeneration = 4L,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                expectedMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                currentMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
            ),
        )
        assertTrue(
            HotspotAutoHookController.shouldKeepAttachedAfterAsync(
                entryGeneration = 3L,
                currentGeneration = 3L,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = false,
                expectedMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                currentMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
            ),
        )
    }

    @Test
    fun tileToggleRespectsPreferredShareModeAndBlocksUnmetPrerequisites() {
        val assembler = ShizukuTetherStatusAssembler()
        var adbStarts = 0
        var rootStarts = 0
        var guidedMsg = ""

        val proxyRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    adbStarts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_PROXY_LAN,
                enableRootWithAutoVpn = {
                    rootStarts++
                    mapOf("ok" to true)
                },
                onOpenGuide = { guidedMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, proxyRes)
        assertEquals(0, adbStarts)
        assertEquals(0, rootStarts)
        assertTrue(guidedMsg.isNotEmpty())

        guidedMsg = ""
        val rootDeniedRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    adbStarts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
                canUseRoot = { false },
                enableRootWithAutoVpn = {
                    rootStarts++
                    mapOf("ok" to true)
                },
                onOpenGuide = { guidedMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, rootDeniedRes)
        assertEquals(0, adbStarts)
        assertEquals(0, rootStarts)

        val rootOkRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    adbStarts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
                canUseRoot = { true },
                enableRootWithAutoVpn = {
                    rootStarts++
                    mapOf("ok" to true)
                },
                onOpenGuide = { guidedMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.STARTED, rootOkRes)
        assertEquals(0, adbStarts)
        assertEquals(1, rootStarts)

        val adbNoPrivRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    adbStarts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                hasAdbOrShizukuPrivilege = { false },
                onOpenGuide = { guidedMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, adbNoPrivRes)
        assertEquals(0, adbStarts)

        val adbBankPausedRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    adbStarts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                hasAdbOrShizukuPrivilege = { true },
                canUseRoot = { false },
                isBankPrivacyActive = { true },
                onOpenGuide = { guidedMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, adbBankPausedRes)
        assertEquals(0, adbStarts)

        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = true,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = false,
                preferredShareMode = ShizukuTetherPrefs.MODE_PROXY_LAN,
            ),
        )
        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = false,
                preferredShareMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
            ),
        )
    }

    @Test
    fun v0998StartBlockReasonsAndStopOnlyTileGuards() {
        assertNotNull(
            HotspotAutoHookController.startBlockReasonFor(
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                preferred = HotspotAutoHookController.MODE_PROXY_LAN,
                sdk = 34,
                startWifi = false,
                bankPaused = false,
                vpnReady = { true },
                hasAdbOrShizuku = { true },
                hasRoot = { false },
            ),
        )
        assertNotNull(
            HotspotAutoHookController.startBlockReasonFor(
                mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
                preferred = HotspotAutoHookController.MODE_ROOT_IPTABLES,
                sdk = 34,
                startWifi = false,
                bankPaused = false,
                vpnReady = { true },
                hasAdbOrShizuku = { false },
                hasRoot = { false },
            ),
        )
        assertNotNull(
            HotspotAutoHookController.startBlockReasonFor(
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                preferred = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                sdk = 34,
                startWifi = false,
                bankPaused = false,
                vpnReady = { false },
                hasAdbOrShizuku = { true },
                hasRoot = { false },
            ),
        )
        assertEquals(
            null,
            HotspotAutoHookController.startBlockReasonFor(
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                preferred = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                sdk = 34,
                startWifi = true,
                bankPaused = false,
                vpnReady = { true },
                hasAdbOrShizuku = { true },
                hasRoot = { false },
            ),
        )

        val assembler = ShizukuTetherStatusAssembler()
        var starts = 0
        val stopOnlyRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    starts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                stopOnly = true,
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.STOPPED, stopOnlyRes)
        assertEquals(0, starts)

        var guideMsg = ""
        val needVpnRes = kotlinx.coroutines.runBlocking {
            assembler.toggleFromTileWith(
                isShizukuActive = { false },
                isRootActive = { false },
                stopShizuku = {},
                disableRoot = {},
                startWithAutoVpn = {
                    starts++
                    mapOf("ok" to true)
                },
                postFailureAlert = {},
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                hasAdbOrShizukuPrivilege = { true },
                vpnReady = { false },
                onOpenGuide = { guideMsg = it },
            )
        }
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, needVpnRes)
        assertEquals(0, starts)
        assertTrue(guideMsg.isNotEmpty())
    }
}
