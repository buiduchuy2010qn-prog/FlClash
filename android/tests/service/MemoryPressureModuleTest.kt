package com.follow.clash.service

import android.content.ComponentCallbacks2
import com.follow.clash.service.modules.MEMORY_POLL_INTERVAL_MS
import com.follow.clash.service.modules.pollWhile
import com.follow.clash.service.modules.shouldReleaseCoreMemory
import com.follow.clash.service.shouldForceGcForTrimLevel
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class MemoryPressureModuleTest {
    @Test
    fun `memory is read only while MITM is on`() =
        runTest {
            val mitm = MutableStateFlow(false)
            var polls = 0
            val polling = launch { pollWhile(mitm) { polls++ } }

            advanceTimeBy(MEMORY_POLL_INTERVAL_MS * 3)
            runCurrent()
            assertEquals(0, polls)

            mitm.value = true
            runCurrent()
            assertEquals(1, polls)
            advanceTimeBy(MEMORY_POLL_INTERVAL_MS)
            runCurrent()
            assertEquals(2, polls)

            mitm.value = false
            runCurrent()
            advanceTimeBy(MEMORY_POLL_INTERVAL_MS * 3)
            runCurrent()
            assertEquals(2, polls)
            polling.cancel()
        }

    @Test
    fun `always-on LMK guard detects low memory and tight available headroom`() {
        assertTrue(shouldReleaseCoreMemory(lowMemory = true, availMem = 500_000_000L, threshold = 100_000_000L))
        assertTrue(shouldReleaseCoreMemory(lowMemory = false, availMem = 140_000_000L, threshold = 100_000_000L))
        assertFalse(shouldReleaseCoreMemory(lowMemory = false, availMem = 200_000_000L, threshold = 100_000_000L))
        assertFalse(shouldReleaseCoreMemory(lowMemory = false, availMem = 0L, threshold = 0L))
    }

    @Test
    @Suppress("DEPRECATION")
    fun `trim level filter includes Android 14+ background and moderate trim levels`() {
        assertTrue(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW))
        assertTrue(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL))
        assertTrue(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_BACKGROUND))
        assertTrue(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_MODERATE))
        assertTrue(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_COMPLETE))
        assertFalse(shouldForceGcForTrimLevel(ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN))
    }
}
