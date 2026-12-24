package com.follow.clash.service.modules

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NotificationUpdatePolicyTest {

    private val baseState = NotificationStructuralState(
        title = "FlClash",
        stopText = "Stop",
        showStopAction = true,
        hotspotActive = false,
        hotspotClients = 0,
        hotspotNeedsActivity = false,
    )

    @Test
    fun firstForegroundNotificationAlwaysPostsImmediately() {
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = false,
                previousState = null,
                currentState = baseState,
                lastNotifyElapsedMs = 1_000L,
                nowElapsedMs = 1_100L,
            ),
        )
    }

    @Test
    fun speedOnlyUpdatesAreThrottledWithinTwoSecondWindow() {
        assertFalse(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = baseState,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 11_000L,
            ),
        )
        assertFalse(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = baseState,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 11_999L,
            ),
        )
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = baseState,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 12_000L,
            ),
        )
    }

    @Test
    fun structuralStateChangesBypassSpeedThrottleImmediately() {
        val hotspotOn = baseState.copy(hotspotActive = true, hotspotClients = 1)
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = hotspotOn,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 10_100L,
            ),
        )

        val clientJoined = hotspotOn.copy(hotspotClients = 2)
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = hotspotOn,
                currentState = clientJoined,
                lastNotifyElapsedMs = 10_100L,
                nowElapsedMs = 10_200L,
            ),
        )

        val titleChanged = baseState.copy(title = "VN-0D")
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = titleChanged,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 10_050L,
            ),
        )
    }

    @Test
    fun clockRollbackNeverStallsNotificationUpdates() {
        assertTrue(
            NotificationUpdatePolicy.shouldPost(
                foregroundStarted = true,
                previousState = baseState,
                currentState = baseState,
                lastNotifyElapsedMs = 10_000L,
                nowElapsedMs = 5_000L,
            ),
        )
    }
}
