package com.follow.clash.carrier

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.SystemClock
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import com.follow.clash.service.VpnService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.net.URI
import java.nio.charset.StandardCharsets
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SNIHostName
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

object CarrierPlanProbe {
    private const val PROBE_CONCURRENCY = 6
    private const val NEUTRAL_TLS_TIMEOUT_MS = 2200
    private const val PLAN_TLS_TIMEOUT_MS = 2000
    private const val HTTP80_TIMEOUT_MS = 1800

    private data class PlanProbeTarget(
        val id: String,
        val hosts: List<String>,
    )

    private val probeTargets = listOf(
        PlanProbeTarget("lienquan", listOf("dl.ops.kgvn.garenanow.com", "kgvn.garenanow.com")),
        PlanProbeTarget("tiktok", listOf("m.tiktok.com", "v16-webapp.tiktok.com", "api16-normal-c-alisg.tiktokv.com")),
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

    private val captiveIndicators = listOf(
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

    internal fun normalizeCustomHost(raw: String): String {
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

    internal data class CarrierIdentity(
        val brand: String,
        val hostCarrier: String,
        val recommendedApn: String,
    )

    internal fun identifyCarrier(opCode: String?, opName: String?): String {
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

    internal fun resolveCarrierIdentity(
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

    internal fun parseHttpDateSkewSeconds(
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

    internal fun isGenuineHttp80ZeroRatedResponse(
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
        val combinedText = (lowerHeaders.joinToString("\n") + "\n" + bodyPreview.lowercase(Locale.ROOT))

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

    internal fun classifyNetworkGeneration(networkType: Int): String = when (networkType) {
        20 -> "5G" // TelephonyManager.NETWORK_TYPE_NR
        TelephonyManager.NETWORK_TYPE_LTE,
        TelephonyManager.NETWORK_TYPE_IWLAN,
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
        TelephonyManager.NETWORK_TYPE_TD_SCDMA -> "3G"
        TelephonyManager.NETWORK_TYPE_GPRS,
        TelephonyManager.NETWORK_TYPE_EDGE,
        TelephonyManager.NETWORK_TYPE_CDMA,
        TelephonyManager.NETWORK_TYPE_1xRTT,
        TelephonyManager.NETWORK_TYPE_IDEN,
        TelephonyManager.NETWORK_TYPE_GSM -> "2G"
        else -> ""
    }

    @SuppressLint("MissingPermission")
    private fun readNetworkGeneration(context: Context): String = runCatching {
        val baseTm = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return@runCatching ""
        val dataTm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val dataSubId = runCatching { SubscriptionManager.getDefaultDataSubscriptionId() }
                .getOrDefault(SubscriptionManager.INVALID_SUBSCRIPTION_ID)
            if (dataSubId != SubscriptionManager.INVALID_SUBSCRIPTION_ID) {
                runCatching { baseTm.createForSubscriptionId(dataSubId) }.getOrNull() ?: baseTm
            } else {
                baseTm
            }
        } else {
            baseTm
        }
        val netType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            dataTm.dataNetworkType
        } else {
            @Suppress("DEPRECATION")
            dataTm.networkType
        }
        classifyNetworkGeneration(netType)
    }.getOrDefault("")

    private fun extractAllLinkAddresses(lp: LinkProperties?): List<LinkAddress> {
        if (lp == null) return emptyList()
        val reflected = runCatching {
            val method = lp.javaClass.methods.firstOrNull {
                it.name == "getAllLinkAddresses" && it.parameterTypes.isEmpty()
            }
            (method?.invoke(lp) as? Iterable<*>)?.filterIsInstance<LinkAddress>()
        }.getOrNull()
        return reflected ?: lp.linkAddresses
    }

    suspend fun probe(context: Context): Map<String, Any?> = withContext(Dispatchers.IO) {
        val app = context.applicationContext
        val identity = readCurrentCarrierIdentity(app)
        val networkGeneration = readNetworkGeneration(app)
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return@withContext emptyResult(identity, "no_cellular", networkGeneration)

        val acquired = acquireCellularNetwork(cm)
        val network = acquired.first
        val callback = acquired.second
        if (network == null) {
            return@withContext emptyResult(identity, "no_cellular", networkGeneration)
        }

        try {
            val caps = runCatching { cm.getNetworkCapabilities(network) }.getOrNull()
            val validated = caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
            val lp = runCatching { cm.getLinkProperties(network) }.getOrNull()
            val apnHttpProxy = runCatching {
                val proxy = lp?.httpProxy
                val host = proxy?.host?.trim().orEmpty()
                val port = proxy?.port ?: 0
                if (host.isNotEmpty() && port > 0) "$host:$port" else ""
            }.getOrDefault("")
            val allLinkAddresses = extractAllLinkAddresses(lp)
            val hasIpv4 = allLinkAddresses.any { it.address is Inet4Address }
            val hasIpv6 = allLinkAddresses.any { it.address is Inet6Address }
            val cellularMtu = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                runCatching { lp?.mtu ?: 0 }.getOrDefault(0)
            } else {
                0
            }
            val dnsCount = runCatching { lp?.dnsServers?.size ?: 0 }.getOrDefault(0)
            val captiveSlot = AtomicBoolean(false)
            val clockSkewSlot = AtomicLong(Long.MIN_VALUE)
            val probeLimiter = Semaphore(PROBE_CONCURRENCY)

            val probeOutcome = coroutineScope {
                val dnsDeferred = async(Dispatchers.IO) {
                    runCatching {
                        network.getAllByName("m.youtube.com").isNotEmpty() ||
                            network.getAllByName("zalo.me").isNotEmpty()
                    }.getOrDefault(false)
                }
                val neutralHttp80 = async(Dispatchers.IO) {
                    probeHttp80Host(
                        network = network,
                        host = "connectivitycheck.gstatic.com",
                        timeoutMs = HTTP80_TIMEOUT_MS,
                        path = "/generate_204",
                        expectedStatusCodes = setOf(204),
                        captiveSlot = captiveSlot,
                        clockSkewSlot = clockSkewSlot,
                    )
                }
                val gstatic = async(Dispatchers.IO) {
                    probeLimiter.withPermit {
                        probeTlsSniHost(
                            network,
                            "connectivitycheck.gstatic.com",
                            "/generate_204",
                            NEUTRAL_TLS_TIMEOUT_MS,
                            clockSkewSlot = clockSkewSlot,
                            expectedStatusCodes = setOf(204),
                            preResolvedTargets = resolveHostTargets(
                                network,
                                "connectivitycheck.gstatic.com",
                                maxTargets = 1,
                            ),
                        )
                    }
                }
                val cloudflare = async(Dispatchers.IO) {
                    probeLimiter.withPermit {
                        probeTlsSniHost(
                            network,
                            "one.one.one.one",
                            "/",
                            NEUTRAL_TLS_TIMEOUT_MS,
                            connectIpOverride = "1.1.1.1",
                            clockSkewSlot = clockSkewSlot,
                            expectedStatusCodes = (200..399).toSet(),
                        )
                    }
                }
                val exampleCheck = async(Dispatchers.IO) {
                    probeLimiter.withPermit {
                        probeTlsSniHost(
                            network,
                            "example.com",
                            "/",
                            NEUTRAL_TLS_TIMEOUT_MS,
                            clockSkewSlot = clockSkewSlot,
                            expectedStatusCodes = setOf(200),
                            preResolvedTargets = resolveHostTargets(
                                network,
                                "example.com",
                                maxTargets = 1,
                            ),
                        )
                    }
                }
                val plansDeferred = probeTargets.map { target ->
                    async(Dispatchers.IO) {
                        var matchedHost = target.hosts.first()
                        var matchedProtocol = ""
                        var ok = false
                        var latency = -1
                        val resolvedByHost = HashMap<String, List<InetAddress>>(target.hosts.size)
                        probeLimiter.withPermit {
                            for ((hostIdx, host) in target.hosts.withIndex()) {
                                val targets = resolveHostTargets(
                                    network,
                                    host,
                                    maxTargets = if (hostIdx == 0) 2 else 1,
                                )
                                resolvedByHost[host] = targets
                                if (targets.isEmpty()) continue
                                val (tlsOk, tlsMs) = probeTlsSniHost(
                                    network,
                                    host,
                                    "/",
                                    PLAN_TLS_TIMEOUT_MS,
                                    clockSkewSlot = clockSkewSlot,
                                    preResolvedTargets = targets,
                                )
                                if (tlsOk) {
                                    matchedHost = host
                                    matchedProtocol = "TLS 443"
                                    ok = true
                                    latency = tlsMs
                                    break
                                }
                            }
                        }
                        if (!ok) {
                            val neutralHttp80Ok = neutralHttp80.await().first
                            if (!neutralHttp80Ok) {
                                probeLimiter.withPermit {
                                    for (host in target.hosts) {
                                        val targets = resolvedByHost[host]?.takeIf { it.isNotEmpty() }
                                            ?: resolveHostTargets(network, host, maxTargets = 1)
                                        if (targets.isEmpty()) continue
                                        val (httpOk, httpMs) = probeHttp80Host(
                                            network,
                                            host,
                                            HTTP80_TIMEOUT_MS,
                                            captiveSlot = captiveSlot,
                                            clockSkewSlot = clockSkewSlot,
                                            preResolvedTargets = targets,
                                        )
                                        if (httpOk) {
                                            matchedHost = host
                                            matchedProtocol = "HTTP 80"
                                            ok = true
                                            latency = httpMs
                                            break
                                        }
                                    }
                                }
                            }
                        }
                        mapOf(
                            "id" to target.id,
                            "host" to matchedHost,
                            "protocol" to matchedProtocol,
                            "reachable" to ok,
                            "latencyMs" to latency,
                        )
                    }
                }
                val dnsOk = dnsDeferred.await()
                val neutralHttp80Result = neutralHttp80.await()
                val neutralSuccessCount = listOf(
                    gstatic.await().first,
                    cloudflare.await().first,
                    exampleCheck.await().first,
                ).count { it }
                val plans = plansDeferred.awaitAll()
                mapOf(
                    "neutralSuccessCount" to neutralSuccessCount,
                    "dnsOk" to dnsOk,
                    "neutralHttp80Ok" to neutralHttp80Result.first,
                    "neutralHttp80Ms" to neutralHttp80Result.second,
                    "plans" to plans,
                )
            }

            val neutralSuccessCount = probeOutcome["neutralSuccessCount"] as Int
            val dnsWorks = probeOutcome["dnsOk"] as Boolean
            val neutralHttp80Ok = probeOutcome["neutralHttp80Ok"] as Boolean
            val neutralHttp80Ms = probeOutcome["neutralHttp80Ms"] as Int
            @Suppress("UNCHECKED_CAST")
            val plans = probeOutcome["plans"] as List<Map<String, Any?>>
            val reachablePlanCount = plans.count { it["reachable"] == true }
            val http80Open = neutralHttp80Ok && neutralSuccessCount < 2
            val http80LatencyMs = if (http80Open) neutralHttp80Ms else -1
            val (state, hasGeneralData) = classifyProbeState(
                neutralSuccessCount = neutralSuccessCount,
                reachablePlanCount = reachablePlanCount,
                totalPlanCount = plans.size,
                http80Open = http80Open,
            )

            mapOf(
                "ok" to true,
                "state" to state,
                "carrier" to identity.brand,
                "hostCarrier" to identity.hostCarrier,
                "recommendedApn" to identity.recommendedApn,
                "networkGeneration" to networkGeneration,
                "hasGeneralData" to hasGeneralData,
                "http80Open" to http80Open,
                "http80LatencyMs" to http80LatencyMs,
                "cellularValidated" to validated,
                "detectedPlans" to plans,
                "dnsWorks" to dnsWorks,
                "dnsCount" to dnsCount,
                "captivePortalDetected" to captiveSlot.get(),
                "apnHttpProxy" to apnHttpProxy,
                "hasIpv4" to hasIpv4,
                "hasIpv6" to hasIpv6,
                "mtu" to cellularMtu,
                "clockSkewSeconds" to clockSkewSlot.get().takeIf { it != Long.MIN_VALUE },
            )
        } finally {
            if (callback != null) {
                runCatching { cm.unregisterNetworkCallback(callback) }
            }
        }
    }

    suspend fun probeCustomHost(context: Context, rawHost: String): Map<String, Any?> =
        withContext(Dispatchers.IO) {
            val app = context.applicationContext
            val host = normalizeCustomHost(rawHost)
            if (host.isEmpty()) {
                return@withContext mapOf(
                    "ok" to false,
                    "error" to "invalid_host",
                    "host" to rawHost.trim(),
                )
            }
            val identity = readCurrentCarrierIdentity(app)
            val networkGeneration = readNetworkGeneration(app)
            val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return@withContext mapOf(
                    "ok" to false,
                    "error" to "no_cellular",
                    "host" to host,
                    "carrier" to identity.brand,
                    "networkGeneration" to networkGeneration,
                )

            val acquired = acquireCellularNetwork(cm)
            val network = acquired.first
            val callback = acquired.second
            if (network == null) {
                return@withContext mapOf(
                    "ok" to false,
                    "error" to "no_cellular",
                    "host" to host,
                    "carrier" to identity.brand,
                    "networkGeneration" to networkGeneration,
                )
            }

            try {
                val captiveSlot = AtomicBoolean(false)
                val resolvedTargets = resolveHostTargets(network, host, maxTargets = 2)
                val resolvedIp = resolvedTargets.firstOrNull()?.hostAddress.orEmpty()
                val outcome = coroutineScope {
                    val tlsDeferred = async(Dispatchers.IO) {
                        if (resolvedTargets.isEmpty()) {
                            false to -1
                        } else {
                            probeTlsSniHost(
                                network = network,
                                host = host,
                                path = "/",
                                timeoutMs = PLAN_TLS_TIMEOUT_MS,
                                preResolvedTargets = resolvedTargets,
                            )
                        }
                    }
                    val httpDeferred = async(Dispatchers.IO) {
                        if (resolvedTargets.isEmpty()) {
                            false to -1
                        } else {
                            probeHttp80Host(
                                network = network,
                                host = host,
                                timeoutMs = HTTP80_TIMEOUT_MS,
                                path = "/",
                                captiveSlot = captiveSlot,
                                preResolvedTargets = resolvedTargets,
                            )
                        }
                    }
                    tlsDeferred.await() to httpDeferred.await()
                }
                val (tlsRes, httpRes) = outcome
                mapOf(
                    "ok" to true,
                    "host" to host,
                    "carrier" to identity.brand,
                    "hostCarrier" to identity.hostCarrier,
                    "networkGeneration" to networkGeneration,
                    "dnsResolved" to resolvedTargets.isNotEmpty(),
                    "resolvedIp" to resolvedIp,
                    "tls443Ok" to tlsRes.first,
                    "tls443Ms" to tlsRes.second,
                    "http80Ok" to httpRes.first,
                    "http80Ms" to httpRes.second,
                    "captiveDetected" to captiveSlot.get(),
                )
            } finally {
                if (callback != null) {
                    runCatching { cm.unregisterNetworkCallback(callback) }
                }
            }
        }

    private fun emptyResult(
        identity: CarrierIdentity,
        state: String,
        networkGeneration: String = "",
    ): Map<String, Any?> = mapOf(
        "ok" to false,
        "state" to state,
        "carrier" to identity.brand,
        "hostCarrier" to identity.hostCarrier,
        "recommendedApn" to identity.recommendedApn,
        "networkGeneration" to networkGeneration,
        "hasGeneralData" to false,
        "http80Open" to false,
        "http80LatencyMs" to -1,
        "cellularValidated" to false,
        "detectedPlans" to emptyList<Map<String, Any?>>(),
        "dnsWorks" to false,
        "dnsCount" to 0,
        "captivePortalDetected" to false,
        "apnHttpProxy" to "",
        "hasIpv4" to false,
        "hasIpv6" to false,
        "mtu" to 0,
        "clockSkewSeconds" to null,
    )

    private fun readCurrentCarrierIdentity(context: Context): CarrierIdentity {
        val baseTm = runCatching {
            context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        }.getOrNull() ?: return CarrierIdentity("4G/5G", "4G/5G", "")
        val dataTm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val dataSubId = runCatching { SubscriptionManager.getDefaultDataSubscriptionId() }
                .getOrDefault(SubscriptionManager.INVALID_SUBSCRIPTION_ID)
            if (dataSubId != SubscriptionManager.INVALID_SUBSCRIPTION_ID) {
                runCatching { baseTm.createForSubscriptionId(dataSubId) }.getOrNull() ?: baseTm
            } else {
                baseTm
            }
        } else {
            baseTm
        }
        val dNetCode = runCatching { dataTm.networkOperator }.getOrNull()?.trim().orEmpty()
        val dSimCode = runCatching { dataTm.simOperator }.getOrNull()?.trim().orEmpty()
        val dNetName = runCatching { dataTm.networkOperatorName }.getOrNull()?.trim().orEmpty()
        val dSimName = runCatching { dataTm.simOperatorName }.getOrNull()?.trim().orEmpty()
        val useBase = dataTm === baseTm ||
            (dNetCode.isEmpty() && dSimCode.isEmpty() && dNetName.isEmpty() && dSimName.isEmpty())
        val netOpCode = if (useBase) runCatching { baseTm.networkOperator }.getOrNull()?.trim() else dNetCode
        val simOpCode = if (useBase) runCatching { baseTm.simOperator }.getOrNull()?.trim() else dSimCode
        val netOpName = if (useBase) runCatching { baseTm.networkOperatorName }.getOrNull()?.trim() else dNetName
        val simOpName = if (useBase) runCatching { baseTm.simOperatorName }.getOrNull()?.trim() else dSimName
        return resolveCarrierIdentity(
            simOpCode = simOpCode,
            simOpName = simOpName,
            netOpCode = netOpCode,
            netOpName = netOpName,
        )
    }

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

    internal fun classifyProbeState(
        neutralSuccessCount: Int,
        reachablePlanCount: Int,
        totalPlanCount: Int,
        http80Open: Boolean = false,
    ): Pair<String, Boolean> {
        if (neutralSuccessCount >= 2) {
            return "general_data_active" to true
        }
        if (reachablePlanCount > 0 || http80Open) {
            return "zero_rated_detected" to false
        }
        if (neutralSuccessCount == 1) {
            return "general_data_active" to true
        }
        return "all_blocked" to false
    }

    internal fun selectReadyCellularIndex(candidates: List<CellularCandidate>): Int? =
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

    internal fun selectBestCellularIndex(candidates: List<CellularCandidate>): Int? =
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

    @Suppress("DEPRECATION")
    private fun acquireCellularNetwork(
        cm: ConnectivityManager,
    ): Pair<Network?, ConnectivityManager.NetworkCallback?> {
        val nets = runCatching { cm.allNetworks }.getOrDefault(emptyArray())
        val candidates = runCatching {
            val activeNet = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                runCatching { cm.activeNetwork }.getOrNull()
            } else {
                null
            }
            nets.mapIndexedNotNull { idx, net ->
                val caps = cm.getNetworkCapabilities(net) ?: return@mapIndexedNotNull null
                if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                ) {
                    return@mapIndexedNotNull null
                }
                val lp = runCatching { cm.getLinkProperties(net) }.getOrNull()
                val notSuspended =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED)
                    } else {
                        true
                    }
                val validated =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                    } else {
                        true
                    }
                val allAddrs = extractAllLinkAddresses(lp)
                CellularCandidate(
                    index = idx,
                    hasInternet = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
                    notRestricted = caps.hasCapability(
                        NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED,
                    ),
                    notSuspended = notSuspended,
                    hasIpv4 = allAddrs.any { it.address is Inet4Address },
                    dnsCount = lp?.dnsServers?.size ?: 0,
                    validated = validated,
                    isActiveDefault = net == activeNet,
                )
            }
        }.getOrDefault(emptyList())

        selectReadyCellularIndex(candidates)?.let { return nets[it] to null }

        val slot = AtomicReference<Network?>(null)
        val latch = CountDownLatch(1)
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                slot.compareAndSet(null, network)
                latch.countDown()
            }

            override fun onUnavailable() {
                latch.countDown()
            }
        }
        val req = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
            .build()
        val requested = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                cm.requestNetwork(req, callback, 5000)
            } else {
                cm.requestNetwork(req, callback)
            }
            true
        }.getOrDefault(false)
        if (requested) {
            runCatching { latch.await(5200L, TimeUnit.MILLISECONDS) }
            val resolved = slot.get()
            if (resolved != null) {
                repeat(5) {
                    val lp = runCatching { cm.getLinkProperties(resolved) }.getOrNull()
                    if (lp != null && (lp.linkAddresses.isNotEmpty() || lp.dnsServers.isNotEmpty())) {
                        return resolved to callback
                    }
                    runCatching { Thread.sleep(80L) }
                }
                return resolved to callback
            }
            runCatching { cm.unregisterNetworkCallback(callback) }
        }
        val fallback = selectBestCellularIndex(candidates)?.let { nets[it] }
        return fallback to null
    }

    private fun bindAndProtectSocket(network: Network, socket: Socket) {
        runCatching { socket.bind(null) }
        VpnService.protectSocket(socket)
        network.bindSocket(socket)
        VpnService.protectSocket(socket)
    }

    private fun resolveHostTargets(
        network: Network,
        host: String,
        maxTargets: Int = 2,
    ): List<InetAddress> {
        val addrs = runCatching { network.getAllByName(host) }.getOrNull() ?: return emptyList()
        return (addrs.filterIsInstance<Inet4Address>() + addrs.filterNot { it is Inet4Address })
            .distinct()
            .take(maxTargets.coerceAtLeast(1))
    }

    private fun probeTlsSniHost(
        network: Network,
        host: String,
        path: String,
        timeoutMs: Int,
        connectIpOverride: String? = null,
        clockSkewSlot: AtomicLong? = null,
        expectedStatusCodes: Set<Int>? = null,
        preResolvedTargets: List<InetAddress>? = null,
    ): Pair<Boolean, Int> {
        val start = SystemClock.elapsedRealtime()
        var raw: Socket? = null
        var ssl: SSLSocket? = null
        return try {
            val targets = if (connectIpOverride != null) {
                listOfNotNull(InetAddress.getByName(connectIpOverride))
            } else {
                preResolvedTargets ?: resolveHostTargets(network, host)
            }
            if (targets.isEmpty()) return false to -1
            var connected: Socket? = null
            for (idx in targets.indices) {
                val candidateSocket = Socket()
                try {
                    bindAndProtectSocket(network, candidateSocket)
                    candidateSocket.tcpNoDelay = true
                    candidateSocket.connect(InetSocketAddress(targets[idx], 443), timeoutMs)
                    connected = candidateSocket
                    break
                } catch (e: Throwable) {
                    runCatching { candidateSocket.close() }
                    if (idx == targets.lastIndex) throw e
                }
            }
            raw = connected ?: return false to -1
            raw.soTimeout = timeoutMs

            val factory = SSLSocketFactory.getDefault() as SSLSocketFactory
            ssl = factory.createSocket(raw, host, 443, true) as SSLSocket
            ssl.useClientMode = true
            ssl.soTimeout = timeoutMs
            val params = ssl.sslParameters
            params.serverNames = listOf(SNIHostName(host))
            ssl.sslParameters = params
            ssl.startHandshake()

            val verified = HttpsURLConnection.getDefaultHostnameVerifier().verify(host, ssl.session)
            if (!verified) {
                return false to -1
            }
            val request = "GET $path HTTP/1.1\r\n" +
                "Host: $host\r\n" +
                "User-Agent: Mozilla/5.0\r\n" +
                "Connection: close\r\n\r\n"
            ssl.outputStream.write(request.toByteArray(StandardCharsets.US_ASCII))
            ssl.outputStream.flush()
            val reader = BufferedReader(
                InputStreamReader(ssl.inputStream, StandardCharsets.US_ASCII),
            )
            val statusLine = reader.readLine().orEmpty()
            val statusCode = statusLine.split(' ').getOrNull(1)?.toIntOrNull()
            val validHttp = (statusLine.startsWith("HTTP/1.") || statusLine.startsWith("HTTP/2")) &&
                statusCode != null &&
                statusCode < 500
            if (!validHttp) {
                return false to -1
            }
            if (expectedStatusCodes != null && statusCode !in expectedStatusCodes) {
                return false to -1
            }
            val headers = mutableListOf<String>()
            for (i in 0 until 16) {
                val line = runCatching { reader.readLine() }.getOrNull() ?: break
                if (line.isEmpty()) break
                headers.add(line)
            }
            if (statusCode in 301..308) {
                val location = headers.firstOrNull {
                    it.trim().lowercase(Locale.ROOT).startsWith("location:")
                }?.substringAfter(':')?.trim().orEmpty().lowercase(Locale.ROOT)
                if (captiveIndicators.any { location.contains(it) }) {
                    return false to -1
                }
            }
            val elapsed = (SystemClock.elapsedRealtime() - start).toInt().coerceAtLeast(1)
            if (clockSkewSlot != null && clockSkewSlot.get() == Long.MIN_VALUE) {
                parseHttpDateSkewSeconds(headers, System.currentTimeMillis(), elapsed)?.let { skew ->
                    clockSkewSlot.compareAndSet(Long.MIN_VALUE, skew)
                }
            }
            true to elapsed
        } catch (_: Throwable) {
            false to -1
        } finally {
            runCatching { ssl?.close() }
            runCatching { raw?.close() }
        }
    }

    private fun probeHttp80Host(
        network: Network,
        host: String,
        timeoutMs: Int,
        path: String = "/",
        expectedStatusCodes: Set<Int>? = null,
        captiveSlot: AtomicBoolean? = null,
        clockSkewSlot: AtomicLong? = null,
        preResolvedTargets: List<InetAddress>? = null,
    ): Pair<Boolean, Int> {
        val start = SystemClock.elapsedRealtime()
        var raw: Socket? = null
        return try {
            val targets = preResolvedTargets ?: resolveHostTargets(network, host)
            if (targets.isEmpty()) return false to -1
            var connected: Socket? = null
            for (idx in targets.indices) {
                val candidateSocket = Socket()
                try {
                    bindAndProtectSocket(network, candidateSocket)
                    candidateSocket.tcpNoDelay = true
                    candidateSocket.connect(InetSocketAddress(targets[idx], 80), timeoutMs)
                    connected = candidateSocket
                    break
                } catch (e: Throwable) {
                    runCatching { candidateSocket.close() }
                    if (idx == targets.lastIndex) throw e
                }
            }
            raw = connected ?: return false to -1
            raw.soTimeout = timeoutMs

            val request = "GET $path HTTP/1.1\r\n" +
                "Host: $host\r\n" +
                "User-Agent: Mozilla/5.0\r\n" +
                "Connection: close\r\n\r\n"
            raw.outputStream.write(request.toByteArray(StandardCharsets.US_ASCII))
            raw.outputStream.flush()

            val reader = BufferedReader(InputStreamReader(raw.inputStream, StandardCharsets.US_ASCII))
            val statusLine = reader.readLine().orEmpty()
            val headers = mutableListOf<String>()
            for (i in 0 until 16) {
                val line = reader.readLine() ?: break
                if (line.isEmpty()) break
                headers.add(line)
            }
            val bodyBuf = CharArray(256)
            val bodyLen = runCatching { reader.read(bodyBuf, 0, bodyBuf.size) }.getOrDefault(-1)
            val bodyPreview = if (bodyLen > 0) String(bodyBuf, 0, bodyLen) else ""

            if (!isGenuineHttp80ZeroRatedResponse(
                    host,
                    statusLine,
                    headers,
                    bodyPreview,
                    expectedStatusCodes = expectedStatusCodes,
                )
            ) {
                val combined = (headers.joinToString("\n") + "\n" + bodyPreview).lowercase(Locale.ROOT)
                if (captiveIndicators.any { combined.contains(it) }) {
                    captiveSlot?.set(true)
                }
                return false to -1
            }
            val elapsed = (SystemClock.elapsedRealtime() - start).toInt().coerceAtLeast(1)
            if (clockSkewSlot != null && clockSkewSlot.get() == Long.MIN_VALUE) {
                parseHttpDateSkewSeconds(headers, System.currentTimeMillis(), elapsed)?.let { skew ->
                    clockSkewSlot.compareAndSet(Long.MIN_VALUE, skew)
                }
            }
            true to elapsed
        } catch (_: Throwable) {
            false to -1
        } finally {
            runCatching { raw?.close() }
        }
    }
}
