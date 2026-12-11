package com.follow.clash.tether

import android.content.Context
import android.os.SystemClock
import java.net.NetworkInterface
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicReference

/**
 * Aggregates connected hotspot clients across all 5 Android/OEM telemetry sources
 * (TetheringEventCallback, SoftApCallback per-instance dual-band map, Samsung sem_wifi,
 * `iw station dump`, IPv4/IPv6 neigh + ARP + dhcp leases + dumpsys tethering) and
 * caches metadata and per-MAC traffic counters.
 */
internal class TetherClientCollector {
    private val callbackClients = AtomicReference<List<Triple<String, String, String>>>(emptyList())
    private val softApClientsByInstance = ConcurrentHashMap<String, List<Triple<String, String, String>>>()
    private val knownClientMetaByMac = ConcurrentHashMap<String, Pair<String, String>>()
    private val iwStatsLock = Any()
    @Volatile
    private var iwStatsCacheAtMs: Long = 0L
    @Volatile
    private var iwStatsCache: Map<String, Pair<Long, Long>> = emptyMap()
    @Volatile
    private var dumpsysClientsCacheAtMs: Long = 0L
    @Volatile
    private var dumpsysClientsCache: List<Triple<String, String, String>> = emptyList()

    fun onSoftApDisabled() {
        softApClientsByInstance.clear()
    }

    fun onSoftApClientsChanged(args: Array<out Any?>?) {
        val rawList = (args?.lastOrNull() as? Iterable<*>)
            ?: (args?.firstOrNull { it is Iterable<*> } as? Iterable<*>)
        val list = mutableListOf<Triple<String, String, String>>()
        rawList?.forEach { client ->
            if (client == null) return@forEach
            val rawMac = runCatching {
                client.javaClass.getMethod("getMacAddress").invoke(client)?.toString()
            }.getOrNull().orEmpty()
            TetherClientDiscovery.normalizeMac(rawMac)?.let { list.add(Triple("", it, "")) }
        }
        if (args != null && args.size >= 2) {
            val info = args[0]
            val instanceKey = runCatching {
                info?.javaClass?.getMethod("getApInstanceIdentifier")?.invoke(info)?.toString()
            }.getOrNull()?.takeIf { it.isNotBlank() }
                ?: info?.toString()?.takeIf { it.isNotBlank() }
                ?: "default"
            softApClientsByInstance[instanceKey] = list
        } else {
            softApClientsByInstance.clear()
            softApClientsByInstance["default"] = list
        }
    }

    fun onTetheringClientsChanged(rawClients: Any?) {
        callbackClients.set(TetherNetworkBridge.extractCallbackClients(rawClients))
    }

    fun clearSoftApState() {
        softApClientsByInstance.clear()
        knownClientMetaByMac.clear()
    }

    fun clearTetheringCallbackClients() {
        callbackClients.set(emptyList())
    }

    fun collectConnectedClientsJson(
        context: Context?,
        includeWlan0: Boolean,
        liveTetheredIfaces: Set<String>,
    ): String {
        val cbList = callbackClients.get()
        val apList = softApClientsByInstance.values.flatten()
        val semList = if (context != null) TetherSoftApHelper.readSemWifiApStaList(context) else emptyList()
        val iwList = readIwStationStatsCached(liveTetheredIfaces).keys.map { mac -> Triple("", mac, "") }
        val ipNeigh = TetherClientDiscovery.readCommandOutput(listOf("sh", "-c", "ip -4 neigh show 2>/dev/null"))
        val ip6Neigh = TetherClientDiscovery.readCommandOutput(listOf("sh", "-c", "ip -6 neigh show 2>/dev/null"))
        val procArp = TetherClientDiscovery.readTextFileSafe("/proc/net/arp")
        val leases = TetherClientDiscovery.readTextFileSafe("/data/misc/dhcp/dnsmasq.leases")
            .ifBlank { TetherClientDiscovery.readTextFileSafe("/data/misc/wifi/dnsmasq.leases") }
        val neighborList = TetherClientDiscovery.parseNeighborClients(ipNeigh, procArp, leases, includeWlan0)
        val ipv6NeighborList = TetherClientDiscovery.parseIpv6NeighborClients(ip6Neigh, includeWlan0)
        val tetheringDumpClients = readDumpsysClientsCached(
            hasPrimary = cbList.isNotEmpty() || apList.isNotEmpty() || semList.isNotEmpty(),
        )
        val merged = TetherClientDiscovery.mergeConnectedClients(
            cbList + neighborList + tetheringDumpClients,
            apList + semList + iwList + ipv6NeighborList,
        )
        val enriched = TetherClientDiscovery.enrichClientsWithMetaCache(merged, knownClientMetaByMac)
        return TetherClientDiscovery.encodeClientsJson(enriched)
    }

