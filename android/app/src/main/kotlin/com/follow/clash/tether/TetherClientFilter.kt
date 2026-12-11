package com.follow.clash.tether

import java.util.Locale

internal data class Ipv4Subnet(
    val hostIp: String,
    val addressInt: Int,
    val prefixLength: Int,
) {
    private val mask: Int = when {
        prefixLength <= 0 -> 0
        prefixLength >= 32 -> -1
        else -> -1 shl (32 - prefixLength)
    }
    private val networkInt: Int = addressInt and mask
    private val broadcastInt: Int = networkInt or mask.inv()

    fun containsPoolClient(candidateIp: String): Boolean {
        val candidateInt = TetherClientFilter.parseIpv4ToInt(candidateIp) ?: return false
        if (candidateInt == addressInt) return false
        if (prefixLength in 1..30 && (candidateInt == networkInt || candidateInt == broadcastInt)) {
            return false
        }
        return (candidateInt and mask) == networkInt
    }

    fun containsAddress(candidateIp: String): Boolean {
        val candidateInt = TetherClientFilter.parseIpv4ToInt(candidateIp) ?: return false
        return (candidateInt and mask) == networkInt
    }

    companion object {
        fun fromHostAndPrefix(hostIp: String, prefixLength: Int): Ipv4Subnet? {
            if (prefixLength !in 1..32) return null
            val addrInt = TetherClientFilter.parseIpv4ToInt(hostIp) ?: return null
            return Ipv4Subnet(hostIp.trim(), addrInt, prefixLength)
        }
    }
}

internal data class ParsedNeighborClient(
    val iface: String,
    val ip: String,
    val mac: String,
    val hostname: String,
    val activeState: Boolean,
)

internal object TetherClientFilter {
    private val WHITESPACE_REGEX = Regex("\\s+")

    fun parseIpv4ToInt(rawIp: String): Int? {
        val parts = rawIp.trim().split('.')
        if (parts.size != 4) return null
        var acc = 0
        for (part in parts) {
            if (part.isEmpty() || part.length > 3) return null
            val octet = part.toIntOrNull() ?: return null
            if (octet !in 0..255) return null
            acc = (acc shl 8) or octet
        }
        return acc
    }

    fun formatMacBytes(bytes: ByteArray?): String? {
        if (bytes == null || bytes.size != 6) return null
        val formatted = bytes.joinToString(":") { b -> "%02x".format(Locale.ROOT, b.toInt() and 0xff) }
        return TetherClientDiscovery.normalizeMac(formatted)
    }

    fun parseDefaultRouteInterfaces(ipRouteOutput: String): Set<String> {
        if (ipRouteOutput.isBlank()) return emptySet()
        val out = linkedSetOf<String>()
        for (rawLine in ipRouteOutput.lineSequence()) {
            val line = rawLine.trim()
            if (!line.startsWith("default ")) continue
            val parts = line.split(WHITESPACE_REGEX)
            if (!parts.contains("via")) continue
            val devIdx = parts.indexOf("dev")
            if (devIdx >= 0 && devIdx + 1 < parts.size) {
                val iface = parts[devIdx + 1].trim().lowercase(Locale.ROOT)
                if (iface.isNotEmpty()) out.add(iface)
            }
        }
        return out
    }

    fun isAmbiguousDualStaInterfaceName(name: String): Boolean {
        val lower = name.trim().lowercase(Locale.ROOT)
        return lower == "wlan1" || lower == "wlan2" || lower == "wlan3"
    }

    fun shouldIncludeWlan0AsSoftAp(
        wlan0Ipv4s: List<String>,
        wifiTetheringStarted: Boolean,
        apActive: Boolean,
        apExplicitlyDisabled: Boolean,
        hasDedicatedDownstreamApIface: Boolean,
        liveTetheredIfaces: Set<String>,
        upstreamWifiIfaces: Set<String> = emptySet(),
        defaultRouteIfaces: Set<String> = emptySet(),
    ): Boolean {
        if (wlan0Ipv4s.isEmpty()) return false
        if (!apActive && apExplicitlyDisabled) return false
        if (upstreamWifiIfaces.any { it.equals("wlan0", ignoreCase = true) }) return false
        if (defaultRouteIfaces.any { it.equals("wlan0", ignoreCase = true) }) return false
        if (hasDedicatedDownstreamApIface) return false
        if (liveTetheredIfaces.isNotEmpty()) {
            return liveTetheredIfaces.any { it.equals("wlan0", ignoreCase = true) }
        }
        val tetheringRunning = wifiTetheringStarted || apActive
        if (!tetheringRunning) return false
        return wlan0Ipv4s.any { host ->
            TetherClientDiscovery.isWlan0HotspotIpv4(
                host = host,
                wifiTetheringStarted = true,
                apExplicitlyDisabled = apExplicitlyDisabled,
            )
        }
    }

