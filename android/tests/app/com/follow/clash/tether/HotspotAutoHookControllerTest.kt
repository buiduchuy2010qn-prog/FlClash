package com.follow.clash.tether

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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
            HotspotAutoHookController.ApEventAction.NONE,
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
    }
}
