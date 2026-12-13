package com.follow.clash.tether

import java.io.ByteArrayOutputStream
import java.io.File
import java.lang.reflect.InvocationTargetException
import java.util.Locale
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

internal object TetherClientDiscovery {
    internal data class ShellCommandResult(
        val exitCode: Int,
        val output: String,
    )

    private const val MAX_COMMAND_OUTPUT_BYTES = 512 * 1024
    private val SHELL_TOGGLE_FAILURE_TOKENS = listOf(
        "exception",
        "permission denial",
        "permission denied",
        "failed",
        "error:",
        "error ",
        "inaccessible",
        "not found",
        "not allowed",
        "neither user",
        "unknown command",
        "usage:",
        "killed",
        "can't find service",
        "no shell command",
        "invalid",
        "unsupported",
        "aborted",
        "connectivity service commands:",
    )
    private val VALID_NEIGH_STATES = setOf("REACHABLE", "STALE", "DELAY", "PROBE", "PERMANENT")
    private val ACTIVE_NEIGH_STATES = setOf("REACHABLE", "DELAY", "PROBE", "PERMANENT")
    private val WHITESPACE_REGEX = Regex("\\s+")
    private val MAC_REGEX = Regex("^([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}$")
    private val MAC_FIND_REGEX = Regex("([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}")
    private val IPV4_FIND_REGEX = Regex("\\b((?:\\d{1,3}\\.){3}\\d{1,3})\\b")
    private val DUMPSYS_CLIENT_REGEX = Regex(
        "client:\\s*/((?:\\d{1,3}\\.){3}\\d{1,3})\\s*\\(([0-9a-fA-F:]{17})\\)",
        RegexOption.IGNORE_CASE,
    )
    private val DUMPSYS_UPSTREAM_REGEX = Regex(
        "Current upstream interface\\(s\\):\\s*\\[([^\\]]*)\\]",
        RegexOption.IGNORE_CASE,
    )
    private val STATION_HEADER_REGEX = Regex("Station\\s+([0-9a-fA-F:]{17})")
    private val STATION_RX_BYTES_REGEX = Regex("rx\\s+bytes:\\s*(\\d+)")
    private val STATION_TX_BYTES_REGEX = Regex("tx\\s+bytes:\\s*(\\d+)")

    fun resolveCellularResetStrategy(
        requestedAirplane: Boolean,
        uid: Int,
        adbEnabled: Int,
        wifiConnected: Boolean,
        hotspotActive: Boolean = false,
        adbWifiEnabled: Int = 0,
    ): Pair<String, Boolean> {
        if (!requestedAirplane) {
            return "cellular_data" to false
        }
        if (hotspotActive) {
            return "cellular_data" to true
        }
        if (uid == 0 || adbEnabled == 1 || (!wifiConnected && adbWifiEnabled == 0)) {
            return "airplane" to false
        }
        // Under Wireless ADB over Wi-Fi (adb_enabled == 0 while Wi-Fi/adb_wifi_enabled is up),
        // turning Airplane Mode on drops Wi-Fi, stops adbd, and kills this helper's cgroup.
        return "cellular_data" to true
    }

    fun isShellToggleOutputSuccessful(exitCode: Int, output: String): Boolean {
        if (exitCode != 0) return false
        val lower = output.trim().lowercase(Locale.ROOT)
        if (lower.isEmpty()) return true
        return SHELL_TOGGLE_FAILURE_TOKENS.none { lower.contains(it) }
    }

    private fun isClatIpv4(addr: String): Boolean {
        if (!addr.startsWith("192.0.0.")) return false
        val lastOctet = addr.removePrefix("192.0.0.").toIntOrNull() ?: return false
        return lastOctet in 0..7
    }

