package com.follow.clash

internal object RootHotspotScripts {
    const val SENTINEL = "FLCLASH_ROOT_GRANTED"
    const val RULE_PREF = "17900"
    const val DEFAULT_DNS_TARGET = "1.1.1.1"
    const val SHELL_IFACE_PATTERN = "^(ap|ap_br_[a-zA-Z0-9_]+|swlan|softap|wlan|rndis|ncm|usb)[0-9]*$"

    val CANDIDATE_IFACE_REGEX = Regex(SHELL_IFACE_PATTERN)
    val MAC_REGEX = Regex("^[0-9a-f]{2}(:[0-9a-f]{2}){5}$")
    val IPV4_REGEX = Regex("^(\\d{1,3}\\.){3}\\d{1,3}$")
    val WHITESPACE_REGEX = Regex("\\s+")

    fun sanitizeBlockedMacs(macs: Iterable<String>): List<String> = macs
        .map { it.trim().lowercase() }
        .filter { MAC_REGEX.matches(it) && it != "00:00:00:00:00:00" }
        .distinct()
        .sorted()

    fun buildEnableScript(
        blockedMacs: Iterable<String> = emptyList(),
        dnsTarget: String = DEFAULT_DNS_TARGET,
    ): String {
        val safeDns = if (IPV4_REGEX.matches(dnsTarget.trim())) dnsTarget.trim() else DEFAULT_DNS_TARGET
        val safeMacs = sanitizeBlockedMacs(blockedMacs)
        val blockLines = safeMacs.joinToString("\n") { mac ->
            """          iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}IFACE" -m mac --mac-source "$mac" -j DROP 2>/dev/null || true"""
        }
        val blockSection = if (blockLines.isNotEmpty()) "$blockLines\n" else ""
        return """
        echo $SENTINEL
        sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
        TUN_IF=""
        for _ in 1 2 3; do
          TUN_IF=${'$'}(ip -o link show up | awk -F': ' '{print ${'$'}2}' | cut -d'@' -f1 | grep -E '^(tun|utun)[0-9]+' | head -n1)
          [ -n "${'$'}TUN_IF" ] && break
          sleep 1
        done
        if [ -z "${'$'}TUN_IF" ]; then
          echo FLCLASH_NO_TUN
          exit 2
        fi
        TUN_TABLE=${'$'}(ip route show table all | awk -v dev="${'$'}TUN_IF" '{m=0; t=""; for(i=1;i<NF;i++){if(${'$'}i=="dev" && ${'$'}(i+1)==dev) m=1; if(${'$'}i=="table") t=${'$'}(i+1)} if(m && t!="" && t!="local" && t!="main"){if(${'$'}1=="default"){print t; found=1; exit} if(fb=="") fb=t}} END{if(!found && fb!="") print fb}')
        if [ -z "${'$'}TUN_TABLE" ]; then
          TUN_TABLE=${'$'}(ip rule show | awk -v dev="${'$'}TUN_IF" '{o=0; l=""; for(i=1;i<NF;i++){if(${'$'}i=="oif" && ${'$'}(i+1)==dev) o=1; if(${'$'}i=="lookup") l=${'$'}(i+1)} if(o && l!="" && l!="local" && l!="main"){print l; found=1; exit} if(!o && l==dev && fb=="") fb=l} END{if(!found && fb!="") print fb}')
        fi
        UPSTREAM_IFACES=" ${'$'}(ip -4 route show table all 2>/dev/null | awk '/^default / && / via / {for(i=1;i<=NF;i++) if(${'$'}i=="dev") print ${'$'}(i+1)}' | tr '\n' ' ') "
        iptables -t nat -N FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_NAT
        iptables -t nat -N FLCLASH_HOTSPOT_DNS 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_DNS
        iptables -N FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -F FLCLASH_HOTSPOT_FWD
        iptables -t mangle -N FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        iptables -t mangle -F FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        ip6tables -N FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        ip6tables -F FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        iptables -t nat -C POSTROUTING -j FLCLASH_HOTSPOT_NAT 2>/dev/null || iptables -t nat -I POSTROUTING 1 -j FLCLASH_HOTSPOT_NAT
        iptables -t nat -C PREROUTING -j FLCLASH_HOTSPOT_DNS 2>/dev/null || iptables -t nat -I PREROUTING 1 -j FLCLASH_HOTSPOT_DNS
        iptables -C FORWARD -j FLCLASH_HOTSPOT_FWD 2>/dev/null || iptables -I FORWARD 1 -j FLCLASH_HOTSPOT_FWD
        iptables -t mangle -C FORWARD -j FLCLASH_HOTSPOT_MSS 2>/dev/null || iptables -t mangle -I FORWARD 1 -j FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        ip6tables -C FORWARD -j FLCLASH_HOTSPOT_FWD6 2>/dev/null || ip6tables -I FORWARD 1 -j FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        iptables -t nat -A FLCLASH_HOTSPOT_NAT -o "${'$'}TUN_IF" -j MASQUERADE
        iptables -t mangle -A FLCLASH_HOTSPOT_MSS -o "${'$'}TUN_IF" -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true
        iptables -t mangle -A FLCLASH_HOTSPOT_MSS -i "${'$'}TUN_IF" -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu 2>/dev/null || true
        while ip rule del pref $RULE_PREF 2>/dev/null; do :; done
        APPLIED_COUNT=0
        for _ in 1 2 3; do
          UPSTREAM_IFACES=" ${'$'}(ip -4 route show table all 2>/dev/null | awk '/^default / && / via / {for(i=1;i<=NF;i++) if(${'$'}i=="dev") print ${'$'}(i+1)}' | tr '\n' ' ') "
          for IFACE in ${'$'}(ip -o -4 addr show up scope global | awk '{print ${'$'}2}' | cut -d'@' -f1 | grep -E '$SHELL_IFACE_PATTERN' | sort -u); do
            [ "${'$'}IFACE" = "${'$'}TUN_IF" ] && continue
            case "${'$'}UPSTREAM_IFACES" in
              *" ${'$'}IFACE "*) continue ;;
            esac
            APPLIED_COUNT=${'$'}((APPLIED_COUNT + 1))
            iptables -t nat -A FLCLASH_HOTSPOT_DNS -i "${'$'}IFACE" -p udp --dport 53 -j DNAT --to-destination $safeDns:53
            iptables -t nat -A FLCLASH_HOTSPOT_DNS -i "${'$'}IFACE" -p tcp --dport 53 -j DNAT --to-destination $safeDns:53
${blockSection}          iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}IFACE" -o "${'$'}TUN_IF" -j ACCEPT
            iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}TUN_IF" -o "${'$'}IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT
            iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}IFACE" ! -o "${'$'}TUN_IF" -j REJECT --reject-with icmp-net-unreachable 2>/dev/null || iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}IFACE" ! -o "${'$'}TUN_IF" -j DROP
            ip6tables -A FLCLASH_HOTSPOT_FWD6 -i "${'$'}IFACE" ! -o "${'$'}TUN_IF" -j DROP 2>/dev/null || true
            if [ -n "${'$'}TUN_TABLE" ]; then
              ip rule add iif "${'$'}IFACE" lookup "${'$'}TUN_TABLE" pref $RULE_PREF 2>/dev/null || true
            fi
          done
          [ "${'$'}APPLIED_COUNT" -gt 0 ] && break
          sleep 1
        done
        if [ "${'$'}APPLIED_COUNT" -eq 0 ]; then
          echo FLCLASH_NO_HOTSPOT_IFACE
          exit 3
        fi
        ip route flush cache 2>/dev/null || true
        echo FLCLASH_HOTSPOT_OK
        """.trimIndent()
    }

