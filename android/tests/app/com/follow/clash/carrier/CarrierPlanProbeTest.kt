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
            CarrierPlanProbe.CarrierIdentity("iTel", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45208", "iTel", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Wintel", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45209", "Wintel", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Local", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "myLocal", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Saymee", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "Saymee", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("VNSKY", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "VNSKY", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("FPT", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "FPT Mobile", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Viettel", "Viettel", "v-internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45204", "Viettel", "45204", "Viettel"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("VinaPhone", "VinaPhone", "m3-world"),
            CarrierPlanProbe.resolveCarrierIdentity("45202", "VN VINAPHONE", "45202", "VN VINAPHONE"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("MobiFone", "MobiFone", "m-wap"),
            CarrierPlanProbe.resolveCarrierIdentity("45201", "MobiFone", "45201", "MobiFone"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Vietnamobile", "Vietnamobile", "internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45205", "Vietnamobile", "45205", "Vietnamobile"),
        )
        assertEquals(
            CarrierPlanProbe.CarrierIdentity("Gmobile", "Gmobile", "internet"),
            CarrierPlanProbe.resolveCarrierIdentity("45207", "Gmobile", "45207", "Gmobile"),
        )
    }

    @Test
    fun http80FilterAcceptsNeutral204AndRejectsMvnoCaptivePortals() {
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "connectivitycheck.gstatic.com",
                statusLine = "HTTP/1.1 204 No Content",
                headers = listOf("Connection: close"),
                expectedStatusCodes = setOf(204),
            ),
        )
        for (portal in listOf(
            "http://wintel.vn/naptien",
            "http://itel.vn/het-dung-luong",
            "http://saymee.vn/goi-cuoc",
            "http://mylocal.vn/captive",
            "http://vnsky.vn/portal",
            "http://vietnamobile.com.vn/naptien",
        )) {
            assertFalse(
                CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                    requestedHost = "connectivitycheck.gstatic.com",
                    statusLine = "HTTP/1.1 302 Found",
                    headers = listOf("Location: $portal"),
                    expectedStatusCodes = setOf(204),
                ),
            )
        }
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
            "zero_rated_detected" to false,
            CarrierPlanProbe.classifyProbeState(
                neutralSuccessCount = 0,
                reachablePlanCount = 0,
                totalPlanCount = 8,
                http80Open = true,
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

    @Test
    fun classifyNetworkGenerationDetects5g4g3g2gAndUnknown() {
        assertEquals("5G", CarrierPlanProbe.classifyNetworkGeneration(20))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(13))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(18))
        assertEquals("4G", CarrierPlanProbe.classifyNetworkGeneration(19))
        assertEquals("3G", CarrierPlanProbe.classifyNetworkGeneration(15))
        assertEquals("2G", CarrierPlanProbe.classifyNetworkGeneration(2))
        assertEquals("", CarrierPlanProbe.classifyNetworkGeneration(0))
    }

    @Test
    fun http80FilterRecognizesNewMediaBrandFamilies() {
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "fptplay.vn",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: https://fptplay.vn/"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "open.spotify.com",
                statusLine = "HTTP/1.1 301 Moved Permanently",
                headers = listOf("Location: https://i.scdn.co/test"),
            ),
        )
        assertTrue(
            CarrierPlanProbe.isGenuineHttp80ZeroRatedResponse(
                requestedHost = "www.netflix.com",
                statusLine = "HTTP/1.1 302 Found",
                headers = listOf("Location: https://fast.com/"),
            ),
        )
    }

    @Test
    fun normalizeCustomHostStripsSchemePortPathAndRejectsInvalid() {
        assertEquals("m.tiktok.com", CarrierPlanProbe.normalizeCustomHost("https://M.TikTok.COM:443/feed?x=1"))
        assertEquals("dl.ops.kgvn.garenanow.com", CarrierPlanProbe.normalizeCustomHost("http://dl.ops.kgvn.garenanow.com/"))
        assertEquals("tv360.vn", CarrierPlanProbe.normalizeCustomHost("  tv360.vn. "))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost(""))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost("localhost"))
        assertEquals("", CarrierPlanProbe.normalizeCustomHost("bad host name.com"))
    }
}
