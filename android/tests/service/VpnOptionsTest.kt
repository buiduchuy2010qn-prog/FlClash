package com.follow.clash.service.models

import com.follow.clash.common.AccessControlMode
import com.follow.clash.service.shouldAllowMainTunQuic
import java.net.Inet4Address
import java.net.Inet6Address
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

private fun optionsWithRoutes(routeAddress: List<String>) = VpnOptions(
    enable = true,
    port = 7890,
    ipv6 = true,
    dnsHijacking = false,
    accessControlProps = AccessControlProps(
        enable = false,
        mode = AccessControlMode.ACCEPT_SELECTED,
        acceptList = emptyList(),
        rejectList = emptyList(),
    ),
    allowBypass = false,
    systemProxy = true,
    bypassDomain = emptyList(),
    routeAddress = routeAddress,
)

class ToCIDRTest {
    @Test
    fun `parses an IPv4 network`() {
        val cidr = "192.168.1.0/24".toCIDR()

        assertTrue(cidr.address is Inet4Address)
        assertEquals("192.168.1.0", cidr.address.hostAddress)
        assertEquals(24, cidr.prefixLength)
    }

    @Test
    fun `parses an IPv6 network`() {
        val cidr = "fd00::/8".toCIDR()

        assertTrue(cidr.address is Inet6Address)
        assertEquals(8, cidr.prefixLength)
    }

    @Test
    fun `accepts the boundary prefix lengths`() {
        assertEquals(0, "0.0.0.0/0".toCIDR().prefixLength)
        assertEquals(32, "10.0.0.1/32".toCIDR().prefixLength)
        assertEquals(0, "::/0".toCIDR().prefixLength)
        assertEquals(128, "fd00::1/128".toCIDR().prefixLength)
    }

    @Test
    fun `rejects an address without a prefix`() {
        val error = assertThrows(IllegalArgumentException::class.java) {
            "192.168.1.0".toCIDR()
        }
        assertTrue(error.message!!.contains("Invalid CIDR format"))
    }

    @Test
    fun `rejects an address with too many segments`() {
        assertThrows(IllegalArgumentException::class.java) {
            "192.168.1.0/24/8".toCIDR()
        }
    }

    @Test
    fun `rejects a non-numeric prefix`() {
        val error = assertThrows(IllegalArgumentException::class.java) {
            "192.168.1.0/abc".toCIDR()
        }
        assertTrue(error.message!!.contains("Invalid prefix length"))
    }

    @Test
    fun `rejects an IPv4 prefix above 32`() {
        assertThrows(IllegalArgumentException::class.java) {
            "192.168.1.0/33".toCIDR()
        }
    }

    @Test
    fun `rejects an IPv6 prefix above 128`() {
        assertThrows(IllegalArgumentException::class.java) {
            "fd00::/129".toCIDR()
        }
    }

    @Test
    fun `rejects a negative prefix`() {
        assertThrows(IllegalArgumentException::class.java) {
            "192.168.1.0/-1".toCIDR()
        }
    }
}

class RouteAddressTest {
    @Test
    fun `splits a mixed route list by address family`() {
        val options = optionsWithRoutes(
            listOf("192.168.1.0/24", "fd00::/8", "10.0.0.0/8", "2000::/3"),
        )

        val ipv4 = options.getIpv4RouteAddress()
        val ipv6 = options.getIpv6RouteAddress()

        assertEquals(2, ipv4.size)
        assertEquals(2, ipv6.size)
        assertTrue(ipv4.all { it.address is Inet4Address })
        assertTrue(ipv6.all { it.address is Inet6Address })
    }

    @Test
    fun `returns empty lists for an empty route list`() {
        val options = optionsWithRoutes(emptyList())

        assertTrue(options.getIpv4RouteAddress().isEmpty())
        assertTrue(options.getIpv6RouteAddress().isEmpty())
    }

    @Test
    fun `preserves the configured order within a family`() {
        val options = optionsWithRoutes(
            listOf("10.0.0.0/8", "fd00::/8", "192.168.0.0/16"),
        )

        assertEquals(
            listOf(8, 16),
            options.getIpv4RouteAddress().map { it.prefixLength },
        )
    }

    @Test
    fun `propagates a malformed entry instead of silently dropping it`() {
        val options = optionsWithRoutes(listOf("192.168.1.0/24", "not-a-cidr"))

        assertThrows(IllegalArgumentException::class.java) {
            options.getIpv4RouteAddress()
        }
    }
}

class TunOptionsTest {
    @Test
    fun `an unset mtu falls back to the 4G-safe 1500 default`() {
        assertEquals(1500, optionsWithRoutes(emptyList()).tunMtu)
        assertEquals(1400, optionsWithRoutes(emptyList()).copy(mtu = 1400).tunMtu)
        assertEquals(1280, optionsWithRoutes(emptyList()).copy(mtu = 500).tunMtu)
        assertEquals(65535, optionsWithRoutes(emptyList()).copy(mtu = 90000).tunMtu)
    }

    @Test
    fun `main tun blocks quic by default and on 4G preset unless speed boost is active alone`() {
        assertFalse(shouldAllowMainTunQuic(optimize4gPreset = false, speedBoostPreset = false))
        assertFalse(shouldAllowMainTunQuic(optimize4gPreset = true, speedBoostPreset = false))
        assertFalse(shouldAllowMainTunQuic(optimize4gPreset = true, speedBoostPreset = true))
        assertTrue(shouldAllowMainTunQuic(optimize4gPreset = false, speedBoostPreset = true))
        assertEquals(null, optionsWithRoutes(emptyList()).allowQuic)
        assertEquals(true, optionsWithRoutes(emptyList()).copy(allowQuic = true).allowQuic)
        assertEquals(false, optionsWithRoutes(emptyList()).copy(allowQuic = false).allowQuic)
    }

    @Test
    fun `configureTun honors custom addresses and preserves unvalidated cellular dns`() {
        val addresses = mutableListOf<Pair<String, Int>>()
        val routes = mutableListOf<Pair<String, Int>>()
        val dnsServers = mutableListOf<String>()
        val options = optionsWithRoutes(listOf("10.0.0.0/8")).copy(
            inet4Address = "172.19.0.1/30",
            inet6Address = "fdfe:1234::1/126",
        )
        val tun = options.configureTun(
            addAddress = { ip, prefix -> addresses += ip.hostAddress!! to prefix },
            addRoute = { ip, prefix -> routes += ip.hostAddress!! to prefix },
            addDns = { dnsServers += it },
            onIpv6Failure = { throw AssertionError("unexpected IPv6 failure", it) },
            unvalidatedCellular = false,
        )
        val expectedV6Dns = java.net.InetAddress.getByName("fdfe:1234::2").hostAddress!!
        assertEquals(listOf("172.19.0.1/30", "fdfe:1234::1/126"), tun.address)
        assertEquals(listOf("172.19.0.2", expectedV6Dns), tun.dns)
        assertTrue(routes.contains("172.19.0.2" to 32))
        assertTrue(routes.contains(expectedV6Dns to 128))
        assertEquals(listOf("172.19.0.2", expectedV6Dns), dnsServers)

        val cellular = options.configureTun(
            addAddress = { _, _ -> },
            addRoute = { _, _ -> },
            addDns = {},
            onIpv6Failure = {},
            unvalidatedCellular = true,
        )
        assertEquals(listOf("0.0.0.0", "::"), cellular.dns)
    }
}
