package com.follow.clash.carrier

import android.telephony.TelephonyManager
import java.net.URI
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

internal data class PlanProbeTarget(
    val id: String,
    val hosts: List<String>,
)

internal data class CarrierIdentity(
    val brand: String,
    val hostCarrier: String,
    val recommendedApn: String,
)

internal data class CellularCandidate(
    val index: Int,
    val hasInternet: Boolean,
    val notRestricted: Boolean,
    val notSuspended: Boolean,
    val hasIpv4: Boolean,
    val dnsCount: Int,
    val validated: Boolean,
    val isActiveDefault: Boolean,
)

/**
 * Pure-JVM SIM/carrier classification, HTTP/80 captive-portal filtering,
 * cellular network selection, and probe state classification helpers.
 */
internal object CarrierIdentityResolver {
    const val STATE_GENERAL_DATA_ACTIVE = "general_data_active"
    const val STATE_PLAN_HOSTS_REACHABLE = "plan_hosts_reachable"
    const val STATE_ALL_BLOCKED = "all_blocked"
    const val STATE_NO_CELLULAR = "no_cellular"

    val probeTargets = listOf(
        PlanProbeTarget("lienquan", listOf("dl.ops.kgvn.garenanow.com", "kgvn.garenanow.com")),
        PlanProbeTarget(
            "tiktok",
            listOf("m.tiktok.com", "v16-webapp.tiktok.com", "api16-normal-c-alisg.tiktokv.com"),
        ),
        PlanProbeTarget("youtube", listOf("m.youtube.com", "www.youtube.com")),
        PlanProbeTarget("facebook", listOf("m.facebook.com", "rupload.facebook.com")),
        PlanProbeTarget("zalo", listOf("zalo.me", "chat.zalo.me")),
        PlanProbeTarget("tv360", listOf("tv360.vn", "s.tv360.vn")),
        PlanProbeTarget("mytv", listOf("mytv.com.vn", "b2c.mytv.com.vn")),
        PlanProbeTarget("vieon", listOf("vieon.vn", "cliptv.vn")),
        PlanProbeTarget("fptplay", listOf("fptplay.vn", "api.fptplay.net")),
        PlanProbeTarget("spotify", listOf("open.spotify.com", "api.spotify.com")),
        PlanProbeTarget("netflix", listOf("www.netflix.com", "fast.com")),
    )

    val captiveIndicators = listOf(
        "naptien",
        "captive",
        "vas.viettel",
        "viettel.vn/thong-bao",
        "mobifone.vn",
        "vinaphone.com.vn",
        "wintel.vn",
        "itel.vn",
        "saymee.vn",
        "mylocal.vn",
        "vnsky.vn",
        "vietnamobile.com.vn",
        "het luu luong",
        "tai khoan goc",
    )

    private val LOCAL_BRAND_REGEX = Regex("(?i)(^|[^a-z])(my)?local([^a-z]|$)")
    private val VALID_HOST_REGEX = Regex(
        "^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+$",
    )

    fun normalizeCustomHost(raw: String): String {
        var host = raw.trim()
        if (host.isEmpty()) return ""
        val schemeIdx = host.indexOf("://")
        if (schemeIdx >= 0) {
            host = host.substring(schemeIdx + 3)
        }
        val slashIdx = host.indexOfAny(charArrayOf('/', '?', '#'))
        if (slashIdx >= 0) {
            host = host.substring(0, slashIdx)
        }
        val colonIdx = host.lastIndexOf(':')
        if (colonIdx > 0) {
            val portPart = host.substring(colonIdx + 1)
            if (portPart.isEmpty() || portPart.all { it.isDigit() }) {
                host = host.substring(0, colonIdx)
            }
        }
        host = host.trim().trimEnd('.').lowercase(Locale.ROOT)
        if (host.length > 253 || !host.contains('.') || !VALID_HOST_REGEX.matches(host)) {
            return ""
        }
        return host
    }

