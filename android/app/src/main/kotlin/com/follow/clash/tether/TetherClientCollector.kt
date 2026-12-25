package com.follow.clash.tether

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.SystemClock
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicReference

/**
 * Aggregates connected hotspot clients across all 5 Android/OEM telemetry sources
 * (TetheringEventCallback, SoftApCallback per-instance dual-band map, Samsung sem_wifi,
 * `iw station dump`, IPv4/IPv6 neigh + ARP + dhcp leases + dumpsys tethering) while strictly
 * excluding upstream Wi-Fi STA interfaces (Samsung Wi-Fi Sharing / Dual-Wi-Fi STA) and stale ghosts.
 */
internal class TetherClientCollector {
    private val callbackClients = AtomicReference<List<Triple<String, String, String>>>(emptyList())
    private val softApClientsByInstance = ConcurrentHashMap<String, List<Triple<String, String, String>>>()
    private val knownClientMetaByMac = ConcurrentHashMap<String, Pair<String, String>>()
    private val iwStatsLock = Any()
    private val routeCacheLock = Any()

    @Volatile
    private var everSawWifiL2Clients: Boolean = false
    @Volatile
    private var iwStatsCacheAtMs: Long = 0L
    @Volatile
    private var iwStatsCache: Map<String, Pair<Long, Long>> = emptyMap()
    @Volatile
    private var dumpsysClientsCacheAtMs: Long = 0L
    @Volatile
    private var dumpsysClientsCache: List<Triple<String, String, String>> = emptyList()
    @Volatile
    private var routeCacheAtMs: Long = 0L
    @Volatile
    private var defaultRouteIfacesCache: Set<String> = emptySet()

    private data class InterfaceTopologySnapshot(
        val includeWlan0: Boolean,
        val acceptedIfaces: Set<String>,
        val subnetsByIface: Map<String, List<Ipv4Subnet>>,
        val upstreamSubnets: List<Ipv4Subnet>,
        val localIps: Set<String>,
        val localMacs: Set<String>,
        val hasAnyDownstreamHotspotIface: Boolean,
    )

