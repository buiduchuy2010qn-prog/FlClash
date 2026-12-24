package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DeveloperPrivacyPolicyTest {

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

    @Test
    fun decideBootRecoveryActionHandlesExpiredActiveManualAndAlreadyRestored() {
        assertEquals(
            BootRecoveryAction.NONE,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = true,
                usbDebuggingEnabled = true,
                deadlineMs = 1_000L,
                nowMs = 2_000L,
            ),
        )
        assertEquals(
            BootRecoveryAction.RESTORE_NOW,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = true,
                usbDebuggingEnabled = false,
                deadlineMs = 1_000L,
                nowMs = 1_000L,
            ),
        )
        assertEquals(
            BootRecoveryAction.RESCHEDULE_ALARM,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = true,
                usbDebuggingEnabled = false,
                deadlineMs = 60_000L,
                nowMs = 10_000L,
            ),
        )
        assertEquals(
            BootRecoveryAction.REPOST_NOTIFICATION,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = true,
                usbDebuggingEnabled = false,
                deadlineMs = 0L,
                nowMs = 10_000L,
            ),
        )
        assertEquals(
            BootRecoveryAction.NONE,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = true,
                usbDebuggingEnabled = false,
                deadlineMs = 1_000L,
                nowMs = 2_000L,
                wifiDebuggingEnabled = true,
            ),
        )
        assertEquals(
            BootRecoveryAction.NONE,
            DeveloperPrivacyManager.decideBootRecoveryAction(
                stealthActive = false,
                usbDebuggingEnabled = false,
                deadlineMs = 0L,
                nowMs = 10_000L,
            ),
        )
    }

    @Test
    fun parseEnabledAccessibilityPackagesDeduplicatesAndExcludesSelf() {
        assertTrue(
            DeveloperPrivacyManager.parseEnabledAccessibilityPackages(
                accessibilityEnabled = 0,
                rawEnabledServices = "com.example.a/.Svc",
                selfPackage = "com.follow.clash",
            ).isEmpty(),
        )
        assertEquals(
            listOf("com.example.a", "com.example.b"),
            DeveloperPrivacyManager.parseEnabledAccessibilityPackages(
                accessibilityEnabled = 1,
                rawEnabledServices = "com.follow.clash/.MySvc:com.example.a/.Svc1:com.example.a/.Svc2:com.example.b/com.example.b.Svc",
                selfPackage = "com.follow.clash",
            ),
        )
    }

    @Test
    fun isWatchedBankPackageDetectsBuiltinPrefixAndCustomAppsOnly() {
        assertTrue(isWatchedBankPackage("com.VCB"))
        assertTrue(isWatchedBankPackage("com.mbmobile"))
        assertTrue(isWatchedBankPackage("com.sacombank.mbanking"))
        assertTrue(isWatchedBankPackage("com.vnptit.vnptpay"))
        assertTrue(isWatchedBankPackage("com.ocb.omni"))
        assertTrue(isWatchedBankPackage("com.vib.myvib"))
        assertTrue(isWatchedBankPackage("vn.gov.tax.app"))
        assertTrue(isWatchedBankPackage("com.custom.neobank", listOf("com.custom.neobank")))
        assertFalse(isWatchedBankPackage("com.android.chrome", listOf("com.custom.neobank")))
        assertFalse(isWatchedBankPackage(""))
    }

    @Test
    fun resolveForegroundResumedPackageIgnoresTransientOverlaysAndTracksLastRealApp() {
        assertEquals(
            "com.VCB",
            resolveForegroundResumedPackage(
                listOf("com.VCB", "com.samsung.android.biometrics.app.setting", "com.android.systemui"),
            ),
        )
        assertEquals(
            "com.VCB",
            resolveForegroundResumedPackage(
                listOf("com.VCB", "com.google.android.permissioncontroller"),
            ),
        )
        assertEquals(
            "com.android.chrome",
            resolveForegroundResumedPackage(listOf("com.VCB", "com.android.chrome")),
        )
        assertEquals(
            null,
            resolveForegroundResumedPackage(listOf("com.android.systemui")),
        )
    }

    @Test
    fun shouldTriggerBankAlertRespectsExposureWatchAndCooldown() {
        assertTrue(
            shouldTriggerBankAlert(
                foregroundPkg = "com.mbmobile",
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = null,
                lastAlertAtMs = 0L,
                nowMs = 1_000L,
            ),
        )
        assertFalse(
            shouldTriggerBankAlert(
                foregroundPkg = "com.mbmobile",
                isWatched = true,
                debuggingExposed = false,
                lastAlertPkg = null,
                lastAlertAtMs = 0L,
                nowMs = 1_000L,
            ),
        )
        assertFalse(
            shouldTriggerBankAlert(
                foregroundPkg = "com.mbmobile",
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = "com.mbmobile",
                lastAlertAtMs = 1_000L,
                nowMs = 10_000L,
            ),
        )
        assertTrue(
            shouldTriggerBankAlert(
                foregroundPkg = "com.mbmobile",
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = "com.mbmobile",
                lastAlertAtMs = 1_000L,
                nowMs = 25_000L,
            ),
        )
        assertTrue(
            shouldTriggerBankAlert(
                foregroundPkg = "com.VCB",
                isWatched = true,
                debuggingExposed = true,
                lastAlertPkg = "com.mbmobile",
                lastAlertAtMs = 1_000L,
                nowMs = 2_000L,
            ),
        )
    }

    @Test
    fun verifyRestoreResultRequiresEveryPlannedFlagToRestore() {
        val devAndUsbPlan = listOf(
            DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
            DeveloperPrivacyManager.SETTING_ADB_USB to 1,
        )
        assertFalse(
            DeveloperPrivacyManager.verifyRestoreResult(
                plan = devAndUsbPlan,
                devEnabledNow = true,
                usbEnabledNow = false,
            ),
        )
        assertTrue(
            DeveloperPrivacyManager.verifyRestoreResult(
                plan = devAndUsbPlan,
                devEnabledNow = true,
                usbEnabledNow = true,
            ),
        )

        val devOnlyPlan = listOf(DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1)
        assertTrue(
            DeveloperPrivacyManager.verifyRestoreResult(
                plan = devOnlyPlan,
                devEnabledNow = true,
                usbEnabledNow = false,
            ),
        )
        assertTrue(
            DeveloperPrivacyManager.verifyRestoreResult(
                plan = emptyList(),
                devEnabledNow = false,
                usbEnabledNow = false,
            ),
        )
    }

    @Test
    fun bankPollDelayAdaptsBetweenFastTransitionsAndSteadyIdle() {
        assertEquals(
            BANK_POLL_FAST_MS,
            computeBankPollDelayMs(
                hadForegroundTransition = true,
                consecutiveIdlePolls = 10,
                bankAlertActive = false,
            ),
        )
        assertEquals(
            BANK_POLL_FAST_MS,
            computeBankPollDelayMs(
                hadForegroundTransition = false,
                consecutiveIdlePolls = BANK_POLL_STEADY_THRESHOLD - 1,
                bankAlertActive = false,
            ),
        )
        assertEquals(
            BANK_POLL_STEADY_MS,
            computeBankPollDelayMs(
                hadForegroundTransition = false,
                consecutiveIdlePolls = BANK_POLL_STEADY_THRESHOLD,
                bankAlertActive = false,
            ),
        )
        assertEquals(
            BANK_POLL_FAST_MS,
            computeBankPollDelayMs(
                hadForegroundTransition = false,
                consecutiveIdlePolls = BANK_POLL_STEADY_THRESHOLD,
                bankAlertActive = true,
            ),
        )
    }

    @Test
    fun bankAlertAutoDismissesWhenResumingNonBankAppOnly() {
        assertTrue(
            shouldDismissBankAlertOnResume(
                resumedPkg = "com.android.chrome",
                selfPackageName = "com.follow.clash",
                watched = false,
                hasActiveAlert = true,
            ),
        )
        assertFalse(
            shouldDismissBankAlertOnResume(
                resumedPkg = "com.follow.clash",
                selfPackageName = "com.follow.clash",
                watched = false,
                hasActiveAlert = true,
            ),
        )
        assertFalse(
            shouldDismissBankAlertOnResume(
                resumedPkg = "com.android.systemui",
                selfPackageName = "com.follow.clash",
                watched = false,
                hasActiveAlert = true,
            ),
        )
        assertFalse(
            shouldDismissBankAlertOnResume(
                resumedPkg = "com.VCB",
                selfPackageName = "com.follow.clash",
                watched = true,
                hasActiveAlert = true,
            ),
        )
        assertFalse(
            shouldDismissBankAlertOnResume(
                resumedPkg = "com.android.chrome",
                selfPackageName = "com.follow.clash",
                watched = false,
                hasActiveAlert = false,
            ),
        )
    }

    @Test
    fun exposureSafetyRecheckRespectsThirtySecondInterval() {
        assertTrue(shouldRecheckDebuggingExposure(lastSyncMonoMs = 0L, nowMonoMs = 1_000L))
        assertFalse(shouldRecheckDebuggingExposure(lastSyncMonoMs = 10_000L, nowMonoMs = 39_999L))
        assertTrue(shouldRecheckDebuggingExposure(lastSyncMonoMs = 10_000L, nowMonoMs = 40_000L))
        assertTrue(shouldRecheckDebuggingExposure(lastSyncMonoMs = 50_000L, nowMonoMs = 10_000L))
    }
}