    fun identifyCarrier(opCode: String?, opName: String?): String {
        val code = opCode.orEmpty().trim()
        val name = opName.orEmpty().trim()
        val lower = name.lowercase(Locale.ROOT)
        return when {
            code == "45208" || lower.contains("itel") || lower.contains("itelecom") -> "iTel"
            code == "45209" || lower.contains("wintel") || lower.contains("reddi") -> "Wintel"
            lower.contains("mylocal") || lower.contains("asim") || LOCAL_BRAND_REGEX.containsMatchIn(lower) -> "Local"
            lower.contains("saymee") -> "Saymee"
            lower.contains("vnsky") -> "VNSKY"
            lower.contains("fpt") -> "FPT"
            code == "45204" || lower.contains("viettel") -> "Viettel"
            code == "45202" || lower.contains("vinaphone") || lower.contains("vnpt") -> "VinaPhone"
            code == "45201" || lower.contains("mobifone") || lower.contains("vms") -> "MobiFone"
            code == "45205" || lower.contains("vietnamobile") -> "Vietnamobile"
            code == "45207" || lower.contains("gmobile") || lower.contains("beeline") -> "Gmobile"
            name.isNotEmpty() -> name
            else -> "4G/5G"
        }
    }

    fun resolveCarrierIdentity(
        simOpCode: String?,
        simOpName: String?,
        netOpCode: String?,
        netOpName: String?,
    ): CarrierIdentity {
        val codes = listOf(simOpCode.orEmpty().trim(), netOpCode.orEmpty().trim())
        val names = listOf(simOpName.orEmpty().trim(), netOpName.orEmpty().trim())
        val lowerNames = names.map { it.lowercase(Locale.ROOT) }
        val mvnoBrand = when {
            codes.any { it == "45208" } ||
                lowerNames.any { it.contains("itel") || it.contains("itelecom") } -> "iTel"
            codes.any { it == "45209" } ||
                lowerNames.any { it.contains("wintel") || it.contains("reddi") } -> "Wintel"
            lowerNames.any {
                it.contains("mylocal") || it.contains("asim") || LOCAL_BRAND_REGEX.containsMatchIn(it)
            } -> "Local"
            lowerNames.any { it.contains("saymee") } -> "Saymee"
            lowerNames.any { it.contains("vnsky") } -> "VNSKY"
            lowerNames.any { it.contains("fpt") } -> "FPT"
            else -> null
        }
        if (mvnoBrand != null) {
            return when (mvnoBrand) {
                "iTel", "Wintel" -> CarrierIdentity(mvnoBrand, "VinaPhone", "m3-world")
                "Local", "Saymee", "VNSKY", "FPT" -> CarrierIdentity(mvnoBrand, "MobiFone", "m-wap")
                else -> CarrierIdentity(mvnoBrand, mvnoBrand, "")
            }
        }
        val effectiveCode = netOpCode?.trim()?.takeIf { it.isNotEmpty() } ?: simOpCode?.trim()
        val effectiveName = netOpName?.trim()?.takeIf { it.isNotEmpty() } ?: simOpName?.trim()
        val brand = identifyCarrier(effectiveCode, effectiveName)
        return when (brand) {
            "Viettel" -> CarrierIdentity("Viettel", "Viettel", "v-internet")
            "VinaPhone" -> CarrierIdentity("VinaPhone", "VinaPhone", "m3-world")
            "MobiFone" -> CarrierIdentity("MobiFone", "MobiFone", "m-wap")
            "Vietnamobile" -> CarrierIdentity("Vietnamobile", "Vietnamobile", "internet")
            "Gmobile" -> CarrierIdentity("Gmobile", "Gmobile", "internet")
            else -> CarrierIdentity(brand, brand, "")
        }
    }