    fun buildDisableScript(): String = """
        echo $SENTINEL
        while ip rule del pref $RULE_PREF 2>/dev/null; do :; done
        iptables -t nat -D PREROUTING -j FLCLASH_HOTSPOT_DNS 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_DNS 2>/dev/null || true
        iptables -t nat -X FLCLASH_HOTSPOT_DNS 2>/dev/null || true
        iptables -t nat -D POSTROUTING -j FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -X FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -D FORWARD -j FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -F FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -X FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -t mangle -D FORWARD -j FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        iptables -t mangle -F FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        iptables -t mangle -X FLCLASH_HOTSPOT_MSS 2>/dev/null || true
        ip6tables -D FORWARD -j FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        ip6tables -F FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        ip6tables -X FLCLASH_HOTSPOT_FWD6 2>/dev/null || true
        ip route flush cache 2>/dev/null || true
        echo FLCLASH_HOTSPOT_OK
    """.trimIndent()

    fun buildReadClientsScript(): String = """
        echo ===UPSTREAM===
        ip -4 route show table all 2>/dev/null | awk '/^default / && / via / {for(i=1;i<=NF;i++) if(${'$'}i=="dev") print ${'$'}(i+1)}'
        echo ===NEIGH===
        for IFACE in ${'$'}(ip -o -4 addr show up scope global 2>/dev/null | awk '{print ${'$'}2}' | cut -d'@' -f1 | grep -E '$SHELL_IFACE_PATTERN' | sort -u); do
          ip -4 neigh show dev "${'$'}IFACE" 2>/dev/null | awk -v iface="${'$'}IFACE" '{print iface, ${'$'}0}'
        done
        echo ===LEASES===
        cat /data/misc/apexdata/com.android.tethering/misc/bluedroid/dnsmasq.leases /data/misc/dhcp/dnsmasq.leases /data/misc/net/dnsmasq.leases 2>/dev/null || true
    """.trimIndent()