    fun selectPrimaryCellularIp(
        addresses: List<String>,
        preferIpv6: Boolean? = null,
    ): String {
        var firstV4: String? = null
        var firstGlobalV6: String? = null
        var firstClatV4: String? = null
        for (raw in addresses) {
            val cleaned = raw.trim().substringBefore('/').substringBefore('%').trim()
            if (cleaned.isEmpty()) continue
            val lower = cleaned.lowercase(Locale.ROOT)
            if (lower == "0.0.0.0" ||
                lower == "::" ||
                lower == "::1" ||
                lower == "0:0:0:0:0:0:0:1" ||
                lower.startsWith("127.") ||
                lower.startsWith("169.254.") ||
                lower.startsWith("fe80:") ||
                lower.startsWith("ff")
            ) {
                continue
            }
            if (cleaned.contains('.') && !cleaned.contains(':')) {
                if (!isClatIpv4(cleaned)) {
                    if (firstV4 == null) firstV4 = cleaned
                    if (preferIpv6 != true) return cleaned
                } else if (firstClatV4 == null) {
                    firstClatV4 = cleaned
                }
            } else if (cleaned.contains(':')) {
                if (firstGlobalV6 == null) firstGlobalV6 = cleaned
                if (preferIpv6 == true) return cleaned
            }
        }
        return if (preferIpv6 == true) {
            firstGlobalV6 ?: firstV4 ?: firstClatV4 ?: ""
        } else {
            firstV4 ?: firstGlobalV6 ?: firstClatV4 ?: ""
        }
    }

    fun unwrapThrowableMessage(error: Throwable): String {
        var cur: Throwable = error
        var depth = 0
        while (depth < 6) {
            val next = when {
                cur is InvocationTargetException && cur.targetException != null -> cur.targetException
                cur.cause != null && cur.cause !== cur && cur.message.isNullOrBlank() -> cur.cause
                else -> null
            } ?: break
            cur = next
            depth++
        }
        return cur.message?.takeIf { it.isNotBlank() } ?: cur::class.java.simpleName
    }

    fun isUsbOrEthInterfaceName(name: String): Boolean {
        val lower = name.trim().lowercase(Locale.ROOT)
        return lower.startsWith("rndis") ||
            lower.startsWith("ncm") ||
            lower.startsWith("usb") ||
            lower == "eth1" ||
            lower == "eth2" ||
            lower.startsWith("enx")
    }

    fun isWifiApInterfaceName(name: String): Boolean {
        val lower = name.trim().lowercase(Locale.ROOT)
        if (lower.isEmpty() || isUsbOrEthInterfaceName(lower)) {
            return false
        }
        return isDownstreamHotspotInterfaceName(lower)
    }

    fun isDownstreamHotspotInterfaceName(name: String): Boolean {
        val lower = name.trim().lowercase(Locale.ROOT)
        if (lower.isEmpty() || lower == "lo") return false
        if (lower.startsWith("rmnet") ||
            lower.startsWith("v4-rmnet") ||
            lower.startsWith("ccmni") ||
            lower.startsWith("v4-ccmni") ||
            lower.startsWith("seth_lte") ||
            lower.startsWith("v4-seth") ||
            lower.startsWith("pdp") ||
            lower.startsWith("hisi") ||
            lower.startsWith("clat") ||
            lower.startsWith("wwan") ||
            lower.startsWith("dummy") ||
            lower.startsWith("tun") ||
            lower.startsWith("testtun") ||
            lower.startsWith("tethertun")
        ) {
            return false
        }
        return lower.startsWith("swlan") ||
            lower.startsWith("softap") ||
            lower.startsWith("ap_br") ||
            lower.startsWith("ap-") ||
            lower.startsWith("br_ap") ||
            lower.startsWith("wifi-ap") ||
            lower.startsWith("wifi_ap") ||
            lower.startsWith("wlan_ap") ||
            lower.startsWith("wlan0_ap") ||
            lower.startsWith("tether") ||
            lower.startsWith("sap") ||
            lower.startsWith("uap") ||
            lower.startsWith("wl0.") ||
            lower.startsWith("rndis") ||
            lower.startsWith("ncm") ||
            lower.startsWith("usb") ||
            lower == "eth1" ||
            lower == "eth2" ||
            lower.startsWith("enx") ||
            lower == "wlan1" ||
            lower == "wlan2" ||
            lower == "wlan3" ||
            (lower.startsWith("ap") && lower.length > 2 && lower[2].isDigit())
    }

    fun classifyUpstreamState(
        expectedIface: String?,
        observedIface: String?,
        testNetworkLost: Boolean,
    ): String {
        val expected = expectedIface?.trim().orEmpty()
        if (expected.isEmpty()) return "off"
        if (testNetworkLost) return "healing"
        val observed = observedIface?.trim().orEmpty()
        if (observed.isEmpty()) return "pending"
        if (isUpstreamLeaked(expected, observed)) return "leaked"
        return "vpn_locked"
    }

