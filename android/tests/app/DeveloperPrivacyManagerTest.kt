package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

private class FakeBankPrivacyHost(
    override val packageName: String = "com.follow.clash",
    override val sdkInt: Int = 34,
    var permissionGranted: Boolean = false,
    var wifiConnected: Boolean = true,
    var adbPaired: Boolean = false,
    var oemName: String = "standard",
    var privilegedBackendAvailable: Boolean = false,
) : BankPrivacyHost {
    val globalSettings = mutableMapOf(
        DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
        DeveloperPrivacyManager.SETTING_ADB_USB to 1,
        DeveloperPrivacyManager.SETTING_ADB_WIFI to 1,
        DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER to 0,
    )
    val writeLog = mutableListOf<Pair<String, Int>>()
    val privilegedPlans = mutableListOf<List<Pair<String, Int>>>()
    val blockedWriteKeys = mutableSetOf<String>()
    val securityExceptionKeys = mutableSetOf<String>()
    val boolPrefs = mutableMapOf<String, Boolean>()
    val stringPrefs = mutableMapOf<String, String>()
    val intPrefs = mutableMapOf<String, Int>()
    val longPrefs = mutableMapOf<String, Long>()
    val syncGuardCalls = mutableListOf<Boolean>()
    val stealthNotificationModes = mutableListOf<String>()
    var cancelGuardCalls = 0
    var refreshUiCalls = 0

    override fun hasWriteSecureSettings(): Boolean = permissionGranted

    override fun readGlobalInt(key: String): Int = globalSettings[key] ?: 0

    override fun writeGlobalInt(key: String, value: Int) {
        writeLog += key to value
        if (key in securityExceptionKeys) {
            throw SecurityException("OEM denied write for $key")
        }
        if (key !in blockedWriteKeys) {
            globalSettings[key] = value
        }
    }

    override fun hasWifiTransport(): Boolean = wifiConnected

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

    override fun onSyncGuard(active: Boolean) {
        syncGuardCalls += active
    }

    override fun onCancelGuardNotification() {
        cancelGuardCalls++
    }

    override fun onRefreshExternalUi() {
        refreshUiCalls++
    }

    override fun onScheduleAutoRestore(minutes: Int): Long {
        val deadline = System.currentTimeMillis() + minutes * 60_000L
        longPrefs[DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS] = deadline
        return deadline
    }

    override fun onCancelAutoRestore() {
        longPrefs[DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS] = 0L
    }

    override fun onShowStealthNotification(mode: String, bankLabel: String, deadlineMs: Long) {
        stealthNotificationModes += mode
    }

    override fun string(resId: Int, fallback: String): String = fallback

    override fun isAdbPaired(): Boolean = adbPaired

    override fun detectOem(): String = oemName

    override fun hasPrivilegedAutoGrantBackend(): Boolean = privilegedBackendAvailable

    override fun tryPrivilegedWrite(plan: List<Pair<String, Int>>): Boolean {
        if (!privilegedBackendAvailable) return false
        privilegedPlans += plan.toList()
        for ((key, value) in plan) {
            if (key !in blockedWriteKeys) {
                globalSettings[key] = value
            }
        }
        return true
    }
}

private class FakeBankGuardHost(
    override var isBankPrivacyActive: Boolean = true,
    override var hasNotificationPermission: Boolean = true,
) : BankGuardHost {
    var ensureChannelCalls = 0
    var startFgsCalls = 0
    var stopServiceCalls = 0
    var fgsException: RuntimeException? = null
    val postedNotificationIds = mutableListOf<Int>()
    val cancelledNotificationIds = mutableListOf<Int>()

    override fun ensureChannel() {
        ensureChannelCalls++
    }

    override fun startForegroundService() {
        startFgsCalls++
        fgsException?.let { throw it }
    }

    override fun stopService() {
        stopServiceCalls++
    }

    override fun postFallbackNotification(notificationId: Int) {
        postedNotificationIds += notificationId
    }

    override fun cancelNotification(notificationId: Int) {
        cancelledNotificationIds += notificationId
    }
}

