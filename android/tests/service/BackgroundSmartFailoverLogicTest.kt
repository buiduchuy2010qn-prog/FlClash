package com.follow.clash.service

import com.follow.clash.service.modules.BackgroundFailoverAction
import com.follow.clash.service.modules.ConnectionRecord
import com.follow.clash.service.modules.QuarantineTracker
import com.follow.clash.service.modules.resolveBackgroundFailoverAction
import com.follow.clash.service.modules.SMART_FAILOVER_FALLBACK_PROBE_URL
import com.follow.clash.service.modules.SMART_FAILOVER_PRIMARY_PROBE_URL
import com.follow.clash.service.modules.SMART_FAILOVER_QUARANTINE_PENALTY_MS
import com.follow.clash.service.modules.SMART_FAILOVER_QUARANTINE_TTL_MS
import com.follow.clash.service.modules.SMART_FAILOVER_SWITCH_COOLDOWN_MS
import com.follow.clash.service.modules.SmartFailoverEngine
import com.follow.clash.service.modules.SmartFailoverGateway
import com.follow.clash.service.modules.classifyCarrierPlanTag
import com.follow.clash.service.modules.detectStalledProxy
import com.follow.clash.service.modules.findPrimarySelectorGroup
import com.follow.clash.service.modules.isDummyInfoProxyName
import com.follow.clash.service.modules.isPushNotificationHost
import com.follow.clash.service.modules.isPushNotificationPort
import com.follow.clash.service.modules.orderFailoverCandidatesByAffinity
import com.follow.clash.service.modules.parseConnectionsSnapshot
import com.follow.clash.service.modules.parseProxiesSnapshot
import com.follow.clash.service.modules.selectFailoverCandidateBatched
import com.follow.clash.service.modules.shouldSwitchForDegradedPing
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class BackgroundSmartFailoverLogicTest {

    @Test
    fun `stall detection excludes push ports and push hosts and respects healthy download abort`() {
        val now = 1_000_000L
        val pushOnly = listOf(
            ConnectionRecord("1", now - 15_000L, 5228, "example.com", "", listOf("VN-1", "Proxy"), 512, 0),
            ConnectionRecord("2", now - 15_000L, 443, "mtalk.google.com.", "", listOf("VN-1", "Proxy"), 512, 0),
            ConnectionRecord("3", now - 15_000L, 443, "", "sub.push.zaloapp.com", listOf("VN-1", "Proxy"), 512, 0),
            ConnectionRecord("4", now - 15_000L, 443, "a.mqtt-mini.facebook.com", "", listOf("VN-1", "Proxy"), 512, 0),
        )
        assertNull(detectStalledProxy(pushOnly, "VN-1", now))
        assertTrue(isPushNotificationPort(2197))
        assertTrue(isPushNotificationPort(5222))
        assertTrue(isPushNotificationPort(5223))
        assertTrue(isPushNotificationPort(5228))
        assertTrue(isPushNotificationPort(5229))
        assertTrue(isPushNotificationPort(5230))
        assertFalse(isPushNotificationPort(443))
        assertTrue(isPushNotificationHost("fcm.googleapis.com"))
        assertTrue(isPushNotificationHost("push.samsungosp.com"))
        assertTrue(isPushNotificationHost("foo-mtalk.google.com"))
        assertTrue(isPushNotificationHost("api.onesignal.com"))

        // Two zero-down connections with age >= 8s and up >= 256 -> stalled
        val zeroDownStalled = listOf(
            ConnectionRecord("10", now - 8_000L, 443, "a.com", "", listOf("VN-1", "Proxy"), 256, 0),
            ConnectionRecord("11", now - 9_000L, 443, "b.com", "", listOf("VN-1", "Proxy"), 512, 0),
        )
        assertEquals("VN-1", detectStalledProxy(zeroDownStalled, "VN-1", now))

        // Healthy download >= 8192 on same leaf aborts stall flag
        val withHealthy = zeroDownStalled + ConnectionRecord(
            "12", now - 5_000L, 443, "video.com", "", listOf("VN-1", "Proxy"), 1024, 8192,
        )
        assertNull(detectStalledProxy(withHealthy, "VN-1", now))

        // Three throttled connections (age >= 12s, up >= 1024, totalDown < 2048) -> stalled
        val throttled = listOf(
            ConnectionRecord("20", now - 12_000L, 443, "a.com", "", listOf("VN-1", "Proxy"), 1024, 500),
            ConnectionRecord("21", now - 13_000L, 443, "b.com", "", listOf("VN-1", "Proxy"), 2048, 500),
            ConnectionRecord("22", now - 14_000L, 443, "c.com", "", listOf("VN-1", "Proxy"), 4096, 500),
        )
        assertEquals("VN-1", detectStalledProxy(throttled, "VN-1", now))

        // Total down >= 2048 -> not throttled
        val notThrottled = listOf(
            ConnectionRecord("20", now - 12_000L, 443, "a.com", "", listOf("VN-1", "Proxy"), 1024, 700),
            ConnectionRecord("21", now - 13_000L, 443, "b.com", "", listOf("VN-1", "Proxy"), 2048, 700),
            ConnectionRecord("22", now - 14_000L, 443, "c.com", "", listOf("VN-1", "Proxy"), 4096, 648),
        )
        assertNull(detectStalledProxy(notThrottled, "VN-1", now))

        // High upload (>= 65536) is excluded from stall heuristic (active upload stream)
        val bigUpload = listOf(
            ConnectionRecord("30", now - 20_000L, 443, "upload.com", "", listOf("VN-1", "Proxy"), 65_536, 0),
            ConnectionRecord("31", now - 20_000L, 443, "upload2.com", "", listOf("VN-1", "Proxy"), 100_000, 0),
        )
        assertNull(detectStalledProxy(bigUpload, "VN-1", now))
    }

    @Test
    fun `degraded ping hysteresis enforces 1200ms trigger, 650ms cap, and 300ms improvement`() {
        assertTrue(shouldSwitchForDegradedPing(confirmedDelay = -1, bestRawDelay = 900, stalledSuspected = false))
        assertTrue(shouldSwitchForDegradedPing(confirmedDelay = 0, bestRawDelay = 900, stalledSuspected = false))
        assertTrue(shouldSwitchForDegradedPing(confirmedDelay = 200, bestRawDelay = 400, stalledSuspected = true))
        assertFalse(shouldSwitchForDegradedPing(confirmedDelay = -1, bestRawDelay = 0, stalledSuspected = false))

        assertFalse(shouldSwitchForDegradedPing(confirmedDelay = 1199, bestRawDelay = 100, stalledSuspected = false))
        assertTrue(shouldSwitchForDegradedPing(confirmedDelay = 1200, bestRawDelay = 649, stalledSuspected = false))
        assertFalse(shouldSwitchForDegradedPing(confirmedDelay = 1200, bestRawDelay = 650, stalledSuspected = false))
        assertFalse(shouldSwitchForDegradedPing(confirmedDelay = 1500, bestRawDelay = 700, stalledSuspected = false))
    }

    @Test
    fun `carrier plan affinity classifies all 12 tags and orders into 3 tiers`() {
        assertEquals("tiktok", classifyCarrierPlanTag("VN TikTok 01"))
        assertEquals("lienquan", classifyCarrierPlanTag("Garena Liên Quân VIP"))
        assertEquals("youtube", classifyCarrierPlanTag("YT googlevideo SG"))
        assertEquals("facebook", classifyCarrierPlanTag("FB fbcdn HN"))
        assertEquals("zalo", classifyCarrierPlanTag("Zalo zadn HCM"))
        assertEquals("tv360", classifyCarrierPlanTag("Viettel TV360"))
        assertEquals("mytv", classifyCarrierPlanTag("VNPT MyTV"))
        assertEquals("vieon", classifyCarrierPlanTag("ClipTV VieON"))
        assertEquals("fptplay", classifyCarrierPlanTag("FPT Play Ultra"))
        assertEquals("spotify", classifyCarrierPlanTag("Spotify scdn.co"))
        assertEquals("netflix", classifyCarrierPlanTag("Netflix Fast.com"))
        assertEquals("zero_dong", classifyCarrierPlanTag("Viettel 0đ nền"))
        assertEquals("", classifyCarrierPlanTag("Singapore Standard 01"))

        val candidates = listOf(
            "SG Standard 1",
            "Viettel 0đ 1",
            "TikTok Server B",
            "YouTube Server 1",
            "TikTok Server C",
            "JP Standard 2",
        )
        val tiers = orderFailoverCandidatesByAffinity(candidates, "TikTok Server A")
        assertEquals(3, tiers.size)
        assertEquals(listOf("TikTok Server B", "TikTok Server C"), tiers[0])
        assertEquals(listOf("Viettel 0đ 1", "YouTube Server 1"), tiers[1])
        assertEquals(listOf("SG Standard 1", "JP Standard 2"), tiers[2])

        // Untagged active pick keeps single flat tier
        assertEquals(listOf(candidates), orderFailoverCandidatesByAffinity(candidates, "HK Standard"))
    }

    @Test
    fun `dummy info-banner proxy names are filtered out`() {
        val dummies = listOf(
            "剩余流量：25.5 GB",
            "套餐到期：2027-01-01",
            "距离下次重置还有10天",
            "官网: example.com",
            "群组 @channel",
            "频道公告",
            "Traffic: 50GB left",
            "Expire: 2027-05-01",
            "Dung lượng: 100GB",
            "Hạn dùng: 30 ngày",
        )
        for (name in dummies) {
            assertTrue("Expected dummy banner: $name", isDummyInfoProxyName(name))
        }
        assertFalse(isDummyInfoProxyName("VN-Viettel-TikTok-01"))
        assertFalse(isDummyInfoProxyName("SG-BBR-Fast"))
        assertFalse(isDummyInfoProxyName(""))
    }

    @Test
    fun `quarantine applies 1500ms penalty, expires after 3 minutes, and defers quarantined candidates`() = runTest {
        val tracker = QuarantineTracker()
        val t0 = 50_000L
        tracker.quarantine("NodeA", t0)

        assertTrue(tracker.isQuarantined("NodeA", t0 + SMART_FAILOVER_QUARANTINE_TTL_MS - 1))
        assertEquals(
            100 + SMART_FAILOVER_QUARANTINE_PENALTY_MS,
            tracker.effectiveScore("NodeA", 100, t0 + 1_000L),
        )
        assertEquals(
            "NodeB",
            tracker.selectBestFromDelays(
                delays = mapOf("NodeA" to 80, "NodeB" to 500),
                orderedCandidates = listOf("NodeA", "NodeB"),
                nowMs = t0 + 1_000L,
            )?.name,
        )

        // Clean candidate wins over quarantined candidate even if quarantined would be faster
        val probed = mutableListOf<String>()
        val selected = selectFailoverCandidateBatched(
            candidates = listOf("NodeA", "NodeB"),
            currentPick = "NodeDead",
            nowMs = t0 + 1_000L,
            batchSize = 1,
            quarantine = tracker,
        ) { name ->
            probed += name
            if (name == "NodeA") 50 else 420
        }
        assertEquals("NodeB", selected?.name)
        assertEquals(listOf("NodeB"), probed)

        // Expires cleanly at TTL
        assertFalse(tracker.isQuarantined("NodeA", t0 + SMART_FAILOVER_QUARANTINE_TTL_MS))
        assertEquals(100, tracker.effectiveScore("NodeA", 100, t0 + SMART_FAILOVER_QUARANTINE_TTL_MS))
    }

    @Test
    fun `batched wave probing exits early below 350ms without probing subsequent waves`() = runTest {
        val probed = mutableListOf<String>()
        val candidates = listOf("N1", "N2", "N3", "N4", "N5", "N6")
        val result = selectFailoverCandidateBatched(
            candidates = candidates,
            currentPick = "Dead",
            nowMs = 10_000L,
            batchSize = 4,
            quarantine = QuarantineTracker(),
        ) { name ->
            probed += name
            when (name) {
                "N1" -> {
                    delay(500)
                    500
                }
                "N2" -> {
                    delay(120)
                    120
                }
                "N3" -> {
                    delay(600)
                    -1
                }
                "N4" -> {
                    delay(700)
                    600
                }
                else -> 80
            }
        }
        assertEquals("N2", result?.name)
        assertEquals(120, result?.delayMs)
        assertFalse("Wave 2 should not have been probed", "N5" in probed)
        assertFalse("Wave 2 should not have been probed", "N6" in probed)
    }

    @Test
    fun `concord JSON parsers decode proxy groups, nested selector, GLOBAL mode, and connections`() {
        val proxiesJson = """
            {
              "order": ["GLOBAL", "Proxy", "Nested"],
              "groups": [
                {"name": "GLOBAL", "type": "Selector", "now": "VN-Global", "all": ["Proxy", "VN-Global", "VN-Backup"], "hidden": true},
                {"name": "Proxy", "type": "Selector", "now": "Nested", "all": ["Nested", "VN-1"], "hidden": false},
                {"name": "Nested", "type": "Selector", "now": "VN-2", "all": ["VN-2", "VN-3"], "hidden": false}
              ],
              "nodes": [
                {"name": "VN-Global", "type": "Vless"},
                {"name": "VN-Backup", "type": "Trojan"},
                {"name": "VN-1", "type": "Vless"},
                {"name": "VN-2", "type": "Vless"},
                {"name": "VN-3", "type": "Vless"}
              ]
            }
        """.trimIndent()
        val snap = parseProxiesSnapshot(proxiesJson)
        assertNotNull(snap)
        val rulePick = findPrimarySelectorGroup(snap!!, isGlobalMode = false)
        assertEquals("Nested", rulePick?.groupName)
        assertEquals("VN-2", rulePick?.currentPick)

        val globalPick = findPrimarySelectorGroup(snap, isGlobalMode = true)
        assertEquals("GLOBAL", globalPick?.groupName)
        assertEquals("VN-Global", globalPick?.currentPick)

        val connJson = """
            {
              "connections": [
                {
                  "id": 42,
                  "start": 1700000000000,
                  "destinationPort": 443,
                  "host": "example.com",
                  "sniffHost": "example.com",
                  "chains": ["VN-2", "Nested", "Proxy"],
                  "upload": 512,
                  "download": 0
                }
              ]
            }
        """.trimIndent()
        val conns = parseConnectionsSnapshot(connJson)
        assertEquals(1, conns.size)
        assertEquals("42", conns[0].id)
        assertEquals(1700000000000L, conns[0].startMs)
        assertEquals(443, conns[0].destinationPort)
        assertEquals(listOf("VN-2", "Nested", "Proxy"), conns[0].chains)
    }

    @Test
    fun `engine rescues dead node with fallback URL, aligns mirrored group, and closes targeted conns`() = runTest {
        val gateway = FakeGateway(
            autoFailover = false, // deadOnly mode still rescues dead nodes!
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-1" to SMART_FAILOVER_FALLBACK_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_FALLBACK_PROBE_URL) to 140,
            ),
            connectionsJson = """
                {
                  "connections": [
                    {"id": 101, "start": 1000, "destinationPort": 443, "host": "a.com", "chains": ["VN-TikTok-1", "Proxy"], "upload": 10, "download": 0},
                    {"id": 102, "start": 1000, "destinationPort": 443, "host": "b.com", "chains": ["VN-TikTok-2", "Proxy"], "upload": 10, "download": 0},
                    {"id": 103, "start": 1000, "destinationPort": 443, "host": "c.com", "chains": ["VN-TikTok-1", "OtherGroup"], "upload": 10, "download": 0}
                  ]
                }
            """.trimIndent(),
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        val outcome = engine.runCheck(deadOnly = true, forceProbe = true)

        assertNotNull(outcome)
        assertEquals("Proxy", outcome?.groupName)
        assertEquals("VN-TikTok-1", outcome?.fromLeaf)
        assertEquals("VN-TikTok-2", outcome?.toLeaf)
        assertEquals(140, outcome?.delayMs)
        assertEquals(
            listOf("Proxy" to "VN-TikTok-2", "GLOBAL" to "VN-TikTok-2"),
            gateway.selections,
        )
        assertEquals(listOf("101"), gateway.closedConnections)
        assertTrue(gateway.probedUrls.any { it.second == SMART_FAILOVER_FALLBACK_PROBE_URL })
    }

    @Test
    fun `manual override guard aborts switch when user changes active pick during probe`() = runTest {
        var switchedByUser = false
        val gateway = FakeGateway(
            autoFailover = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-1" to SMART_FAILOVER_FALLBACK_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 95,
            ),
            onProbe = { name ->
                if (name == "VN-TikTok-2") {
                    switchedByUser = true
                }
            },
            overridePick = { if (switchedByUser) "VN-Manual" else null },
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        val outcome = engine.runCheck(deadOnly = false, forceProbe = true)

        assertNull("Must not overwrite user's manual selection", outcome)
        assertTrue(gateway.selections.isEmpty())
    }

    @Test
    fun `switch cooldown blocks immediate non-forced re-switch`() = runTest {
        val gateway = FakeGateway(
            autoFailover = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-1" to SMART_FAILOVER_FALLBACK_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 120,
            ),
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        assertNotNull(engine.runCheck(deadOnly = false, forceProbe = false))

        // Immediately make VN-TikTok-2 dead, advance less than cooldown -> blocked
        gateway.monotonicNow += SMART_FAILOVER_SWITCH_COOLDOWN_MS - 1_000L
        assertNull(engine.runCheck(deadOnly = false, forceProbe = false))
    }

    @Test
    fun `double confirmation aborts failover when transient failure recovers on re-probe`() = runTest {
        var activeProbes = 0
        val gateway = FakeGateway(
            autoFailover = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 80,
            ),
            dynamicDelay = { name, _ ->
                if (name == "VN-TikTok-1") {
                    activeProbes++
                    // First probe (primary + fallback) fails; confirmation probe succeeds at 110ms
                    if (activeProbes <= 2) -1 else 110
                } else {
                    null
                }
            },
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        val outcome = engine.runCheck(deadOnly = false, forceProbe = true)

        assertNull("Transient failure must not switch once re-probe recovers", outcome)
        assertTrue(gateway.selections.isEmpty())
    }

    @Test
    fun `GLOBAL mode switch aligns visible mirrored selector groups`() = runTest {
        val gateway = FakeGateway(
            autoFailover = true,
            globalMode = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-1" to SMART_FAILOVER_FALLBACK_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 90,
            ),
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        val outcome = engine.runCheck(deadOnly = false, forceProbe = true)

        assertNotNull(outcome)
        assertEquals("GLOBAL", outcome?.groupName)
        assertEquals("VN-TikTok-2", outcome?.toLeaf)
        assertEquals(
            listOf("GLOBAL" to "VN-TikTok-2", "Proxy" to "VN-TikTok-2"),
            gateway.selections,
        )
    }

    @Test
    fun `monotonic timers survive wall-clock NTP jumps while stall detection uses wallNowMs`() = runTest {
        val initialWall = 1_750_000_000_000L
        val gateway = FakeGateway(
            autoFailover = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 220,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 95,
            ),
            connectionsJson = """
                {
                  "connections": [
                    {"id": 201, "start": ${initialWall - 10_000L}, "destinationPort": 443, "host": "a.com", "chains": ["VN-TikTok-1", "Proxy"], "upload": 512, "download": 0},
                    {"id": 202, "start": ${initialWall - 11_000L}, "destinationPort": 443, "host": "b.com", "chains": ["VN-TikTok-1", "Proxy"], "upload": 1024, "download": 0}
                  ]
                }
            """.trimIndent(),
        )
        gateway.wallNow = initialWall
        gateway.monotonicNow = 100_000L

        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        // Stall detected against wallNowMs even though ping (220ms) is fast!
        val firstSwitch = engine.runCheck(deadOnly = false, forceProbe = false)
        assertNotNull(firstSwitch)
        assertEquals("VN-TikTok-2", firstSwitch?.toLeaf)
        assertTrue(engine.quarantine.isQuarantined("VN-TikTok-1", gateway.monotonicNow + 1_000L))

        // Simulate huge backward & forward NTP wall-clock jumps while monotonic clock barely moved:
        // cooldown & quarantine must remain anchored to monotonicNowMs!
        gateway.wallNow -= 86_400_000L
        gateway.monotonicNow += 2_000L
        assertNull("Backward NTP jump must not bypass switch cooldown", engine.runCheck(deadOnly = false, forceProbe = false))

        gateway.wallNow += 2 * 86_400_000L
        assertNull("Forward NTP jump must not bypass monotonic switch cooldown", engine.runCheck(deadOnly = false, forceProbe = false))
        assertTrue(
            "Forward NTP jump must not prematurely expire monotonic quarantine",
            engine.quarantine.isQuarantined("VN-TikTok-1", gateway.monotonicNow),
        )
    }

    @Test
    fun `switchFastest probes across batches, picks fastest alive candidate, aligns mirror, and closes old conns`() = runTest {
        val gateway = FakeGateway(
            autoFailover = false, // Manual notification/widget Fastest works even with auto-failover disabled
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            extraNodes = listOf("VN-Fast-Wave2", "VN-Dead"),
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 210,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 150,
                ("VN-Manual" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 180,
                ("VN-Dead" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-Dead" to SMART_FAILOVER_FALLBACK_PROBE_URL) to -1,
                ("VN-Fast-Wave2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 42,
            ),
            connectionsJson = """
                {
                  "connections": [
                    {"id": 301, "start": 1000, "destinationPort": 443, "host": "old.com", "chains": ["VN-TikTok-1", "Proxy"], "upload": 64, "download": 64},
                    {"id": 302, "start": 1000, "destinationPort": 443, "host": "keep.com", "chains": ["VN-Fast-Wave2", "Proxy"], "upload": 64, "download": 64}
                  ]
                }
            """.trimIndent(),
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        val outcome = engine.switchFastest()

        assertNotNull(outcome)
        assertEquals("Proxy", outcome?.groupName)
        assertEquals("VN-TikTok-1", outcome?.fromLeaf)
        assertEquals("VN-Fast-Wave2", outcome?.toLeaf)
        assertEquals(42, outcome?.delayMs)
        assertEquals(
            listOf("Proxy" to "VN-Fast-Wave2", "GLOBAL" to "VN-Fast-Wave2"),
            gateway.selections,
        )
        assertEquals(listOf("301"), gateway.closedConnections)
        assertTrue(engine.quarantine.isQuarantined("VN-Dead", gateway.monotonicNow))

        // Running switchFastest again when already on fastest node keeps it without closing connections
        gateway.selections.clear()
        gateway.closedConnections.clear()
        assertNull(engine.switchFastest())
        assertTrue(gateway.selections.isEmpty())
        assertTrue(gateway.closedConnections.isEmpty())
    }

    @Test
    fun `direct mode skips both periodic runCheck and switchFastest without probing or switching`() = runTest {
        val gateway = FakeGateway(
            autoFailover = true,
            directMode = true,
            proxyPick = "VN-TikTok-1",
            globalPick = "VN-TikTok-1",
            delays = mapOf(
                ("VN-TikTok-1" to SMART_FAILOVER_PRIMARY_PROBE_URL) to -1,
                ("VN-TikTok-2" to SMART_FAILOVER_PRIMARY_PROBE_URL) to 60,
            ),
        )
        val engine = SmartFailoverEngine(gateway, confirmWaitMs = 0L)
        assertNull(engine.runCheck(deadOnly = false, forceProbe = true))
        assertNull(engine.switchFastest())
        assertTrue(gateway.probedUrls.isEmpty())
        assertTrue(gateway.selections.isEmpty())
    }

    private class FakeGateway(
        private val autoFailover: Boolean,
        private val globalMode: Boolean = false,
        private val directMode: Boolean = false,
        private var proxyPick: String,
        private var globalPick: String,
        private val delays: Map<Pair<String, String>, Int>,
        private val connectionsJson: String = """{"connections":[]}""",
        private val extraNodes: List<String> = emptyList(),
        private val onProbe: (String) -> Unit = {},
        private val overridePick: () -> String? = { null },
        private val dynamicDelay: (String, String) -> Int? = { _, _ -> null },
    ) : SmartFailoverGateway {
        var monotonicNow: Long = 500_000L
        var wallNow: Long = 1_700_000_000_000L
        val selections = mutableListOf<Pair<String, String>>()
        val closedConnections = mutableListOf<String>()
        val probedUrls = mutableListOf<Pair<String, String>>()

        override suspend fun listProxiesJson(): String {
            val activeProxyPick = overridePick() ?: proxyPick
            val baseLeaves = listOf("VN-TikTok-1", "VN-TikTok-2", "VN-Manual") + extraNodes
            val globalAll = baseLeaves.joinToString(",") { "\"$it\"" }
            val proxyAll = (listOf("剩余流量：10GB") + baseLeaves).joinToString(",") { "\"$it\"" }
            val nodeEntries = (listOf("剩余流量：10GB") + baseLeaves).joinToString(",") {
                """{"name": "$it", "type": "Vless"}"""
            }
            return """
                {
                  "order": ["GLOBAL", "Proxy"],
                  "groups": [
                    {"name": "GLOBAL", "type": "Selector", "now": "$globalPick", "all": [$globalAll], "hidden": true},
                    {"name": "Proxy", "type": "Selector", "now": "$activeProxyPick", "all": [$proxyAll], "hidden": false}
                  ],
                  "nodes": [$nodeEntries]
                }
            """.trimIndent()
        }

        override suspend fun testProxyDelay(name: String, url: String, timeoutMs: Int, expected: String?): Int {
            probedUrls += name to url
            onProbe(name)
            return dynamicDelay(name, url) ?: delays[name to url] ?: -1
        }

        override suspend fun selectProxy(group: String, name: String): Boolean {
            selections += group to name
            if (group == "Proxy") proxyPick = name
            if (group == "GLOBAL") globalPick = name
            return true
        }

        override suspend fun listConnectionsJson(): String = connectionsJson

        override suspend fun closeConnection(id: String): Boolean {
            closedConnections += id
            return true
        }

        override fun isAutoFailoverEnabled(): Boolean = autoFailover

        override fun isGlobalMode(parsedMode: String?): Boolean = globalMode

        override fun isDirectMode(parsedMode: String?): Boolean = directMode

        override fun isRunning(): Boolean = true

        override fun monotonicNowMs(): Long = monotonicNow

        override fun wallNowMs(): Long = wallNow

        override fun log(message: String) = Unit
    }

    @Test
    fun `background smart failover downgrades to dead-only while hotspot is active`() {
        assertEquals(
            BackgroundFailoverAction.DEAD_ONLY,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = true,
                flutterUiVisible = false,
                hotspotActive = true,
            ),
        )
        assertEquals(
            BackgroundFailoverAction.FULL,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = true,
                flutterUiVisible = false,
                hotspotActive = false,
            ),
        )
        assertEquals(
            BackgroundFailoverAction.SKIP,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = true,
                flutterUiVisible = true,
                hotspotActive = true,
            ),
        )
        assertEquals(
            BackgroundFailoverAction.SKIP,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = false,
                flutterUiVisible = false,
                hotspotActive = true,
            ),
        )
        assertEquals(
            BackgroundFailoverAction.SKIP,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = true,
                flutterUiVisible = false,
                hotspotActive = false,
                singleDeviceGuardEnabled = true,
            ),
        )
        assertEquals(
            BackgroundFailoverAction.SKIP,
            resolveBackgroundFailoverAction(
                autoFailoverEnabled = true,
                flutterUiVisible = false,
                hotspotActive = false,
                standbyActive = true,
            ),
        )
    }

    @Test
    fun `native auto-failover defaults ON when unset and honors saved OFF and single-device guard`() {
        assertTrue(
            com.follow.clash.common.ServiceRuntimeHooks.resolveDefaultAutoFailover(
                hasSavedKey = false,
                savedValue = false,
                singleDeviceGuardEnabled = false,
            ),
        )
        assertFalse(
            com.follow.clash.common.ServiceRuntimeHooks.resolveDefaultAutoFailover(
                hasSavedKey = true,
                savedValue = false,
                singleDeviceGuardEnabled = false,
            ),
        )
        assertTrue(
            com.follow.clash.common.ServiceRuntimeHooks.resolveDefaultAutoFailover(
                hasSavedKey = true,
                savedValue = true,
                singleDeviceGuardEnabled = false,
            ),
        )
        assertFalse(
            com.follow.clash.common.ServiceRuntimeHooks.resolveDefaultAutoFailover(
                hasSavedKey = false,
                savedValue = true,
                singleDeviceGuardEnabled = true,
            ),
        )
        assertFalse(
            com.follow.clash.common.ServiceRuntimeHooks.resolveDefaultAutoFailover(
                hasSavedKey = true,
                savedValue = true,
                singleDeviceGuardEnabled = true,
            ),
        )
    }
}
