package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.RouteInfo
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import androidx.annotation.Keep
import java.io.File
import java.lang.reflect.Field
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess


internal const val CONTRACT_VERSION = 14

internal fun resolveCellularResetStrategy(
    requestedAirplane: Boolean,
    uid: Int,
    adbEnabled: Int,
    wifiConnected: Boolean,
): Pair<String, Boolean> {
    if (!requestedAirplane) {
        return "cellular_data" to false
    }
    if (uid == 0 || adbEnabled == 1 || !wifiConnected) {
        return "airplane" to false
    }
    // Under Wireless ADB only (adb_enabled == 0 while Wi-Fi is up), turning Airplane Mode on
    // drops Wi-Fi, stops adbd, and kills this helper's cgroup before restoring connectivity.
    return "cellular_data" to true
}
internal const val SHELL_PACKAGE = "com.android.shell"
internal val tetheringCallbackPool: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
    Thread(runnable, "flclash-tether-cb").apply { isDaemon = true }
}
internal val tetheringCallbackExecutor: Executor = Executor { command ->
    runCatching { tetheringCallbackPool.execute(command) }
}
internal const val TEST_TUN_IP = "10.129.0.1"
internal const val TEST_TUN_DNS_IP = "10.129.0.2"
internal const val FALLBACK_PUBLIC_DNS_IP = "1.1.1.1"
internal const val TEST_TUN_PREFIX = 24
internal const val TRANSPORT_TEST_FALLBACK = 7
internal const val TETHERING_WIFI = 0
internal const val TETHERING_USB = 1
internal const val TETHERING_ETHERNET = 5
internal const val IPTABLES_BLOCK_CHAIN = "FLCLASH_CLIENT_BLOCK"
internal const val PARENT_DEATH_GRACE_MS = 30_000L
internal const val IW_STATS_CACHE_MS = 1_500L
internal const val DUMPSYS_CLIENTS_CACHE_MS = 10_000L
internal const val SOFT_AP_TIMEOUT_ENABLED_KEY = "soft_ap_timeout_enabled"
internal val SAFE_PACKAGE_REGEX = Regex("^[a-zA-Z0-9._]+$")

@SuppressLint("PrivateApi")
internal fun exemptHiddenApis() {
    runCatching {
        val vm = Class.forName("dalvik.system.VMRuntime")
        val rt = vm.getMethod("getRuntime").invoke(null)
        vm.getMethod("setHiddenApiExemptions", Array<String>::class.java)
            .invoke(rt, arrayOf("L"))
    }
}

@SuppressLint("PrivateApi", "DiscouragedPrivateApi")
internal fun acquireBaseContextOnMainLooper(): Context? {
    exemptHiddenApis()
    val mainLooper = Looper.getMainLooper()
    if (mainLooper == null) {
        runCatching { Looper.prepareMainLooper() }
        return acquireBaseContextCurrentThread()
    }
    if (Looper.myLooper() === mainLooper) {
        return acquireBaseContextCurrentThread()
    }
    val slot = AtomicReference<Context?>(null)
    val latch = CountDownLatch(1)
    Handler(mainLooper).post {
        try {
            slot.set(acquireBaseContextCurrentThread())
        } finally {
            latch.countDown()
        }
    }
    runCatching { latch.await(5000L, TimeUnit.MILLISECONDS) }
    slot.get()?.let { return it }
    if (Looper.myLooper() == null) {
        runCatching { Looper.prepare() }
    }
    return acquireBaseContextCurrentThread()
}

@SuppressLint("PrivateApi", "DiscouragedPrivateApi")
internal fun acquireBaseContextCurrentThread(): Context? {
    val atClass = runCatching { Class.forName("android.app.ActivityThread") }.getOrNull()
        ?: return null
    val existing = runCatching {
        atClass.getMethod("currentActivityThread").invoke(null)
    }.getOrNull()
    extractSystemContext(atClass, existing)?.let { return it }

    val sysThread = runCatching {
        atClass.getMethod("systemMain").invoke(null)
    }.getOrNull()
    extractSystemContext(atClass, sysThread)?.let { return it }

    val fallbackThread = runCatching {
        atClass.getMethod("currentActivityThread").invoke(null)
    }.getOrNull() ?: runCatching {
        atClass.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
    }.getOrNull()
    return extractSystemContext(atClass, fallbackThread)
}

@SuppressLint("PrivateApi")
internal fun extractSystemContext(atClass: Class<*>, thread: Any?): Context? {
    if (thread == null) return null
    runCatching {
        atClass.getMethod("getSystemContext").invoke(thread) as? Context
    }.getOrNull()?.let { return it }
    return runCatching {
        val ciClass = Class.forName("android.app.ContextImpl")
        val method = ciClass.getDeclaredMethod("createSystemContext", atClass)
        method.isAccessible = true
        method.invoke(null, thread) as? Context
    }.getOrNull()
}