    fun parseHttpDateSkewSeconds(
        headers: List<String>,
        localEpochMs: Long,
        rttMs: Int = 0,
    ): Long? {
        val rawDate = headers.firstOrNull {
            it.trim().lowercase(Locale.ROOT).startsWith("date:")
        }?.substringAfter(':')?.trim().orEmpty()
        if (rawDate.isEmpty()) return null
        val patterns = listOf(
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "EEE, dd-MMM-yy HH:mm:ss zzz",
            "EEE MMM d HH:mm:ss yyyy",
        )
        for (pattern in patterns) {
            val parsed = runCatching {
                SimpleDateFormat(pattern, Locale.US).apply {
                    isLenient = false
                    timeZone = TimeZone.getTimeZone("GMT")
                }.parse(rawDate)
            }.getOrNull()
            if (parsed != null) {
                val adjustedServerMs = parsed.time + (rttMs.coerceAtLeast(0) / 2L)
                return (localEpochMs - adjustedServerMs) / 1000L
            }
        }
        return null
    }

    fun isGenuineHttp80PlanResponse(
        requestedHost: String,
        statusLine: String,
        headers: List<String>,
        bodyPreview: String = "",
        expectedStatusCodes: Set<Int>? = null,
    ): Boolean {
        val trimmedStatus = statusLine.trim()
        if (!trimmedStatus.startsWith("HTTP/1.0 ") && !trimmedStatus.startsWith("HTTP/1.1 ")) {
            return false
        }
        val parts = trimmedStatus.split(' ')
        val statusCode = parts.getOrNull(1)?.toIntOrNull() ?: return false
        if (statusCode != 101 && statusCode !in 200..499) {
            return false
        }

        val reqLower = requestedHost.trim().lowercase(Locale.ROOT)
        val isCarrierOwnHost = reqLower.contains("viettel") ||
            reqLower.contains("vinaphone") ||
            reqLower.contains("vnpt") ||
            reqLower.contains("mobifone") ||
            reqLower.contains("wintel") ||
            reqLower.contains("itel") ||
            reqLower.contains("saymee") ||
            reqLower.contains("mylocal") ||
            reqLower.contains("vnsky") ||
            reqLower.contains("vietnamobile")
        val lowerHeaders = headers.map { it.lowercase(Locale.ROOT) }
        val combinedText = lowerHeaders.joinToString("\n") + "\n" + bodyPreview.lowercase(Locale.ROOT)

        if (!isCarrierOwnHost && captiveIndicators.any { combinedText.contains(it) }) {
            return false
        }

        if (expectedStatusCodes != null) {
            return statusCode in expectedStatusCodes
        }

        if (statusCode == 101) {
            return true
        }

        if (statusCode in 301..308) {
            val location = headers.firstOrNull {
                it.trim().lowercase(Locale.ROOT).startsWith("location:")
            }?.substringAfter(':')?.trim().orEmpty()
            if (location.isEmpty()) return false
            if (location.startsWith("/")) return true
            val redirectHost = runCatching { URI(location).host.orEmpty() }
                .getOrDefault("")
                .lowercase(Locale.ROOT)
            if (redirectHost.isEmpty()) return false
            return hostsShareBrandFamily(reqLower, redirectHost)
        }

        val hasRealEdgeHeader = lowerHeaders.any { h ->
            h.startsWith("server:") ||
                h.startsWith("via:") ||
                h.startsWith("cf-ray:") ||
                h.startsWith("x-")
        }
        val hasMetaRefresh = bodyPreview.lowercase(Locale.ROOT).contains("http-equiv=\"refresh\"") ||
            bodyPreview.lowercase(Locale.ROOT).contains("http-equiv='refresh'")
        return hasRealEdgeHeader && !hasMetaRefresh
    }

