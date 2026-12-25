package com.follow.clash.tether

import android.content.ContextWrapper
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.lang.reflect.InvocationTargetException

class TetherUserServiceLogicTest {

    @Test
    fun unwrapThrowableMessageExtractsNestedSecurityException() {
        val root = SecurityException("Package com.follow.clash does not belong to 2000")
        val wrapped = InvocationTargetException(InvocationTargetException(root))
        assertEquals(
            "Package com.follow.clash does not belong to 2000",
            TetherUserService.unwrapThrowableMessage(wrapped),
        )
    }

    @Test
    fun sanitizeErrorMessageHidesRawShizukuAndUid2000Errors() {
        val dummyContext = ContextWrapper(null)
        val shizukuClean = ShizukuTetherManager.sanitizeErrorMessage(
            dummyContext,
            "Shizuku state is not_running",
        )
        assertFalse(shizukuClean.contains("not_running"))
        assertTrue(shizukuClean.isNotBlank())

        val uidClean = ShizukuTetherManager.sanitizeErrorMessage(
            dummyContext,
            "Package com.follow.clash does not belong to 2000",
        )
        assertFalse(uidClean.contains("2000"))
        assertTrue(uidClean.isNotBlank())

        val ctxClean = ShizukuTetherManager.sanitizeErrorMessage(
            dummyContext,
            "Unable to acquire Android Context in shell process",
        )
        assertFalse(ctxClean.contains("Android Context"))
        assertTrue(ctxClean.isNotBlank())

        val xiaomiPerm = ShizukuTetherManager.sanitizeErrorMessage(
            dummyContext,
            "SecurityException: permission denied",
            oemOverride = "xiaomi",
        )
        assertTrue(xiaomiPerm.contains("Security settings", ignoreCase = true))

        val oppoPerm = ShizukuTetherManager.sanitizeErrorMessage(
            dummyContext,
            "SecurityException: permission denied",
            oemOverride = "oppo",
        )
        assertTrue(oppoPerm.contains("permission monitoring", ignoreCase = true))
    }

    @Test
    fun contractVersionBumpedForPersistentOfflineDaemon() {
        assertEquals(21, TetherUserService.CONTRACT_VERSION)
        assertTrue(TetherMain.WAKE_PORTS.isNotEmpty())
        assertTrue(TetherMain.WAKE_PORTS.all { it in 1024..65535 })
    }

    @Test
    fun softApBandAndSecurityHelpersRespectHardwareCapabilities() {
        assertEquals(TetherSoftApHelper.BAND_2GHZ, TetherSoftApHelper.normalizeSoftApBand(null, 1))
        assertEquals(TetherSoftApHelper.BAND_5GHZ, TetherSoftApHelper.normalizeSoftApBand(null, 2))
        assertEquals(TetherSoftApHelper.BAND_DUAL, TetherSoftApHelper.normalizeSoftApBand(null, 3))
        assertEquals(TetherSoftApHelper.BAND_DUAL, TetherSoftApHelper.normalizeSoftApBand(intArrayOf(1, 2), 1))
        assertEquals(TetherSoftApHelper.BAND_5GHZ, TetherSoftApHelper.normalizeSoftApBand(intArrayOf(2), 1))

        assertEquals(
            TetherSoftApHelper.BAND_2GHZ,
            TetherSoftApHelper.resolveTargetBand(TetherSoftApHelper.BAND_5GHZ, supports5Ghz = false, supportsDualBand = false),
        )
        assertEquals(
            TetherSoftApHelper.BAND_5GHZ,
            TetherSoftApHelper.resolveTargetBand(TetherSoftApHelper.BAND_DUAL, supports5Ghz = true, supportsDualBand = false),
        )
        assertEquals(
            TetherSoftApHelper.BAND_DUAL,
            TetherSoftApHelper.resolveTargetBand(TetherSoftApHelper.BAND_DUAL, supports5Ghz = true, supportsDualBand = true),
        )
        assertEquals(
            TetherSoftApHelper.BAND_6GHZ,
            TetherSoftApHelper.resolveTargetBand(
                TetherSoftApHelper.BAND_6GHZ,
                supports5Ghz = true,
                supportsDualBand = true,
                supports6Ghz = true,
            ),
        )
        assertEquals(
            TetherSoftApHelper.BAND_5GHZ,
            TetherSoftApHelper.resolveTargetBand(
                TetherSoftApHelper.BAND_6GHZ,
                supports5Ghz = true,
                supportsDualBand = true,
                supports6Ghz = false,
            ),
        )

        assertEquals(
            TetherSoftApHelper.SECURITY_OPEN,
            TetherSoftApHelper.resolveTargetSecurityType("", TetherSoftApHelper.SECURITY_WPA3, supportsWpa3 = true),
        )
        assertEquals(
            TetherSoftApHelper.SECURITY_WPA2,
            TetherSoftApHelper.resolveTargetSecurityType("12345678", TetherSoftApHelper.SECURITY_WPA3, supportsWpa3 = false),
        )
        assertEquals(
            TetherSoftApHelper.SECURITY_WPA2_WPA3,
            TetherSoftApHelper.resolveTargetSecurityType("12345678", TetherSoftApHelper.SECURITY_WPA2_WPA3, supportsWpa3 = true),
        )
        assertEquals(
            TetherSoftApHelper.SECURITY_WPA3,
            TetherSoftApHelper.resolveTargetSecurityType("12345678", TetherSoftApHelper.SECURITY_WPA3, supportsWpa3 = true),
        )
    }

