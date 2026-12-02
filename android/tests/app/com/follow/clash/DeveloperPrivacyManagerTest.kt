package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DeveloperPrivacyManagerTest {

    @Test
    fun computeExposedCountTalliesActiveFlags() {
        assertEquals(0, DeveloperPrivacyManager.computeExposedCount(false, false, false, false))
        assertEquals(1, DeveloperPrivacyManager.computeExposedCount(true, false, false, false))
        assertEquals(2, DeveloperPrivacyManager.computeExposedCount(true, true, false, false))
        assertEquals(3, DeveloperPrivacyManager.computeExposedCount(true, true, true, false))
        assertEquals(4, DeveloperPrivacyManager.computeExposedCount(true, true, true, true))
    }

    @Test
    fun computeWritePlanHidesChildrenBeforeDeveloperOptions() {
        val planApi34 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
                DeveloperPrivacyManager.SETTING_ADB_USB to 0,
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0,
            ),
            planApi34,
        )

        val planApi29 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = false,
            hasSnapshot = true,
            apiLevel = 29,
            wifiConnected = false,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_ADB_USB to 0,
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0,
            ),
            planApi29,
        )
    }

    @Test
    fun computeWritePlanRestoresDeveloperFirstAndRespectsWifiAndSnapshot() {
        val restoreWithWifi = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 1,
            ),
            restoreWithWifi,
        )

        val restoreOffline4G = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = false,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
            ),
            restoreOffline4G,
        )

        val restoreWithoutSnapshot = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = false,
            savedUsb = false,
            savedWifi = false,
            hasSnapshot = false,
            apiLevel = 34,
            wifiConnected = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
            ),
            restoreWithoutSnapshot,
        )
    }

    @Test
    fun computeSingleFlagPlanRespectsDependenciesAndApiLevel() {
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
            ),
            DeveloperPrivacyManager.computeSingleFlagPlan(
                DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
                enabled = true,
                apiLevel = 34,
            ),
        )
        assertEquals(
            listOf(DeveloperPrivacyManager.SETTING_ADB_USB to 0),
            DeveloperPrivacyManager.computeSingleFlagPlan(
                DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
                enabled = false,
                apiLevel = 34,
            ),
        )
        assertTrue(
            DeveloperPrivacyManager.computeSingleFlagPlan(
                DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING,
                enabled = true,
                apiLevel = 29,
            ).isEmpty(),
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 1,
            ),
            DeveloperPrivacyManager.computeSingleFlagPlan(
                DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING,
                enabled = true,
                apiLevel = 34,
            ),
        )
        assertEquals(
            listOf(DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0),
            DeveloperPrivacyManager.computeSingleFlagPlan(
                DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS,
                enabled = false,
                apiLevel = 34,
            ),
        )
    }

    @Test
    fun computeWritePlanKeepHotspotPreservesUsbAdbToPreventHotspotDrop() {
        val planApi34 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
            keepHotspot = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0,
            ),
            planApi34,
        )
        assertFalse(planApi34.any { it.first == DeveloperPrivacyManager.SETTING_ADB_USB })

        val planApi29 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = false,
            hasSnapshot = true,
            apiLevel = 29,
            wifiConnected = false,
            keepHotspot = true,
        )
        assertEquals(
            listOf(DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0),
            planApi29,
        )
    }

    @Test
    fun computeWritePlanRestoreRewarmsWirelessAdbOnlyOnWifi() {
        val restoreWithWifi = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = true,
            savedUsb = true,
            savedWifi = false,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
            rewarmAdbWifiOnRestore = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 1,
            ),
            restoreWithWifi,
        )

        val restoreOffline4G = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = false,
            savedDev = true,
            savedUsb = true,
            savedWifi = false,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = false,
            rewarmAdbWifiOnRestore = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
                DeveloperPrivacyManager.SETTING_ADB_USB to 1,
            ),
            restoreOffline4G,
        )
    }

    @Test
    fun isHotspotSafeHiddenMatchesDevOffWifiOffUsbOn() {
        assertTrue(DeveloperPrivacyManager.isHotspotSafeHidden(dev = false, usb = true, wifi = false))
        assertFalse(DeveloperPrivacyManager.isHotspotSafeHidden(dev = false, usb = false, wifi = false))
        assertFalse(DeveloperPrivacyManager.isHotspotSafeHidden(dev = true, usb = true, wifi = false))
        assertFalse(DeveloperPrivacyManager.isHotspotSafeHidden(dev = false, usb = true, wifi = true))
        assertFalse(DeveloperPrivacyManager.isHotspotSafeHidden(dev = false, usb = true, wifi = false, waitForDebugger = true))
    }

    @Test
    fun computeWritePlanDebugOnlyHidesTwoDebuggingFlagsAndKeepsDevOptions() {
        val planApi34 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
            keepHotspot = false,
            hideDevOptions = false,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
                DeveloperPrivacyManager.SETTING_ADB_USB to 0,
            ),
            planApi34,
        )
        assertFalse(planApi34.any { it.first == DeveloperPrivacyManager.SETTING_DEV_OPTIONS })

        val planApi29 = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = false,
            hasSnapshot = true,
            apiLevel = 29,
            wifiConnected = false,
            keepHotspot = false,
            hideDevOptions = false,
        )
        assertEquals(
            listOf(DeveloperPrivacyManager.SETTING_ADB_USB to 0),
            planApi29,
        )
        assertFalse(planApi29.any { it.first == DeveloperPrivacyManager.SETTING_DEV_OPTIONS })
    }

    @Test
    fun isDebugOnlyHiddenMatchesUsbOffWifiOffRegardlessOfDevOptions() {
        assertTrue(DeveloperPrivacyManager.isDebugOnlyHidden(usb = false, wifi = false))
        assertFalse(DeveloperPrivacyManager.isDebugOnlyHidden(usb = true, wifi = false))
        assertFalse(DeveloperPrivacyManager.isDebugOnlyHidden(usb = false, wifi = true))
        assertFalse(DeveloperPrivacyManager.isDebugOnlyHidden(usb = false, wifi = false, waitForDebugger = true))
    }

    @Test
    fun normalizeStealthModeAcceptsDebugOnlyKeepHotspotAndFull() {
        assertEquals(
            DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
            DeveloperPrivacyManager.normalizeStealthMode(" debug_only "),
        )
        assertEquals(
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
            DeveloperPrivacyManager.normalizeStealthMode("keep_hotspot"),
        )
        assertEquals(
            DeveloperPrivacyManager.STEALTH_MODE_FULL,
            DeveloperPrivacyManager.normalizeStealthMode("full"),
        )
        assertEquals(null, DeveloperPrivacyManager.normalizeStealthMode("unknown"))
    }

    @Test
    fun normalizeAutoRestoreMinutesAcceptsSupportedDurationsOnly() {
        assertEquals(0, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(0))
        assertEquals(5, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(5))
        assertEquals(10, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(10))
        assertEquals(15, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(15))
        assertEquals(0, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(-1))
        assertEquals(0, DeveloperPrivacyManager.normalizeAutoRestoreMinutes(7))
    }
}
