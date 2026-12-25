package com.follow.clash.common

import android.content.pm.ServiceInfo
import com.google.gson.Gson
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The Flutter layer exchanges these enums as JSON, so the serialized spelling is a cross-language
 * contract rather than an implementation detail.
 */
class EnumsTest {
    private val gson = Gson()

    @Test
    fun `access control mode serializes to the Dart spelling`() {
        assertEquals("\"acceptSelected\"", gson.toJson(AccessControlMode.ACCEPT_SELECTED))
        assertEquals("\"rejectSelected\"", gson.toJson(AccessControlMode.REJECT_SELECTED))
    }

    @Test
    fun `access control mode deserializes from the Dart spelling`() {
        assertEquals(
            AccessControlMode.ACCEPT_SELECTED,
            gson.fromJson("\"acceptSelected\"", AccessControlMode::class.java),
        )
        assertEquals(
            AccessControlMode.REJECT_SELECTED,
            gson.fromJson("\"rejectSelected\"", AccessControlMode::class.java),
        )
    }

    @Test
    fun `quick action names back the intent action suffixes`() {
        assertEquals(
            listOf("STOP", "START", "TOGGLE"),
            QuickAction.entries.map { it.name },
        )
    }

    @Test
    fun `broadcast action names back the intent action suffixes`() {
        assertEquals(
            listOf("VPN_START_REQUESTED", "VPN_REVOKED"),
            BroadcastAction.entries.map { it.name },
        )
    }

    @Test
    fun `foreground service type uses systemExempted for VpnService and specialUse otherwise`() {
        assertEquals(
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED,
            resolveForegroundServiceType(isVpnService = true),
        )
        assertEquals(
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            resolveForegroundServiceType(isVpnService = false),
        )
    }
}