    @Test
    fun cellularResetStrategyDowngradesAirplaneWhenWirelessAdbOrHotspotActive() {
        assertEquals(
            "cellular_data" to true,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = true,
                uid = 2000,
                adbEnabled = 0,
                wifiConnected = true,
                hotspotActive = false,
                adbWifiEnabled = 1,
            ),
        )
        assertEquals(
            "cellular_data" to true,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = true,
                uid = 0,
                adbEnabled = 1,
                wifiConnected = false,
                hotspotActive = true,
                adbWifiEnabled = 0,
            ),
        )
        assertEquals(
            "airplane" to false,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = true,
                uid = 2000,
                adbEnabled = 1,
                wifiConnected = true,
            ),
        )
        assertEquals(
            "airplane" to false,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = true,
                uid = 2000,
                adbEnabled = 0,
                wifiConnected = false,
                hotspotActive = false,
                adbWifiEnabled = 0,
            ),
        )
        assertEquals(
            "airplane" to false,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = true,
                uid = 0,
                adbEnabled = 0,
                wifiConnected = true,
            ),
        )
        assertEquals(
            "cellular_data" to false,
            TetherUserService.resolveCellularResetStrategy(
                requestedAirplane = false,
                uid = 2000,
                adbEnabled = 1,
                wifiConnected = true,
            ),
        )
    }

    @Test
    fun shellToggleOutputValidatorRejectsSilentExitZeroFailures() {
        assertTrue(TetherClientDiscovery.isShellToggleOutputSuccessful(0, ""))
        assertTrue(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Broadcasting: Intent { act=android.intent.action.AIRPLANE_MODE }\nBroadcast completed: result=0"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(1, ""))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "java.lang.SecurityException: Neither user 2000 nor current process has android.permission.MODIFY_PHONE_STATE."))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Mobile data operation failed"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Permission Denial: not allowed to send broadcast"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Error type 2: failed"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Can't find service: connectivity"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Connectivity service commands:"))
        assertFalse(TetherClientDiscovery.isShellToggleOutputSuccessful(0, "Unsupported operation"))
    }

    @Test
    fun selectPrimaryCellularIpSkipsClatAndLinkLocalAndPrefersGlobal() {
        assertEquals(
            "10.120.4.8",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("127.0.0.1", "fe80::1%rmnet0", "192.0.0.4/32", "10.120.4.8/24", "2402:800:1234::1"),
            ),
        )
        assertEquals(
            "2402:800:1234::1",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("127.0.0.1", "fe80::1%rmnet0", "192.0.0.4/32", "10.120.4.8/24", "2402:800:1234::1"),
                preferIpv6 = true,
            ),
        )
        assertEquals(
            "10.120.4.8",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("2402:800:1234::1", "10.120.4.8"),
                preferIpv6 = false,
            ),
        )
        assertEquals(
            "2402:800:6100:abc::2",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("fe80::2%v4-rmnet_data0", "192.0.0.4", "2402:800:6100:abc::2/64"),
            ),
        )
        assertEquals(
            "192.0.0.4",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("fe80::1%rmnet0", "169.254.1.2", "192.0.0.4"),
            ),
        )
        assertEquals(
            "",
            TetherClientDiscovery.selectPrimaryCellularIp(
                listOf("127.0.0.1", "::1", "fe80::abcd%rmnet0", "169.254.10.1"),
            ),
        )
    }

    @Test
    fun tetherTunOptionsRespectsAllowQuicPreference() {
        assertEquals("""{"mtu":1400,"allow-quic":false}""", ShizukuTetherManager.buildTetherTunOptions(false))
        assertEquals("""{"mtu":1400,"allow-quic":true}""", ShizukuTetherManager.buildTetherTunOptions(true))
    }

    @Test
    fun scopedCancelWaitingDoesNotCancelNewerWaiter() {
        val first = AdbHelperRegistry.expectNew()
        val second = AdbHelperRegistry.expectNew()
        assertTrue(first.isCancelled)
        assertFalse(second.isCancelled)

        AdbHelperRegistry.cancelWaiting(first)
        assertFalse(second.isCancelled)

        AdbHelperRegistry.cancelWaiting(second)
        assertTrue(second.isCancelled)
    }

    @Test
    fun expectNewWithClearLatestFalseCancelsPreviousWaiterWithoutClearingCachePath() {
        val first = AdbHelperRegistry.expectNew(clearLatest = false)
        val second = AdbHelperRegistry.expectNew(clearLatest = false)
        assertTrue(first.isCancelled)
        assertFalse(second.isCancelled)
        AdbHelperRegistry.cancelWaiting(second)
        assertTrue(second.isCancelled)
    }

    @Test
    fun watchdogDecisionAvoidsPrematureIpProtectionStopsAndDistinguishesApClosedVsVpnLost() {
        assertEquals(
            ShizukuTetherManager.WatchdogAction.HEALTHY,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = true,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 1,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_AP_CLOSED,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = true,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 5,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = true,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 1,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.HEAL,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 1,
                vpnGraceWaits = 0,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.REATTACH_HELPER,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
                strictKillSwitch = true,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 4,
                strictKillSwitch = true,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.GRACE_WAIT,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = true,
                hotspotUp = true,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = false,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 10,
                strictKillSwitch = false,
            ),
        )
    }

    @Test
    fun watchdogEscapesReattachTrapToHealOrStopOnDeadHelper() {
        assertEquals(
            ShizukuTetherManager.WatchdogAction.REATTACH_HELPER,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 0,
                vpnGraceWaits = 0,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.HEAL,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 1,
                vpnGraceWaits = 0,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = true,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 6,
                vpnGraceWaits = 0,
                strictKillSwitch = false,
            ),
        )
        assertEquals(
            ShizukuTetherManager.WatchdogAction.STOP_VPN_LOST,
            ShizukuTetherManager.decideWatchdogAction(
                coreUp = false,
                svcUp = false,
                hotspotUp = false,
                hotspotSeenUp = true,
                consecutiveApDown = 0,
                startupPolls = 0,
                vpnRunning = true,
                vpnStartingOrRequested = false,
                consecutiveHealFailures = 6,
                vpnGraceWaits = 0,
                strictKillSwitch = false,
            ),
        )
    }

    @Test
    fun clearStaleErrorClearsOfflineAdbPortMessagesWhenDaemonAliveOrHotspotActive() {
        val viPortMissing =
            "Chưa tìm thấy cổng Gỡ lỗi không dây. Hãy bật công tắc Gỡ lỗi không dây 1 lần khi có Wi-Fi hoặc giữ cổng TCP 5555."
        assertTrue(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = false,
                daemonAlive = true,
                state = "ready",
                error = viPortMissing,
            ),
        )
        assertTrue(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = true,
                daemonAlive = false,
                state = "active",
                error = viPortMissing,
            ),
        )
        assertFalse(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = false,
                daemonAlive = false,
                state = "ready",
                error = viPortMissing,
            ),
        )
        assertFalse(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = false,
                daemonAlive = true,
                state = "ready",
                error = "On Xiaomi/HyperOS, enable USB debugging (Security settings) and try again.",
            ),
        )
        assertFalse(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = false,
                daemonAlive = true,
                state = "ready",
                error = "Máy Xiaomi/HyperOS cần bật thêm \"Gỡ lỗi USB (Cài đặt bảo mật)\" trong Tùy chọn nhà phát triển rồi thử lại.",
            ),
        )
        assertTrue(
            ShizukuTetherManager.shouldClearStaleError(
                isRunning = false,
                daemonAlive = true,
                state = "ready",
                error = "Khi tắt Wi-Fi mà Gỡ lỗi USB cũng đang tắt, Android sẽ tự dừng dịch vụ nền ADB và đóng cổng TCP 5555.",
            ),
        )
    }

    @Test
    fun adbDiagnosticRecommendationHandlesUsbDebuggingOfflineStates() {
        assertEquals(
            "need_android_11",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 29,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = false,
                adbPaired = false,
                wifiConnected = true,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "ready_offline",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = true,
                usbDebuggingEnabled = true,
                adbPaired = true,
                wifiConnected = false,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "ready_wifi_need_usb_debug",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = true,
                tcpPortListening = false,
                usbDebuggingEnabled = false,
                adbPaired = true,
                wifiConnected = true,
                wirelessPortFound = true,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "need_usb_debug_for_offline",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = false,
                adbPaired = true,
                wifiConnected = false,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "need_wifi_or_tcp",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = true,
                adbPaired = true,
                wifiConnected = false,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "ready_shizuku",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = false,
                adbPaired = false,
                wifiConnected = false,
                wirelessPortFound = false,
                shizukuRunning = true,
                shizukuGranted = true,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "ready_root",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = false,
                adbPaired = false,
                wifiConnected = false,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = true,
            ),
        )
        assertEquals(
            "need_pair",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = true,
                adbPaired = false,
                wifiConnected = true,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
        assertEquals(
            "need_wireless_debug_toggle",
            ShizukuTetherManager.resolveAdbDiagnosticRecommendation(
                sdkInt = 34,
                daemonAlive = false,
                tcpPortListening = false,
                usbDebuggingEnabled = true,
                adbPaired = true,
                wifiConnected = true,
                wirelessPortFound = false,
                shizukuRunning = false,
                shizukuGranted = false,
                rootAvailable = false,
            ),
        )
    }

    @Test
    fun classifyOemIdentifiesAllMajorAndroidBrands() {
        assertEquals("xiaomi", com.follow.clash.OemCompatHelper.classifyOem("Xiaomi", "Redmi"))
        assertEquals("xiaomi", com.follow.clash.OemCompatHelper.classifyOem("POCO", "poco", miuiVer = "V816"))
        assertEquals("oppo", com.follow.clash.OemCompatHelper.classifyOem("OnePlus", "OnePlus"))
        assertEquals("oppo", com.follow.clash.OemCompatHelper.classifyOem("realme", "realme"))
        assertEquals("vivo", com.follow.clash.OemCompatHelper.classifyOem("vivo", "iQOO"))
        assertEquals("samsung", com.follow.clash.OemCompatHelper.classifyOem("samsung", "samsung"))
        assertEquals("huawei", com.follow.clash.OemCompatHelper.classifyOem("HUAWEI", "HONOR"))
        assertEquals("huawei", com.follow.clash.OemCompatHelper.classifyOem("Other", "Other", magicVer = "8.0"))
        assertEquals("transsion", com.follow.clash.OemCompatHelper.classifyOem("TECNO", "TECNO"))
        assertEquals("transsion", com.follow.clash.OemCompatHelper.classifyOem("INFINIX", "Infinix"))
        assertEquals("transsion", com.follow.clash.OemCompatHelper.classifyOem("itel", "itel"))
        assertEquals("asus", com.follow.clash.OemCompatHelper.classifyOem("asus", "ROG"))
        assertEquals("motorola", com.follow.clash.OemCompatHelper.classifyOem("motorola", "motorola"))
        assertEquals("standard", com.follow.clash.OemCompatHelper.classifyOem("Google", "Pixel 9"))
    }
}