    fun parseRootClientsOutput(rawOutput: String): List<Map<String, String>> {
        var section = ""
        val upstreamIfaces = linkedSetOf<String>()
        val leaseHostByMac = linkedMapOf<String, String>()
        val leaseHostByIp = linkedMapOf<String, String>()
        val neighRows = mutableListOf<Triple<String, String, Boolean>>()

        for (rawLine in rawOutput.lineSequence()) {
            val line = rawLine.trim()
            if (line.isEmpty()) continue
            when (line) {
                "===UPSTREAM===" -> {
                    section = "upstream"
                    continue
                }
                "===NEIGH===" -> {
                    section = "neigh"
                    continue
                }
                "===LEASES===" -> {
                    section = "leases"
                    continue
                }
            }
            when (section) {
                "upstream" -> upstreamIfaces += line
                "leases" -> {
                    val parts = line.split(WHITESPACE_REGEX)
                    if (parts.size >= 4) {
                        val mac = parts[1].lowercase()
                        val ip = parts[2]
                        val host = parts[3].takeIf { it.isNotEmpty() && it != "*" }.orEmpty()
                        if (host.isNotEmpty()) {
                            if (MAC_REGEX.matches(mac)) leaseHostByMac[mac] = host
                            if (IPV4_REGEX.matches(ip)) leaseHostByIp[ip] = host
                        }
                    }
                }
                "neigh" -> {
                    val parts = line.split(WHITESPACE_REGEX)
                    if (parts.size < 4) continue
                    val iface = parts[0]
                    if (!CANDIDATE_IFACE_REGEX.matches(iface) || iface in upstreamIfaces) continue
                    val ip = parts[1]
                    if (!IPV4_REGEX.matches(ip) || isGatewayOrBroadcastIp(ip)) continue
                    val lladdrIdx = parts.indexOf("lladdr")
                    if (lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) continue
                    val mac = parts[lladdrIdx + 1].lowercase()
                    if (!MAC_REGEX.matches(mac) || mac == "00:00:00:00:00:00") continue
                    val state = parts.last().uppercase()
                    if (state == "FAILED" || state == "INCOMPLETE" || state == "NONE") continue
                    neighRows += Triple(ip, mac, state == "REACHABLE")
                }
            }
        }

        val byMac = linkedMapOf<String, Pair<Map<String, String>, Boolean>>()
        for ((ip, mac, reachable) in neighRows) {
            val host = leaseHostByMac[mac] ?: leaseHostByIp[ip] ?: ""
            val existing = byMac[mac]
            if (existing == null || (!existing.second && reachable)) {
                byMac[mac] = mapOf("ip" to ip, "mac" to mac, "hostname" to host) to reachable
            }
        }
        return byMac.values.map { it.first }
    }

    private fun isGatewayOrBroadcastIp(ip: String): Boolean {
        val lastOctet = ip.substringAfterLast('.').toIntOrNull() ?: return true
        return lastOctet == 0 || lastOctet == 1 || lastOctet == 255
    }
}