    fun isPrivateHotspotIpv4(host: String): Boolean {
        val ip = host.trim()
        if (TetherClientFilter.parseIpv4ToInt(ip) == null) return false
        if (ip.startsWith("192.168.") || ip.startsWith("10.")) return true
        if (!ip.startsWith("172.")) return false
        val second = ip.substringAfter("172.").substringBefore('.').toIntOrNull() ?: return false
        return second in 16..31
    }

    fun isWlan0HotspotIpv4(
        host: String,
        wifiTetheringStarted: Boolean,
        apExplicitlyDisabled: Boolean,
    ): Boolean {
        if (host.startsWith("192.168.43.") ||
            host.startsWith("192.168.42.") ||
            host.startsWith("192.168.49.")
        ) {
            return true
        }
        return wifiTetheringStarted && !apExplicitlyDisabled && isPrivateHotspotIpv4(host)
    }

    fun isHotspotActiveFromShellOutputs(
        ipLinkUpOutput: String,
        dumpsysOutput: String,
    ): Boolean {
        for (line in ipLinkUpOutput.lineSequence()) {
            val afterColon = line.substringAfter(':', "").trimStart()
            if (afterColon.isEmpty()) continue
            val rawIface = afterColon.substringBefore(':').substringBefore('@').trim()
            if (isDownstreamHotspotInterfaceName(rawIface)) {
                return true
            }
        }
        val lowerDump = dumpsysOutput.lowercase(Locale.ROOT)
        if (lowerDump.contains("wifiapstate: enabled") ||
            lowerDump.contains("wifiapstate=enabled") ||
            lowerDump.contains("wifi_ap_state_enabled") ||
            lowerDump.contains("curstate=startedstate") ||
            lowerDump.contains("tetherstate=tethered")
        ) {
            return true
        }
        val tetheredLine = dumpsysOutput.lineSequence().firstOrNull { line ->
            val l = line.trim().lowercase(Locale.ROOT)
            l.startsWith("tethered interface list:") ||
                l.startsWith("tethered:") ||
                l.startsWith("tetheredifaces=")
        }
        if (tetheredLine != null) {
            val tail = if (tetheredLine.contains(':')) {
                tetheredLine.substringAfter(':')
            } else {
                tetheredLine.substringAfter('=')
            }.trim()
            if (tail.isNotEmpty() &&
                tail != "[]" &&
                !tail.equals("none", ignoreCase = true) &&
                !tail.equals("null", ignoreCase = true)
            ) {
                val tokens = tail.trim('[', ']').split(',', ' ')
                if (tokens.any { isDownstreamHotspotInterfaceName(it) }) {
                    return true
                }
            }
        }
        return false
    }

