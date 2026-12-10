package com.follow.clash.carrier

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Diagnostics probe for cellular SIM carrier identity, data plan host
 * reachability over TLS 443 / HTTP 80, DNS resolution, IPv4/IPv6 stack,
 * MTU, APN proxy, and HTTP Date clock skew.
 */
object CarrierPlanProbe {
    private const val PROBE_CONCURRENCY = 6
    private const val NEUTRAL_TLS_TIMEOUT_MS = 2200
    private const val PLAN_TLS_TIMEOUT_MS = 2000
    private const val HTTP80_TIMEOUT_MS = 1800

    internal fun normalizeCustomHost(raw: String): String =
        CarrierIdentityResolver.normalizeCustomHost(raw)

    internal fun identifyCarrier(opCode: String?, opName: String?): String =
        CarrierIdentityResolver.identifyCarrier(opCode, opName)

    internal fun resolveCarrierIdentity(
        simOpCode: String?,
        simOpName: String?,
        netOpCode: String?,
        netOpName: String?,
    ): CarrierIdentity = CarrierIdentityResolver.resolveCarrierIdentity(
        simOpCode = simOpCode,
        simOpName = simOpName,
        netOpCode = netOpCode,
        netOpName = netOpName,
    )

    internal fun parseHttpDateSkewSeconds(
        headers: List<String>,
        localEpochMs: Long,
        rttMs: Int = 0,
    ): Long? = CarrierIdentityResolver.parseHttpDateSkewSeconds(headers, localEpochMs, rttMs)

    internal fun isGenuineHttp80PlanResponse(
        requestedHost: String,
        statusLine: String,
        headers: List<String>,
        bodyPreview: String = "",
        expectedStatusCodes: Set<Int>? = null,
    ): Boolean = CarrierIdentityResolver.isGenuineHttp80PlanResponse(
        requestedHost = requestedHost,
        statusLine = statusLine,
        headers = headers,
        bodyPreview = bodyPreview,
        expectedStatusCodes = expectedStatusCodes,
    )

    internal fun classifyNetworkGeneration(networkType: Int): String =
        CarrierIdentityResolver.classifyNetworkGeneration(networkType)

    internal fun classifyProbeState(
        neutralSuccessCount: Int,
        reachablePlanCount: Int,
        totalPlanCount: Int,
        http80Open: Boolean = false,
    ): Pair<String, Boolean> = CarrierIdentityResolver.classifyProbeState(
        neutralSuccessCount = neutralSuccessCount,
        reachablePlanCount = reachablePlanCount,
        totalPlanCount = totalPlanCount,
        http80Open = http80Open,
    )

    internal fun selectReadyCellularIndex(candidates: List<CellularCandidate>): Int? =
        CarrierIdentityResolver.selectReadyCellularIndex(candidates)

    internal fun selectBestCellularIndex(candidates: List<CellularCandidate>): Int? =
        CarrierIdentityResolver.selectBestCellularIndex(candidates)

