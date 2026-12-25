package com.follow.clash.tether

import java.io.File
import java.util.Locale

internal enum class ParentDeathAction {
    IGNORE,
    STOP_AND_KEEP_ALIVE,
    TEARDOWN_OWN_TEST_NET_AND_KEEP_ALIVE,
    STOP_AND_EXIT,
    TEARDOWN_OWN_TEST_NET_AND_EXIT,
    EXIT_ONLY,
}

internal data class DumpsysUpstreamProbe(
    val upstreams: List<String>,
    val explicitEmptyReported: Boolean,
)

internal object TetherUpstreamInspector {
    private val NETDEV_NAME_REGEX = Regex("^[a-zA-Z][a-zA-Z0-9_.-]{1,31}$")
    private val LOG_TIMESTAMP_LINE_REGEX = Regex(
        "^(\\d{4}-\\d{2}-\\d{2}|\\d{2}-\\d{2}\\s+\\d{2}:\\d{2}|\\d{2}:\\d{2}:\\d{2}|rec\\[\\d+\\]:)",
        RegexOption.IGNORE_CASE,
    )
    private val SKIPPED_SECTION_HEADER_REGEX = Regex(
        "^(?:Log|Logs|UpstreamNetworkMonitor|TetherStats|Stats|Tether\\s+stats|Forwarding\\s+stats|Upstream\\s+stats|Local\\s+prefixes)\\s*:\\s*$",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_CURRENT_IFACES_BRACKET = Regex(
        "(?:Current\\s+)?upstream\\s+interface(?:\\(s\\))?\\s*[:=]\\s*(?:InterfaceSet)?\\s*\\[([^\\]]*)\\]",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_CURRENT_IFACES_PLAIN = Regex(
        "(?:Current\\s+)?upstream\\s+interface(?:\\(s\\))?\\s*[:=]\\s*([^\\[\\r\\n]+)",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_IFACE_SET = Regex(
        "(?:mCurrentUpstreamIfaceSet|currentUpstreamIface(?:s|Set)?|upstreamIfaces)\\s*[:=]\\s*(?:InterfaceSet)?\\s*\\[([^\\]]*)\\]",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_CURRENT_UPSTREAM_HEADER = Regex(
        "(?:Current|Selected|Active)\\s+upstream\\s*[:=]\\s*(.+)",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_LINK_PROPS_IFACE = Regex(
        "InterfaceName\\s*[:=]\\s*([a-zA-Z0-9_.-]+)",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_IFACE_PARAMS_NAME = Regex(
        "InterfaceParams\\{[^}]*\\bname\\s*=\\s*([a-zA-Z0-9_.-]+)",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_INDEX_PAREN_IFACE = Regex(
        "\\b\\d+\\s*\\(([a-zA-Z0-9_.-]+)\\)",
    )
    private val PATTERN_BRACKET_LIST = Regex(
        "(?:InterfaceSet)?\\s*\\[([^\\]]*)\\]",
        RegexOption.IGNORE_CASE,
    )
    private val PATTERN_UPSTREAM_KV = Regex(
        "(?:upstreamIface(?:Name)?|upstreamInterface|upstream_iface|\\bupstream)\\s*[:=]\\s*(?:InterfaceParams\\{[^}]*name=([a-zA-Z0-9_.-]+)|\\d+\\s*\\(([a-zA-Z0-9_.-]+)\\)|(?:InterfaceSet)?\\s*\\[([^\\]]*)\\]|([a-zA-Z0-9_.-]+(?:\\s*,\\s*[a-zA-Z0-9_.-]+)*))",
        RegexOption.IGNORE_CASE,
    )
    private val EXPLICIT_EMPTY_UPSTREAM_REGEX = Regex(
        "(?:(?:Current\\s+upstream\\s+interface(?:\\(s\\))?|(?:mCurrentUpstreamIfaceSet|currentUpstreamIface(?:s|Set)?|upstreamIfaces)|(?:Current|Selected|Active)\\s+upstream)\\s*[:=]\\s*(?:(?:InterfaceSet)?\\s*\\[\\s*(?:null|none)?\\s*\\]|(?:null|none)\\b)|Upstream\\s+wanted\\s*[:=]\\s*false\\b)",
        RegexOption.IGNORE_CASE,
    )
    private val NON_INTERFACE_TOKENS = setOf(
        "null",
        "none",
        "true",
        "false",
        "unknown",
        "empty",
        "default",
        "any",
        "auto",
        "wifi",
        "cell",
        "cellular",
        "mobile",
        "ethernet",
        "bluetooth",
        "vpn",
        "network",
        "networkstatesnapshot",
        "networkagentinfo",
        "linkproperties",
        "interfaceparams",
        "interfaceset",
        "wanted",
        "available",
        "unavailable",
        "interface",
        "interfaces",
        "local",
        "off",
        "on",
        "up",
        "down",
        "enabled",
        "disabled",
        "active",
        "selected",
        "ready",
        "connected",
        "disconnected",
        "idle",
        "stopped",
        "started",
        "tethered",
        "test",
    )

    fun isSafeNetdevName(raw: String?): Boolean {
        val name = raw?.trim().orEmpty()
        if (name.isEmpty() || name.contains("..")) return false
        if (!NETDEV_NAME_REGEX.matches(name)) return false
        return name.lowercase(Locale.ROOT) !in NON_INTERFACE_TOKENS
    }

    private fun collectTokensFromList(raw: String, out: LinkedHashSet<String>) {
        for (part in raw.split(',', ' ', ';', '\t')) {
            val cleaned = part.trim().trim('"', '\'', '[', ']', '(', ')', '{', '}')
            if (isSafeNetdevName(cleaned)) {
                out.add(cleaned)
            }
        }
    }

    fun parseDumpsysCurrentUpstreams(
        dumpsysOutput: String,
        liveIfaceFilter: ((String) -> Boolean)? = null,
    ): List<String> = probeDumpsysUpstreams(dumpsysOutput, liveIfaceFilter).upstreams

    fun probeDumpsysUpstreams(
        dumpsysOutput: String,
        liveIfaceFilter: ((String) -> Boolean)? = null,
    ): DumpsysUpstreamProbe {
        if (dumpsysOutput.isBlank()) {
            return DumpsysUpstreamProbe(emptyList(), explicitEmptyReported = false)
        }
        val found = LinkedHashSet<String>()
        var explicitEmpty = false
        var skipBelowIndent = -1
        for (rawLine in dumpsysOutput.lineSequence()) {
            val line = rawLine.trim()
            if (line.isEmpty()) continue
            val indent = rawLine.indexOfFirst { !it.isWhitespace() }.coerceAtLeast(0)
            if (skipBelowIndent >= 0) {
                if (indent > skipBelowIndent) continue
                skipBelowIndent = -1
            }
            if (SKIPPED_SECTION_HEADER_REGEX.matches(line)) {
                skipBelowIndent = indent
                continue
            }
            if (LOG_TIMESTAMP_LINE_REGEX.containsMatchIn(line)) continue
            if (EXPLICIT_EMPTY_UPSTREAM_REGEX.containsMatchIn(line)) {
                explicitEmpty = true
            }
            var matchedBracket = false
            for (m in PATTERN_CURRENT_IFACES_BRACKET.findAll(line)) {
                matchedBracket = true
                collectTokensFromList(m.groupValues[1], found)
            }
            if (!matchedBracket) {
                for (m in PATTERN_CURRENT_IFACES_PLAIN.findAll(line)) {
                    collectTokensFromList(m.groupValues[1], found)
                }
            }
            for (m in PATTERN_IFACE_SET.findAll(line)) {
                collectTokensFromList(m.groupValues[1], found)
            }
            var matchedHeader = false
            PATTERN_CURRENT_UPSTREAM_HEADER.find(line)?.let { headerMatch ->
                matchedHeader = true
                val tail = headerMatch.groupValues[1].trim()
                var extractedStructured = false
                for (lp in PATTERN_LINK_PROPS_IFACE.findAll(tail)) {
                    extractedStructured = true
                    val candidate = lp.groupValues[1].trim()
                    if (isSafeNetdevName(candidate)) found.add(candidate)
                }
                for (ip in PATTERN_IFACE_PARAMS_NAME.findAll(tail)) {
                    extractedStructured = true
                    val candidate = ip.groupValues[1].trim()
                    if (isSafeNetdevName(candidate)) found.add(candidate)
                }
                for (idxMatch in PATTERN_INDEX_PAREN_IFACE.findAll(tail)) {
                    extractedStructured = true
                    val candidate = idxMatch.groupValues[1].trim()
                    if (isSafeNetdevName(candidate)) found.add(candidate)
                }
                if (!extractedStructured && !tail.contains('{')) {
                    val bracketMatches = PATTERN_BRACKET_LIST.findAll(tail).toList()
                    if (bracketMatches.isNotEmpty()) {
                        for (bm in bracketMatches) {
                            collectTokensFromList(bm.groupValues[1], found)
                        }
                    } else {
                        collectTokensFromList(tail, found)
                    }
                }
            }
            if (!matchedHeader) {
                for (m in PATTERN_UPSTREAM_KV.findAll(line)) {
                    val g1 = m.groupValues[1]
                    val g2 = m.groupValues[2]
                    val g3 = m.groupValues[3]
                    val g4 = m.groupValues[4]
                    if (g1.isNotEmpty() && isSafeNetdevName(g1)) found.add(g1)
                    if (g2.isNotEmpty() && isSafeNetdevName(g2)) found.add(g2)
                    if (g3.isNotEmpty()) collectTokensFromList(g3, found)
                    if (g4.isNotEmpty()) collectTokensFromList(g4, found)
                }
            }
        }
        val list = found.toList()
        val filtered = if (liveIfaceFilter != null) filterLiveInterfaces(list, liveIfaceFilter) else list
        return DumpsysUpstreamProbe(filtered, explicitEmptyReported = explicitEmpty && filtered.isEmpty())
    }

    fun isSysClassNetPresent(
        ifaceName: String,
        sysClassNetDir: File = File("/sys/class/net"),
    ): Boolean {
        if (!isSafeNetdevName(ifaceName)) return false
        val sysfsAccessible = runCatching {
            File(sysClassNetDir, "lo").exists() ||
                (sysClassNetDir.isDirectory && sysClassNetDir.list()?.isNotEmpty() == true)
        }.getOrDefault(false)
        if (!sysfsAccessible) return true
        return runCatching { File(sysClassNetDir, ifaceName).exists() }.getOrDefault(false)
    }

    fun isSysClassNetUp(
        ifaceName: String,
        sysClassNetDir: File = File("/sys/class/net"),
    ): Boolean? {
        if (!isSafeNetdevName(ifaceName)) return false
        val sysfsAccessible = runCatching {
            File(sysClassNetDir, "lo").exists() ||
                (sysClassNetDir.isDirectory && sysClassNetDir.list()?.isNotEmpty() == true)
        }.getOrDefault(false)
        if (!sysfsAccessible) return null
        val devDir = File(sysClassNetDir, ifaceName)
        if (!runCatching { devDir.exists() }.getOrDefault(false)) return false
        val flagsText = runCatching { File(devDir, "flags").readText().trim() }.getOrNull() ?: return null
        val hex = flagsText.removePrefix("0x").removePrefix("0X")
        val flags = hex.toIntOrNull(16) ?: return null
        return (flags and 0x1) != 0
    }

    fun filterLiveInterfaces(
        candidates: List<String>,
        isLiveInterface: (String) -> Boolean = ::isSysClassNetPresent,
    ): List<String> {
        if (candidates.isEmpty()) return emptyList()
        return candidates.filter { name -> isSafeNetdevName(name) && isLiveInterface(name) }
    }

    fun queryObservedUpstreamsProbe(
        sysClassNetDir: File = File("/sys/class/net"),
    ): DumpsysUpstreamProbe {
        val dump = TetherClientDiscovery.readCommandOutput(
            listOf("dumpsys", "tethering"),
            timeoutMs = 2000L,
        )
        return probeDumpsysUpstreams(dump) { iface -> isSysClassNetPresent(iface, sysClassNetDir) }
    }

    fun queryObservedUpstreams(
        sysClassNetDir: File = File("/sys/class/net"),
    ): List<String> = queryObservedUpstreamsProbe(sysClassNetDir).upstreams

    fun areAllUpstreamsLockedToExpected(
        expectedIface: String?,
        observedUpstreams: List<String>,
    ): Boolean {
        val expected = expectedIface?.trim().orEmpty()
        if (expected.isEmpty() || observedUpstreams.isEmpty()) return false
        return observedUpstreams.all { it.equals(expected, ignoreCase = true) }
    }

    fun selectPrimaryObservedUpstream(
        expectedIface: String?,
        observedUpstreams: List<String>,
    ): String? {
        if (observedUpstreams.isEmpty()) return null
        val expected = expectedIface?.trim().orEmpty()
        if (expected.isNotEmpty()) {
            val leaked = observedUpstreams.firstOrNull { !it.equals(expected, ignoreCase = true) }
            if (leaked != null) return leaked
        }
        return observedUpstreams.first()
    }

    fun hasSuccessorTestTunUpstream(
        ownIfaceName: String?,
        observedUpstreams: List<String>,
    ): Boolean {
        val own = ownIfaceName?.trim().orEmpty()
        return observedUpstreams.any { candidate ->
            val trimmed = candidate.trim()
            trimmed.startsWith("testtun", ignoreCase = true) &&
                (own.isEmpty() || !trimmed.equals(own, ignoreCase = true))
        }
    }

    fun hasLiveSiblingTestTunInterface(
        ownIfaceName: String?,
        sysClassNetDir: File = File("/sys/class/net"),
    ): Boolean {
        val own = ownIfaceName?.trim().orEmpty()
        val entries = runCatching { sysClassNetDir.list() }.getOrNull() ?: return false
        return entries.any { entry ->
            val trimmed = entry.trim()
            trimmed.startsWith("testtun", ignoreCase = true) &&
                (own.isEmpty() || !trimmed.equals(own, ignoreCase = true)) &&
                isSysClassNetUp(trimmed, sysClassNetDir) != false
        }
    }

    fun resolveParentDeathAction(
        adbDaemonMode: Boolean,
        ownsSession: Boolean,
        successorOwnsUpstream: Boolean,
        generationChanged: Boolean,
        parentAlive: Boolean,
        ownsHotspot: Boolean = true,
    ): ParentDeathAction {
        if (generationChanged || parentAlive) return ParentDeathAction.IGNORE
        if (!ownsSession) {
            return if (adbDaemonMode) ParentDeathAction.IGNORE else ParentDeathAction.EXIT_ONLY
        }
        if (successorOwnsUpstream || !ownsHotspot) {
            return if (adbDaemonMode) {
                ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_KEEP_ALIVE
            } else {
                ParentDeathAction.TEARDOWN_OWN_TEST_NET_AND_EXIT
            }
        }
        return if (adbDaemonMode) {
            ParentDeathAction.STOP_AND_KEEP_ALIVE
        } else {
            ParentDeathAction.STOP_AND_EXIT
        }
    }

    fun resolveConflictingDownstreamTypesToStop(
        includeUsb: Boolean,
        activeTetheredIfaces: Set<String>,
        hasUsbOrEthUp: Boolean,
        restartAllNonWifiDownstreams: Boolean = false,
    ): List<Int> {
        val result = mutableListOf<Int>()
        val hasUsb = activeTetheredIfaces.any { name ->
            val lower = name.trim().lowercase(Locale.ROOT)
            lower.startsWith("rndis") || lower.startsWith("ncm") || lower.startsWith("usb")
        }
        val hasEth = activeTetheredIfaces.any { name ->
            val lower = name.trim().lowercase(Locale.ROOT)
            lower == "eth1" || lower == "eth2" || lower.startsWith("enx")
        }
        if ((!includeUsb || restartAllNonWifiDownstreams) && (hasUsb || hasUsbOrEthUp)) {
            result.add(TetherUserService.TETHERING_USB)
        }
        if (hasEth || hasUsbOrEthUp || restartAllNonWifiDownstreams) {
            result.add(TetherUserService.TETHERING_ETHERNET)
        }
        return result.distinct()
    }

    fun stopDownstreamsAndWaitForRelease(
        maxAttempts: Int = 3,
        pollsPerAttempt: Int = 10,
        pollIntervalMs: Long = 120L,
        issueStop: (attempt: Int) -> Unit,
        isDownstreamActive: () -> Boolean,
        onDownstreamStopped: () -> Unit = {},
        isUpstreamStillOnTestTun: () -> Boolean,
        sleepMs: (Long) -> Unit = { runCatching { Thread.sleep(it) } },
    ): Boolean {
        var clearedPreferTest = false
        for (attempt in 1..maxAttempts.coerceAtLeast(1)) {
            if (attempt == 1 || isDownstreamActive()) {
                issueStop(attempt)
            }
            for (poll in 0 until pollsPerAttempt.coerceAtLeast(1)) {
                val downstreamActive = isDownstreamActive()
                if (!downstreamActive && !clearedPreferTest) {
                    clearedPreferTest = true
                    onDownstreamStopped()
                }
                if (!downstreamActive && !isUpstreamStillOnTestTun()) {
                    return true
                }
                if (poll + 1 < pollsPerAttempt) {
                    sleepMs(pollIntervalMs)
                }
            }
        }
        return !isDownstreamActive() && !isUpstreamStillOnTestTun()
    }
}
