package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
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
    fun normalizeSsidNameAndTrustedWifiControlDecisions() {
        assertEquals("Home_5G", normalizeSsidName("  \"Home_5G\"  "))
        assertNull(normalizeSsidName(""))
        assertNull(normalizeSsidName("<unknown ssid>"))
        assertNull(normalizeSsidName("0x"))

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
                currentWifiSsid = "Cafe_Public",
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

    @Test
    fun resolveAutoVpnBoolSupportsNativeVersionedV1AndLegacyFlutterKeys() {
        val native = mutableMapOf<String, Boolean>()
        val flutter = mutableMapOf<String, Boolean>()

        // Empty falls back to false.
        assertFalse(resolveAutoVpnBool(native::get, flutter::get, AutoVpnController.KEY_ON_CELLULAR))

        // Legacy Flutter key without _v1 suffix.
        flutter["flutter.${AutoVpnController.KEY_ON_CELLULAR}"] = true
        assertTrue(resolveAutoVpnBool(native::get, flutter::get, AutoVpnController.KEY_ON_CELLULAR))

        // Versioned _v1 Flutter key takes precedence over legacy Flutter key.
        flutter["flutter.${AutoVpnController.KEY_TRUSTED_WIFI_ONLY}"] = false
        flutter["flutter.${AutoVpnController.KEY_TRUSTED_WIFI_ONLY}_v1"] = true
        assertTrue(
            resolveAutoVpnBool(native::get, flutter::get, AutoVpnController.KEY_TRUSTED_WIFI_ONLY),
        )

        // Native synced preference takes precedence over both Flutter keys.
        native[AutoVpnController.KEY_TRUSTED_WIFI_ONLY] = false
        assertFalse(
            resolveAutoVpnBool(native::get, flutter::get, AutoVpnController.KEY_TRUSTED_WIFI_ONLY),
        )
    }

    @Test
    fun trustedSsidJsonEncodingRoundTripsAndIgnoresInvalidValues() {
        val encoded = encodeTrustedSsids(listOf(" \"Home_5G\" ", "<unknown ssid>", "Office", "Home_5G", "0x"))
        assertEquals(setOf("Home_5G", "Office"), parseTrustedSsids(encoded))
        assertEquals(emptySet<String>(), parseTrustedSsids(null))
        assertEquals(emptySet<String>(), parseTrustedSsids("{invalid"))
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
    fun blockedBackgroundStartAlertRespectsCooldown() {
        assertTrue(shouldPostAutoVpnBlockedAlert(lastAlertElapsedMs = 0L, nowElapsedMs = 1_000L))
        assertFalse(shouldPostAutoVpnBlockedAlert(lastAlertElapsedMs = 1_000L, nowElapsedMs = 30_000L))
        assertFalse(shouldPostAutoVpnBlockedAlert(lastAlertElapsedMs = 1_000L, nowElapsedMs = 60_999L))
        assertTrue(shouldPostAutoVpnBlockedAlert(lastAlertElapsedMs = 1_000L, nowElapsedMs = 61_000L))
    }

    @Test
    fun zeroRouteStandbyReplacesStopAndResumesOnCellularOrUntrustedWifi() {
        assertEquals(
            AutoVpnAction.STANDBY,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = true,
                isRunRequested = true,
                isStandbyActive = false,
                preferZeroRouteStandby = true,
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
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = false,
                hasCellular = true,
                isRunRequested = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = true,
                trustedWifiOnly = true,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "Cafe_Public",
                onUntrustedWifi = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        // Turning on Hotspot or disabling offWifi while in standby must resume VPN cleanly.
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = true,
                hotspotActive = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = false,
                offWifi = false,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        // Leaving Wi-Fi for 4G while in standby must resume VPN even if onCellular auto-start is off.
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = false,
                offWifi = true,
                hasValidatedWifi = false,
                hasCellular = true,
                isRunRequested = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
        // Transient unknown SSID on trusted-Wi-Fi standby must not flap VPN awake when offWifi stays on.
        assertEquals(
            AutoVpnAction.NONE,
            decideAutoVpnAction(
                onCellular = true,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = true,
                trustedWifiOnly = true,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "<unknown ssid>",
                onUntrustedWifi = true,
                isStandbyActive = true,
                preferZeroRouteStandby = true,
            ),
        )
    }

    @Test
    fun untrustedWifiEvaluatesBeforeOffWifiWhenTrustedWifiOnlyIsFalse() {
        assertEquals(
            AutoVpnAction.START,
            decideAutoVpnAction(
                onCellular = false,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = false,
                trustedWifiOnly = false,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "Cafe_Public",
                onUntrustedWifi = true,
            ),
        )
        assertEquals(
            AutoVpnAction.STOP,
            decideAutoVpnAction(
                onCellular = false,
                offWifi = true,
                hasValidatedWifi = true,
                hasCellular = false,
                isRunRequested = true,
                trustedWifiOnly = false,
                trustedSsids = setOf("Home_5G"),
                currentWifiSsid = "Home_5G",
                onUntrustedWifi = true,
            ),
        )
    }

    @Test
    fun manualCooldownAndProxyConsentAndNonStickyRegisterHelpers() {
        assertEquals(0L, remainingManualCooldownMs(lastManualElapsedMs = 0L, nowElapsedMs = 10_000L))
        assertEquals(30_000L, remainingManualCooldownMs(lastManualElapsedMs = 10_000L, nowElapsedMs = 25_000L))
        assertEquals(0L, remainingManualCooldownMs(lastManualElapsedMs = 10_000L, nowElapsedMs = 55_000L))

        assertFalse(isVpnConsentRequired(vpnEnabled = false, vpnPrepareNeeded = true))
        assertFalse(isVpnConsentRequired(vpnEnabled = true, vpnPrepareNeeded = false))
        assertTrue(isVpnConsentRequired(vpnEnabled = true, vpnPrepareNeeded = true))

        var unregisteredWifi = false
        var loggedFailure: Throwable? = null
        assertFalse(
            registerAutoVpnCallbacksSafely(
                registerWifi = {},
                registerCellular = { throw SecurityException("no callback slots") },
                unregisterWifi = { unregisteredWifi = true },
                onFailure = { loggedFailure = it },
            ),
        )
        assertTrue(unregisteredWifi)
        assertTrue(loggedFailure is SecurityException)

        unregisteredWifi = false
        assertTrue(
            registerAutoVpnCallbacksSafely(
                registerWifi = {},
                registerCellular = {},
                unregisterWifi = { unregisteredWifi = true },
            ),
        )
        assertFalse(unregisteredWifi)
    }
}
