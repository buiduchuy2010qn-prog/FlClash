package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

private class Task5FakeBankPrivacyHost(
    override val packageName: String = "com.follow.clash",
    override val sdkInt: Int = 35,
    var permissionGranted: Boolean = true,
    var wifiConnected: Boolean = true,
    var adbPaired: Boolean = false,
    var privilegedBackendAvailable: Boolean = false,
    var privilegedWriteClaimSuccess: Boolean = false,
) : BankPrivacyHost {
    val globalSettings = mutableMapOf(
        DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
        DeveloperPrivacyManager.SETTING_ADB_USB to 1,
        DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
        DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER to 0,
    )
    val blockedWriteKeys = mutableSetOf<String>()
    val boolPrefs = mutableMapOf<String, Boolean>()
    val stringPrefs = mutableMapOf<String, String>()
    val intPrefs = mutableMapOf<String, Int>()
    val longPrefs = mutableMapOf<String, Long>()
    val pauseHotspotCalls = mutableListOf<Boolean>()
    var resumeHotspotCalls = 0
    var privilegedBackendChecks = 0
    var accessibilityReads = 0
    var adbPairedChecks = 0
    var wifiTransportChecks = 0
    var hotspotActiveChecks = 0
    var usageStatsChecks = 0
    var notificationPermChecks = 0
    var canPinShortcutsChecks = 0
    var oemChecks = 0

    override fun hasWriteSecureSettings(): Boolean = permissionGranted

    override fun readGlobalInt(key: String): Int = globalSettings[key] ?: 0

    override fun writeGlobalInt(key: String, value: Int) {
        if (key !in blockedWriteKeys) {
            globalSettings[key] = value
        }
    }

    override fun hasWifiTransport(): Boolean {
        wifiTransportChecks++
        return wifiConnected
    }

    override fun getBooleanPref(key: String, defaultValue: Boolean): Boolean =
        boolPrefs[key] ?: defaultValue

    override fun putBooleanPref(key: String, value: Boolean) {
        boolPrefs[key] = value
    }

    override fun getStringPref(key: String): String? = stringPrefs[key]

    override fun putStringPref(key: String, value: String) {
        stringPrefs[key] = value
    }

    override fun getIntPref(key: String, defaultValue: Int): Int = intPrefs[key] ?: defaultValue

    override fun putIntPref(key: String, value: Int) {
        intPrefs[key] = value
    }

    override fun getLongPref(key: String, defaultValue: Long): Long = longPrefs[key] ?: defaultValue

    override fun putLongPref(key: String, value: Long) {
        longPrefs[key] = value
    }

    override fun onSyncGuard(active: Boolean) = Unit

    override fun onCancelGuardNotification() = Unit

    override fun onRefreshExternalUi() = Unit

    override fun string(resId: Int, fallback: String): String = fallback

    override fun isAdbPaired(): Boolean {
        adbPairedChecks++
        return adbPaired
    }

    override fun detectOem(): String {
        oemChecks++
        return "standard"
    }

    override fun hasPrivilegedAutoGrantBackend(): Boolean {
        privilegedBackendChecks++
        return privilegedBackendAvailable
    }

    override fun isHotspotActive(): Boolean {
        hotspotActiveChecks++
        return false
    }

    override fun hasUsageStatsPermission(): Boolean {
        usageStatsChecks++
        return false
    }

    override fun hasNotificationPermission(): Boolean {
        notificationPermChecks++
        return true
    }

    override fun canPinShortcuts(): Boolean {
        canPinShortcutsChecks++
        return false
    }

    override fun readEnabledAccessibilityServices(): List<Map<String, String>> {
        accessibilityReads++
        return emptyList()
    }

    override fun tryPrivilegedWrite(plan: List<Pair<String, Int>>): Boolean =
        privilegedWriteClaimSuccess

    override fun onPauseHotspotWaitMode(keepHotspot: Boolean) {
        pauseHotspotCalls += keepHotspot
    }

    override fun onResumeHotspotWaitMode() {
        resumeHotspotCalls++
    }
}

private class Task5FakeBankGuardHost(
    override var isBankPrivacyActive: Boolean = true,
    override var hasNotificationPermission: Boolean = true,
    var startFailure: RuntimeException? = null,
) : BankGuardHost {
    var fallbackPosts = 0

    override fun ensureChannel() = Unit

    override fun startForegroundService() {
        startFailure?.let { throw it }
    }

    override fun stopService() = Unit

    override fun postFallbackNotification(notificationId: Int) {
        fallbackPosts++
    }

    override fun cancelNotification(notificationId: Int) = Unit
}

