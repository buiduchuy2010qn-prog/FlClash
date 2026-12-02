package com.follow.clash.service

import android.app.Service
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
}
