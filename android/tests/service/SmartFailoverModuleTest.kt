package com.follow.clash.service

import com.follow.clash.service.modules.SMART_FAILOVER_STALL_MS
import com.follow.clash.service.modules.SMART_FAILOVER_SWITCH_COOLDOWN_MS
import com.follow.clash.service.modules.SmartFailoverTracker
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SmartFailoverModuleTest {
    @Test
    fun `parses proxy groups and filters out info items`() {
        val json = """
            {
              "order": ["GLOBAL", "Proxy"],
              "groups": [
                {"name": "GLOBAL", "type": "Selector", "now": "Node A", "all": ["Proxy", "Node A", "Node B"], "testUrl": "", "hidden": false},
                {"name": "Proxy", "type": "Selector", "now": "Node A", "all": ["Hạn sử dụng: 30 ngày", "DIRECT", "Node A", "Node B"], "testUrl": "https://cp.cloudflare.com", "hidden": false}
              ],
              "nodes": []
            }
        """.trimIndent()
        val groups = SmartFailoverTracker.parseGroups(json)
        val primary = SmartFailoverTracker.findPrimarySelectorGroup(groups)
        assertEquals("Proxy", primary?.name)
        assertFalse(SmartFailoverTracker.isLeafSwitchTarget("Hạn sử dụng: 30 ngày"))
        assertFalse(SmartFailoverTracker.isLeafSwitchTarget("DIRECT"))
        assertTrue(SmartFailoverTracker.isLeafSwitchTarget("Singapore 01"))
    }

    @Test
    fun `quarantine adds penalty and cooldown blocks rapid switching`() {
        val tracker = SmartFailoverTracker()
        tracker.quarantine("Node B", 1_000L)
        assertTrue(tracker.isQuarantined("Node B", 5_000L))
        assertEquals(1_700, tracker.scoreCandidate("Node B", 200, 5_000L))
        assertNull(tracker.scoreCandidate("Node B", -1, 5_000L))

        tracker.markSwitched(10_000L)
        assertTrue(tracker.isInCooldown(10_000L + SMART_FAILOVER_SWITCH_COOLDOWN_MS - 1))
        assertFalse(tracker.isInCooldown(10_000L + SMART_FAILOVER_SWITCH_COOLDOWN_MS))
    }

    @Test
    fun `traffic stall is detected after zero down with nonzero up`() {
        val tracker = SmartFailoverTracker()
        tracker.recordTrafficSample(1_000L, 500L, 0L)
        tracker.recordTrafficSample(2_000L, 500L, 1_000L)
        assertFalse(tracker.isStalled(1_000L + SMART_FAILOVER_STALL_MS - 1))
        assertTrue(tracker.isStalled(1_000L + SMART_FAILOVER_STALL_MS))

        tracker.recordTrafficSample(2_500L, 900L, 10_000L)
        assertFalse(tracker.isStalled(20_000L))
    }
}
