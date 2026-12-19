package com.follow.clash.service

import com.follow.clash.service.modules.DozeWakeTracker
import com.follow.clash.service.modules.LONG_SCREEN_OFF_MS
import com.follow.clash.service.modules.WAKE_COOLDOWN_MS
import com.follow.clash.service.modules.dispatchDozeWake
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DozeWakeModuleTest {
    @Test
    fun `exiting device idle mode triggers wake with cooldown`() {
        val tracker = DozeWakeTracker()
        tracker.syncInitialState(isDeviceIdle = false, isScreenOn = false, nowMs = 1_000L)

        assertFalse(tracker.onDeviceIdleChanged(isDeviceIdle = true, nowMs = 10_000L))
        assertTrue(tracker.onDeviceIdleChanged(isDeviceIdle = false, nowMs = 20_000L))
        assertFalse(tracker.onDeviceIdleChanged(isDeviceIdle = false, nowMs = 25_000L))

        assertFalse(tracker.onDeviceIdleChanged(isDeviceIdle = true, nowMs = 30_000L))
        assertFalse(tracker.onDeviceIdleChanged(isDeviceIdle = false, nowMs = 20_000L + WAKE_COOLDOWN_MS - 1))

        assertFalse(tracker.onDeviceIdleChanged(isDeviceIdle = true, nowMs = 20_000L + WAKE_COOLDOWN_MS))
        assertTrue(tracker.onDeviceIdleChanged(isDeviceIdle = false, nowMs = 20_000L + WAKE_COOLDOWN_MS + 1_000L))
    }

    @Test
    fun `screen wake ignores brief off period and triggers after long sleep`() {
        val tracker = DozeWakeTracker()
        tracker.syncInitialState(isDeviceIdle = false, isScreenOn = true, nowMs = 0L)

        tracker.onScreenOff(nowMs = 10_000L)
        assertFalse(tracker.onScreenWake(nowMs = 10_000L + 60_000L))

        tracker.onScreenOff(nowMs = 100_000L)
        assertTrue(tracker.onScreenWake(nowMs = 100_000L + LONG_SCREEN_OFF_MS))
    }

    @Test
    fun `back to back doze exit and screen unlock stay debounced`() {
        val tracker = DozeWakeTracker()
        tracker.syncInitialState(isDeviceIdle = true, isScreenOn = false, nowMs = 0L)

        assertTrue(tracker.onDeviceIdleChanged(isDeviceIdle = false, nowMs = 200_000L))
        assertFalse(tracker.onScreenWake(nowMs = 205_000L))
    }

    @Test
    fun `dispatchDozeWake uses soft refresh without closing connections while hotspot is active`() {
        var softCount = 0
        var fullCount = 0
        var failoverCount = 0

        dispatchDozeWake(
            hotspotActive = true,
            softRefresh = { softCount++ },
            fullWakeReset = { fullCount++ },
            scheduleFailoverCheck = { failoverCount++ },
        )
        assertEquals(1, softCount)
        assertEquals(0, fullCount)
        assertEquals(0, failoverCount)

        dispatchDozeWake(
            hotspotActive = false,
            softRefresh = { softCount++ },
            fullWakeReset = { fullCount++ },
            scheduleFailoverCheck = { failoverCount++ },
        )
        assertEquals(1, softCount)
        assertEquals(1, fullCount)
        assertEquals(1, failoverCount)
    }
}