    suspend fun probe(context: Context): Map<String, Any?> = withContext(Dispatchers.IO) {
        val app = context.applicationContext
        val identity = readCurrentCarrierIdentity(app)
        val networkGeneration = readNetworkGeneration(app)
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return@withContext emptyResult(
                identity,
                CarrierIdentityResolver.STATE_NO_CELLULAR,
                networkGeneration,
            )

        val (network, callback) = CarrierSocketProber.acquireCellularNetwork(cm)
        if (network == null) {
            return@withContext emptyResult(
                identity,
                CarrierIdentityResolver.STATE_NO_CELLULAR,
                networkGeneration,
            )
        }

        try {
            val caps = runCatching { cm.getNetworkCapabilities(network) }.getOrNull()
            val validated = caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
            val lp = runCatching { cm.getLinkProperties(network) }.getOrNull()
            val apnHttpProxy = CarrierSocketProber.readApnProxy(lp)
            val allLinkAddresses = CarrierSocketProber.extractAllLinkAddresses(lp)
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

            val probeOutcome = runCellularProbes(
                network = network,
                probeLimiter = probeLimiter,
                captiveSlot = captiveSlot,
                clockSkewSlot = clockSkewSlot,
            )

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
                    "error" to CarrierIdentityResolver.STATE_NO_CELLULAR,
                    "host" to host,
                    "carrier" to identity.brand,
                    "networkGeneration" to networkGeneration,
                )

            val (network, callback) = CarrierSocketProber.acquireCellularNetwork(cm)
            if (network == null) {
                return@withContext mapOf(
                    "ok" to false,
                    "error" to CarrierIdentityResolver.STATE_NO_CELLULAR,
                    "host" to host,
                    "carrier" to identity.brand,
                    "networkGeneration" to networkGeneration,
                )
            }

            try {
                val captiveSlot = AtomicBoolean(false)
                val resolvedTargets = CarrierSocketProber.resolveHostTargets(network, host, maxTargets = 2)
                val resolvedIp = resolvedTargets.firstOrNull()?.hostAddress.orEmpty()
                val outcome = coroutineScope {
                    val tlsDeferred = async(Dispatchers.IO) {
                        if (resolvedTargets.isEmpty()) {
                            false to -1
                        } else {
                            CarrierSocketProber.probeTlsSniHost(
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
                            CarrierSocketProber.probeHttp80Host(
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

    private suspend fun runCellularProbes(
        network: Network,
        probeLimiter: Semaphore,
        captiveSlot: AtomicBoolean,
        clockSkewSlot: AtomicLong,
    ): Map<String, Any?> = coroutineScope {
        val dnsDeferred = async(Dispatchers.IO) {
            runCatching {
                network.getAllByName("m.youtube.com").isNotEmpty() ||
                    network.getAllByName("zalo.me").isNotEmpty()
            }.getOrDefault(false)
        }
        val neutralHttp80 = async(Dispatchers.IO) {
            CarrierSocketProber.probeHttp80Host(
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
                CarrierSocketProber.probeTlsSniHost(
                    network = network,
                    host = "connectivitycheck.gstatic.com",
                    path = "/generate_204",
                    timeoutMs = NEUTRAL_TLS_TIMEOUT_MS,
                    clockSkewSlot = clockSkewSlot,
                    expectedStatusCodes = setOf(204),
                    preResolvedTargets = CarrierSocketProber.resolveHostTargets(
                        network,
                        "connectivitycheck.gstatic.com",
                        maxTargets = 1,
                    ),
                )
            }
        }
        val cloudflare = async(Dispatchers.IO) {
            probeLimiter.withPermit {
                CarrierSocketProber.probeTlsSniHost(
                    network = network,
                    host = "one.one.one.one",
                    path = "/",
                    timeoutMs = NEUTRAL_TLS_TIMEOUT_MS,
                    connectIpOverride = "1.1.1.1",
                    clockSkewSlot = clockSkewSlot,
                    expectedStatusCodes = (200..399).toSet(),
                )
            }
        }
        val exampleCheck = async(Dispatchers.IO) {
            probeLimiter.withPermit {
                CarrierSocketProber.probeTlsSniHost(
                    network = network,
                    host = "example.com",
                    path = "/",
                    timeoutMs = NEUTRAL_TLS_TIMEOUT_MS,
                    clockSkewSlot = clockSkewSlot,
                    expectedStatusCodes = setOf(200),
                    preResolvedTargets = CarrierSocketProber.resolveHostTargets(
                        network,
                        "example.com",
                        maxTargets = 1,
                    ),
                )
            }
        }
        val plansDeferred = CarrierIdentityResolver.probeTargets.map { target ->
            async(Dispatchers.IO) {
                probePlanTarget(
                    network = network,
                    target = target,
                    probeLimiter = probeLimiter,
                    neutralHttp80 = neutralHttp80,
                    captiveSlot = captiveSlot,
                    clockSkewSlot = clockSkewSlot,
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

    private suspend fun probePlanTarget(
        network: Network,
        target: PlanProbeTarget,
        probeLimiter: Semaphore,
        neutralHttp80: Deferred<Pair<Boolean, Int>>,
        captiveSlot: AtomicBoolean,
        clockSkewSlot: AtomicLong,
    ): Map<String, Any?> {
        var matchedHost = target.hosts.first()
        var matchedProtocol = ""
        var ok = false
        var latency = -1
        val resolvedByHost = HashMap<String, List<InetAddress>>(target.hosts.size)
        probeLimiter.withPermit {
            for ((hostIdx, host) in target.hosts.withIndex()) {
                val targets = CarrierSocketProber.resolveHostTargets(
                    network,
                    host,
                    maxTargets = if (hostIdx == 0) 2 else 1,
                )
                resolvedByHost[host] = targets
                if (targets.isEmpty()) continue
                val (tlsOk, tlsMs) = CarrierSocketProber.probeTlsSniHost(
                    network = network,
                    host = host,
                    path = "/",
                    timeoutMs = PLAN_TLS_TIMEOUT_MS,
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
        if (!ok && !neutralHttp80.await().first) {
            probeLimiter.withPermit {
                for (host in target.hosts) {
                    val targets = resolvedByHost[host]?.takeIf { it.isNotEmpty() }
                        ?: CarrierSocketProber.resolveHostTargets(network, host, maxTargets = 1)
                    if (targets.isEmpty()) continue
                    val (httpOk, httpMs) = CarrierSocketProber.probeHttp80Host(
                        network = network,
                        host = host,
                        timeoutMs = HTTP80_TIMEOUT_MS,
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
        return mapOf(
            "id" to target.id,
            "host" to matchedHost,
            "protocol" to matchedProtocol,
            "reachable" to ok,
            "latencyMs" to latency,
        )
    }

    @SuppressLint("MissingPermission")
    private fun readNetworkGeneration(context: Context): String = runCatching {
        val baseTm = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return@runCatching ""
        val dataTm = resolveDataTelephonyManager(baseTm)
        val netType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            dataTm.dataNetworkType
        } else {
            @Suppress("DEPRECATION")
            dataTm.networkType
        }
        classifyNetworkGeneration(netType)
    }.getOrDefault("")

    private fun readCurrentCarrierIdentity(context: Context): CarrierIdentity {
        val baseTm = runCatching {
            context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        }.getOrNull() ?: return CarrierIdentity("4G/5G", "4G/5G", "")
        val dataTm = resolveDataTelephonyManager(baseTm)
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

    private fun resolveDataTelephonyManager(baseTm: TelephonyManager): TelephonyManager {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return baseTm
        val dataSubId = runCatching { SubscriptionManager.getDefaultDataSubscriptionId() }
            .getOrDefault(SubscriptionManager.INVALID_SUBSCRIPTION_ID)
        if (dataSubId == SubscriptionManager.INVALID_SUBSCRIPTION_ID) return baseTm
        return runCatching { baseTm.createForSubscriptionId(dataSubId) }.getOrNull() ?: baseTm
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
}