class Task5BankPrivacyHardeningTest {

    // #10
    @Test
    fun failedEnableBankPrivacyResumesHotspotWaitMode() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true, privilegedBackendAvailable = false)
        host.blockedWriteKeys += DeveloperPrivacyManager.SETTING_ADB_USB

        val res = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
        )

        assertEquals(false, res["ok"])
        assertEquals(listOf(false), host.pauseHotspotCalls)
        assertEquals(1, host.resumeHotspotCalls)
    }

    // #10
    @Test
    fun postWriteVerificationFailureOnWaitDebuggerResumesHotspotWaitMode() {
        val host = Task5FakeBankPrivacyHost(
            permissionGranted = true,
            privilegedBackendAvailable = true,
            privilegedWriteClaimSuccess = true,
        )
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 1
        host.blockedWriteKeys += DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER

        val res = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_FULL,
        )

        assertEquals(false, res["ok"])
        assertEquals(listOf(false), host.pauseHotspotCalls)
        assertEquals(1, host.resumeHotspotCalls)
    }

    // #10
    @Test
    fun setSingleFlagUsbOffPausesWaitModeAndUsbOnResumesWaitMode() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true)
        host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY)

        val offRes = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
            enabled = false,
        )
        assertEquals(true, offRes["ok"])
        assertEquals(listOf(false), host.pauseHotspotCalls)
        assertEquals(0, host.resumeHotspotCalls)

        val onRes = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
            enabled = true,
        )
        assertEquals(true, onRes["ok"])
        assertEquals(1, host.resumeHotspotCalls)
    }

    // #10 + #33
    @Test
    fun setSingleFlagRespectsWaitForDebuggerAndResumesOnDevOptionsEnable() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true)
        host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY)
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 1

        val offRes = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
            enabled = false,
        )
        assertEquals(true, offRes["ok"])
        assertFalse(host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false))
        assertTrue(host.pauseHotspotCalls.isEmpty())

        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 0
        host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT)
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB] = 1
        val devOnRes = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_DEVELOPER_OPTIONS,
            enabled = true,
        )
        assertEquals(true, devOnRes["ok"])
        assertEquals(1, host.resumeHotspotCalls)
    }

    // #21
    @Test
    fun readTileStateSkipsPrivilegedSocketAndAccessibilityIpc() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true)
        val tile = DeveloperPrivacyManager.readTileState(host)

        assertTrue(tile.hasWriteSecureSettings)
        assertFalse(tile.isActiveForCurrentMode)
        assertEquals(0, host.privilegedBackendChecks)
        assertEquals(0, host.accessibilityReads)
        assertEquals(0, host.adbPairedChecks)
        assertEquals(0, host.wifiTransportChecks)
        assertEquals(0, host.hotspotActiveChecks)
        assertEquals(0, host.usageStatsChecks)
        assertEquals(0, host.notificationPermChecks)
        assertEquals(0, host.canPinShortcutsChecks)
        assertEquals(0, host.oemChecks)
    }

    // #33
    @Test
    fun fullStealthAndBankPrivacyActiveAndTileStateRespectDevAndWaitForDebugger() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true)
        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, true)
        host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_FULL)
        host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_FULL)

        // Dev still ON while USB/Wi-Fi are OFF -> NOT full-stealth hidden, NOT active, tile INACTIVE, toggle hides.
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 0
        assertFalse(DeveloperPrivacyManager.isFullStealthHidden(host))
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))
        assertFalse(DeveloperPrivacyManager.readTileState(host).isActiveForCurrentMode)

        // All off except wait_for_debugger == 1 -> NOT safe/active/hidden anywhere.
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 1
        assertFalse(DeveloperPrivacyManager.isFullStealthHidden(host))
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))
        val tileWithWaitDbg = DeveloperPrivacyManager.readTileState(host)
        assertFalse(tileWithWaitDbg.isBankSafe)
        assertFalse(tileWithWaitDbg.debugOnlyHidden)
        assertFalse(tileWithWaitDbg.hotspotSafeHidden)
        assertFalse(tileWithWaitDbg.isActiveForCurrentMode)
        assertEquals(1, tileWithWaitDbg.exposedCount)

        // Toggle when wait_for_debugger == 1 must clear wait_for_debugger instead of restoring dev/usb.
        val toggleRes = DeveloperPrivacyManager.toggleBankPrivacy(host)
        assertEquals(true, toggleRes["ok"])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertTrue(DeveloperPrivacyManager.isFullStealthHidden(host))
        assertTrue(DeveloperPrivacyManager.isBankPrivacyActive(host))
        assertTrue(DeveloperPrivacyManager.readTileState(host).isActiveForCurrentMode)
    }

    // #33
    @Test
    fun tileActiveStateMatchesToggleAcrossKeepHotspotAndTemporaryOverride() {
        val host = Task5FakeBankPrivacyHost(permissionGranted = true)
        host.putStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT)
        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false)
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 0

        // Saved mode is keep_hotspot and dev is ON -> tile MUST be INACTIVE (toggle will hide dev).
        assertFalse(DeveloperPrivacyManager.readTileState(host).isActiveForCurrentMode)

        // Temporary debug_only session with dev ON, usb/wifi/wait OFF -> tile MUST be ACTIVE.
        host.putBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, true)
        host.putStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE, DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY)
        assertTrue(DeveloperPrivacyManager.readTileState(host).isActiveForCurrentMode)
        assertTrue(DeveloperPrivacyManager.isBankPrivacyActive(host))
        val toggleRes = DeveloperPrivacyManager.toggleBankPrivacy(host)
        assertEquals(true, toggleRes["ok"])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
    }

    // #23
    @Test
    fun bankGuardIsDebuggingExposedExemptsActiveKeepHotspotOnlyWhenOnlyUsbOn() {
        assertFalse(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
                stealthActive = true,
                dev = false,
                usb = true,
                wifi = false,
                waitForDebugger = false,
            ),
        )
        assertTrue(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
                stealthActive = false,
                dev = false,
                usb = true,
                wifi = false,
                waitForDebugger = false,
            ),
        )
        assertTrue(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
                stealthActive = true,
                dev = true,
                usb = true,
                wifi = false,
                waitForDebugger = false,
            ),
        )
        assertTrue(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
                stealthActive = true,
                dev = false,
                usb = true,
                wifi = true,
                waitForDebugger = false,
            ),
        )
        assertTrue(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
                stealthActive = true,
                dev = false,
                usb = true,
                wifi = false,
                waitForDebugger = true,
            ),
        )
        assertFalse(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
                stealthActive = true,
                dev = true,
                usb = false,
                wifi = false,
                waitForDebugger = false,
            ),
        )
        assertTrue(
            BankGuardService.isDebuggingExposed(
                effectiveMode = DeveloperPrivacyManager.STEALTH_MODE_FULL,
                stealthActive = true,
                dev = true,
                usb = false,
                wifi = false,
                waitForDebugger = false,
            ),
        )
    }

    // #23
    @Test
    fun syncBankGuardFallsBackCleanlyOnFgsStartDisallowed() {
        val guardHost = Task5FakeBankGuardHost(
            startFailure = IllegalStateException("ForegroundServiceStartNotAllowedException on API 35 boot"),
        )
        assertEquals(GuardSyncOutcome.FALLBACK_NOTIFICATION, syncBankGuard(guardHost))
        assertEquals(1, guardHost.fallbackPosts)
    }

    // #24
    @Test
    fun bankLaunchSkipsSnapshotlessRestoreNotificationAndChecksWaitForDebugger() {
        assertFalse(
            DeveloperPrivacyAutoRestore.shouldShowRestoreNotificationAfterBankLaunch(
                didHideNow = false,
                stealthActive = false,
                hasSnapshot = false,
            ),
        )
        assertFalse(
            DeveloperPrivacyAutoRestore.shouldShowRestoreNotificationAfterBankLaunch(
                didHideNow = false,
                stealthActive = true,
                hasSnapshot = false,
            ),
        )
        assertTrue(
            DeveloperPrivacyAutoRestore.shouldShowRestoreNotificationAfterBankLaunch(
                didHideNow = true,
                stealthActive = false,
                hasSnapshot = false,
            ),
        )
        assertTrue(
            DeveloperPrivacyAutoRestore.shouldShowRestoreNotificationAfterBankLaunch(
                didHideNow = false,
                stealthActive = true,
                hasSnapshot = true,
            ),
        )
        assertFalse(
            DeveloperPrivacyManager.isHiddenForMode(
                mode = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
                dev = false,
                usb = false,
                wifi = false,
                waitForDebugger = true,
            ),
        )
        assertFalse(
            DeveloperPrivacyManager.isHiddenForMode(
                mode = DeveloperPrivacyManager.STEALTH_MODE_FULL,
                dev = false,
                usb = false,
                wifi = false,
                waitForDebugger = true,
            ),
        )
    }
}