    fun collectClientTrafficStatsJson(
        testInterfaceName: String?,
        liveTetheredIfaces: Set<String>,
    ): String {
        val (tunUp, tunDown) = if (!testInterfaceName.isNullOrBlank()) {
            TetherClientDiscovery.parseProcNetDevBytes(
                TetherClientDiscovery.readTextFileSafe("/proc/net/dev"),
                testInterfaceName,
            )
        } else {
            0L to 0L
        }
        val mergedPerMac = readIwStationStatsCached(liveTetheredIfaces)
        val sb = StringBuilder()
        sb.append("{\"tunUpBytes\":").append(tunUp)
        sb.append(",\"tunDownBytes\":").append(tunDown)
        sb.append(",\"perMac\":{")
        var first = true
        for ((mac, stats) in mergedPerMac) {
            if (!first) sb.append(',')
            first = false
            sb.append('"').append(TetherClientDiscovery.escapeJson(mac)).append("\":{\"up\":")
            sb.append(stats.first)
            sb.append(",\"down\":").append(stats.second).append('}')
        }
        sb.append("}}")
        return sb.toString()
    }

    private fun readDumpsysClientsCached(hasPrimary: Boolean): List<Triple<String, String, String>> {
        val nowElapsed = SystemClock.elapsedRealtime()
        val cachedAt = dumpsysClientsCacheAtMs
        if (hasPrimary && cachedAt > 0L && nowElapsed - cachedAt < DUMPSYS_CLIENTS_CACHE_MS) {
            return dumpsysClientsCache
        }
        val rawDump = TetherClientDiscovery.readCommandOutput(
            listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep -i 'client:' | head -n 40"),
        )
        return TetherClientDiscovery.parseDumpsysTetheringClients(rawDump).also {
            dumpsysClientsCache = it
            dumpsysClientsCacheAtMs = nowElapsed
        }
    }

    private fun readIwStationStatsCached(liveTetheredIfaces: Set<String>): Map<String, Pair<Long, Long>> {
        val nowElapsed = SystemClock.elapsedRealtime()
        synchronized(iwStatsLock) {
            if (iwStatsCacheAtMs > 0L && nowElapsed - iwStatsCacheAtMs < IW_STATS_CACHE_MS) {
                return iwStatsCache
            }
            val mergedPerMac = linkedMapOf<String, Pair<Long, Long>>()
            for (apIface in resolveDownstreamWifiApIfaces(liveTetheredIfaces)) {
                val dump = TetherClientDiscovery.readCommandOutput(
                    listOf("sh", "-c", "iw dev '$apIface' station dump 2>/dev/null"),
                )
                for ((mac, stats) in TetherClientDiscovery.parseIwStationDump(dump)) {
                    val prev = mergedPerMac[mac]
                    mergedPerMac[mac] = if (prev == null) {
                        stats
                    } else {
                        (prev.first + stats.first) to (prev.second + stats.second)
                    }
                }
            }
            iwStatsCache = mergedPerMac
            iwStatsCacheAtMs = nowElapsed
            return mergedPerMac
        }
    }

    private fun resolveDownstreamWifiApIfaces(liveTetheredIfaces: Set<String>): List<String> {
        val names = linkedSetOf<String>()
        for (iface in liveTetheredIfaces) {
            if (TetherClientDiscovery.isWifiApInterfaceName(iface)) names.add(iface)
        }
        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val ni = ifaces.nextElement()
                val name = ni.name?.trim().orEmpty()
                if (ni.isUp && TetherClientDiscovery.isWifiApInterfaceName(name)) names.add(name)
            }
        }
        return names.toList()
    }

    private companion object {
        const val IW_STATS_CACHE_MS = 1_500L
        const val DUMPSYS_CLIENTS_CACHE_MS = 10_000L
    }
}