    fun parseNeighborClientDetails(
        ipNeighOutput: String,
        procArpOutput: String,
        leasesOutput: String = "",
        includeWlan0: Boolean = false,
        acceptedIfaces: Set<String>? = null,
        subnetsByIface: Map<String, List<Ipv4Subnet>> = emptyMap(),
        upstreamSubnets: List<Ipv4Subnet> = emptyList(),
        excludedIps: Set<String> = emptySet(),
        excludedMacs: Set<String> = emptySet(),
    ): List<ParsedNeighborClient> {
        val acceptedLower = acceptedIfaces?.map { it.trim().lowercase(Locale.ROOT) }?.toSet()
        val excludedMacsLower = excludedMacs.mapNotNull(::normalizeMac).toSet()

        fun isAcceptedIface(iface: String): Boolean {
            val lower = iface.trim().lowercase(Locale.ROOT)
            if (acceptedLower != null) return lower in acceptedLower
            if (isDownstreamHotspotInterfaceName(lower)) return true
            return includeWlan0 && lower == "wlan0"
        }

        fun isValidClientIp(iface: String, ip: String): Boolean {
            if (!isPrivateHotspotIpv4(ip) || ip in excludedIps) return false
            if (ip.endsWith(".0") || ip.endsWith(".255")) return false
            val lower = iface.trim().lowercase(Locale.ROOT)
            val ifaceSubnets = subnetsByIface[lower].orEmpty()
            if (ifaceSubnets.isNotEmpty()) {
                return ifaceSubnets.any { it.containsPoolClient(ip) }
            }
            if (upstreamSubnets.any { it.containsAddress(ip) }) return false
            if (lower == "wlan0" && ip.endsWith(".1")) return false
            return true
        }

        val hostnamesByMac = mutableMapOf<String, String>()
        val hostnamesByIp = mutableMapOf<String, String>()
        for (line in leasesOutput.lineSequence()) {
            val parts = line.trim().split(WHITESPACE_REGEX)
            if (parts.size >= 4) {
                val mac = normalizeMac(parts[1]).orEmpty()
                val ip = parts[2].trim()
                val host = parts[3].trim()
                if (host.isNotEmpty() && host != "*") {
                    if (mac.isNotEmpty()) hostnamesByMac[mac] = host
                    if (ip.isNotEmpty()) hostnamesByIp[ip] = host
                }
            }
        }

        val byKey = LinkedHashMap<String, ParsedNeighborClient>()
        fun record(iface: String, ip: String, mac: String, activeState: Boolean) {
            val host = hostnamesByMac[mac] ?: hostnamesByIp[ip].orEmpty()
            val key = mac.ifEmpty { ip }
            val prev = byKey[key]
            if (prev == null) {
                byKey[key] = ParsedNeighborClient(iface, ip, mac, host, activeState)
            } else {
                byKey[key] = ParsedNeighborClient(
                    iface = prev.iface.ifEmpty { iface },
                    ip = prev.ip.ifEmpty { ip },
                    mac = prev.mac.ifEmpty { mac },
                    hostname = prev.hostname.ifEmpty { host },
                    activeState = prev.activeState || activeState,
                )
            }
        }

        val seenInIpNeigh = HashSet<String>()
        for (line in ipNeighOutput.lineSequence()) {
            val parts = line.trim().split(WHITESPACE_REGEX)
            if (parts.size < 4) continue
            val ip = parts[0].trim()
            val devIdx = parts.indexOf("dev")
            val lladdrIdx = parts.indexOf("lladdr")
            if (devIdx < 0 || devIdx + 1 >= parts.size) continue
            val iface = parts[devIdx + 1].trim()
            if (ip.isNotEmpty() && iface.isNotEmpty()) {
                seenInIpNeigh.add("${iface.lowercase(Locale.ROOT)}|$ip")
            }
            if (lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) continue
            val mac = normalizeMac(parts[lladdrIdx + 1]) ?: continue
            if (mac in excludedMacsLower) continue
            val state = parts.last().trim().uppercase(Locale.ROOT)
            if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
            if (state !in VALID_NEIGH_STATES) continue
            record(iface, ip, mac, state in ACTIVE_NEIGH_STATES)
        }
        for (line in procArpOutput.lineSequence()) {
            val trimmed = line.trim()
            if (trimmed.isEmpty() || trimmed.startsWith("IP ")) continue
            val parts = trimmed.split(WHITESPACE_REGEX)
            if (parts.size < 6) continue
            val ip = parts[0].trim()
            val flags = parts[2].trim().lowercase(Locale.ROOT)
            val mac = normalizeMac(parts[3]) ?: continue
            if (mac in excludedMacsLower) continue
            val iface = parts[5].trim()
            if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
            if (flags == "0x0" || ip.isEmpty()) continue
            val activeFromArp = "${iface.lowercase(Locale.ROOT)}|$ip" !in seenInIpNeigh
            record(iface, ip, mac, activeFromArp)
        }
        return byKey.values.toList()
    }

    fun parseNeighborClients(
        ipNeighOutput: String,
        procArpOutput: String,
        leasesOutput: String = "",
        includeWlan0: Boolean = false,
    ): List<Triple<String, String, String>> {
        val details = parseNeighborClientDetails(
            ipNeighOutput = ipNeighOutput,
            procArpOutput = procArpOutput,
            leasesOutput = leasesOutput,
            includeWlan0 = includeWlan0,
        )
        return mergeConnectedClients(
            details.map { Triple(it.ip, it.mac, it.hostname) },
            emptyList(),
        )
    }

