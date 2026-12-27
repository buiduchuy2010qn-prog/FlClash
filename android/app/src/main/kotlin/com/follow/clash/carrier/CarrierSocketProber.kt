package com.follow.clash.carrier

import android.net.ConnectivityManager
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.SystemClock
import com.follow.clash.service.VpnService
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SNIHostName
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

/**
 * Low-level cellular network acquisition and direct TLS 443 / HTTP 80 socket
 * diagnostics bound to the cellular [Network] while protecting sockets from
 * active VPN routing.
 */
internal object CarrierSocketProber {
    internal const val MAX_RESPONSE_HEADERS = 64

    fun readApnProxy(lp: LinkProperties?): String = runCatching {
        val proxy = lp?.httpProxy
        val host = proxy?.host?.trim().orEmpty()
        val port = proxy?.port ?: 0
        if (host.isNotEmpty() && port > 0) "$host:$port" else ""
    }.getOrDefault("")

    fun extractAllLinkAddresses(lp: LinkProperties?): List<LinkAddress> {
        if (lp == null) return emptyList()
        val reflected = runCatching {
            val method = lp.javaClass.methods.firstOrNull {
                it.name == "getAllLinkAddresses" && it.parameterTypes.isEmpty()
            }
            (method?.invoke(lp) as? Iterable<*>)?.filterIsInstance<LinkAddress>()
        }.getOrNull()
        return reflected ?: lp.linkAddresses
    }