    fun resolveAcceptedDownstreamInterfaces(
        upIfaces: Set<String>,
        liveTetheredIfaces: Set<String>,
        upstreamWifiIfaces: Set<String>,
        defaultRouteIfaces: Set<String>,
        includeWlan0: Boolean,
    ): Set<String> {
        val upstreamLower = (upstreamWifiIfaces + defaultRouteIfaces)
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()
        val liveLower = liveTetheredIfaces
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()
        val accepted = linkedSetOf<String>()
        for (iface in liveLower) {
            if (iface in upstreamLower) continue
            if (iface == "wlan0" && !includeWlan0) continue
            if (TetherClientDiscovery.isDownstreamHotspotInterfaceName(iface) ||
                (iface == "wlan0" && includeWlan0)
            ) {
                accepted.add(iface)
            }
        }
        for (raw in upIfaces) {
            val iface = raw.trim().lowercase(Locale.ROOT)
            if (iface.isEmpty() || iface in upstreamLower) continue
            if (iface == "wlan0") {
                if (includeWlan0) accepted.add(iface)
                continue
            }
            if (!TetherClientDiscovery.isDownstreamHotspotInterfaceName(iface)) continue
            if (isAmbiguousDualStaInterfaceName(iface) && liveLower.isNotEmpty() && iface !in liveLower) {
                continue
            }
            accepted.add(iface)
        }
        if (includeWlan0 && "wlan0" !in upstreamLower) {
            accepted.add("wlan0")
        }
        return accepted
    }

    fun assembleConnectedClients(
        cbList: List<Triple<String, String, String>>,
        apList: List<Triple<String, String, String>>,
        semList: List<Triple<String, String, String>>,
        iwList: List<Triple<String, String, String>>,
        tetheringDumpClients: List<Triple<String, String, String>>,
        neighborDetails: List<ParsedNeighborClient>,
        ipv6ActiveNeighbors: List<Triple<String, String, String>>,
        everSawWifiL2Clients: Boolean,
        upstreamSubnets: List<Ipv4Subnet> = emptyList(),
        excludedIps: Set<String> = emptySet(),
        excludedMacs: Set<String> = emptySet(),
    ): List<Triple<String, String, String>> {
        val excludedMacsLower = excludedMacs.mapNotNull(TetherClientDiscovery::normalizeMac).toSet()
        fun sanitizeIp(raw: String): String {
            val ip = raw.trim()
            if (ip.isEmpty() || ip in excludedIps) return ""
            if (!TetherClientDiscovery.isPrivateHotspotIpv4(ip) || ip.endsWith(".0") || ip.endsWith(".255")) {
                return ""
            }
            if (upstreamSubnets.any { it.containsAddress(ip) }) return ""
            return ip
        }
        fun sanitizeList(list: List<Triple<String, String, String>>): List<Triple<String, String, String>> {
            val out = ArrayList<Triple<String, String, String>>(list.size)
            for ((rawIp, rawMac, rawHost) in list) {
                val mac = if (rawMac.isBlank()) "" else (TetherClientDiscovery.normalizeMac(rawMac) ?: continue)
                if (mac.isNotEmpty() && mac in excludedMacsLower) continue
                val ip = sanitizeIp(rawIp)
                if (ip.isEmpty() && mac.isEmpty()) continue
                out.add(Triple(ip, mac, rawHost.trim()))
            }
            return out
        }

        val cleanCb = sanitizeList(cbList)
        val cleanAp = sanitizeList(apList)
        val cleanSem = sanitizeList(semList)
        val cleanIw = sanitizeList(iwList)
        val cleanDump = sanitizeList(tetheringDumpClients)

        val wifiL2OnlineNow = cleanAp.isNotEmpty() || cleanSem.isNotEmpty() || cleanIw.isNotEmpty()
        val enforceWifiL2Gate = wifiL2OnlineNow || everSawWifiL2Clients
        val confirmedWifiMacs = buildSet {
            for (item in cleanCb + cleanAp + cleanSem + cleanIw + cleanDump) {
                if (item.second.isNotEmpty()) add(item.second)
            }
        }

        val selectedNeighbors = ArrayList<Triple<String, String, String>>(neighborDetails.size)
        for (detail in neighborDetails) {
            if (detail.mac.isNotEmpty() && detail.mac in excludedMacsLower) continue
            val cleanIp = sanitizeIp(detail.ip)
            if (cleanIp.isEmpty()) continue
            if (TetherClientDiscovery.isUsbOrEthInterfaceName(detail.iface)) {
                selectedNeighbors.add(Triple(cleanIp, detail.mac, detail.hostname))
            } else if (!enforceWifiL2Gate || detail.mac in confirmedWifiMacs) {
                selectedNeighbors.add(Triple(cleanIp, detail.mac, detail.hostname))
            }
        }

        val ipv6Fallback = if (!enforceWifiL2Gate && confirmedWifiMacs.isEmpty() && selectedNeighbors.isEmpty()) {
            sanitizeList(ipv6ActiveNeighbors)
        } else {
            emptyList()
        }

        return TetherClientDiscovery.mergeConnectedClients(
            cleanCb + selectedNeighbors + cleanDump,
            cleanAp + cleanSem + cleanIw + ipv6Fallback,
        )
    }
}
