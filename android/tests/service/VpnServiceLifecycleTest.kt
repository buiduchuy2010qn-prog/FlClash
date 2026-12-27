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
    fun `always on vpn intent stops cleanly without orphan placeholder while ProxyService is active`() {
        val plan = resolveVpnStartCommand(
            hasIntent = true,
            action = android.net.VpnService.SERVICE_INTERFACE,
            isActive = false,
            proxyActive = true,
        )

        assertTrue(plan.promotePlaceholder)
        assertFalse(plan.notifyStartRequested)
        assertTrue(plan.stopSelf)
        assertEquals(Service.START_NOT_STICKY, plan.startMode)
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

    @Test
    fun `stable link signature ignores IPv6 temporary privacy rotation and link-local changes while detecting real IP changes`() {
        val ipv4 = AssignedAddress(InetAddress.getByName("10.120.4.8"), 24, temporary = false)
        val ipv4Changed = AssignedAddress(InetAddress.getByName("10.120.4.9"), 24, temporary = false)
        val tempV6A = AssignedAddress(InetAddress.getByName("2001:db8:1::aaaa"), 64, temporary = true)
        val tempV6B = AssignedAddress(InetAddress.getByName("2001:db8:1::bbbb"), 64, temporary = true)
        val tempV6PrefixMoved = AssignedAddress(InetAddress.getByName("2001:db8:2::aaaa"), 64, temporary = true)
        val stableV6A = AssignedAddress(InetAddress.getByName("2001:db8:1::10"), 64, temporary = false)
        val stableV6B = AssignedAddress(InetAddress.getByName("2001:db8:1::20"), 64, temporary = false)
        val linkLocal = AssignedAddress(InetAddress.getByName("fe80::1"), 64, temporary = false)
        val loopback = AssignedAddress(InetAddress.getByName("127.0.0.1"), 8, temporary = false)

        val base = buildStableLinkSignature("rmnet_data0", listOf(ipv4, tempV6A, linkLocal))
        val rotatedTemp = buildStableLinkSignature("rmnet_data0", listOf(ipv4, tempV6B, loopback))
        assertEquals(base, rotatedTemp)

        assertTrue(base != buildStableLinkSignature("rmnet_data0", listOf(ipv4Changed, tempV6A)))
        assertTrue(base != buildStableLinkSignature("rmnet_data0", listOf(ipv4, tempV6PrefixMoved)))
        assertTrue(base != buildStableLinkSignature("rmnet_data1", listOf(ipv4, tempV6A)))
        assertTrue(
            buildStableLinkSignature("rmnet_data0", listOf(ipv4, stableV6A)) !=
                buildStableLinkSignature("rmnet_data0", listOf(ipv4, stableV6B)),
        )
    }

    @Test
    fun `same network link change soft refreshes purely additive addresses and hard resets address loss or interface swap`() {
        val v4 = setOf("10.120.4.8/32")
        val v4AndV6 = setOf("10.120.4.8/32", "2402:800:1234::/64")
        val v4Changed = setOf("10.120.9.15/32")
        val v4AndMovedV6 = setOf("10.120.4.8/32", "2402:800:5678::/64")

        assertEquals(
            SameNetworkLinkChange.NONE,
            classifySameNetworkLinkChange("", emptySet(), "rmnet_data0", v4),
        )
        assertEquals(
            SameNetworkLinkChange.NONE,
            classifySameNetworkLinkChange("rmnet_data0", v4, "rmnet_data0", v4),
        )
        assertEquals(
            SameNetworkLinkChange.SOFT_REFRESH,
            classifySameNetworkLinkChange("rmnet_data0", v4, "rmnet_data0", v4AndV6),
        )
        assertEquals(
            SameNetworkLinkChange.HARD_RESET,
            classifySameNetworkLinkChange("rmnet_data0", v4, "rmnet_data0", v4Changed),
        )
        assertEquals(
            SameNetworkLinkChange.HARD_RESET,
            classifySameNetworkLinkChange("rmnet_data0", v4AndV6, "rmnet_data0", v4AndMovedV6),
        )
        assertEquals(
            SameNetworkLinkChange.HARD_RESET,
            classifySameNetworkLinkChange("rmnet_data0", v4, "rmnet_data1", v4),
        )
    }

    @Test
    fun `ignored test transport rejects TRANSPORT_TEST networks`() {
        assertTrue(isIgnoredTestTransport(hasTestTransport = true))
        assertFalse(isIgnoredTestTransport(hasTestTransport = false))
    }

    @Test
    fun `hotspot hold health allows unvalidated cellular but rejects unvalidated or losing wifi`() {
        assertTrue(
            isNetworkHealthyForHotspotHold(
                isCellular = true,
                validated = false,
                captivePortal = false,
                notSuspended = true,
                blocked = false,
                losing = false,
            ),
        )
        assertFalse(
            isNetworkHealthyForHotspotHold(
                isCellular = true,
                validated = true,
                captivePortal = false,
                notSuspended = false,
                blocked = false,
                losing = false,
            ),
        )
        assertFalse(
            isNetworkHealthyForHotspotHold(
                isCellular = false,
                validated = false,
                captivePortal = false,
                notSuspended = true,
                blocked = false,
                losing = false,
            ),
        )
        assertFalse(
            isNetworkHealthyForHotspotHold(
                isCellular = false,
                validated = true,
                captivePortal = true,
                notSuspended = true,
                blocked = false,
                losing = false,
            ),
        )
        assertTrue(
            isNetworkHealthyForHotspotHold(
                isCellular = false,
                validated = true,
                captivePortal = false,
                notSuspended = true,
                blocked = false,
                losing = false,
            ),
        )
    }

    @Test
    fun `hotspot switch hysteresis absorbs brief flaps while switching immediately on outage or sustained change`() {
        val hysteresis = HotspotSwitchHysteresis<String>(settleWindowMs = 1_500L)

        assertEquals(
            0L,
            hysteresis.evaluateDelayMs(
                hotspotActive = false,
                current = "4g",
                currentHealthy = true,
                candidate = "wifi",
                nowElapsedMs = 1_000L,
            ),
        )

        assertEquals(
            1_500L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "4g",
                currentHealthy = true,
                candidate = "wifi",
                nowElapsedMs = 2_000L,
            ),
        )
        assertEquals(
            900L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "4g",
                currentHealthy = true,
                candidate = "wifi",
                nowElapsedMs = 2_600L,
            ),
        )
        assertEquals(
            0L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "4g",
                currentHealthy = true,
                candidate = "4g",
                nowElapsedMs = 2_800L,
            ),
        )

        assertEquals(
            1_500L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "4g",
                currentHealthy = true,
                candidate = "wifi",
                nowElapsedMs = 3_000L,
            ),
        )
        assertEquals(
            0L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "4g",
                currentHealthy = true,
                candidate = "wifi",
                nowElapsedMs = 4_500L,
            ),
        )

        assertEquals(
            1_500L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "wifi",
                currentHealthy = true,
                candidate = "4g",
                nowElapsedMs = 5_000L,
            ),
        )
        assertEquals(
            0L,
            hysteresis.evaluateDelayMs(
                hotspotActive = true,
                current = "wifi",
                currentHealthy = false,
                candidate = "4g",
                nowElapsedMs = 5_100L,
            ),
        )
    }

    @Test
    fun `lockdown standby keeps active tun intact switches to direct and restores prior mode on exit or stop`() {
        val controller = VpnStandbyController()
        val modes = mutableListOf<String>()
        var stoppedTun = false
        var detachedNetworks = false
        var establishedZeroRoute = false

        assertTrue(
            controller.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { "global" },
                setMode = {
                    modes += it
                    true
                },
                detachUnderlyingNetworks = { detachedNetworks = true },
                stopTun = { stoppedTun = true },
                establishZeroRoute = {
                    establishedZeroRoute = true
                    true
                },
            ),
        )
        assertTrue(controller.isInStandby)
        assertEquals(StandbyKind.LOCKDOWN_DIRECT, controller.kind)
        assertEquals("global", controller.preStandbyMode)
        assertEquals(listOf("direct"), modes)
        assertFalse(detachedNetworks)
        assertFalse(stoppedTun)
        assertFalse(establishedZeroRoute)

        assertEquals(
            StandbyExitResult.RESUMED_IN_PLACE,
            controller.exit(
                isRunActive = true,
                setMode = {
                    modes += it
                    true
                },
            ),
        )
        assertFalse(controller.isInStandby)
        assertEquals(StandbyKind.NONE, controller.kind)
        assertEquals(listOf("direct", "global"), modes)

        // When current mode is unavailable, default restore mode is "rule" and clear() restores on stop.
        modes.clear()
        assertTrue(
            controller.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { null },
                setMode = {
                    modes += it
                    true
                },
                detachUnderlyingNetworks = {},
                stopTun = {},
                establishZeroRoute = { true },
            ),
        )
        var closedFd = false
        controller.clear(
            restoreMode = true,
            setMode = {
                modes += it
                true
            },
            closeStandbyFd = { closedFd = true },
        )
        assertFalse(controller.isInStandby)
        assertTrue(closedFd)
        assertEquals(listOf("direct", "rule"), modes)

        // If config.patch fails, lockdown standby does not claim to be active.
        assertFalse(
            controller.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { "rule" },
                setMode = { false },
                detachUnderlyingNetworks = {},
                stopTun = {},
                establishZeroRoute = { true },
            ),
        )
        assertFalse(controller.isInStandby)

        // If restoring mode fails transiently during exit(), preserve preStandbyMode so the
        // subsequent fallback restart clear(restoreMode = true) retries restoring it.
        modes.clear()
        assertTrue(
            controller.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { "global" },
                setMode = {
                    modes += it
                    true
                },
                detachUnderlyingNetworks = {},
                stopTun = {},
                establishZeroRoute = { true },
            ),
        )
        assertEquals(
            StandbyExitResult.NEEDS_TUN_RESTART,
            controller.exit(isRunActive = true, setMode = { false }),
        )
        assertTrue(controller.isInStandby)
        assertEquals("global", controller.preStandbyMode)
        controller.clear(
            restoreMode = true,
            setMode = {
                modes += it
                true
            },
            closeStandbyFd = {},
        )
        assertFalse(controller.isInStandby)
        assertEquals(listOf("direct", "global"), modes)
    }

    @Test
    fun `non-lockdown zero-route standby stops core tun strictly before establishing standby fd`() {
        val controller = VpnStandbyController()
        val events = mutableListOf<String>()

        assertTrue(
            controller.enter(
                isRunActive = true,
                isLockdown = false,
                readCurrentMode = { "rule" },
                setMode = {
                    events += "setMode:$it"
                    true
                },
                detachUnderlyingNetworks = { events += "detach" },
                stopTun = { events += "stopTun" },
                establishZeroRoute = {
                    events += "establish"
                    true
                },
            ),
        )
        assertEquals(listOf("detach", "stopTun", "establish"), events)
        assertTrue(controller.isInStandby)
        assertEquals(StandbyKind.ZERO_ROUTE, controller.kind)
        assertEquals(
            StandbyExitResult.NEEDS_TUN_RESTART,
            controller.exit(isRunActive = true, setMode = { true }),
        )

        var modePatchedOnClear = false
        var fdClosed = false
        controller.clear(
            restoreMode = true,
            setMode = {
                modePatchedOnClear = true
                true
            },
            closeStandbyFd = { fdClosed = true },
        )
        assertFalse(controller.isInStandby)
        assertFalse(modePatchedOnClear)
        assertTrue(fdClosed)

        // Failed establish leaves controller inactive and notifies failure hook so caller cleans up dead TUN.
        var zeroRouteFailedCalled = false
        var pausedTunCalled = false
        assertFalse(
            controller.enter(
                isRunActive = true,
                isLockdown = false,
                readCurrentMode = { "rule" },
                setMode = { true },
                detachUnderlyingNetworks = {},
                stopTun = { pausedTunCalled = true },
                establishZeroRoute = { false },
                onZeroRouteFailed = { zeroRouteFailedCalled = true },
            ),
        )
        assertTrue(pausedTunCalled)
        assertTrue(zeroRouteFailedCalled)
        assertFalse(controller.isInStandby)
    }

    @Test
    fun `lockdown standby announces active before setMode and waits for async restore before clearing`() {
        val controller = VpnStandbyController()
        val events = mutableListOf<String>()

        assertTrue(
            controller.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { "global" },
                setMode = { mode ->
                    assertTrue("isInStandby must be true during setMode(direct)", controller.isInStandby)
                    events += "setMode:$mode"
                    true
                },
                detachUnderlyingNetworks = {},
                stopTun = {},
                establishZeroRoute = { true },
                onStandbyChanged = { active -> events += "standby:$active" },
            ),
        )
        assertEquals(listOf("standby:true", "setMode:direct"), events)

        // Failed setMode(direct) reverts enteringLockdown and announces standby:false.
        val failedController = VpnStandbyController()
        val failedEvents = mutableListOf<String>()
        assertFalse(
            failedController.enter(
                isRunActive = true,
                isLockdown = true,
                readCurrentMode = { "rule" },
                setMode = {
                    failedEvents += "setMode:direct"
                    false
                },
                detachUnderlyingNetworks = {},
                stopTun = {},
                establishZeroRoute = { true },
                onStandbyChanged = { active -> failedEvents += "standby:$active" },
            ),
        )
        assertFalse(failedController.isInStandby)
        assertEquals(listOf("standby:true", "setMode:direct", "standby:false"), failedEvents)

        // Async restore keeps isInStandby true until restore finishes, then announces standby:false.
        events.clear()
        var pendingRestore: (() -> Unit)? = null
        controller.clear(
            restoreMode = true,
            setMode = { mode ->
                events += "restore:$mode"
                true
            },
            closeStandbyFd = { events += "closeFd" },
            asyncModeRestore = true,
            launchAsyncRestore = { block -> pendingRestore = block },
            onStandbyChanged = { active -> events += "standby:$active" },
        )
        assertTrue(controller.isInStandby)
        assertTrue(controller.isAsyncRestoreInFlight)
        assertEquals(listOf("closeFd"), events)

        // A second clear while async restore is in flight must not emit standby:false early.
        controller.clear(
            restoreMode = true,
            setMode = { true },
            closeStandbyFd = {},
            onStandbyChanged = { active -> events += "early:$active" },
        )
        assertEquals(listOf("closeFd"), events)

        pendingRestore!!.invoke()
        assertFalse(controller.isInStandby)
        assertFalse(controller.isAsyncRestoreInFlight)
        assertEquals(listOf("closeFd", "restore:global", "standby:false"), events)
    }
}
