package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutoVpnControllerTest {
    @Test
    fun isUsableValidatedWifiRequiresValidatedNonCaptiveNonSuspended() {
        assertTrue(isUsableValidatedWifi(validated = true, captivePortal = false, notSuspended = true))
        assertFalse(isUsableValidatedWifi(validated = false, captivePortal = false, notSuspended = true))
        assertFalse(isUsableValidatedWifi(validated = true, captivePortal = true, notSuspended = true))
        assertFalse(isUsableValidatedWifi(validated = true, captivePortal = false, notSuspended = false))
    }

    @Test
    fun captiveOrUnvalidatedWifiDoesNotStopVpnAndAllowsCellularStart() {
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = false,
                hasCellular = true,
                isRunRequested = false,
            ),
        )
        assertEquals(
            AutoVpnAction.NONE,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = false,
                hasCellular = true,
                isRunRequested = true,
            ),
        )
    }

    @Test
    fun validatedCleanWifiStopsRunningVpn() {
        assertEquals(
            AutoVpnAction.STOP,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = true,
            ),
        )
        assertEquals(
            AutoVpnAction.NONE,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = false,
            ),
        )
    }

    @Test
    fun activeHotspotPreventsAutoStopOnValidatedWifi() {
        assertEquals(
            AutoVpnAction.NONE,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = true,
                hotspotActive = true,
            ),
        )
    }

    @Test
    fun trustedWifiSsidsControlAutoStopAndPublicWifiProtection() {
        assertTrue(isSsidTrusted("\"Home_5G\"", setOf("home_5g", "Office")))
        assertFalse(isSsidTrusted("<unknown ssid>", setOf("home_5g")))

        assertEquals(
            AutoVpnAction.STOP,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = true,
                trustedWifiOnly = true,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "home_5g",
                onUntrustedWifi = true,
            ),
        )

        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = false,
                trustedWifiOnly = true,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "Highlands_Free",
                onUntrustedWifi = true,
            ),
        )

        assertEquals(
            AutoVpnAction.NONE,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = true,
                trustedWifiOnly = true,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "<unknown ssid>",
                onUntrustedWifi = true,
            ),
        )
    }
}
