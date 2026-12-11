package com.follow.clash.service

import android.app.Service
import java.net.InetAddress
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class VpnServiceLifecycleTest {
    @Test
    fun `null intent sticky restart stops itself and never requests vpn start`() {
        val plan = resolveVpnStartCommand(
            hasIntent = false,
            action = null,
            isActive = false,
        )

        assertTrue(plan.promotePlaceholder)
        assertFalse(plan.notifyStartRequested)
        assertTrue(plan.stopSelf)
        assertEquals(Service.START_NOT_STICKY, plan.startMode)
    }

    @Test
    fun `null intent while active never requests vpn start or replaces notification`() {
        val plan = resolveVpnStartCommand(
            hasIntent = false,
            action = null,
            isActive = true,
        )

        assertFalse(plan.promotePlaceholder)
        assertFalse(plan.notifyStartRequested)
        assertFalse(plan.stopSelf)
        assertEquals(Service.START_NOT_STICKY, plan.startMode)
    }

    @Test
    fun `internal start skips placeholder when service notification is already active`() {
        val inactive = resolveVpnStartCommand(
            hasIntent = true,
            action = ManagedService.ACTION_INTERNAL_START,
            isActive = false,
        )
        assertTrue(inactive.promotePlaceholder)
        assertFalse(inactive.notifyStartRequested)
        assertFalse(inactive.stopSelf)
        assertEquals(Service.START_NOT_STICKY, inactive.startMode)

        val active = resolveVpnStartCommand(
            hasIntent = true,
            action = ManagedService.ACTION_INTERNAL_START,
            isActive = true,
        )
        assertFalse(active.promotePlaceholder)
        assertFalse(active.notifyStartRequested)
        assertFalse(active.stopSelf)
        assertEquals(Service.START_NOT_STICKY, active.startMode)
    }

    @Test
    fun `always on vpn intent requests start and stays non-sticky`() {
        val plan = resolveVpnStartCommand(
            hasIntent = true,
            action = android.net.VpnService.SERVICE_INTERFACE,
            isActive = false,
        )

        assertTrue(plan.promotePlaceholder)
        assertTrue(plan.notifyStartRequested)
        assertFalse(plan.stopSelf)
        assertEquals(Service.START_NOT_STICKY, plan.startMode)
    }

    @Test
    fun `tunDns forces catch-all hijack on IPv4-only, explicit hijack, or unvalidated 0d cellular`() {
        assertEquals(
            listOf("0.0.0.0"),
            resolveTunDns(dnsHijacking = false, ipv6 = false, unvalidatedCellular = false),
        )
        assertEquals(
            listOf("0.0.0.0", "::"),
            resolveTunDns(dnsHijacking = false, ipv6 = true, unvalidatedCellular = true),
        )
        assertEquals(
            listOf("0.0.0.0", "::"),
            resolveTunDns(dnsHijacking = true, ipv6 = true, unvalidatedCellular = false),
        )
        assertEquals(
            listOf("198.18.0.2", "fdfe:dcba:9876::2"),
            resolveTunDns(dnsHijacking = false, ipv6 = true, unvalidatedCellular = false),
        )
    }

    @Test
    fun `allowBypass is refused on IPv4-only or unvalidated 0d cellular`() {
        assertFalse(shouldAllowBypass(allowBypass = true, ipv6 = false, unvalidatedCellular = false))
        assertFalse(shouldAllowBypass(allowBypass = true, ipv6 = true, unvalidatedCellular = true))
        assertFalse(shouldAllowBypass(allowBypass = false, ipv6 = true, unvalidatedCellular = false))
        assertTrue(shouldAllowBypass(allowBypass = true, ipv6 = true, unvalidatedCellular = false))
    }

    @Test
    fun `network priority penalty lets unvalidated 0d cellular beat broken or captive Wi-Fi`() {
        val unvalidated4g = 4 + computeNetworkPriorityPenalty(
            isCellular = true,
            validated = false,
            captivePortal = true, // ignored on cellular
            notSuspended = true,
            blocked = false,
            losing = false,
        )
        val unvalidatedWifi = 0 + computeNetworkPriorityPenalty(
            isCellular = false,
            validated = false,
            captivePortal = false,
            notSuspended = true,
            blocked = false,
            losing = false,
        )
        val losingWifi = 0 + computeNetworkPriorityPenalty(
            isCellular = false,
            validated = true,
            captivePortal = false,
            notSuspended = true,
            blocked = false,
            losing = true,
        )
        val validatedWifi = 0 + computeNetworkPriorityPenalty(
            isCellular = false,
            validated = true,
            captivePortal = false,
            notSuspended = true,
            blocked = false,
            losing = false,
        )

        assertEquals(16, unvalidated4g)
        assertEquals(50, unvalidatedWifi)
        assertEquals(25, losingWifi)
        assertEquals(0, validatedWifi)
        assertTrue(unvalidated4g < unvalidatedWifi)
        assertTrue(unvalidated4g < losingWifi)
        assertTrue(validatedWifi < unvalidated4g)
    }

    @Test
    fun `dns addresses sort IPv4 before IPv6 while preserving relative order`() {
        val v6a = InetAddress.getByName("2001:4860:4860::8888")
        val v4a = InetAddress.getByName("8.8.8.8")
        val v6b = InetAddress.getByName("2606:4700:4700::1111")
        val v4b = InetAddress.getByName("1.1.1.1")

        assertEquals(
            listOf(v4a, v4b, v6a, v6b),
            sortDnsAddressesIpv4First(listOf(v6a, v4a, v6b, v4b)),
        )
    }
}
