package com.follow.clash.carrier

import com.follow.clash.OemCompatHelper
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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
        assertEquals("Wintel", CarrierPlanProbe.identifyCarrier("45209", ""))
        assertEquals("4G/5G", CarrierPlanProbe.identifyCarrier("", ""))
    }

    @Test
    fun classifyOemRecognizesMajorAndroidBrands() {
        assertEquals("xiaomi", OemCompatHelper.classifyOem("Xiaomi", "Redmi"))
        assertEquals("xiaomi", OemCompatHelper.classifyOem("POCO", "POCO", miuiVer = "V816"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OPPO", "realme"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OnePlus", "OnePlus"))
        assertEquals("vivo", OemCompatHelper.classifyOem("vivo", "iQOO"))
        assertEquals("samsung", OemCompatHelper.classifyOem("samsung", "samsung"))
        assertEquals("huawei", OemCompatHelper.classifyOem("HUAWEI", "HONOR"))
        assertEquals("standard", OemCompatHelper.classifyOem("Google", "google"))
    }

    @Test
    fun http80ZeroRatedFilterAcceptsGenuineHostsAndRejectsCaptivePortals() {
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "m.tiktok.com",
                statusLine = "HTTP/1.1 101 Switching Protocols",
                headers = listOf("Upgrade: websocket"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "m.tiktok.com",
                statusLine = "HTTP/1.1 301 Moved Permanently",
                headers = listOf("Location: https://www.tiktok.com/", "Server: Tengine"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "dl.ops.kgvn.garenanow.com",
                statusLine = "HTTP/1.1 200 OK",
                headers = listOf("Server: nginx", "Content-Type: text/plain"),
            ),
        )
        assertFalse(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "m.tiktok.com",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: http://naptien.viettel.vn/redirect"),
            ),
        )
        assertFalse(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "m.youtube.com",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: http://vas.viettel.vn/captive"),
            ),
        )
        assertFalse(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "zalo.me",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: http://mobifone.vn/naptien"),
            ),
        )
        assertFalse(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "m.facebook.com",
                statusLine = "HTTP/1.1 200 OK",
                headers = listOf("Server: nginx"),
                bodyPreview = "<html><meta http-equiv=\"refresh\" content=\"0;url=http://vinaphone.com.vn\"></html>",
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

        assertEquals(
            null,
            CarrierPlanProbe.parseHttpDateSkewSeconds(
                headers = listOf("Server: cloudflare"),
                localEpochMs = serverEpochMs,
            ),
        )
    }

    @Test
    fun selectBestCellularIndexIgnoresImsAndRestrictedNetworks() {
        val candidates = listOf(
            CarrierPlanProbe.CellularCandidate(
                index = 0,
                hasInternet = false,
                notRestricted = false,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
            CarrierPlanProbe.CellularCandidate(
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
        assertEquals(null, CarrierPlanProbe.selectBestCellularIndex(candidates))
    }

    @Test
    fun selectBestCellularIndexPrefersNotSuspendedIpv4ValidatedDataNetwork() {
        val candidates = listOf(
            CarrierPlanProbe.CellularCandidate(
                index = 0,
                hasInternet = false,
                notRestricted = false,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = true,
            ),
            CarrierPlanProbe.CellularCandidate(
                index = 1,
                hasInternet = true,
                notRestricted = true,
                notSuspended = false,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
            CarrierPlanProbe.CellularCandidate(
                index = 2,
                hasInternet = true,
                notRestricted = true,
                notSuspended = true,
                hasIpv4 = false,
                dnsCount = 2,
                validated = false,
                isActiveDefault = false,
            ),
            CarrierPlanProbe.CellularCandidate(
                index = 3,
                hasInternet = true,
                notRestricted = true,
                notSuspended = true,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
        )
        assertEquals(3, CarrierPlanProbe.selectBestCellularIndex(candidates))
    }

    @Test
    fun selectReadyCellularIndexFiltersOutSuspendedAndDnslessNetworks() {
        val suspendedOrEmpty = listOf(
            CarrierPlanProbe.CellularCandidate(
                index = 0,
                hasInternet = true,
                notRestricted = true,
                notSuspended = false,
                hasIpv4 = true,
                dnsCount = 2,
                validated = true,
                isActiveDefault = false,
            ),
            CarrierPlanProbe.CellularCandidate(
                index = 1,
                hasInternet = true,
                notRestricted = true,
                notSuspended = true,
                hasIpv4 = false,
                dnsCount = 0,
                validated = false,
                isActiveDefault = false,
            ),
        )
        assertEquals(null, CarrierPlanProbe.selectReadyCellularIndex(suspendedOrEmpty))

        val ready = suspendedOrEmpty + CarrierPlanProbe.CellularCandidate(
            index = 2,
            hasInternet = true,
            notRestricted = true,
            notSuspended = true,
            hasIpv4 = true,
            dnsCount = 2,
            validated = false,
            isActiveDefault = false,
        )
        assertEquals(2, CarrierPlanProbe.selectReadyCellularIndex(ready))
    }

    @Test
    fun classifyProbeStateDetectsZeroRatedEvenWhenOneNeutralHostPasses() {
        assertEquals(
            "zero_rated_detected" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 1,
                reachablePlanCount = 5,
                totalPlanCount = 8,
            ),
        )
        assertEquals(
            "general_data_active" to true,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 2,
                reachablePlanCount = 5,
                totalPlanCount = 8,
            ),
        )
        assertEquals(
            "general_data_active" to true,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 1,
                reachablePlanCount = 0,
                totalPlanCount = 8,
            ),
        )
        assertEquals(
            "all_blocked" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 0,
                reachablePlanCount = 0,
                totalPlanCount = 8,
            ),
        )
    }
}