    fun onSoftApDisabled() {
        softApClientsByInstance.clear()
        everSawWifiL2Clients = false
        invalidateClientCaches()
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
        if (list.isNotEmpty()) {
            everSawWifiL2Clients = true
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
        invalidateClientCaches()
    }

    fun onTetheringClientsChanged(rawClients: Any?) {
        callbackClients.set(TetherNetworkBridge.extractCallbackClients(rawClients))
        invalidateClientCaches()
    }

    fun clearSoftApState() {
        softApClientsByInstance.clear()
        knownClientMetaByMac.clear()
        everSawWifiL2Clients = false
        invalidateClientCaches()
    }

    fun clearTetheringCallbackClients() {
        callbackClients.set(emptyList())
        invalidateClientCaches()
    }

    private fun invalidateClientCaches() {
        dumpsysClientsCacheAtMs = 0L
        iwStatsCacheAtMs = 0L
    }

    fun hasActiveDownstreamHotspotInterface(
        context: Context?,
        wifiTetheringStarted: Boolean,
        liveWifiApState: Int,
        liveTetheredIfaces: Set<String>,
    ): Boolean = inspectInterfaceTopology(
        context = context,
        wifiTetheringStarted = wifiTetheringStarted,
        liveWifiApState = liveWifiApState,
        liveTetheredIfaces = liveTetheredIfaces,
    ).hasAnyDownstreamHotspotIface

    fun collectConnectedClientsJson(
        context: Context?,
        wifiTetheringStarted: Boolean,
        liveWifiApState: Int,
        liveTetheredIfaces: Set<String>,
    ): String {
        val topology = inspectInterfaceTopology(
            context = context,
            wifiTetheringStarted = wifiTetheringStarted,
            liveWifiApState = liveWifiApState,
            liveTetheredIfaces = liveTetheredIfaces,
        )
        val cbList = callbackClients.get()
        val apList = softApClientsByInstance.values.flatten()
        val semList = if (context != null) TetherSoftApHelper.readSemWifiApStaList(context) else emptyList()
        val iwList = readIwStationStatsCached(topology.acceptedIfaces).keys.map { mac -> Triple("", mac, "") }
        if (apList.isNotEmpty() || semList.isNotEmpty() || iwList.isNotEmpty()) {
            everSawWifiL2Clients = true
        }
        val ipNeigh = TetherClientDiscovery.readCommandOutput(listOf("sh", "-c", "ip -4 neigh show 2>/dev/null"))
        val ip6Neigh = TetherClientDiscovery.readCommandOutput(listOf("sh", "-c", "ip -6 neigh show 2>/dev/null"))
        val procArp = TetherClientDiscovery.readTextFileSafe("/proc/net/arp")
        val leases = TetherClientDiscovery.readTextFileSafe("/data/misc/dhcp/dnsmasq.leases")
            .ifBlank { TetherClientDiscovery.readTextFileSafe("/data/misc/wifi/dnsmasq.leases") }
        val neighborDetails = TetherClientDiscovery.parseNeighborClientDetails(
            ipNeighOutput = ipNeigh,
            procArpOutput = procArp,
            leasesOutput = leases,
            includeWlan0 = topology.includeWlan0,
            acceptedIfaces = topology.acceptedIfaces,
            subnetsByIface = topology.subnetsByIface,
            upstreamSubnets = topology.upstreamSubnets,
            excludedIps = topology.localIps,
            excludedMacs = topology.localMacs,
        )
        val ipv6ActiveNeighbors = TetherClientDiscovery.parseIpv6NeighborClients(
            ip6NeighOutput = ip6Neigh,
            includeWlan0 = topology.includeWlan0,
            acceptedIfaces = topology.acceptedIfaces,
            excludedMacs = topology.localMacs,
            requireActiveState = true,
        )
        val tetheringDumpClients = readDumpsysClientsCached(
            hasPrimary = cbList.isNotEmpty() || apList.isNotEmpty() || semList.isNotEmpty(),
        )
        val merged = TetherClientFilter.assembleConnectedClients(
            cbList = cbList,
            apList = apList,
            semList = semList,
            iwList = iwList,
            tetheringDumpClients = tetheringDumpClients,
            neighborDetails = neighborDetails,
            ipv6ActiveNeighbors = ipv6ActiveNeighbors,
            everSawWifiL2Clients = everSawWifiL2Clients,
            upstreamSubnets = topology.upstreamSubnets,
            excludedIps = topology.localIps,
            excludedMacs = topology.localMacs,
        )
        val enriched = TetherClientDiscovery.enrichClientsWithMetaCache(
            clients = merged,
            cache = knownClientMetaByMac,
            upstreamSubnets = topology.upstreamSubnets,
            excludedIps = topology.localIps,
        )
        return TetherClientDiscovery.encodeClientsJson(enriched)
    }

    fun collectClientTrafficStatsJson(
        context: Context?,
        testInterfaceName: String?,
        wifiTetheringStarted: Boolean,
        liveWifiApState: Int,
        liveTetheredIfaces: Set<String>,
    ): String {
        val (tunUp, tunDown) = if (!testInterfaceName.isNullOrBlank()) {
            resolveTestTunClientTrafficBytes(
                TetherClientDiscovery.readTextFileSafe("/proc/net/dev"),
                testInterfaceName,
            )
        } else {
            0L to 0L
        }
        val topology = inspectInterfaceTopology(
            context = context,
            wifiTetheringStarted = wifiTetheringStarted,
            liveWifiApState = liveWifiApState,
            liveTetheredIfaces = liveTetheredIfaces,
        )
        val mergedPerMac = readIwStationStatsCached(topology.acceptedIfaces)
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

    private fun inspectInterfaceTopology(
        context: Context?,
        wifiTetheringStarted: Boolean,
        liveWifiApState: Int,
        liveTetheredIfaces: Set<String>,
    ): InterfaceTopologySnapshot {
        val apState = if (context != null) {
            TetherSoftApHelper.readWifiManagerApState(context, liveWifiApState)
        } else {
            liveWifiApState
        }
        val apActive = apState == 12 || apState == 13
        val apExplicitlyDisabled = apState == 10 || apState == 11
        val upstreamWifiIfaces = resolveUpstreamWifiClientIfaces(context)
        val defaultRouteIfaces = readDefaultRouteIfacesCached()

        val upIfaces = linkedSetOf<String>()
        val localIps = linkedSetOf<String>()
        val localMacs = linkedSetOf<String>()
        val subnetsByIface = linkedMapOf<String, MutableList<Ipv4Subnet>>()

        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val ni = ifaces.nextElement() ?: continue
                val name = ni.name?.trim()?.lowercase(Locale.ROOT).orEmpty()
                TetherClientFilter.formatMacBytes(runCatching { ni.hardwareAddress }.getOrNull())
                    ?.let(localMacs::add)
                val isUpNonLoop = runCatching { ni.isUp && !ni.isLoopback }.getOrDefault(false)
                if (isUpNonLoop && name.isNotEmpty()) {
                    upIfaces.add(name)
                }
                for (addr in runCatching { ni.interfaceAddresses }.getOrDefault(emptyList())) {
                    val host = (addr?.address as? Inet4Address)?.hostAddress?.trim().orEmpty()
                    if (host.isEmpty()) continue
                    localIps.add(host)
                    if (isUpNonLoop && name.isNotEmpty()) {
                        val prefix = addr.networkPrefixLength.toInt()
                        Ipv4Subnet.fromHostAndPrefix(host, prefix)?.let { subnet ->
                            subnetsByIface.getOrPut(name) { mutableListOf() }.add(subnet)
                        }
                    }
                }
            }
        }

        val upstreamLower = (upstreamWifiIfaces + defaultRouteIfaces)
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter(String::isNotEmpty)
            .toSet()
        val liveLower = liveTetheredIfaces
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter(String::isNotEmpty)
            .toSet()
        val hasDedicatedDownstreamApIface = upIfaces.any { iface ->
            iface !in upstreamLower &&
                TetherClientDiscovery.isWifiApInterfaceName(iface) &&
                (!TetherClientFilter.isAmbiguousDualStaInterfaceName(iface) || liveLower.isEmpty() || iface in liveLower)
        } || liveLower.any { iface ->
            iface !in upstreamLower && TetherClientDiscovery.isWifiApInterfaceName(iface)
        }

        val wlan0Ipv4s = subnetsByIface["wlan0"]?.map { it.hostIp }.orEmpty()
        val includeWlan0 = TetherClientFilter.shouldIncludeWlan0AsSoftAp(
            wlan0Ipv4s = wlan0Ipv4s,
            wifiTetheringStarted = wifiTetheringStarted,
            apActive = apActive,
            apExplicitlyDisabled = apExplicitlyDisabled,
            hasDedicatedDownstreamApIface = hasDedicatedDownstreamApIface,
            liveTetheredIfaces = liveTetheredIfaces,
            upstreamWifiIfaces = upstreamWifiIfaces,
            defaultRouteIfaces = defaultRouteIfaces,
        )
        val acceptedIfaces = TetherClientFilter.resolveAcceptedDownstreamInterfaces(
            upIfaces = upIfaces,
            liveTetheredIfaces = liveTetheredIfaces,
            upstreamWifiIfaces = upstreamWifiIfaces,
            defaultRouteIfaces = defaultRouteIfaces,
            includeWlan0 = includeWlan0,
        )
        val upstreamSubnets = subnetsByIface.entries
            .filter { (iface, _) -> iface in upstreamLower && iface !in acceptedIfaces }
            .flatMap { it.value }

        return InterfaceTopologySnapshot(
            includeWlan0 = includeWlan0,
            acceptedIfaces = acceptedIfaces,
            subnetsByIface = subnetsByIface,
            upstreamSubnets = upstreamSubnets,
            localIps = localIps,
            localMacs = localMacs,
            hasAnyDownstreamHotspotIface = acceptedIfaces.any { it in upIfaces },
        )
    }

