package com.follow.clash.carrier

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CarrierPlanProbeTest {

    @Test
    fun identifyCarrierMapsVietnamOperatorCodesAndNames() {
        assertEquals("Viettel", CarrierPlanProbe.identifyCarrier("45204", ""))
        assertEquals("Viettel", CarrierPlanProbe.identifyCarrier("", "VIETTEL 4G"))
        assertEquals("VinaPhone", CarrierPlanProbe.identifyCarrier("45202", ""))
        assertEquals("VinaPhone", CarrierPlanProbe.identifyCarrier("", "VNPT-VinaPhone"))
        assertEquals("MobiFone", CarrierPlanProbe.identifyCarrier("45201", ""))
        assertEquals("Vietnamobile", CarrierPlanProbe.identifyCarrier("45205", ""))
        assertEquals("iTel", CarrierPlanProbe.identifyCarrier("45208", ""))
        assertEquals("iTel", CarrierPlanProbe.identifyCarrier("45202", "iTel"))
        assertEquals("iTel", CarrierPlanProbe.identifyCarrier("", "iTelecom"))
        assertEquals("Wintel", CarrierPlanProbe.identifyCarrier("45209", ""))
        assertEquals("Wintel", CarrierPlanProbe.identifyCarrier("45202", "Reddi"))
        assertEquals("Local", CarrierPlanProbe.identifyCarrier("45201", "myLocal"))
        assertEquals("Local", CarrierPlanProbe.identifyCarrier("", "Local 4G"))
        assertEquals("Local", CarrierPlanProbe.identifyCarrier("", "ASIM"))
        assertEquals("Saymee", CarrierPlanProbe.identifyCarrier("45201", "Saymee"))
        assertEquals("VNSKY", CarrierPlanProbe.identifyCarrier("45201", "VNSKY"))
        assertEquals("FPT", CarrierPlanProbe.identifyCarrier("45201", "FPT"))
        assertEquals("Gmobile", CarrierPlanProbe.identifyCarrier("45207", ""))
        assertEquals("Gmobile", CarrierPlanProbe.identifyCarrier("", "Beeline VN"))
        assertEquals("4G/5G", CarrierPlanProbe.identifyCarrier("", ""))
    }

    @Test
    fun resolveCarrierIdentityMapsAllVietnamMvnosAndHostInfra() {
        assertEquals(
            CarrierIdentity("iTel", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45208", "iTel", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierIdentity("Wintel", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45209", "Wintel", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierIdentity("Local", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "myLocal", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierIdentity("Saymee", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "Saymee", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierIdentity("VNSKY", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "VNSKY", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierIdentity("FPT", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "FPT Mobile", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierIdentity("Viettel", "Viettel", "v-internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45204", "Viettel", "45204", "Viettel"),
        )
        assertEquals(
            CarrierIdentity("VinaPhone", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45202", "VN VINAPHONE", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierIdentity("MobiFone", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "MobiFone", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierIdentity("Vietnamobile", "Vietnamobile", "internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45205", "Vietnamobile", "45205", "Vietnamobile"),
        )
        assertEquals(
            CarrierIdentity("Gmobile", "Gmobile", "internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45207", "Gmobile", "45207", "Gmobile"),
        )
    }

    @Test
    fun http80FilterAcceptsGenuineHostsAndRejectsCaptivePortals() {
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "connectivitycheck.gstatic.com",
                statusLine = "HTTP/1.1 204 No Content",
                headers = listOf("Connection: close"),
                expectedStatusCodes = setOf(204),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "m.tiktok.com",
                statusLine = "HTTP/1.1 101 Switching Protocols",
                headers = listOf("Upgrade: websocket"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "m.tiktok.com",
                statusLine = "HTTP/1.1 301 Moved Permanently",
                headers = listOf("Location: https://www.tiktok.com/", "Server: Tengine"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "dl.ops.kgvn.garenanow.com",
                statusLine = "HTTP/1.1 200 OK",
                headers = listOf("Server: nginx", "Content-Type: text/plain"),
            ),
        )
        for (portal in listOf(
            "http://naptien.viettel.vn/redirect",
            "http://vas.viettel.vn/captive",
            "http://mobifone.vn/naptien",
            "http://wintel.vn/naptien",
            "http://itel.vn/het-dung-luong",
            "http://saymee.vn/goi-cuoc",
            "http://mylocal.vn/captive",
            "http://vnsky.vn/portal",
            "http://vietnamobile.com.vn/naptien",
        )) {
            assertFalse(
                CarrierPlanProbe.isGenuineHttp80PlanResponse(
                    requestedHost = "m.tiktok.com",
                    statusLine = "HTTP/1.1 302 Found",
                    headers = listOf("Location: $portal"),
                ),
            )
        }
        assertFalse(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "m.facebook.com",
                statusLine = "HTTP/1.1 200 OK",
                headers = listOf("Server: nginx"),
                bodyPreview = "<html><meta http-equiv=\"refresh\" content=\"0;url=http://vinaphone.com.vn\"></html>",
            ),
        )
    }

    @Test
    fun http80FilterRecognizesMediaBrandFamilies() {
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "fptplay.vn",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: https://fptplay.vn/"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "open.spotify.com",
                statusLine = "HTTP/1.1 301 Moved Permanently",
                headers = listOf("Location: https://i.scdn.co/test"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80PlanResponse(
                requestedHost = "www.netflix.com",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: https://fast.com/"),
            ),
        )
    }

    @Test
    fun parseHttpDateSkewSecondsMeasuresPositiveNegativeAndMissingHeaders() {
        val serverEpochMs = 1796025600000L
        val dateHeader = "Date: Mon, 30 Nov 2026 08:00:00 GMT"
        val exactSkew = CarrierPlanProbe.parseHttpDateSkewSeconds(
            headers = listOf("Server: cloudflare", dateHeader),
            localEpochMs = serverEpochMs + 180_000L,
            rttMs = 100,
        )
        assertEquals(179L, exactSkew)

        val behindSkew = CarrierPlanProbe.parseHttpDateSkewSeconds(
            headers = listOf(dateHeader),
            localEpochMs = serverEpochMs - 120_000L,
            rttMs = 0,
        )
        assertEquals(-120L, behindSkew)

        assertNull(
            CarrierPlanProbe.parseHttpDateSkewSeconds(
                headers = listOf("Server: cloudflare"),
                localEpochMs = serverEpochMs,
            ),
        )
    }

    @Test
    fun selectCellularIndexFiltersRestrictedAndPrefersReadyIpv4Network() {
        val restricted = listOf(
            CellularCandidate(
                index = 0,
                hasInternet = false,
                notRestricted = false,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
            CellularCandidate(
                index = 1,
                hasInternet = true,
                notRestricted = false,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
        )
        assertNull(CarrierPlanProbe.selectBestCellularIndex(restricted))
        assertNull(CarrierPlanProbe.selectReadyCellularIndex(restricted))

        val mixed = listOf(
            CellularCandidate(
                index = 0,
                hasInternet = true,
                notRestricted = true,
                notSuspended = false,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
            CellularCandidate(
                index = 1,
                hasInternet = true,
                notRestricted = true,
                notSuspended = true,
                hasIpv4 = false,
                dnsCount = 0,
                validated = false,
                isActiveDefault = false,
            ),
            CellularCandidate(
                index = 2,
                hasInternet = true,
                notRestricted = true,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
        )
        assertEquals(2, CarrierPlanProbe.selectReadyCellularIndex(mixed))
        assertEquals(2, CarrierPlanProbe.selectBestCellularIndex(mixed))
    }

    @Test
    fun classifyProbeStateReturnsNeutralStatesAccurately() {
        assertEquals(
            "plan_hosts_reachable" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 1,
                reachablePlanCount = 5,
                totalPlanCount = 11,
            ),
        )
        assertEquals(
            "general_data_active" to true,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 2,
                reachablePlanCount = 5,
                totalPlanCount = 11,
            ),
        )
        assertEquals(
            "general_data_active" to true,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 1,
                reachablePlanCount = 0,
                totalPlanCount = 11,
            ),
        )
        assertEquals(
            "plan_hosts_reachable" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 0,
                reachablePlanCount = 0,
                totalPlanCount = 11,
                http80Open = true,
            ),
        )
        assertEquals(
            "all_blocked" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 0,
                reachablePlanCount = 0,
                totalPlanCount = 11,
            ),
        )
    }

    @Test
    fun classifyNetworkGenerationAndNormalizeCustomHostWorkOnPureJvm() {
        assertEquals("5G", CarrierPlanProbe.classifyNetworkGeneration(20))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(13))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(18))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(19))
        assertEquals("3G", CarrierPlanProbe.classifyNetworkGeneration(15))
        assertEquals("2G", CarrierPlanProbe.classifyNetworkGeneration(2))
        assertEquals("", CarrierPlanProbe.classifyNetworkGeneration(0))

        assertEquals(
            "m.tiktok.com",
            CarrierPlanProbe.normalizeCustomHost("https://M.TikTok.COM:443/feed?x=1"),
        )
        assertEquals(
            "dl.ops.kgvn.garenanow.com",
            CarrierPlanProbe.normalizeCustomHost("http://dl.ops.kgvn.garenanow.com/"),
        )
        assertEquals("tv360.vn", CarrierPlanProbe.normalizeCustomHost("  tv360.vn. "))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost(""))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost("localhost"))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost("bad host name.com"))
    }
}
