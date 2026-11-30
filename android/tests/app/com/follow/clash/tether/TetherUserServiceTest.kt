package com.follow.clash.tether

import android.content.ContextWrapper
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.lang.reflect.InvocationTargetException

class TetherUserServiceTest {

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
        assertEquals(5, TetherUserService.CONTRACT_VERSION)
        assertTrue(TetherMain.WAKE_PORTS.isNotEmpty())
        assertTrue(TetherMain.WAKE_PORTS.all { it in 1024..65535 })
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
    fun downstreamHotspotInterfaceMatchingRecognizesOemSoftApAndRejectsUpstream() {
        val expectedDownstream = listOf(
            "swlan0",
            "ap0",
            "ap_br_wlan1",
            "ap-wlan0",
            "sap0",
            "uap0",
            "softap0",
            "wlan1",
            "wlan2",
            "rndis0",
            "ncm0",
            "usb0",
        )
        for (iface in expectedDownstream) {
            assertTrue("expected downstream match for $iface", TetherUserService.isDownstreamHotspotInterfaceName(iface))
        }

        val expectedRejected = listOf("rmnet_data0", "ccmni0", "tun0", "testtun0", "wlan0", "lo", "")
        for (iface in expectedRejected) {
            assertFalse("expected rejection for $iface", TetherUserService.isDownstreamHotspotInterfaceName(iface))
        }
    }
}