internal fun unwrapThrowableMessage(error: Throwable): String {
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

internal fun isDownstreamHotspotInterfaceName(name: String): Boolean {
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

internal fun classifyUpstreamState(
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

internal fun isPrivateHotspotIpv4(host: String): Boolean {
    val ip = host.trim()
    if (ip.startsWith("192.168.") || ip.startsWith("10.")) return true
    if (!ip.startsWith("172.")) return false
    val second = ip.substringAfter("172.").substringBefore('.').toIntOrNull() ?: return false
    return second in 16..31
}

internal fun isWlan0HotspotIpv4(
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

internal fun isHotspotActiveFromShellOutputs(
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

internal val VALID_NEIGH_STATES = setOf("REACHABLE", "STALE", "DELAY", "PROBE", "PERMANENT")
internal val WHITESPACE_REGEX = Regex("\\s+")

internal fun parseNeighborClients(
    ipNeighOutput: String,
    procArpOutput: String,
    leasesOutput: String = "",
    includeWlan0: Boolean = false,
): List<Triple<String, String, String>> {
    fun isAcceptedIface(iface: String): Boolean {
        if (isDownstreamHotspotInterfaceName(iface)) return true
        return includeWlan0 && iface.equals("wlan0", ignoreCase = true)
    }
    fun isValidClientIp(iface: String, ip: String): Boolean {
        if (!includeWlan0 || !iface.equals("wlan0", ignoreCase = true)) return true
        return isPrivateHotspotIpv4(ip) && !ip.endsWith(".1") && !ip.endsWith(".0")
    }

    val hostnamesByMac = mutableMapOf<String, String>()
    val hostnamesByIp = mutableMapOf<String, String>()
    for (line in leasesOutput.lineSequence()) {
        val parts = line.trim().split(WHITESPACE_REGEX)
        if (parts.size >= 4) {
            val mac = parts[1].trim().lowercase(Locale.ROOT)
            val ip = parts[2].trim()
            val host = parts[3].trim()
            if (host.isNotEmpty() && host != "*") {
                if (mac.isNotEmpty()) hostnamesByMac[mac] = host
                if (ip.isNotEmpty()) hostnamesByIp[ip] = host
            }
        }
    }
    val parsed = mutableListOf<Triple<String, String, String>>()
    for (line in ipNeighOutput.lineSequence()) {
        val parts = line.trim().split(WHITESPACE_REGEX)
        if (parts.size < 4) continue
        val ip = parts[0].trim()
        val devIdx = parts.indexOf("dev")
        val lladdrIdx = parts.indexOf("lladdr")
        if (devIdx < 0 || devIdx + 1 >= parts.size || lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) {
            continue
        }
        val iface = parts[devIdx + 1].trim()
        val mac = parts[lladdrIdx + 1].trim().lowercase(Locale.ROOT)
        val state = parts.last().trim().uppercase(Locale.ROOT)
        if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
        if (state !in VALID_NEIGH_STATES) continue
        if (ip.isEmpty() || mac.isEmpty() || mac == "00:00:00:00:00:00") continue
        val host = hostnamesByMac[mac] ?: hostnamesByIp[ip].orEmpty()
        parsed.add(Triple(ip, mac, host))
    }
    for (line in procArpOutput.lineSequence()) {
        val trimmed = line.trim()
        if (trimmed.isEmpty() || trimmed.startsWith("IP ")) continue
        val parts = trimmed.split(WHITESPACE_REGEX)
        if (parts.size < 6) continue
        val ip = parts[0].trim()
        val flags = parts[2].trim().lowercase(Locale.ROOT)
        val mac = parts[3].trim().lowercase(Locale.ROOT)
        val iface = parts[5].trim()
        if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
        if (flags == "0x0" || mac == "00:00:00:00:00:00" || mac.isEmpty() || ip.isEmpty()) continue
        val host = hostnamesByMac[mac] ?: hostnamesByIp[ip].orEmpty()
        parsed.add(Triple(ip, mac, host))
    }
    return mergeConnectedClients(parsed, emptyList())
}

internal fun parseIpv6NeighborClients(
    ip6NeighOutput: String,
    includeWlan0: Boolean = false,
): List<Triple<String, String, String>> {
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
        val mac = normalizeMac(parts[lladdrIdx + 1]) ?: continue
        val state = parts.last().trim().uppercase(Locale.ROOT)
        val accepted = isDownstreamHotspotInterfaceName(iface) ||
            (includeWlan0 && iface.equals("wlan0", ignoreCase = true))
        if (!accepted || state !in VALID_NEIGH_STATES) continue
        out.add(Triple("", mac, ""))
    }
    return mergeConnectedClients(out, emptyList())
}

internal fun parseDumpsysTetheringClients(dumpsysOutput: String): List<Triple<String, String, String>> {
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

internal fun parseSemWifiApStaList(raw: Any?): List<Triple<String, String, String>> {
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

internal fun enrichClientsWithMetaCache(
    clients: List<Triple<String, String, String>>,
    cache: MutableMap<String, Pair<String, String>>,
): List<Triple<String, String, String>> {
    return clients.map { (rawIp, rawMac, rawHost) ->
        val ip = rawIp.trim()
        val mac = rawMac.trim().lowercase(Locale.ROOT)
        val host = rawHost.trim()
        if (mac.isEmpty()) {
            return@map Triple(ip, mac, host)
        }
        val prev = cache[mac]
        val finalIp = ip.ifEmpty { prev?.first.orEmpty() }
        val finalHost = host.ifEmpty { prev?.second.orEmpty() }
        if (finalIp.isNotEmpty() || finalHost.isNotEmpty()) {
            cache[mac] = finalIp to finalHost
        }
        Triple(finalIp, mac, finalHost)
    }
}

internal fun mergeConnectedClients(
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

internal val MAC_REGEX = Regex("^([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}$")
internal val MAC_FIND_REGEX = Regex("([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}")
internal val IPV4_FIND_REGEX = Regex("\\b((?:\\d{1,3}\\.){3}\\d{1,3})\\b")
internal val DUMPSYS_CLIENT_REGEX = Regex("client:\\s*/((?:\\d{1,3}\\.){3}\\d{1,3})\\s*\\(([0-9a-fA-F:]{17})\\)", RegexOption.IGNORE_CASE)
internal val DUMPSYS_UPSTREAM_REGEX = Regex("Current upstream interface\\(s\\):\\s*\\[([^\\]]*)\\]", RegexOption.IGNORE_CASE)
internal val STATION_HEADER_REGEX = Regex("Station\\s+([0-9a-fA-F:]{17})")
internal val STATION_RX_BYTES_REGEX = Regex("rx\\s+bytes:\\s*(\\d+)")
internal val STATION_TX_BYTES_REGEX = Regex("tx\\s+bytes:\\s*(\\d+)")

internal fun parseDumpsysCurrentUpstreams(dumpsysOutput: String): List<String> {
    val match = DUMPSYS_UPSTREAM_REGEX.find(dumpsysOutput) ?: return emptyList()
    val raw = match.groupValues.getOrNull(1)?.trim().orEmpty()
    if (raw.isEmpty() || raw.equals("null", ignoreCase = true) || raw.equals("none", ignoreCase = true)) {
        return emptyList()
    }
    return raw.split(',').mapNotNull { token ->
        token.trim().takeIf { it.isNotEmpty() && !it.equals("null", ignoreCase = true) }
    }
}

internal fun isUpstreamLeaked(expectedIface: String?, observedUpstreamIface: String?): Boolean {
    val expected = expectedIface?.trim().orEmpty()
    val observed = observedUpstreamIface?.trim().orEmpty()
    if (expected.isEmpty() || observed.isEmpty()) return false
    return !observed.equals(expected, ignoreCase = true)
}

internal fun normalizeMac(raw: String): String? {
    val trimmed = raw.trim()
    if (!MAC_REGEX.matches(trimmed)) return null
    val norm = trimmed.replace('-', ':').lowercase(Locale.ROOT)
    if (norm == "00:00:00:00:00:00" || norm == "ff:ff:ff:ff:ff:ff") return null
    return norm
}

internal fun parseProcNetDevBytes(content: String, ifaceName: String): Pair<Long, Long> {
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

internal fun parseIwStationDump(output: String): Map<String, Pair<Long, Long>> {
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

internal fun isWifiApInterfaceName(name: String): Boolean {
    val lower = name.trim().lowercase(Locale.ROOT)
    if (lower.isEmpty() ||
        lower.startsWith("rndis") ||
        lower.startsWith("ncm") ||
        lower.startsWith("usb") ||
        lower == "eth1" ||
        lower == "eth2" ||
        lower.startsWith("enx")
    ) {
        return false
    }
    return isDownstreamHotspotInterfaceName(lower)
}

internal fun formatWifiQrPayload(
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
    val cleanPass = passphrase
    val hiddenPart = if (hidden) "H:true;" else ""
    return if (cleanPass.isEmpty()) {
        "WIFI:T:nopass;S:$escSsid;$hiddenPart;"
    } else {
        "WIFI:T:WPA;S:$escSsid;P:${escapeQrField(cleanPass)};$hiddenPart;"
    }
}

internal fun escapeJson(value: String): String {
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

internal fun encodeClientsJson(clients: List<Triple<String, String, String>>): String {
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
