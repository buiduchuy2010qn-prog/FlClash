package com.follow.clash.carrier

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.SystemClock
import android.telephony.TelephonyManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.withContext
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.Inet4Address
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SNIHostName
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

object CarrierPlanProbe {
    private data class PlanProbeTarget(
        val id: String,
        val hosts: List<String>,
    )

    private val probeTargets = listOf(
        PlanProbeTarget("lienquan", listOf("dl.ops.kgvn.garenanow.com", "kgvn.garenanow.com")),
        PlanProbeTarget("tiktok", listOf("m.tiktok.com", "v16-webapp.tiktok.com")),
        PlanProbeTarget("youtube", listOf("m.youtube.com", "www.youtube.com")),
        PlanProbeTarget("facebook", listOf("m.facebook.com", "rupload.facebook.com")),
        PlanProbeTarget("zalo", listOf("zalo.me", "chat.zalo.me")),
        PlanProbeTarget("tv360", listOf("tv360.vn", "s.tv360.vn")),
        PlanProbeTarget("mytv", listOf("mytv.com.vn", "b2c.mytv.com.vn")),
        PlanProbeTarget("vieon", listOf("vieon.vn", "cliptv.vn")),
    )

    internal fun identifyCarrier(opCode: String?, opName: String?): String {
        val code = opCode.orEmpty().trim()
        val name = opName.orEmpty().trim()
        val lower = name.lowercase(Locale.ROOT)
        return when {
            code == "45204" || lower.contains("viettel") -> "Viettel"
            code == "45202" || lower.contains("vinaphone") || lower.contains("vnpt") -> "VinaPhone"
            code == "45201" || lower.contains("mobifone") || lower.contains("vms") -> "MobiFone"
            code == "45205" || lower.contains("vietnamobile") -> "Vietnamobile"
            code == "45208" || code == "45209" ||
                lower.contains("wintel") ||
                lower.contains("reddi") ||
                lower.contains("local") -> "Wintel"
            name.isNotEmpty() -> name
            else -> "4G/5G"
        }
    }

    suspend fun probe(context: Context): Map<String, Any?> = withContext(Dispatchers.IO) {
        val app = context.applicationContext
        val carrier = readCurrentCarrierName(app)
        val cm = app.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return@withContext emptyResult(carrier, "no_cellular")

        val acquired = acquireCellularNetwork(cm)
        val network = acquired.first
        val callback = acquired.second
        if (network == null) {
            return@withContext emptyResult(carrier, "no_cellular")
        }

        try {
            val caps = runCatching { cm.getNetworkCapabilities(network) }.getOrNull()
            val validated = caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true

            val generalDeferred = coroutineScope {
                val gstatic = async(Dispatchers.IO) {
                    probeTlsSniHost(network, "connectivitycheck.gstatic.com", "/generate_204", 2000)
                }
                val cloudflare = async(Dispatchers.IO) {
                    probeTlsSniHost(network, "one.one.one.one", "/", 2000)
                }
                val plansDeferred = probeTargets.map { target ->
                    async(Dispatchers.IO) {
                        var matchedHost = target.hosts.first()
                        var ok = false
                        var latency = -1
                        for (host in target.hosts) {
                            val (reachable, ms) = probeTlsSniHost(network, host, "/", 1800)
                            if (reachable) {
                                matchedHost = host
                                ok = true
                                latency = ms
                                break
                            }
                        }
                        mapOf(
                            "id" to target.id,
                            "host" to matchedHost,
                            "reachable" to ok,
                            "latencyMs" to latency,
                        )
                    }
                }
                val g1 = gstatic.await().first
                val g2 = cloudflare.await().first
                val plans = plansDeferred.awaitAll()
                Triple(g1 || g2, validated, plans)
            }

            val hasGeneralData = generalDeferred.first
            val plans = generalDeferred.third
            val anyPlanReachable = plans.any { it["reachable"] == true }
            val state = when {
                hasGeneralData -> "general_data_active"
                anyPlanReachable -> "zero_rated_detected"
                else -> "all_blocked"
            }

            mapOf(
                "ok" to true,
                "state" to state,
                "carrier" to carrier,
                "hasGeneralData" to hasGeneralData,
                "cellularValidated" to generalDeferred.second,
                "detectedPlans" to plans,
            )
        } finally {
            if (callback != null) {
                runCatching { cm.unregisterNetworkCallback(callback) }
            }
        }
    }