    fun parseIpv6NeighborClients(
        ip6NeighOutput: String,
        includeWlan0: Boolean = false,
        acceptedIfaces: Set<String>? = null,
        excludedMacs: Set<String> = emptySet(),
        requireActiveState: Boolean = false,
    ): List<Triple<String, String, String>> {
        val acceptedLower = acceptedIfaces?.map { it.trim().lowercase(Locale.ROOT) }?.toSet()
        val excludedMacsLower = excludedMacs.mapNotNull(::normalizeMac).toSet()
        val allowedStates = if (requireActiveState) ACTIVE_NEIGH_STATES else VALID_NEIGH_STATES
        val out = mutableListOf<Triple<String, String, String>>()
        for (line in ip6NeighOutput.lineSequence()) {
            val parts = line.trim().split(WHITESPACE_REGEX)
            if (parts.size < 4) continue
            val devIdx = parts.indexOf("dev")
            val lladdrIdx = parts.indexOf("lladdr")
            if (devIdx < 0 || devIdx + 1 >= parts.size || lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) {
                continue
            }
            val iface = parts[devIdx + 1].trim()
            val lower = iface.lowercase(Locale.ROOT)
            val mac = normalizeMac(parts[lladdrIdx + 1]) ?: continue
            if (mac in excludedMacsLower) continue
            val state = parts.last().trim().uppercase(Locale.ROOT)
            val accepted = if (acceptedLower != null) {
                lower in acceptedLower
            } else {
                isDownstreamHotspotInterfaceName(lower) || (includeWlan0 && lower == "wlan0")
            }
            if (!accepted || state !in allowedStates) continue
            out.add(Triple("", mac, ""))
        }
        return mergeConnectedClients(out, emptyList())
    }

    fun parseDumpsysTetheringClients(dumpsysOutput: String): List<Triple<String, String, String>> {
        if (dumpsysOutput.isBlank()) return emptyList()
        val out = mutableListOf<Triple<String, String, String>>()
        for (match in DUMPSYS_CLIENT_REGEX.findAll(dumpsysOutput)) {
            val ip = match.groupValues[1].trim()
            val mac = normalizeMac(match.groupValues[2]) ?: continue
            if (!isPrivateHotspotIpv4(ip) || ip.endsWith(".1") || ip.endsWith(".0")) continue
            out.add(Triple(ip, mac, ""))
        }
        return mergeConnectedClients(out, emptyList())
    }

    fun parseSemWifiApStaList(raw: Any?): List<Triple<String, String, String>> {
        val entries = mutableListOf<String>()
        when (raw) {
            is String -> raw.lineSequence().forEach { line ->
                val t = line.trim()
                if (t.isNotEmpty()) entries.add(t)
            }
            is Iterable<*> -> raw.forEach { item ->
                item?.toString()?.trim()?.takeIf { it.isNotEmpty() }?.let(entries::add)
            }
            is Array<*> -> raw.forEach { item ->
                item?.toString()?.trim()?.takeIf { it.isNotEmpty() }?.let(entries::add)
            }
        }
        val out = mutableListOf<Triple<String, String, String>>()
        for (entry in entries) {
            val macMatches = MAC_FIND_REGEX.findAll(entry).mapNotNull { normalizeMac(it.value) }.toList()
            if (macMatches.isEmpty()) continue
            val ip = if (macMatches.size == 1) {
                IPV4_FIND_REGEX.find(entry)?.groupValues?.getOrNull(1)?.takeIf { candidate ->
                    isPrivateHotspotIpv4(candidate) && !candidate.endsWith(".1") && !candidate.endsWith(".0")
                }.orEmpty()
            } else {
                ""
            }
            for (mac in macMatches) {
                out.add(Triple(ip, mac, ""))
            }
        }
        return mergeConnectedClients(out, emptyList())
    }

    fun enrichClientsWithMetaCache(
        clients: List<Triple<String, String, String>>,
        cache: MutableMap<String, Pair<String, String>>,
        upstreamSubnets: List<Ipv4Subnet> = emptyList(),
        excludedIps: Set<String> = emptySet(),
    ): List<Triple<String, String, String>> {
        fun usableCachedIp(ip: String): String {
            val trimmed = ip.trim()
            if (trimmed.isEmpty() || trimmed in excludedIps) return ""
            if (upstreamSubnets.any { it.containsAddress(trimmed) }) return ""
            return trimmed
        }
        return clients.map { (rawIp, rawMac, rawHost) ->
            val ip = usableCachedIp(rawIp)
            val mac = rawMac.trim().lowercase(Locale.ROOT)
            val host = rawHost.trim()
            if (mac.isEmpty()) {
                return@map Triple(ip, mac, host)
            }
            val prev = cache[mac]
            val finalIp = ip.ifEmpty { usableCachedIp(prev?.first.orEmpty()) }
            val finalHost = host.ifEmpty { prev?.second.orEmpty() }
            if (finalIp.isNotEmpty() || finalHost.isNotEmpty()) {
                cache[mac] = finalIp to finalHost
            }
            Triple(finalIp, mac, finalHost)
        }
    }