class DeveloperPrivacyManagerTest {
    @Test
    fun enableWithoutPermissionReturnsStructuredResultWithoutThrowingOrLeaking9341() {
        val host = FakeBankPrivacyHost(permissionGranted = false)
        host.securityExceptionKeys += setOf(
            DeveloperPrivacyManager.SETTING_DEV_OPTIONS,
            DeveloperPrivacyManager.SETTING_ADB_USB,
            DeveloperPrivacyManager.SETTING_ADB_WIFI,
        )

        val result = DeveloperPrivacyManager.enableBankPrivacy(host)

        assertEquals(false, result["ok"])
        assertEquals(true, result["permissionRequired"])
        assertEquals(
            "pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS",
            result["grantCommand"],
        )
        assertEquals(
            "adb shell pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS",
            result["adbGrantCommand"],
        )
        assertTrue("No Settings.Global writes should occur without permission", host.writeLog.isEmpty())
        assertEquals(
            "Must stop active guard service when permission is missing",
            listOf(false),
            host.syncGuardCalls,
        )
        assertEquals(1, host.cancelGuardCalls)
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))

        val toggled = DeveloperPrivacyManager.toggleBankPrivacy(host)
        assertEquals(false, toggled["ok"])
        assertEquals(true, toggled["permissionRequired"])
        assertEquals(listOf(false, false), host.syncGuardCalls)
        assertEquals(2, host.cancelGuardCalls)
    }

    @Test
    fun enableAndDisableSnapshotAndRestoreWithBestEffortAdbWifi() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34, wifiConnected = true)

        val enabled = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_FULL,
        )
        assertEquals(true, enabled["ok"])
        assertEquals(false, enabled["permissionRequired"])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertEquals(listOf(true), host.syncGuardCalls)
        assertTrue(DeveloperPrivacyManager.isBankPrivacyActive(host))

        // Simulate OEM throwing SecurityException when restoring adb_wifi_enabled:
        // restore must not crash and must still restore Dev Options + USB Debugging.
        host.securityExceptionKeys += DeveloperPrivacyManager.SETTING_ADB_WIFI
        val disabled = DeveloperPrivacyManager.disableBankPrivacy(host)

        assertEquals(true, disabled["ok"])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
        assertEquals(listOf(true, false), host.syncGuardCalls)
        assertTrue(host.cancelGuardCalls >= 1)
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))
    }

    @Test
    fun oemBlockedWriteDoesNotLeakNotification9341() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34)
        host.blockedWriteKeys += DeveloperPrivacyManager.SETTING_ADB_USB

        val result = DeveloperPrivacyManager.enableBankPrivacy(host)

        assertEquals(false, result["ok"])
        assertEquals(false, result["permissionRequired"])
        assertEquals(listOf(false), host.syncGuardCalls)
        assertTrue(host.cancelGuardCalls >= 1)
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))
    }

    @Test
    fun bankGuardSyncFallsBackToNotification9341OnFgsFailureAndCancelsOnDisable() {
        val host = FakeBankGuardHost(isBankPrivacyActive = true, hasNotificationPermission = true)

        assertEquals(GuardSyncOutcome.FOREGROUND_SERVICE, syncBankGuard(host))
        assertEquals(1, host.startFgsCalls)
        assertTrue(host.postedNotificationIds.isEmpty())

        // Android 12-16 ForegroundServiceStartNotAllowedException extends IllegalStateException.
        host.fgsException = IllegalStateException("FGS start not allowed in background")
        assertEquals(GuardSyncOutcome.FALLBACK_NOTIFICATION, syncBankGuard(host))
        assertEquals(listOf(9341), host.postedNotificationIds)

        // SecurityException also falls back gracefully to notification 9341.
        host.fgsException = SecurityException("FGS denied")
        assertEquals(GuardSyncOutcome.FALLBACK_NOTIFICATION, syncBankGuard(host))
        assertEquals(listOf(9341, 9341), host.postedNotificationIds)

        // Disabling Bank Privacy stops service and ALWAYS cancels notification 9341.
        host.isBankPrivacyActive = false
        assertEquals(GuardSyncOutcome.STOPPED, syncBankGuard(host))
        assertEquals(1, host.stopServiceCalls)
        assertEquals(listOf(9341), host.cancelledNotificationIds)
    }

    @Test
    fun exportAndImportPreferencesJsonRoundTripsCleanly() {
        val host = FakeBankPrivacyHost(permissionGranted = true)
        assertEquals(
            """{"v":1,"stealthMode":"debug_only","autoRestoreMinutes":0,"persistentGuardEnabled":false,"customSafeApps":[]}""",
            DeveloperPrivacyManager.exportPreferencesJson(host),
        )

        val payload = """{"v":1,"stealthMode":"keep_hotspot","autoRestoreMinutes":10,"persistentGuardEnabled":true,"customSafeApps":["com.example.bank","com.vnpay.bidv"]}"""
        assertTrue(DeveloperPrivacyManager.importPreferencesJson(host, payload))
        assertEquals(payload, DeveloperPrivacyManager.exportPreferencesJson(host))

        assertTrue(DeveloperPrivacyManager.importPreferencesJson(host, """{"v":1,"stealthMode":"full"}"""))
        assertEquals(
            """{"v":1,"stealthMode":"full","autoRestoreMinutes":10,"persistentGuardEnabled":true,"customSafeApps":["com.example.bank","com.vnpay.bidv"]}""",
            DeveloperPrivacyManager.exportPreferencesJson(host),
        )

        assertFalse(DeveloperPrivacyManager.importPreferencesJson(host, ""))
        assertFalse(DeveloperPrivacyManager.importPreferencesJson(host, "not-json"))
        // Unknown stealth modes are ignored safely without corrupting the stored mode.
        assertTrue(DeveloperPrivacyManager.importPreferencesJson(host, """{"v":1,"stealthMode":"invalid"}"""))
        assertEquals("full", DeveloperPrivacyManager.resolveStealthMode(host))
    }

    @Test
    fun computeWritePlanAndExposedCountFollowExpectedOrder() {
        assertEquals(0, DeveloperPrivacyManager.computeExposedCount(false, false, false, false))
        assertEquals(4, DeveloperPrivacyManager.computeExposedCount(true, true, true, true))

        val hidePlan = DeveloperPrivacyManager.computeWritePlan(
            enableStealth = true,
            savedDev = true,
            savedUsb = true,
            savedWifi = true,
            hasSnapshot = true,
            apiLevel = 34,
            wifiConnected = true,
            hideDevOptions = true,
        )
        assertEquals(
            listOf(
                DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
                DeveloperPrivacyManager.SETTING_ADB_USB to 0,
                DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 0,
            ),
            hidePlan,
        )

        val restorePlan = DeveloperPrivacyManager.computeWritePlan(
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
            restorePlan,
        )
    }

    @Test
    fun statusMapExposesAdbPairedCanAutoGrantAndOem() {
        val pairedApi34 = FakeBankPrivacyHost(sdkInt = 34, adbPaired = true, oemName = "xiaomi")
        val status34 = DeveloperPrivacyManager.getStatusMap(pairedApi34)
        assertEquals(true, status34["adbPaired"])
        assertEquals(true, status34["canAutoGrant"])
        assertEquals("xiaomi", status34["oem"])

        val pairedApi29 = FakeBankPrivacyHost(sdkInt = 29, adbPaired = true, oemName = "samsung")
        val status29 = DeveloperPrivacyManager.getStatusMap(pairedApi29)
        assertEquals(true, status29["adbPaired"])
        assertEquals(false, status29["canAutoGrant"])
        assertEquals("samsung", status29["oem"])
    }

    @Test
    fun disableBankPrivacyResetsSnapshotFlagSoNextCycleDoesNotStickyOrOldWifiState() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34, wifiConnected = true)
        // Cycle 1: Wireless Debugging starts ON (1)
        assertEquals(true, DeveloperPrivacyManager.enableBankPrivacy(host, DeveloperPrivacyManager.STEALTH_MODE_FULL)["ok"])
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false))

        assertEquals(true, DeveloperPrivacyManager.disableBankPrivacy(host)["ok"])
        assertFalse(
            "Verified restore must clear KEY_SNAPSHOT_SAVED",
            host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false),
        )
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI])

        // User later manually turns Wireless Debugging OFF before Cycle 2
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0
        assertEquals(true, DeveloperPrivacyManager.enableBankPrivacy(host, DeveloperPrivacyManager.STEALTH_MODE_FULL)["ok"])
        assertEquals(true, DeveloperPrivacyManager.disableBankPrivacy(host)["ok"])
        assertEquals(
            "Cycle 2 restore must respect that user had turned Wireless Debugging OFF",
            0,
            host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI],
        )
    }

    @Test
    fun setSingleFlagOffSnapshotsPreChangeStateBeforeFullStealthAndRestore() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34, wifiConnected = true)
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0

        // User turns USB Debugging OFF via single-flag toggle first
        val offRes = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
            enabled = false,
        )
        assertEquals(true, offRes["ok"])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false))
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_SAVED_USB, false))

        // User then enters Full Stealth and later Restores -> USB Debugging is restored to 1!
        assertEquals(true, DeveloperPrivacyManager.enableBankPrivacy(host, DeveloperPrivacyManager.STEALTH_MODE_FULL)["ok"])
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertEquals(true, DeveloperPrivacyManager.disableBankPrivacy(host)["ok"])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
    }

    @Test
    fun executePlanIncludesWaitForDebuggerClearInPrivilegedFallbackPlan() {
        val host = FakeBankPrivacyHost(
            permissionGranted = false,
            privilegedBackendAvailable = true,
            sdkInt = 34,
        )
        host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER] = 1

        val res = DeveloperPrivacyManager.enableBankPrivacy(host, DeveloperPrivacyManager.STEALTH_MODE_FULL)
        assertEquals(true, res["ok"])
        assertEquals(1, host.privilegedPlans.size)
        assertTrue(
            "Privileged fallback plan must clear wait_for_debugger",
            (DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER to 0) in host.privilegedPlans.first(),
        )
        assertEquals(0, host.globalSettings[DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER])
    }

    @Test
    fun persistModeFalsePreservesStoredModeAndActiveSessionAcrossStatusToggleAndDeadline() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34, wifiConnected = true)
        host.putStringPref(
            DeveloperPrivacyManager.KEY_STEALTH_MODE,
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
        )
        host.putIntPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, 15)

        val res = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
            persistMode = false,
        )
        assertEquals(true, res["ok"])
        assertEquals(
            "Temporary override must not clobber saved keep_hotspot mode",
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
            host.getStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE),
        )
        assertEquals(
            DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
            host.getStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE),
        )
        assertTrue(
            "isBankPrivacyActive must recognize temporary debug_only session even when saved mode is keep_hotspot",
            DeveloperPrivacyManager.isBankPrivacyActive(host),
        )
        @Suppress("UNCHECKED_CAST")
        val initialStatus = res["status"] as Map<String, Any?>
        assertEquals(true, initialStatus["stealthActive"])
        assertEquals(DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY, initialStatus["activeStealthMode"])
        assertTrue(
            "Auto-restore deadline must survive getStatusMap() when saved mode is keep_hotspot",
            (initialStatus["autoRestoreDeadlineMs"] as Long) > 0L,
        )

        // Simulate Doze-delayed expired deadline while stealth is still active (without touching KEY_STEALTH_MODE!)
        val expiredDeadline = System.currentTimeMillis() - 60_000L
        host.putLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, expiredDeadline)
        val status = DeveloperPrivacyManager.getStatusMap(host)
        assertEquals(true, status["stealthActive"])
        assertEquals(0L, status["autoRestoreDeadlineMs"])
        assertEquals(
            "Persisted expired deadline must survive status polling until restore executes",
            expiredDeadline,
            host.getLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L),
        )

        // Toggling from Quick Tile while temporarily hidden must RESTORE instead of re-hiding with keep_hotspot!
        val toggleRes = DeveloperPrivacyManager.toggleBankPrivacy(host)
        assertEquals(true, toggleRes["ok"])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB])
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS])
        assertFalse(DeveloperPrivacyManager.isBankPrivacyActive(host))
        assertEquals(
            "Saved mode preference must still remain keep_hotspot after restore",
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
            host.getStringPref(DeveloperPrivacyManager.KEY_STEALTH_MODE),
        )
    }

    @Test
    fun setSingleFlagWirelessDebuggingEnableFallsBackToPrivilegedWriteWhenDirectBlocked() {
        val host = FakeBankPrivacyHost(
            permissionGranted = true,
            privilegedBackendAvailable = true,
            sdkInt = 34,
            wifiConnected = true,
        )
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0
        // Direct write throws SecurityException for adb_wifi_enabled, while privileged fallback succeeds
        host.securityExceptionKeys += DeveloperPrivacyManager.SETTING_ADB_WIFI

        val res = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_WIRELESS_DEBUGGING,
            enabled = true,
        )
        assertEquals(true, res["ok"])
        assertEquals(1, host.privilegedPlans.size)
        assertEquals(1, host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI])
    }

    @Test
    fun setSingleFlagUsbOffWhileSavedModeKeepHotspotKeepsStealthActiveAndShowsDebugOnlyNotification() {
        val host = FakeBankPrivacyHost(permissionGranted = true, sdkInt = 34, wifiConnected = true)
        host.putStringPref(
            DeveloperPrivacyManager.KEY_STEALTH_MODE,
            DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
        )
        host.putIntPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, 10)
        host.globalSettings[DeveloperPrivacyManager.SETTING_DEV_OPTIONS] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_USB] = 1
        host.globalSettings[DeveloperPrivacyManager.SETTING_ADB_WIFI] = 0

        val res = DeveloperPrivacyManager.setSingleFlag(
            host,
            DeveloperPrivacyManager.FLAG_USB_DEBUGGING,
            enabled = false,
        )
        assertEquals(true, res["ok"])
        @Suppress("UNCHECKED_CAST")
        val status = res["status"] as Map<String, Any?>
        assertEquals(true, status["stealthActive"])
        assertTrue((status["autoRestoreDeadlineMs"] as Long) > 0L)
        assertEquals(listOf(DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY), host.stealthNotificationModes)
    }
}
