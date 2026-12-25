package com.follow.clash.tether

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class HotspotClientTrackerTest {

    private fun client(mac: String, ip: String = "192.168.43.10", name: String = "Phone"): Map<String, String> =
        mapOf("mac" to mac, "ip" to ip, "hostname" to name)

    @Test
    fun perMacTrafficDeltaAndCounterResetTrackAccurately() {
        val tracker = HotspotClientTracker()
        val macA = "aa:bb:cc:dd:ee:01"
        val day = "2026-11-30"

        tracker.onPoll(
            nowMs = 1_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 5_000L,
                tunDownBytes = 10_000L,
                perMac = mapOf(macA to (1_000L to 2_000L)),
            ),
        )

        tracker.onPoll(
            nowMs = 6_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 9_000L,
                tunDownBytes = 18_000L,
                perMac = mapOf(macA to (5_000L to 10_000L)),
            ),
        )

        tracker.onPoll(
            nowMs = 11_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 9_300L,
                tunDownBytes = 18_700L,
                perMac = mapOf(macA to (300L to 700L)),
            ),
        )

        val status = tracker.buildStatusPayload(listOf(client(macA)), day)
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        assertEquals(1, connected.size)
        val rec = connected.first()
        assertEquals(10L, rec["onlineSeconds"])
        assertEquals(4_300L, rec["txBytes"])
        assertEquals(8_700L, rec["rxBytes"])
        assertEquals(false, rec["estimatedTraffic"])
        assertEquals(13_000L, status["todayHotspotBytes"])
    }

    @Test
    fun tunFallbackExactForSingleClientAndEstimatedForMultipleClients() {
        val tracker = HotspotClientTracker()
        val macA = "aa:bb:cc:dd:ee:01"
        val macB = "aa:bb:cc:dd:ee:02"
        val day = "2026-11-30"

        tracker.onPoll(1_000L, day, listOf(client(macA)), ClientTrafficSnapshot(1_000L, 2_000L))
        tracker.onPoll(6_000L, day, listOf(client(macA)), ClientTrafficSnapshot(3_000L, 6_000L))

        val singleStatus = tracker.buildStatusPayload(listOf(client(macA)), day)
        @Suppress("UNCHECKED_CAST")
        val singleConnected = singleStatus["connectedClients"] as List<Map<String, Any?>>
        assertEquals(false, singleConnected.first()["estimatedTraffic"])
        assertEquals(2_000L, singleConnected.first()["txBytes"])
        assertEquals(4_000L, singleConnected.first()["rxBytes"])

        tracker.onPoll(
            11_000L,
            day,
            listOf(client(macA), client(macB, "192.168.43.11", "Laptop")),
            ClientTrafficSnapshot(5_000L, 10_000L),
        )
        val multiStatus = tracker.buildStatusPayload(listOf(client(macA), client(macB)), day)
        @Suppress("UNCHECKED_CAST")
        val multiConnected = multiStatus["connectedClients"] as List<Map<String, Any?>>
        assertEquals(2, multiConnected.size)
        assertTrue(multiConnected.all { it["estimatedTraffic"] == true })
        assertEquals(12_000L, multiStatus["todayHotspotBytes"])
    }

    @Test
    fun timeAndDataQuotasBlockAutomaticallyAndResetNextDayOrOnLimitRaise() {
        val tracker = HotspotClientTracker()
        val mac = "aa:bb:cc:dd:ee:03"
        val day1 = "2026-11-30"
        val day2 = "2026-12-01"

        tracker.setClientLimit(mac, timeLimitMinutes = 1, dataLimitMb = 10, nickname = "Guest", dayKey = day1)

        var res = tracker.onPoll(1_000L, day1, listOf(client(mac)), ClientTrafficSnapshot())
        assertTrue(res.blockedMacs.isEmpty())

        var now = 1_000L
        var blockedEventCount = 0
        repeat(12) {
            now += 5_000L
            res = tracker.onPoll(now, day1, listOf(client(mac)), ClientTrafficSnapshot())
            blockedEventCount += res.newlyBlocked.size
        }
        assertEquals(1, blockedEventCount)
        assertTrue(mac in res.blockedMacs)

        val afterRaise = tracker.setClientLimit(mac, timeLimitMinutes = 5, dataLimitMb = 10, nickname = null, dayKey = day1)
        assertFalse(mac in afterRaise)

        val bytes11Mb = 11L * 1024L * 1024L
        res = tracker.onPoll(now + 5_000L, day1, listOf(client(mac)), ClientTrafficSnapshot(0L, bytes11Mb))
        assertEquals(1, res.newlyBlocked.size)
        assertEquals(HotspotClientTracker.REASON_DATA_LIMIT, res.newlyBlocked.first().reason)
        assertTrue(mac in res.blockedMacs)

        val nextDayRes = tracker.onPoll(now + 86_400_000L, day2, listOf(client(mac)), ClientTrafficSnapshot(0L, bytes11Mb))
        assertFalse(mac in nextDayRes.blockedMacs)

        tracker.setClientBlocked(mac, blocked = true, resetTodayQuota = false, dayKey = day2)
        assertTrue(mac in tracker.effectiveBlockedMacs(day2))
        val unblocked = tracker.setClientBlocked(mac, blocked = false, resetTodayQuota = true, dayKey = day2)
        assertFalse(mac in unblocked)
    }

    @Test
    fun mixedPerMacAndFallbackPreservesTunRemainder() {
        val tracker = HotspotClientTracker()
        val macA = "aa:bb:cc:dd:ee:10"
        val macB = "aa:bb:cc:dd:ee:11"
        val macC = "aa:bb:cc:dd:ee:12"
        val clients = listOf(
            client(macA, "192.168.43.10", "PhoneA"),
            client(macB, "192.168.43.11", "PhoneB"),
            client(macC, "192.168.43.12", "PhoneC"),
        )
        val day = "2026-11-30"

        tracker.onPoll(
            nowMs = 1_000L,
            dayKey = day,
            connectedClients = clients,
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 0L,
                tunDownBytes = 0L,
                perMac = mapOf(macA to (0L to 0L)),
            ),
        )
        tracker.onPoll(
            nowMs = 6_000L,
            dayKey = day,
            connectedClients = clients,
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 103L,
                tunDownBytes = 205L,
                perMac = mapOf(macA to (100L to 200L)),
            ),
        )

        val status = tracker.buildStatusPayload(clients, day)
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        assertEquals(3, connected.size)
        assertEquals(100L, connected[0]["txBytes"])
        assertEquals(200L, connected[0]["rxBytes"])
        assertEquals(false, connected[0]["estimatedTraffic"])
        assertEquals(2L, connected[1]["txBytes"])
        assertEquals(3L, connected[1]["rxBytes"])
        assertEquals(true, connected[1]["estimatedTraffic"])
        assertEquals(1L, connected[2]["txBytes"])
        assertEquals(2L, connected[2]["rxBytes"])
        assertEquals(true, connected[2]["estimatedTraffic"])
        assertEquals(308L, status["todayHotspotBytes"])
    }

    @Test
    fun jsonRoundTripPreservesRulesAndPrunesBeyond30Days() {
        val tracker = HotspotClientTracker()
        val mac = "aa:bb:cc:dd:ee:04"
        for (d in 1..35) {
            val day = "2026-11-${d.toString().padStart(2, '0')}"
            tracker.onPoll(1_000L, day, listOf(client(mac)), ClientTrafficSnapshot(0L, 0L))
            tracker.onPoll(6_000L, day, listOf(client(mac)), ClientTrafficSnapshot(100L, 200L))
        }
        tracker.setClientLimit(mac, timeLimitMinutes = 30, dataLimitMb = 500, nickname = "Tablet", dayKey = "2026-11-35")

        val restored = HotspotClientTracker()
        restored.loadJson(tracker.encodeJson())

        val status = restored.buildStatusPayload(emptyList(), "2026-11-35")
        @Suppress("UNCHECKED_CAST")
        val history = status["dailyClientHistory"] as List<Map<String, Any?>>
        assertEquals(HotspotClientTracker.MAX_HISTORY_DAYS, history.size)
        assertEquals("2026-11-35", history.first()["dayKey"])
        @Suppress("UNCHECKED_CAST")
        val devices = history.first()["devices"] as List<Map<String, Any?>>
        assertEquals("Tablet", devices.first()["nickname"])
        assertEquals(30, devices.first()["timeLimitMinutes"])
        assertEquals(500, devices.first()["dataLimitMb"])

        val snapshot = HotspotClientTracker.parseTrafficSnapshotJson(
            """{"tunUpBytes":1234,"tunDownBytes":5678,"perMac":{"AA-BB-CC-DD-EE-04":{"up":111,"down":222}}}""",
        )
        assertEquals(1234L, snapshot.tunUpBytes)
        assertEquals(5678L, snapshot.tunDownBytes)
        assertEquals(111L to 222L, snapshot.perMac["aa:bb:cc:dd:ee:04"])
    }

    @Test
    fun guestDefaultLimitsAnd80PercentWarningAndNewClientAlertsWorkAsConfigured() {
        val tracker = HotspotClientTracker()
        val guestMac = "aa:bb:cc:dd:ee:20"
        val trustedMac = "aa:bb:cc:dd:ee:21"
        val day = "2026-12-01"

        tracker.setClientLimit(trustedMac, timeLimitMinutes = 0, dataLimitMb = 0, nickname = "Laptop", dayKey = day)
        tracker.setAutomationConfig(
            HotspotAutomationConfig(
                notifyNewClient = true,
                guestTimeLimitMinutes = 10,
                guestDataLimitMb = 100,
                warnAt80Percent = true,
                batteryGuardPercent = 20,
                sleepTimerEndMs = 0L,
                idleAutoStopMinutes = 15,
            ),
        )

        val clients = listOf(
            client(guestMac, "192.168.43.20", "Unknown-Phone"),
            client(trustedMac, "192.168.43.21", "Work-Laptop"),
        )
        val first = tracker.onPoll(1_000L, day, clients, ClientTrafficSnapshot(0L, 0L))
        assertEquals(1, first.newlyConnectedClients.size)
        assertEquals(guestMac, first.newlyConnectedClients.first().mac)
        assertTrue(first.quotaWarnings.isEmpty())

        val repeatJoin = tracker.onPoll(6_000L, day, clients, ClientTrafficSnapshot(0L, 0L))
        assertTrue(repeatJoin.newlyConnectedClients.isEmpty())

        val bytes85Mb = 85L * 1024L * 1024L
        val warnPoll = tracker.onPoll(
            11_000L,
            day,
            listOf(client(guestMac, "192.168.43.20", "Unknown-Phone")),
            ClientTrafficSnapshot(0L, bytes85Mb),
        )
        assertEquals(1, warnPoll.quotaWarnings.size)
        assertEquals(HotspotClientTracker.REASON_DATA_LIMIT, warnPoll.quotaWarnings.first().reason)
        assertEquals(100, warnPoll.quotaWarnings.first().limitValue)
        assertTrue(warnPoll.blockedMacs.isEmpty())

        val warnRepeatPoll = tracker.onPoll(
            16_000L,
            day,
            listOf(client(guestMac, "192.168.43.20", "Unknown-Phone")),
            ClientTrafficSnapshot(0L, bytes85Mb),
        )
        assertTrue(warnRepeatPoll.quotaWarnings.isEmpty())

        val bytes105Mb = 105L * 1024L * 1024L
        val blockPoll = tracker.onPoll(
            21_000L,
            day,
            listOf(client(guestMac, "192.168.43.20", "Unknown-Phone")),
            ClientTrafficSnapshot(0L, bytes105Mb),
        )
        assertTrue(guestMac in blockPoll.blockedMacs)
        assertFalse(trustedMac in blockPoll.blockedMacs)

        val roundTrip = HotspotClientTracker()
        roundTrip.loadJson(tracker.encodeJson())
        val cfg = roundTrip.getAutomationConfig()
        assertEquals(10, cfg.guestTimeLimitMinutes)
        assertEquals(100, cfg.guestDataLimitMb)
        assertEquals(20, cfg.batteryGuardPercent)
        assertEquals(15, cfg.idleAutoStopMinutes)
        assertTrue(cfg.warnAt80Percent)
        assertTrue(cfg.notifyNewClient)
    }

    @Test
    fun decideAutomationStopReasonEvaluatesTimerBatteryAndIdleTimeouts() {
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.SLEEP_TIMER,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 100_000L,
                sleepTimerEndMs = 99_000L,
                batteryGuardPercent = 20,
                batteryPercent = 80,
                isCharging = false,
                idleAutoStopMinutes = 10,
                clientCount = 1,
                zeroClientsSinceMs = 0L,
            ),
        )
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.NONE,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 100_000L,
                sleepTimerEndMs = 0L,
                batteryGuardPercent = 20,
                batteryPercent = 15,
                isCharging = true,
                idleAutoStopMinutes = 0,
                clientCount = 1,
                zeroClientsSinceMs = 0L,
            ),
        )
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.BATTERY_LOW,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 100_000L,
                sleepTimerEndMs = 0L,
                batteryGuardPercent = 20,
                batteryPercent = 18,
                isCharging = false,
                idleAutoStopMinutes = 0,
                clientCount = 1,
                zeroClientsSinceMs = 0L,
            ),
        )
        assertEquals(
            ShizukuTetherManager.AutomationStopReason.IDLE_TIMEOUT,
            ShizukuTetherManager.decideAutomationStopReason(
                nowMs = 1_000_000L,
                sleepTimerEndMs = 0L,
                batteryGuardPercent = 0,
                batteryPercent = 90,
                isCharging = false,
                idleAutoStopMinutes = 10,
                clientCount = 0,
                zeroClientsSinceMs = 300_000L,
            ),
        )
    }

    @Test
    fun fractionalSubSecondPollsAccumulateWithoutDroppingTime() {
        val tracker = HotspotClientTracker()
        val mac = "aa:bb:cc:dd:ee:77"
        val day = "2026-12-01"

        tracker.onPoll(1_000L, day, listOf(client(mac)), ClientTrafficSnapshot())
        tracker.onPoll(1_300L, day, listOf(client(mac)), ClientTrafficSnapshot())
        tracker.onPoll(2_000L, day, listOf(client(mac)), ClientTrafficSnapshot())
        tracker.onPoll(2_500L, day, listOf(client(mac)), ClientTrafficSnapshot())
        tracker.onPoll(3_000L, day, listOf(client(mac)), ClientTrafficSnapshot())

        val status = tracker.buildStatusPayload(listOf(client(mac)), day)
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        assertEquals(2L, connected.first()["onlineSeconds"])
    }

    @Test
    fun pruneLegacyUpstreamLanGhostsCleansFakeHomeLanAndRouterEntriesWhileKeepingRealHistory() {
        val tracker = HotspotClientTracker()
        val realDay = "2026-12-08"
        val ghostDay = "2026-12-11"
        val realMac = "3c:0a:f3:d7:1a:cb"
        val nicknamedLanMac = "aa:bb:cc:dd:ee:99"

        tracker.onPoll(
            nowMs = 1_000L,
            dayKey = realDay,
            connectedClients = listOf(client(realMac, "192.168.212.246", "iPhone")),
            traffic = ClientTrafficSnapshot(0L, 0L),
        )
        tracker.onPoll(
            nowMs = 6_000L,
            dayKey = realDay,
            connectedClients = listOf(client(realMac, "192.168.212.246", "iPhone")),
            traffic = ClientTrafficSnapshot(100_000L, 464_900L),
        )

        tracker.setClientLimit(nicknamedLanMac, 0, 0, "My-PC", ghostDay)
        val ghostClients = listOf(
            client("aa:11:22:33:44:01", "192.168.1.157", ""),
            client("aa:11:22:33:44:02", "192.168.1.42", ""),
            client("24:0b:2a:f1:40:9c", "", ""),
            client(nicknamedLanMac, "192.168.1.88", ""),
        )
        tracker.onPoll(10_000L, ghostDay, ghostClients, ClientTrafficSnapshot(0L, 0L))
        tracker.onPoll(33_000L, ghostDay, ghostClients, ClientTrafficSnapshot(32L, 64L))

        assertTrue(tracker.pruneLegacyUpstreamLanGhosts())
        assertFalse(tracker.pruneLegacyUpstreamLanGhosts())

        val status = tracker.buildStatusPayload(emptyList(), ghostDay)
        @Suppress("UNCHECKED_CAST")
        val history = status["dailyClientHistory"] as List<Map<String, Any?>>
        assertEquals(2, history.size)
        val todayEntry = history.first { it["dayKey"] == ghostDay }
        assertEquals(1, todayEntry["deviceCount"])
        val earlierEntry = history.first { it["dayKey"] == realDay }
        assertEquals(1, earlierEntry["deviceCount"])
        assertEquals(564_900L, earlierEntry["totalBytes"])
    }

    @Test
    fun transientEmptyPerMacPollPreservesBaselineAndSeedsNewClientAtZero() {
        val tracker = HotspotClientTracker()
        val macA = "aa:bb:cc:dd:ee:30"
        val macB = "aa:bb:cc:dd:ee:31"
        val day = "2026-12-24"

        // Poll 1: seed macA
        tracker.onPoll(
            nowMs = 1_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 10_000L,
                tunDownBytes = 20_000L,
                perMac = mapOf(macA to (10_000L to 20_000L)),
            ),
        )
        // Poll 2: macA sends +1000/+2000
        tracker.onPoll(
            nowMs = 6_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 11_000L,
                tunDownBytes = 22_000L,
                perMac = mapOf(macA to (11_000L to 22_000L)),
            ),
        )
        // Poll 3: transient empty perMac poll must NOT wipe prevPerMac[macA]
        tracker.onPoll(
            nowMs = 11_000L,
            dayKey = day,
            connectedClients = listOf(client(macA)),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 11_000L,
                tunDownBytes = 22_000L,
                perMac = emptyMap(),
            ),
        )
        // Poll 4: perMac recovers (+500/+700) and macB appears with pre-existing lifetime counters
        tracker.onPoll(
            nowMs = 16_000L,
            dayKey = day,
            connectedClients = listOf(client(macA), client(macB, "192.168.43.11", "NewPhone")),
            traffic = ClientTrafficSnapshot(
                tunUpBytes = 11_500L,
                tunDownBytes = 22_700L,
                perMac = mapOf(
                    macA to (11_500L to 22_700L),
                    macB to (999_000L to 888_000L),
                ),
            ),
        )

        val status = tracker.buildStatusPayload(
            listOf(client(macA), client(macB, "192.168.43.11", "NewPhone")),
            day,
        )
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        val recA = connected.first { it["mac"] == macA }
        val recB = connected.first { it["mac"] == macB }
        assertEquals(1_500L, recA["txBytes"])
        assertEquals(2_700L, recA["rxBytes"])
        assertEquals(0L, recB["txBytes"])
        assertEquals(0L, recB["rxBytes"])
        assertEquals(0L, recB["onlineSeconds"])
    }

    @Test
    fun testTunProcNetDevMapsRxToClientDownloadAndTxToClientUploadMatchingIwStats() {
        val baseProcNetDev = """
            Inter-|   Receive                                                |  Transmit
             face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
            testtun0:   10000      10    0    0    0     0          0         0    2000      10    0    0    0     0       0          0
        """.trimIndent()
        val nextProcNetDev = """
            Inter-|   Receive                                                |  Transmit
             face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
            testtun0:   60000      60    0    0    0     0          0         0   14000      40    0    0    0     0       0          0
        """.trimIndent()

        // Linux drivers/net/tun.c: /proc/net/dev rx_bytes (col 0) = client download; tx_bytes (col 8) = client upload.
        val (baseUp, baseDown) = TetherClientCollector.resolveTestTunClientTrafficBytes(baseProcNetDev, "testtun0")
        val (nextUp, nextDown) = TetherClientCollector.resolveTestTunClientTrafficBytes(nextProcNetDev, "testtun0")
        assertEquals(2_000L to 10_000L, baseUp to baseDown)
        assertEquals(14_000L to 60_000L, nextUp to nextDown)
        assertEquals(0L to 0L, TetherClientCollector.resolveTestTunClientTrafficBytes(nextProcNetDev, null))

        val tracker = HotspotClientTracker()
        val wifiMac = "aa:bb:cc:dd:ee:40"
        val usbMac = "aa:bb:cc:dd:ee:41"
        val clients = listOf(
            client(wifiMac, "192.168.43.10", "Phone"),
            client(usbMac, "192.168.42.20", "USB-PC"),
        )
        val day = "2026-12-25"

        // iw station dump: rx bytes = client upload (10_000 delta), tx bytes = client download (40_000 delta).
        val baseIw = TetherClientDiscovery.parseIwStationDump(
            "Station $wifiMac (on swlan0)\n\trx bytes:\t1000\n\ttx bytes:\t5000\n",
        )
        val nextIw = TetherClientDiscovery.parseIwStationDump(
            "Station $wifiMac (on swlan0)\n\trx bytes:\t11000\n\ttx bytes:\t45000\n",
        )

        tracker.onPoll(1_000L, day, clients, ClientTrafficSnapshot(baseUp, baseDown, baseIw))
        tracker.onPoll(6_000L, day, clients, ClientTrafficSnapshot(nextUp, nextDown, nextIw))

        val status = tracker.buildStatusPayload(clients, day)
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        val wifiRec = connected.first { it["mac"] == wifiMac }
        val usbRec = connected.first { it["mac"] == usbMac }

        assertEquals(10_000L, wifiRec["txBytes"])
        assertEquals(40_000L, wifiRec["rxBytes"])
        // Remaining testtun0 delta (12_000 up - 10_000 = 2_000 up; 50_000 down - 40_000 = 10_000 down) goes to USB client.
        assertEquals(2_000L, usbRec["txBytes"])
        assertEquals(10_000L, usbRec["rxBytes"])
    }
}