    fun mergeConnectedClients(
        primary: List<Triple<String, String, String>>,
        secondary: List<Triple<String, String, String>>,
    ): List<Triple<String, String, String>> {
        val byKey = LinkedHashMap<String, Triple<String, String, String>>()
        for (item in primary + secondary) {
            val ip = item.first.trim()
            val mac = item.second.trim().lowercase(Locale.ROOT)
            val host = item.third.trim()
            if (ip.isEmpty() && mac.isEmpty()) continue
            val key = mac.ifEmpty { ip }
            val existing = byKey[key]
            if (existing == null) {
                byKey[key] = Triple(ip, mac, host)
            } else {
                val mergedIp = when {
                    existing.first.contains('.') -> existing.first
                    ip.contains('.') -> ip
                    existing.first.isNotEmpty() -> existing.first
                    else -> ip
                }
                val mergedMac = existing.second.ifEmpty { mac }
                val mergedHost = existing.third.ifEmpty { host }
                byKey[key] = Triple(mergedIp, mergedMac, mergedHost)
            }
        }
        return byKey.values.toList()
    }

    fun parseDumpsysCurrentUpstreams(dumpsysOutput: String): List<String> {
        val match = DUMPSYS_UPSTREAM_REGEX.find(dumpsysOutput) ?: return emptyList()
        val raw = match.groupValues.getOrNull(1)?.trim().orEmpty()
        if (raw.isEmpty() || raw.equals("null", ignoreCase = true) || raw.equals("none", ignoreCase = true)) {
            return emptyList()
        }
        return raw.split(',').mapNotNull { token ->
            token.trim().takeIf { it.isNotEmpty() && !it.equals("null", ignoreCase = true) }
        }
    }

    fun isUpstreamLeaked(expectedIface: String?, observedUpstreamIface: String?): Boolean {
        val expected = expectedIface?.trim().orEmpty()
        val observed = observedUpstreamIface?.trim().orEmpty()
        if (expected.isEmpty() || observed.isEmpty()) return false
        return !observed.equals(expected, ignoreCase = true)
    }

    fun normalizeMac(raw: String): String? {
        val trimmed = raw.trim()
        if (!MAC_REGEX.matches(trimmed)) return null
        val norm = trimmed.replace('-', ':').lowercase(Locale.ROOT)
        if (norm == "00:00:00:00:00:00" || norm == "ff:ff:ff:ff:ff:ff") return null
        return norm
    }

    fun parseProcNetDevBytes(content: String, ifaceName: String): Pair<Long, Long> {
        val target = ifaceName.trim()
        if (target.isEmpty() || content.isBlank()) return 0L to 0L
        for (line in content.lineSequence()) {
            val colonIdx = line.indexOf(':')
            if (colonIdx <= 0) continue
            val name = line.substring(0, colonIdx).trim()
            if (!name.equals(target, ignoreCase = true)) continue
            val stats = line.substring(colonIdx + 1).trim().split(WHITESPACE_REGEX)
            if (stats.size >= 9) {
                val rx = stats[0].toLongOrNull()?.coerceAtLeast(0L) ?: 0L
                val tx = stats[8].toLongOrNull()?.coerceAtLeast(0L) ?: 0L
                return rx to tx
            }
        }
        return 0L to 0L
    }

    fun parseIwStationDump(output: String): Map<String, Pair<Long, Long>> {
        if (output.isBlank()) return emptyMap()
        val out = linkedMapOf<String, Pair<Long, Long>>()
        var currentMac: String? = null
        var curUp = 0L
        var curDown = 0L

        fun flushCurrent() {
            val mac = currentMac ?: return
            val prev = out[mac]
            out[mac] = if (prev == null) {
                curUp to curDown
            } else {
                (prev.first + curUp) to (prev.second + curDown)
            }
        }

        for (rawLine in output.lineSequence()) {
            val line = rawLine.trim()
            if (line.startsWith("Station ")) {
                flushCurrent()
                val match = STATION_HEADER_REGEX.find(line)
                currentMac = match?.groupValues?.getOrNull(1)?.let { normalizeMac(it) }
                curUp = 0L
                curDown = 0L
                continue
            }
            if (currentMac == null) continue
            STATION_RX_BYTES_REGEX.find(line)?.let { m ->
                curUp = m.groupValues[1].toLongOrNull()?.coerceAtLeast(0L) ?: curUp
            }
            STATION_TX_BYTES_REGEX.find(line)?.let { m ->
                curDown = m.groupValues[1].toLongOrNull()?.coerceAtLeast(0L) ?: curDown
            }
        }
        flushCurrent()
        return out
    }

