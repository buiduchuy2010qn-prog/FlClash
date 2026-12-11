package com.follow.clash.tether

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TetherUserServiceParsingTest {

    @Test
    fun parseNeighborClientsExtractsDownstreamHotspotDevicesAndIgnoresUpstream() {
        val ipNeigh = """
            192.168.43.15 dev swlan0 lladdr aa:bb:cc:dd:ee:01 REACHABLE
            192.168.43.16 dev ap0 lladdr aa:bb:cc:dd:ee:02 STALE
            192.168.1.1 dev wlan0 lladdr 11:22:33:44:55:66 REACHABLE
            192.168.43.17 dev swlan0 lladdr 00:00:00:00:00:00 FAILED
        """.trimIndent()
        val procArp = """
            IP address       HW type     Flags       HW address            Mask     Device
            192.168.43.15    0x1         0x2         aa:bb:cc:dd:ee:01     *        swlan0
            192.168.43.22    0x1         0x2         aa:bb:cc:dd:ee:03     *        rndis0
            10.0.0.1         0x1         0x2         de:ad:be:ef:00:01     *        rmnet_data0
            192.168.43.99    0x1         0x0         aa:bb:cc:dd:ee:04     *        swlan0
        """.trimIndent()
        val leases = """
            1796099999 aa:bb:cc:dd:ee:01 192.168.43.15 iPhone-Huy *
            1796099999 aa:bb:cc:dd:ee:02 192.168.43.16 * *
        """.trimIndent()

        val clients = TetherUserService.parseNeighborClients(ipNeigh, procArp, leases)
        assertEquals(3, clients.size)
        assertEquals(Triple("192.168.43.15", "aa:bb:cc:dd:ee:01", "iPhone-Huy"), clients[0])
        assertEquals(Triple("192.168.43.16", "aa:bb:cc:dd:ee:02", ""), clients[1])
        assertEquals(Triple("192.168.43.22", "aa:bb:cc:dd:ee:03", ""), clients[2])

        val encoded = TetherUserService.encodeClientsJson(clients)
        assertTrue(encoded.contains("\"hostname\":\"iPhone-Huy\""))
        assertTrue(encoded.contains("\"ip\":\"192.168.43.22\""))
    }

    @Test
    fun downstreamHotspotInterfaceMatchingRecognizesOemSoftApAndRejectsUpstream() {
        val expectedDownstream = listOf(
            "swlan0",
            "ap0",
            "ap_br_wlan1",
            "ap-wlan0",
            "sap0",
            "uap0",
            "softap0",
            "wlan1",
            "wlan2",
            "rndis0",
            "ncm0",
            "usb0",
        )
        for (iface in expectedDownstream) {
            assertTrue("expected downstream match for $iface", TetherUserService.isDownstreamHotspotInterfaceName(iface))
        }

        val expectedRejected = listOf("rmnet_data0", "ccmni0", "tun0", "testtun0", "wlan0", "lo", "")
        for (iface in expectedRejected) {
            assertFalse("expected rejection for $iface", TetherUserService.isDownstreamHotspotInterfaceName(iface))
        }
    }

    @Test
    fun privateHotspotIpv4MatchesRfc1918SubnetsOnly() {
        assertTrue(TetherUserService.isPrivateHotspotIpv4("192.168.43.1"))
        assertTrue(TetherUserService.isPrivateHotspotIpv4("192.168.137.1"))
        assertTrue(TetherUserService.isPrivateHotspotIpv4("172.16.0.1"))
        assertTrue(TetherUserService.isPrivateHotspotIpv4("172.20.10.1"))
        assertTrue(TetherUserService.isPrivateHotspotIpv4("172.31.255.1"))
        assertTrue(TetherUserService.isPrivateHotspotIpv4("10.42.0.1"))

        assertFalse(TetherUserService.isPrivateHotspotIpv4("172.15.0.1"))
        assertFalse(TetherUserService.isPrivateHotspotIpv4("172.32.0.1"))
        assertFalse(TetherUserService.isPrivateHotspotIpv4("127.0.0.1"))
        assertFalse(TetherUserService.isPrivateHotspotIpv4("8.8.8.8"))
        assertFalse(TetherUserService.isPrivateHotspotIpv4(""))
    }

    @Test
    fun shellHotspotDetectionRecognizesLinkAndDumpsysWithoutFalsePositivesOnUpstream() {
        assertTrue(
            TetherUserService.isHotspotActiveFromShellOutputs(
                ipLinkUpOutput = "1: lo: <LOOPBACK,UP>\n14: swlan0: <BROADCAST,MULTICAST,UP>",
                dumpsysOutput = "",
            ),
        )
        assertTrue(
            TetherUserService.isHotspotActiveFromShellOutputs(
                ipLinkUpOutput = "1: lo: <LOOPBACK,UP>\n8: rmnet0: <UP>",
                dumpsysOutput = "mWifiApState=enabled\nwifiApState: enabled",
            ),
        )
        assertTrue(
            TetherUserService.isHotspotActiveFromShellOutputs(
                ipLinkUpOutput = "1: lo: <LOOPBACK,UP>",
                dumpsysOutput = "Tethered interface list: [ap_br_wlan1]",
            ),
        )
        assertFalse(
            TetherUserService.isHotspotActiveFromShellOutputs(
                ipLinkUpOutput = "1: lo: <LOOPBACK,UP>\n9: rmnet_data0: <UP>\n12: testtun0: <UP>\n13: wlan0: <UP>",
                dumpsysOutput = "Tethered interface list: []\nupstream=rmnet_data0",
            ),
        )
    }

    @Test
    fun procNetDevAndIwStationDumpAndMacNormalizationParseAccurately() {
        val procNetDev = """
            Inter-|   Receive                                                |  Transmit
             face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
                lo:    1000       5    0    0    0     0          0         0     1000       5    0    0    0     0       0          0
            testtun0: 1234567     900    0    0    0     0          0         0  9876543    1500    0    0    0     0       0          0
        """.trimIndent()
        assertEquals(1234567L to 9876543L, TetherUserService.parseProcNetDevBytes(procNetDev, "testtun0"))
        assertEquals(0L to 0L, TetherUserService.parseProcNetDevBytes(procNetDev, "missing0"))

        val iwOutput = """
            Station AA:BB:CC:DD:EE:01 (on swlan0)
            	inactive time:	120 ms
            	rx bytes:	45678
            	tx bytes:	901234
            Station 11:22:33:44:55:66 (on swlan0)
            	rx bytes:	100
            	tx bytes:	200
        """.trimIndent()
        val parsed = TetherUserService.parseIwStationDump(iwOutput)
        assertEquals(2, parsed.size)
        assertEquals(45678L to 901234L, parsed["aa:bb:cc:dd:ee:01"])
        assertEquals(100L to 200L, parsed["11:22:33:44:55:66"])

        assertEquals("aa:bb:cc:dd:ee:01", TetherUserService.normalizeMac("AA-BB-CC-DD-EE-01"))
        assertEquals(null, TetherUserService.normalizeMac("00:00:00:00:00:00"))
        assertEquals(null, TetherUserService.normalizeMac("ff:ff:ff:ff:ff:ff"))
        assertEquals(null, TetherUserService.normalizeMac("not-a-mac"))
    }

    @Test
    fun wlan0HotspotDetectionRejectsHomeWifiWhenSoftApDisabledAndAcceptsStdSubnets() {
        assertFalse(
            TetherUserService.isWlan0HotspotIpv4(
                host = "192.168.1.10",
                wifiTetheringStarted = true,
                apExplicitlyDisabled = true,
            ),
        )
        assertTrue(
            TetherUserService.isWlan0HotspotIpv4(
                host = "192.168.100.1",
                wifiTetheringStarted = true,
                apExplicitlyDisabled = false,
            ),
        )
        assertTrue(
            TetherUserService.isWlan0HotspotIpv4(
                host = "192.168.43.1",
                wifiTetheringStarted = false,
                apExplicitlyDisabled = true,
            ),
        )
    }

    @Test
    fun formatWifiQrPayloadEscapesSpecialCharactersAndSupportsOpenAndHiddenNetworks() {
        assertEquals(
            "WIFI:T:WPA;S:Home\\;Net;P:pass\\:123\\\\4;;",
            TetherUserService.formatWifiQrPayload("Home;Net", "pass:123\\4", hidden = false),
        )
        assertEquals(
            "WIFI:T:WPA;S:Office;P:secret123;H:true;;",
            TetherUserService.formatWifiQrPayload("Office", "secret123", hidden = true),
        )
        assertEquals(
            "WIFI:T:nopass;S:GuestFree;;",
            TetherUserService.formatWifiQrPayload("GuestFree", "", hidden = false),
        )
        assertEquals("", TetherUserService.formatWifiQrPayload("   ", "secret123", hidden = false))
    }

    @Test
    fun parseSemWifiApStaListExtractsAndDeduplicatesClientMacs() {
        val fromString = TetherUserService.parseSemWifiApStaList(
            "AA:BB:CC:DD:EE:01\n192.168.43.15 aa-bb-cc-dd-ee-02 ; invalid aa:bb:cc:dd:ee:01",
        )
        assertEquals(2, fromString.size)
        assertEquals("aa:bb:cc:dd:ee:01", fromString[0].second)
        assertEquals("aa:bb:cc:dd:ee:02", fromString[1].second)

        val fromList = TetherUserService.parseSemWifiApStaList(
            listOf("11:22:33:44:55:66", "11:22:33:44:55:66"),
        )
        assertEquals(1, fromList.size)
        assertEquals("11:22:33:44:55:66", fromList.first().second)
    }

    @Test
    fun enrichClientsWithMetaCacheRetainsIpAndHostnameWhenArpExpires() {
        val cache = mutableMapOf<String, Pair<String, String>>()
        val initial = TetherUserService.enrichClientsWithMetaCache(
            listOf(Triple("192.168.43.25", "aa:bb:cc:dd:ee:09", "iPhone-Huy")),
            cache,
        )
        assertEquals(Triple("192.168.43.25", "aa:bb:cc:dd:ee:09", "iPhone-Huy"), initial.first())

        val macOnlyPoll = TetherUserService.enrichClientsWithMetaCache(
            listOf(Triple("", "AA:BB:CC:DD:EE:09", "")),
            cache,
        )
        assertEquals(Triple("192.168.43.25", "aa:bb:cc:dd:ee:09", "iPhone-Huy"), macOnlyPoll.first())
    }

    @Test
    fun parseNeighborClientsSupportsOptionalWlan0SoftApFilteringOutGateway() {
        val ipNeigh = """
            192.168.43.1 dev wlan0 lladdr aa:bb:cc:dd:ee:00 REACHABLE
            192.168.43.42 dev wlan0 lladdr aa:bb:cc:dd:ee:05 STALE
            8.8.8.8 dev wlan0 lladdr aa:bb:cc:dd:ee:06 REACHABLE
        """.trimIndent()
        assertTrue(TetherUserService.parseNeighborClients(ipNeigh, "", "", includeWlan0 = false).isEmpty())

        val withWlan0 = TetherUserService.parseNeighborClients(ipNeigh, "", "", includeWlan0 = true)
        assertEquals(1, withWlan0.size)
        assertEquals(Triple("192.168.43.42", "aa:bb:cc:dd:ee:05", ""), withWlan0.first())
    }

    @Test
    fun parseSemWifiApStaListExtractsEmbeddedSamsungMacAndIp() {
        val parsed = TetherUserService.parseSemWifiApStaList(
            "aa:bb:cc:dd:ee:ff=192.168.212.246=DUCHUY\n" +
                "SemWifiApClientDetails{mac=11:22:33:44:55:66, ip=192.168.212.100}",
        )
        assertEquals(2, parsed.size)
        assertEquals(Triple("192.168.212.246", "aa:bb:cc:dd:ee:ff", ""), parsed[0])
        assertEquals(Triple("192.168.212.100", "11:22:33:44:55:66", ""), parsed[1])
    }

    @Test
    fun parseDumpsysTetheringClientsExtractsClientInformation() {
        val sample = "    Client Information:\n" +
            "      {android.net.ip.IpServer@9ba1245={/192.168.212.246=downstream: 32 (7e:62:1c:0a:98:a3), " +
            "client: /192.168.212.246 (3c:0a:f3:d7:1a:cb)}}"
        val parsed = TetherUserService.parseDumpsysTetheringClients(sample)
        assertEquals(1, parsed.size)
        assertEquals(Triple("192.168.212.246", "3c:0a:f3:d7:1a:cb", ""), parsed.first())
    }

    @Test
    fun parseIpv6NeighborClientsExtractsDownstreamMacsAndFiltersWlan0() {
        val ip6Neigh = """
            fe80::f2b:497c:8139:5ed8 dev swlan0 lladdr 3c:0a:f3:d7:1a:cb STALE
            2001:ee0::1 dev rmnet_data0 lladdr aa:aa:aa:aa:aa:aa REACHABLE
            fe80::1 dev wlan0 lladdr bb:bb:bb:bb:bb:bb REACHABLE
        """.trimIndent()
        val parsed = TetherUserService.parseIpv6NeighborClients(ip6Neigh, includeWlan0 = false)
        assertEquals(1, parsed.size)
        assertEquals(Triple("", "3c:0a:f3:d7:1a:cb", ""), parsed.first())
    }

    @Test
    fun parseDumpsysCurrentUpstreamsExtractsBracketedInterfaces() {
        assertEquals(
            listOf("testtun16"),
            TetherUserService.parseDumpsysCurrentUpstreams(
                "    Current upstream interface(s): [testtun16]\n",
            ),
        )
        assertEquals(
            listOf("rmnet_data0", "wlan0"),
            TetherUserService.parseDumpsysCurrentUpstreams(
                "Current upstream interface(s): [rmnet_data0, wlan0]",
            ),
        )
        assertTrue(
            TetherUserService.parseDumpsysCurrentUpstreams(
                "Current upstream interface(s): null",
            ).isEmpty(),
        )
        assertTrue(
            TetherUserService.parseDumpsysCurrentUpstreams(
                "Current upstream interface(s): []",
            ).isEmpty(),
        )
    }

    @Test
    fun isUpstreamLeakedFlagsCellularBypassWhileAllowingExpectedTestTun() {
        assertTrue(TetherUserService.isUpstreamLeaked("testtun16", "rmnet_data0"))
        assertTrue(TetherUserService.isUpstreamLeaked("testtun16", "wlan0"))
        assertFalse(TetherUserService.isUpstreamLeaked("testtun16", "testtun16"))
        assertFalse(TetherUserService.isUpstreamLeaked("testtun16", "TESTTUN16"))
        assertFalse(TetherUserService.isUpstreamLeaked("testtun16", null))
        assertFalse(TetherUserService.isUpstreamLeaked("testtun16", ""))
        assertFalse(TetherUserService.isUpstreamLeaked(null, "rmnet_data0"))
    }

    @Test
    fun classifyUpstreamStateHandlesAllLifecycleStates() {
        assertEquals("off", TetherUserService.classifyUpstreamState(null, "testtun16", false))
        assertEquals("off", TetherUserService.classifyUpstreamState("", "", false))
        assertEquals("healing", TetherUserService.classifyUpstreamState("testtun16", "testtun16", true))
        assertEquals("pending", TetherUserService.classifyUpstreamState("testtun16", "", false))
        assertEquals("leaked", TetherUserService.classifyUpstreamState("testtun16", "rmnet_data0", false))
        assertEquals("vpn_locked", TetherUserService.classifyUpstreamState("testtun16", "testtun16", false))
    }

    @Test
    fun isDownstreamHotspotInterfaceNameCoversAllOemAndRejectsCellularChipsets() {
        for (iface in listOf(
            "swlan0",
            "softap0",
            "ap_br_wlan2",
            "ap0",
            "ap1",
            "wlan_ap0",
            "wlan0_ap",
            "wl0.1",
            "uap0",
            "sap0",
            "rndis0",
            "ncm0",
            "eth2",
            "enx001122334455",
            "wlan3",
        )) {
            assertTrue("Expected $iface to be downstream hotspot", TetherUserService.isDownstreamHotspotInterfaceName(iface))
        }
        for (upstream in listOf(
            "rmnet_data0",
            "v4-rmnet_data0",
            "ccmni0",
            "v4-ccmni1",
            "seth_lte0",
            "v4-seth_lte0",
            "pdp0",
            "hisi0",
            "clat4",
            "dummy0",
            "tun0",
            "testtun16",
            "wlan0",
        )) {
            assertFalse("Expected $upstream to be excluded", TetherUserService.isDownstreamHotspotInterfaceName(upstream))
        }
    }

    @Test
    fun parseUpstreamStatusJsonExtractsStateAndObservedOrExpectedInterface() {
        assertEquals(
            "vpn_locked" to "testtun16",
            ShizukuTetherManager.parseUpstreamStatusJson(
                """{"expected":"testtun16","observed":"testtun16","state":"vpn_locked"}""",
            ),
        )
        assertEquals(
            "pending" to "testtun16",
            ShizukuTetherManager.parseUpstreamStatusJson(
                """{"expected":"testtun16","observed":"","state":"pending"}""",
            ),
        )
        assertEquals(
            "leaked" to "rmnet_data0",
            ShizukuTetherManager.parseUpstreamStatusJson(
                """{"expected":"testtun16","observed":"rmnet_data0","state":"leaked"}""",
            ),
        )
        assertEquals(
            "pending" to "",
            ShizukuTetherManager.parseUpstreamStatusJson(null),
        )
    }

    @Test
    fun samsungWifiSharingRejectsAllUpstreamLanNeighborsAndRouterMacWhenZeroClientsConnected() {
        val routeOut = """
            default via 192.168.1.1 dev wlan0 table 1025 proto dhcp src 192.168.1.50 metric 600
            192.168.1.0/24 dev wlan0 table local_network proto kernel scope link src 192.168.1.50
            192.168.212.0/24 dev swlan0 table local_network proto static scope link src 192.168.212.148
        """.trimIndent()
        val defaultRouteIfaces = TetherClientFilter.parseDefaultRouteInterfaces(routeOut)
        assertEquals(setOf("wlan0"), defaultRouteIfaces)

        val includeWlan0 = TetherClientFilter.shouldIncludeWlan0AsSoftAp(
            wlan0Ipv4s = listOf("192.168.1.50"),
            wifiTetheringStarted = true,
            apActive = true,
            apExplicitlyDisabled = false,
            hasDedicatedDownstreamApIface = true,
            liveTetheredIfaces = setOf("swlan0"),
            upstreamWifiIfaces = setOf("wlan0"),
            defaultRouteIfaces = defaultRouteIfaces,
        )
        assertFalse(includeWlan0)

        val acceptedIfaces = TetherClientFilter.resolveAcceptedDownstreamInterfaces(
            upIfaces = setOf("wlan0", "swlan0", "rmnet_data0", "tun0", "testtun6"),
            liveTetheredIfaces = setOf("swlan0"),
            upstreamWifiIfaces = setOf("wlan0"),
            defaultRouteIfaces = defaultRouteIfaces,
            includeWlan0 = includeWlan0,
        )
        assertEquals(setOf("swlan0"), acceptedIfaces)

        val ipNeigh = """
            192.168.1.1 dev wlan0 lladdr 24:0b:2a:f1:40:9c REACHABLE
            192.168.1.157 dev wlan0 lladdr aa:11:22:33:44:01 STALE
            192.168.1.42 dev wlan0 lladdr aa:11:22:33:44:02 STALE
            192.168.1.197 dev wlan0 lladdr aa:11:22:33:44:03 REACHABLE
            192.168.1.125 dev wlan0 lladdr aa:11:22:33:44:04 STALE
            192.168.1.64 dev wlan0 lladdr aa:11:22:33:44:05 STALE
            192.168.1.223 dev wlan0 lladdr aa:11:22:33:44:06 STALE
            192.168.1.83 dev wlan0 lladdr aa:11:22:33:44:07 STALE
            192.168.1.195 dev wlan0 lladdr aa:11:22:33:44:08 STALE
            192.168.1.67 dev wlan0 lladdr aa:11:22:33:44:09 STALE
        """.trimIndent()
        val ip6Neigh = """
            fe80::1 dev wlan0 lladdr 24:0b:2a:f1:40:9c STALE
            fe80::dead:beef dev swlan0 lladdr 24:0b:2a:f1:40:9d STALE
        """.trimIndent()

        val wlan0Subnet = Ipv4Subnet.fromHostAndPrefix("192.168.1.50", 24)!!
        val swlan0Subnet = Ipv4Subnet.fromHostAndPrefix("192.168.212.148", 24)!!
        val subnetsByIface = mapOf("wlan0" to listOf(wlan0Subnet), "swlan0" to listOf(swlan0Subnet))

        val neighborDetails = TetherClientDiscovery.parseNeighborClientDetails(
            ipNeighOutput = ipNeigh,
            procArpOutput = "",
            leasesOutput = "",
            includeWlan0 = includeWlan0,
            acceptedIfaces = acceptedIfaces,
            subnetsByIface = subnetsByIface,
            upstreamSubnets = listOf(wlan0Subnet),
            excludedIps = setOf("192.168.1.50", "192.168.212.148"),
            excludedMacs = setOf("02:11:22:33:44:55"),
        )
        assertTrue(neighborDetails.isEmpty())

        val ipv6Active = TetherClientDiscovery.parseIpv6NeighborClients(
            ip6NeighOutput = ip6Neigh,
            includeWlan0 = includeWlan0,
            acceptedIfaces = acceptedIfaces,
            excludedMacs = setOf("02:11:22:33:44:55"),
            requireActiveState = true,
        )
        assertTrue(ipv6Active.isEmpty())

        val assembled = TetherClientFilter.assembleConnectedClients(
            cbList = emptyList(),
            apList = emptyList(),
            semList = emptyList(),
            iwList = emptyList(),
            tetheringDumpClients = emptyList(),
            neighborDetails = neighborDetails,
            ipv6ActiveNeighbors = ipv6Active,
            everSawWifiL2Clients = false,
            upstreamSubnets = listOf(wlan0Subnet),
            excludedIps = setOf("192.168.1.50", "192.168.212.148"),
            excludedMacs = setOf("02:11:22:33:44:55"),
        )
        assertTrue(assembled.isEmpty())
    }

    @Test
    fun samsungWifiSharingDetectsRealSwlan0ClientDropsOnDisconnectAndKeepsUsbAndLegacyWlan0() {
        val wlan0Subnet = Ipv4Subnet.fromHostAndPrefix("192.168.1.50", 24)!!
        val swlan0Subnet = Ipv4Subnet.fromHostAndPrefix("192.168.212.148", 24)!!
        val rndis0Subnet = Ipv4Subnet.fromHostAndPrefix("192.168.42.129", 24)!!
        val subnetsByIface = mapOf(
            "wlan0" to listOf(wlan0Subnet),
            "swlan0" to listOf(swlan0Subnet),
            "rndis0" to listOf(rndis0Subnet),
        )
        val ipNeigh = """
            192.168.1.42 dev wlan0 lladdr 3c:0a:f3:d7:1a:cb STALE
            192.168.1.157 dev wlan0 lladdr aa:11:22:33:44:01 REACHABLE
            192.168.212.148 dev swlan0 lladdr 02:11:22:33:44:55 PERMANENT
            192.168.212.246 dev swlan0 lladdr 3c:0a:f3:d7:1a:cb REACHABLE
            192.168.42.100 dev rndis0 lladdr 52:54:00:12:34:56 REACHABLE
        """.trimIndent()
        val leases = "1796999999 3c:0a:f3:d7:1a:cb 192.168.212.246 iPhone *"

        val details = TetherClientDiscovery.parseNeighborClientDetails(
            ipNeighOutput = ipNeigh,
            procArpOutput = "",
            leasesOutput = leases,
            includeWlan0 = false,
            acceptedIfaces = setOf("swlan0", "rndis0"),
            subnetsByIface = subnetsByIface,
            upstreamSubnets = listOf(wlan0Subnet),
            excludedIps = setOf("192.168.1.50", "192.168.212.148", "192.168.42.129"),
            excludedMacs = setOf("02:11:22:33:44:55"),
        )
        assertEquals(2, details.size)

        val online = TetherClientFilter.assembleConnectedClients(
            cbList = emptyList(),
            apList = listOf(Triple("", "3c:0a:f3:d7:1a:cb", "")),
            semList = emptyList(),
            iwList = emptyList(),
            tetheringDumpClients = emptyList(),
            neighborDetails = details,
            ipv6ActiveNeighbors = emptyList(),
            everSawWifiL2Clients = true,
            upstreamSubnets = listOf(wlan0Subnet),
        )
        assertEquals(
            listOf(
                Triple("192.168.212.246", "3c:0a:f3:d7:1a:cb", "iPhone"),
                Triple("192.168.42.100", "52:54:00:12:34:56", ""),
            ),
            online,
        )

        // When iPhone disconnects from swlan0 (apList becomes empty), STALE ARP on swlan0 is dropped,
        // while USB rndis0 client stays online.
        val afterWifiDisconnect = TetherClientFilter.assembleConnectedClients(
            cbList = emptyList(),
            apList = emptyList(),
            semList = emptyList(),
            iwList = emptyList(),
            tetheringDumpClients = emptyList(),
            neighborDetails = details.map { it.copy(activeState = false) },
            ipv6ActiveNeighbors = emptyList(),
            everSawWifiL2Clients = true,
            upstreamSubnets = listOf(wlan0Subnet),
        )
        assertEquals(
            listOf(Triple("192.168.42.100", "52:54:00:12:34:56", "")),
            afterWifiDisconnect,
        )

        // Dual-Wi-Fi STA (wlan0 + wlan1 both upstream) rejects wlan1 even though wlan1 is in downstream list.
        val dualStaAccepted = TetherClientFilter.resolveAcceptedDownstreamInterfaces(
            upIfaces = setOf("wlan0", "wlan1", "ap0"),
            liveTetheredIfaces = setOf("ap0"),
            upstreamWifiIfaces = setOf("wlan0", "wlan1"),
            defaultRouteIfaces = setOf("wlan0"),
            includeWlan0 = false,
        )
        assertEquals(setOf("ap0"), dualStaAccepted)

        // Legacy single-radio phone (no swlan0/ap0, Wi-Fi STA off, wlan0 hosting SoftAP on 192.168.43.1) still works.
        assertTrue(
            TetherClientFilter.shouldIncludeWlan0AsSoftAp(
                wlan0Ipv4s = listOf("192.168.43.1"),
                wifiTetheringStarted = true,
                apActive = true,
                apExplicitlyDisabled = false,
                hasDedicatedDownstreamApIface = false,
                liveTetheredIfaces = emptySet(),
                upstreamWifiIfaces = emptySet(),
                defaultRouteIfaces = setOf("rmnet_data0"),
            ),
        )
    }
}