    private fun emptyResult(carrier: String, state: String): Map<String, Any?> = mapOf(
        "ok" to false,
        "state" to state,
        "carrier" to carrier,
        "hasGeneralData" to false,
        "cellularValidated" to false,
        "detectedPlans" to emptyList<Map<String, Any?>>(),
    )

    private fun readCurrentCarrierName(context: Context): String {
        val tm = runCatching {
            context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        }.getOrNull() ?: return "4G/5G"
        val opCode = runCatching { tm.networkOperator }.getOrNull()
            ?.takeIf { it.isNotBlank() }
            ?: runCatching { tm.simOperator }.getOrNull()
        val opName = runCatching { tm.networkOperatorName }.getOrNull()
            ?.takeIf { it.isNotBlank() }
            ?: runCatching { tm.simOperatorName }.getOrNull()
        return identifyCarrier(opCode, opName)
    }

    @Suppress("DEPRECATION")
    private fun acquireCellularNetwork(
        cm: ConnectivityManager,
    ): Pair<Network?, ConnectivityManager.NetworkCallback?> {
        val existing = runCatching {
            cm.allNetworks.firstOrNull { net ->
                val caps = cm.getNetworkCapabilities(net)
                caps != null &&
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) &&
                    !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            }
        }.getOrNull()
        if (existing != null) {
            return existing to null
        }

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
            .build()
        val requested = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                cm.requestNetwork(req, callback, 3000)
            } else {
                cm.requestNetwork(req, callback)
            }
            true
        }.getOrDefault(false)
        if (!requested) {
            return null to null
        }
        runCatching { latch.await(3200L, TimeUnit.MILLISECONDS) }
        val resolved = slot.get()
        if (resolved == null) {
            runCatching { cm.unregisterNetworkCallback(callback) }
            return null to null
        }
        return resolved to callback
    }

    private fun probeTlsSniHost(
        network: Network,
        host: String,
        path: String,
        timeoutMs: Int,
    ): Pair<Boolean, Int> {
        val start = SystemClock.elapsedRealtime()
        var raw: Socket? = null
        var ssl: SSLSocket? = null
        return try {
            val addrs = network.getAllByName(host)
            val target = addrs.firstOrNull { it is Inet4Address } ?: addrs.firstOrNull()
                ?: return false to -1
            raw = Socket()
            network.bindSocket(raw)
            raw.tcpNoDelay = true
            raw.connect(InetSocketAddress(target, 443), timeoutMs)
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
            val request = "HEAD $path HTTP/1.1\r\n" +
                "Host: $host\r\n" +
                "User-Agent: Mozilla/5.0\r\n" +
                "Connection: close\r\n\r\n"
            ssl.outputStream.write(request.toByteArray(StandardCharsets.US_ASCII))
            ssl.outputStream.flush()
            val statusLine = BufferedReader(
                InputStreamReader(ssl.inputStream, StandardCharsets.US_ASCII),
            ).readLine().orEmpty()
            val validHttp = statusLine.startsWith("HTTP/1.") || statusLine.startsWith("HTTP/2")
            if (!validHttp) {
                return false to -1
            }
            val elapsed = (SystemClock.elapsedRealtime() - start).toInt().coerceAtLeast(1)
            true to elapsed
        } catch (_: Throwable) {
            false to -1
        } finally {
            runCatching { ssl?.close() }
            runCatching { raw?.close() }
        }
    }
}