    fun formatWifiQrPayload(
        ssid: String,
        passphrase: String,
        hidden: Boolean = false,
    ): String {
        fun escapeQrField(input: String): String {
            val sb = StringBuilder(input.length)
            for (ch in input) {
                if (ch == '\\' || ch == ';' || ch == ',' || ch == ':' || ch == '"') {
                    sb.append('\\')
                }
                sb.append(ch)
            }
            return sb.toString()
        }
        val cleanSsid = ssid.trim()
        if (cleanSsid.isEmpty()) return ""
        val escSsid = escapeQrField(cleanSsid)
        val hiddenPart = if (hidden) "H:true;" else ""
        return if (passphrase.isEmpty()) {
            "WIFI:T:nopass;S:$escSsid;$hiddenPart;"
        } else {
            "WIFI:T:WPA;S:$escSsid;P:${escapeQrField(passphrase)};$hiddenPart;"
        }
    }

    fun escapeJson(value: String): String {
        val sb = StringBuilder(value.length)
        for (ch in value) {
            when (ch) {
                '\\' -> sb.append("\\\\")
                '"' -> sb.append("\\\"")
                '\n' -> sb.append("\\n")
                '\r' -> sb.append("\\r")
                '\t' -> sb.append("\\t")
                else -> if (ch.code >= 0x20) sb.append(ch)
            }
        }
        return sb.toString()
    }

    fun encodeClientsJson(clients: List<Triple<String, String, String>>): String {
        val sb = StringBuilder("[")
        clients.forEachIndexed { idx, (ip, mac, host) ->
            if (idx > 0) sb.append(',')
            sb.append("{\"ip\":\"")
            sb.append(escapeJson(ip))
            sb.append("\",\"mac\":\"")
            sb.append(escapeJson(mac))
            sb.append("\",\"hostname\":\"")
            sb.append(escapeJson(host))
            sb.append("\"}")
        }
        sb.append(']')
        return sb.toString()
    }

    internal fun executeCommand(
        command: List<String>,
        timeoutMs: Long,
    ): ShellCommandResult = runCatching {
        val proc = ProcessBuilder(command).redirectErrorStream(true).start()
        val buffer = ByteArrayOutputStream()
        val reader = thread(name = "flclash-cmd-reader", isDaemon = true) {
            runCatching {
                proc.inputStream.use { input ->
                    val chunk = ByteArray(4096)
                    while (true) {
                        val read = input.read(chunk)
                        if (read < 0) break
                        if (read > 0) {
                            synchronized(buffer) {
                                if (buffer.size() < MAX_COMMAND_OUTPUT_BYTES) {
                                    val copyLen = minOf(read, MAX_COMMAND_OUTPUT_BYTES - buffer.size())
                                    buffer.write(chunk, 0, copyLen)
                                }
                            }
                        }
                    }
                }
            }
        }
        val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
        if (!finished) {
            runCatching { proc.destroyForcibly() }
            runCatching { proc.inputStream.close() }
        }
        runCatching { reader.join(200L) }
        val output = synchronized(buffer) {
            buffer.toString(Charsets.UTF_8.name())
        }
        ShellCommandResult(
            exitCode = if (finished) proc.exitValue() else -1,
            output = output,
        )
    }.getOrDefault(ShellCommandResult(-1, ""))

    fun readCommandOutput(
        command: List<String>,
        timeoutMs: Long = 1500L,
    ): String = executeCommand(command, timeoutMs).output

    fun runShellCapture(cmd: String, timeoutMs: Long = 3500L): ShellCommandResult =
        executeCommand(listOf("sh", "-c", cmd), timeoutMs)

    fun readTextFileSafe(path: String): String = runCatching {
        val file = File(path)
        if (file.exists() && file.canRead()) file.readText() else ""
    }.getOrDefault("")

    fun runShellExit(cmd: String, timeoutMs: Long = 3500L): Int =
        runShellCapture(cmd, timeoutMs).exitCode
}