    private fun hostsShareBrandFamily(requestedHost: String, redirectHost: String): Boolean {
        if (redirectHost == requestedHost) return true
        val families = listOf(
            listOf("garenanow", "garena", "kgvn"),
            listOf("tiktok", "bytedance", "byteoversea"),
            listOf("youtube", "google", "youtu.be", "googlevideo"),
            listOf("facebook", "fb.com", "fbcdn", "instagram"),
            listOf("zalo", "zadn"),
            listOf("tv360"),
            listOf("mytv"),
            listOf("vieon", "cliptv"),
            listOf("fptplay"),
            listOf("spotify", "scdn.co"),
            listOf("netflix", "nflxvideo", "nflxext", "fast.com"),
        )
        for (family in families) {
            if (family.any { requestedHost.contains(it) }) {
                return family.any { redirectHost.contains(it) }
            }
        }
        val reqParts = requestedHost.split('.').filter { it.isNotEmpty() }
        val redParts = redirectHost.split('.').filter { it.isNotEmpty() }
        if (reqParts.size < 2 || redParts.size < 2) return false
        return reqParts.takeLast(2) == redParts.takeLast(2)
    }

    fun classifyNetworkGeneration(networkType: Int): String = when (networkType) {
        20 -> "5G" // TelephonyManager.NETWORK_TYPE_NR
        TelephonyManager.NETWORK_TYPE_LTE,
        18, // TelephonyManager.NETWORK_TYPE_IWLAN (API 25)
        19 -> "4G" // NETWORK_TYPE_LTE_CA
        TelephonyManager.NETWORK_TYPE_UMTS,
        TelephonyManager.NETWORK_TYPE_EVDO_0,
        TelephonyManager.NETWORK_TYPE_EVDO_A,
        TelephonyManager.NETWORK_TYPE_HSDPA,
        TelephonyManager.NETWORK_TYPE_HSUPA,
        TelephonyManager.NETWORK_TYPE_HSPA,
        TelephonyManager.NETWORK_TYPE_EVDO_B,
        TelephonyManager.NETWORK_TYPE_EHRPD,
        TelephonyManager.NETWORK_TYPE_HSPAP,
        17 -> "3G" // TelephonyManager.NETWORK_TYPE_TD_SCDMA (API 25)
        TelephonyManager.NETWORK_TYPE_GPRS,
        TelephonyManager.NETWORK_TYPE_EDGE,
        TelephonyManager.NETWORK_TYPE_CDMA,
        TelephonyManager.NETWORK_TYPE_1xRTT,
        TelephonyManager.NETWORK_TYPE_IDEN,
        16 -> "2G" // TelephonyManager.NETWORK_TYPE_GSM (API 25)
        else -> ""
    }

    fun classifyProbeState(
        neutralSuccessCount: Int,
        reachablePlanCount: Int,
        totalPlanCount: Int,
        http80Open: Boolean = false,
    ): Pair<String, Boolean> {
        if (neutralSuccessCount >= 2) {
            return STATE_GENERAL_DATA_ACTIVE to true
        }
        if (reachablePlanCount > 0 || http80Open) {
            return STATE_PLAN_HOSTS_REACHABLE to false
        }
        if (neutralSuccessCount == 1) {
            return STATE_GENERAL_DATA_ACTIVE to true
        }
        return STATE_ALL_BLOCKED to false
    }

    fun selectReadyCellularIndex(candidates: List<CellularCandidate>): Int? =
        candidates
            .filter {
                it.hasInternet &&
                    it.notRestricted &&
                    it.notSuspended &&
                    (it.hasIpv4 || it.dnsCount > 0)
            }
            .maxWithOrNull(
                compareBy<CellularCandidate>(
                    { it.hasIpv4 },
                    { it.dnsCount > 0 },
                    { it.validated },
                    { it.isActiveDefault },
                ).thenByDescending { it.index },
            )?.index

    fun selectBestCellularIndex(candidates: List<CellularCandidate>): Int? =
        candidates
            .filter { it.hasInternet && it.notRestricted }
            .maxWithOrNull(
                compareBy<CellularCandidate>(
                    { it.notSuspended },
                    { it.hasIpv4 },
                    { it.dnsCount > 0 },
                    { it.validated },
                    { it.isActiveDefault },
                ).thenByDescending { it.index },
            )?.index
}