    @Suppress("DEPRECATION")
    fun acquireCellularNetwork(
        cm: ConnectivityManager,
    ): Pair<Network?, ConnectivityManager.NetworkCallback?> {
        val nets = runCatching { cm.allNetworks }.getOrDefault(emptyArray())
        val candidates = runCatching {
            val activeNet = runCatching { cm.activeNetwork }.getOrNull()
            nets.mapIndexedNotNull { idx, net ->
                val caps = cm.getNetworkCapabilities(net) ?: return@mapIndexedNotNull null
                if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                ) {
                    return@mapIndexedNotNull null
                }
                val lp = runCatching { cm.getLinkProperties(net) }.getOrNull()
                val notSuspended = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED)
                } else {
                    true
                }
                val validated = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                val allAddrs = extractAllLinkAddresses(lp)
                CellularCandidate(
                    index = idx,
                    hasInternet = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
                    notRestricted = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED),
                    notSuspended = notSuspended,
                    hasIpv4 = allAddrs.any { it.address is Inet4Address },
                    dnsCount = lp?.dnsServers?.size ?: 0,
                    validated = validated,
                    isActiveDefault = net == activeNet,
                )
            }
        }.getOrDefault(emptyList())

        CarrierIdentityResolver.selectReadyCellularIndex(candidates)?.let { return nets[it] to null }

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
        val fallback = CarrierIdentityResolver.selectBestCellularIndex(candidates)?.let { nets[it] }
        return fallback to null
    }

    fun resolveHostTargets(
        network: Network,
        host: String,
        maxTargets: Int = 2,
    ): List<InetAddress> {
        val addrs = runCatching { network.getAllByName(host) }.getOrNull() ?: return emptyList()
        return (addrs.filterIsInstance<Inet4Address>() + addrs.filterNot { it is Inet4Address })
            .distinct()
            .take(maxTargets.coerceAtLeast(1))
    }

    fun probeTlsSniHost(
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
            raw = connectFirstTarget(network, targets, 443, timeoutMs) ?: return false to -1
            raw.soTimeout = timeoutMs

            val factory = SSLSocketFactory.getDefault() as SSLSocketFactory
            ssl = factory.createSocket(raw, host, 443, true) as SSLSocket
            ssl.useClientMode = true
            ssl.soTimeout = timeoutMs
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val params = ssl.sslParameters
                params.serverNames = listOf(SNIHostName(host))
                ssl.sslParameters = params
            }
            ssl.startHandshake()

            if (!HttpsURLConnection.getDefaultHostnameVerifier().verify(host, ssl.session)) {
                return false to -1
            }
            val request = "GET $path HTTP/1.1\r\n" +
                "Host: $host\r\n" +
                "User-Agent: Mozilla/5.0\r\n" +
                "Connection: close\r\n\r\n"
            ssl.outputStream.write(request.toByteArray(StandardCharsets.US_ASCII))
            ssl.outputStream.flush()
            val reader = BufferedReader(InputStreamReader(ssl.inputStream, StandardCharsets.US_ASCII))
            val statusLine = reader.readLine().orEmpty()
            val statusCode = statusLine.split(' ').getOrNull(1)?.toIntOrNull()
            val validHttp = (statusLine.startsWith("HTTP/1.") || statusLine.startsWith("HTTP/2")) &&
                statusCode != null &&
                statusCode < 500
            if (!validHttp || (expectedStatusCodes != null && statusCode !in expectedStatusCodes)) {
                return false to -1
            }
            val headers = readResponseHeaders(reader)
            if (statusCode in 301..308) {
                val location = headers.firstOrNull {
                    it.trim().lowercase(Locale.ROOT).startsWith("location:")
                }?.substringAfter(':')?.trim().orEmpty().lowercase(Locale.ROOT)
                if (CarrierIdentityResolver.captiveIndicators.any { location.contains(it) }) {
                    return false to -1
                }
            }
            val elapsed = (SystemClock.elapsedRealtime() - start).toInt().coerceAtLeast(1)
            recordClockSkew(clockSkewSlot, headers, elapsed)
            true to elapsed
        } catch (_: Throwable) {
            false to -1
        } finally {
            runCatching { ssl?.close() }
            runCatching { raw?.close() }
        }
    }

    fun probeHttp80Host(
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
            raw = connectFirstTarget(network, targets, 80, timeoutMs) ?: return false to -1
            raw.soTimeout = timeoutMs

            val request = "GET $path HTTP/1.1\r\n" +
                "Host: $host\r\n" +
                "User-Agent: Mozilla/5.0\r\n" +
                "Connection: close\r\n\r\n"
            raw.outputStream.write(request.toByteArray(StandardCharsets.US_ASCII))
            raw.outputStream.flush()

            val reader = BufferedReader(InputStreamReader(raw.inputStream, StandardCharsets.US_ASCII))
            val statusLine = reader.readLine().orEmpty()
            val headers = readResponseHeaders(reader)
            val bodyPreview = if (shouldReadHttpBody(statusLine, headers)) {
                val bodyBuf = CharArray(256)
                val bodyLen = runCatching { reader.read(bodyBuf, 0, bodyBuf.size) }.getOrDefault(-1)
                if (bodyLen > 0) String(bodyBuf, 0, bodyLen) else ""
            } else {
                ""
            }

            if (!CarrierIdentityResolver.isGenuineHttp80PlanResponse(
                    requestedHost = host,
                    statusLine = statusLine,
                    headers = headers,
                    bodyPreview = bodyPreview,
                    expectedStatusCodes = expectedStatusCodes,
                )
            ) {
                val combined = (headers.joinToString("\n") + "\n" + bodyPreview).lowercase(Locale.ROOT)
                if (CarrierIdentityResolver.captiveIndicators.any { combined.contains(it) }) {
                    captiveSlot?.set(true)
                }
                return false to -1
            }
            val elapsed = (SystemClock.elapsedRealtime() - start).toInt().coerceAtLeast(1)
            recordClockSkew(clockSkewSlot, headers, elapsed)
            true to elapsed
        } catch (_: Throwable) {
            false to -1
        } finally {
            runCatching { raw?.close() }
        }
    }

    private fun bindAndProtectSocket(network: Network, socket: Socket) {
        runCatching { socket.bind(null) }
        VpnService.protectSocket(socket)
        network.bindSocket(socket)
        VpnService.protectSocket(socket)
    }

    private fun connectFirstTarget(
        network: Network,
        targets: List<InetAddress>,
        port: Int,
        timeoutMs: Int,
    ): Socket? {
        for (idx in targets.indices) {
            val candidateSocket = Socket()
            try {
                bindAndProtectSocket(network, candidateSocket)
                candidateSocket.tcpNoDelay = true
                candidateSocket.connect(InetSocketAddress(targets[idx], port), timeoutMs)
                return candidateSocket
            } catch (e: Throwable) {
                runCatching { candidateSocket.close() }
                if (idx == targets.lastIndex) throw e
            }
        }
        return null
    }

    internal fun shouldReadHttpBody(statusLine: String, headers: List<String>): Boolean {
        val code = statusLine.trim().split(Regex("\\s+")).getOrNull(1)?.toIntOrNull() ?: return true
        if (code in 100..199 || code == 204 || code == 304) {
            return false
        }
        val contentLength = headers.firstOrNull {
            it.trimStart().lowercase(Locale.ROOT).startsWith("content-length:")
        }?.substringAfter(':')?.trim()?.toLongOrNull()
        return contentLength != 0L
    }

    internal fun readResponseHeaders(reader: BufferedReader): List<String> {
        val headers = mutableListOf<String>()
        for (i in 0 until MAX_RESPONSE_HEADERS) {
            val line = runCatching { reader.readLine() }.getOrNull() ?: break
            if (line.isEmpty()) break
            headers.add(line)
        }
        return headers
    }

    private fun recordClockSkew(clockSkewSlot: AtomicLong?, headers: List<String>, rttMs: Int) {
        if (clockSkewSlot != null && clockSkewSlot.get() == Long.MIN_VALUE) {
            CarrierIdentityResolver.parseHttpDateSkewSeconds(headers, System.currentTimeMillis(), rttMs)
                ?.let { skew ->
                    clockSkewSlot.compareAndSet(Long.MIN_VALUE, skew)
                }
        }
    }
}