    private fun resolveUpstreamWifiClientIfaces(context: Context?): Set<String> {
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return emptySet()
        val out = linkedSetOf<String>()
        runCatching {
            @Suppress("DEPRECATION")
            for (net in cm.allNetworks) {
                val caps = cm.getNetworkCapabilities(net) ?: continue
                if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) continue
                val iface = cm.getLinkProperties(net)?.interfaceName?.trim()?.lowercase(Locale.ROOT).orEmpty()
                if (iface.isNotEmpty()) out.add(iface)
            }
        }
        return out
    }

    private fun readDefaultRouteIfacesCached(): Set<String> {
        val nowElapsed = SystemClock.elapsedRealtime()
        synchronized(routeCacheLock) {
            if (routeCacheAtMs > 0L && nowElapsed - routeCacheAtMs < ROUTE_CACHE_MS) {
                return defaultRouteIfacesCache
            }
            val raw = TetherClientDiscovery.readCommandOutput(
                listOf("sh", "-c", "ip -4 route show table all 2>/dev/null"),
            )
            return TetherClientFilter.parseDefaultRouteInterfaces(raw).also {
                defaultRouteIfacesCache = it
                routeCacheAtMs = nowElapsed
            }
        }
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

    private fun readIwStationStatsCached(acceptedIfaces: Set<String>): Map<String, Pair<Long, Long>> {
        val nowElapsed = SystemClock.elapsedRealtime()
        synchronized(iwStatsLock) {
            if (iwStatsCacheAtMs > 0L && nowElapsed - iwStatsCacheAtMs < IW_STATS_CACHE_MS) {
                return iwStatsCache
            }
            val mergedPerMac = linkedMapOf<String, Pair<Long, Long>>()
            val wifiApIfaces = acceptedIfaces.filter { iface ->
                TetherClientDiscovery.isWifiApInterfaceName(iface) || iface == "wlan0"
            }
            for (apIface in wifiApIfaces) {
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

    internal companion object {
        const val IW_STATS_CACHE_MS = 1_500L
        const val ROUTE_CACHE_MS = 1_500L
        const val DUMPSYS_CLIENTS_CACHE_MS = 10_000L

        /**
         * Maps Linux TUN `/proc/net/dev` counters for `testtun*` to client traffic direction:
         * - `rx_bytes` (col 0, `tun_get_user`): packets Concord writes into the kernel -> client DOWNLOAD
         * - `tx_bytes` (col 8, `tun_net_xmit`): packets routed from clients into Concord -> client UPLOAD
         * Returns `(clientUploadBytes to clientDownloadBytes)` matching `iw station dump` per-MAC stats.
         */
        internal fun resolveTestTunClientTrafficBytes(
            procNetDevContent: String,
            testInterfaceName: String?,
        ): Pair<Long, Long> {
            if (testInterfaceName.isNullOrBlank()) return 0L to 0L
            val (tunDown, tunUp) = TetherClientDiscovery.parseProcNetDevBytes(
                procNetDevContent,
                testInterfaceName,
            )
            return tunUp to tunDown
        }
    }
}
