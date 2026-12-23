package com.follow.clash.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private class FakeWidgetPrefsStorage : WidgetPrefsStorage {
    private val strings = mutableMapOf<String, String>()
    private val ints = mutableMapOf<String, Int>()
    private val longs = mutableMapOf<String, Long>()
    private val booleans = mutableMapOf<String, Boolean>()

    override fun getString(key: String, defaultValue: String?): String? =
        strings[key] ?: defaultValue

    override fun getInt(key: String, defaultValue: Int): Int =
        ints[key] ?: defaultValue

    override fun getLong(key: String, defaultValue: Long): Long =
        longs[key] ?: defaultValue

    override fun getBoolean(key: String, defaultValue: Boolean): Boolean =
        booleans[key] ?: defaultValue

    override fun putString(key: String, value: String) {
        strings[key] = value
    }

    override fun putInt(key: String, value: Int) {
        ints[key] = value
    }

    override fun putLong(key: String, value: Long) {
        longs[key] = value
    }

    override fun putBoolean(key: String, value: Boolean) {
        booleans[key] = value
    }
}

class VpnWidgetStoreTest {
    private val nowMs = 1_800_000_000_000L

    @Test
    fun evaluateExpiryStatusHandlesDaysHoursExpiredAndNone() {
        assertEquals(ExpiryUrgency.NONE to 0, evaluateExpiryStatus(null, nowMs))
        assertEquals(ExpiryUrgency.NONE to 0, evaluateExpiryStatus(0L, nowMs))

        val expiredEpoch = (nowMs - 60_000L) / 1000L
        assertEquals(ExpiryUrgency.EXPIRED to 0, evaluateExpiryStatus(expiredEpoch, nowMs))

        val hoursEpoch = (nowMs + 10L * 3_600_000L) / 1000L
        assertEquals(ExpiryUrgency.HOURS to 10, evaluateExpiryStatus(hoursEpoch, nowMs))

        val daysEpoch = (nowMs + 50L * 3_600_000L) / 1000L
        assertEquals(ExpiryUrgency.DAYS to 3, evaluateExpiryStatus(daysEpoch, nowMs))
    }

    @Test
    fun evaluateNativeExpiryAlertRespectsFinal24hHoursBucketAndEscalates() {
        val snapshot = VpnWidgetSnapshot(
            profileName = "Main",
            expireEpochSec = (nowMs + 40L * 3_600_000L) / 1000L,
            expiryAlertsEnabled = true,
        )
        val first = evaluateNativeExpiryAlert(snapshot, null, 0L, nowMs)
        assertNotNull(first)
        assertEquals(ExpiryUrgency.DAYS, first!!.urgency)
        assertEquals(2, first.value)

        val suppressed = evaluateNativeExpiryAlert(
            snapshot,
            first.bucketKey,
            nowMs,
            nowMs + 3_600_000L,
        )
        assertNull(suppressed)

        val escalatedHours = evaluateNativeExpiryAlert(
            snapshot.copy(expireEpochSec = (nowMs + 8L * 3_600_000L) / 1000L),
            first.bucketKey,
            nowMs,
            nowMs + 3_600_000L,
        )
        assertNotNull(escalatedHours)
        assertEquals(ExpiryUrgency.HOURS, escalatedHours!!.urgency)
        assertEquals("HOURS", escalatedHours.bucketKey)

        // Counting down inside the final 24h stays in the shared HOURS bucket
        // and respects the 12h cooldown instead of firing every hour.
        val nextHourSuppressed = evaluateNativeExpiryAlert(
            snapshot.copy(expireEpochSec = (nowMs + 7L * 3_600_000L) / 1000L),
            escalatedHours.bucketKey,
            nowMs + 3_600_000L,
            nowMs + 2L * 3_600_000L,
        )
        assertNull(nextHourSuppressed)

        val escalatedExpired = evaluateNativeExpiryAlert(
            snapshot.copy(expireEpochSec = (nowMs - 1_000L) / 1000L),
            escalatedHours.bucketKey,
            nowMs + 3_600_000L,
            nowMs + 2L * 3_600_000L,
        )
        assertNotNull(escalatedExpired)
        assertEquals(ExpiryUrgency.EXPIRED, escalatedExpired!!.urgency)
        assertEquals("EXPIRED", escalatedExpired.bucketKey)

        val disabled = evaluateNativeExpiryAlert(
            snapshot.copy(expiryAlertsEnabled = false),
            null,
            0L,
            nowMs,
        )
        assertNull(disabled)
    }

    @Test
    fun storageProvidesCleanDefaultsAndRoundTripsSnapshotState() {
        val storage = FakeWidgetPrefsStorage()

        val defaults = VpnWidgetStore.loadFrom(storage)
        assertEquals("", defaults.profileName)
        assertEquals("", defaults.activeNode)
        assertNull(defaults.activeDelayMs)
        assertNull(defaults.onlineDevices)
        assertNull(defaults.deviceLimit)
        assertNull(defaults.expireEpochSec)
        assertEquals("safe", defaults.securityLevel)
        assertEquals(100, defaults.securityScore)
        assertFalse(defaults.speedBoost)
        assertTrue(defaults.expiryAlertsEnabled)
        assertFalse(defaults.optimize4gPreset)
        assertFalse(defaults.autoDecoySni)

        val expireEpoch = (nowMs + 6L * 3_600_000L) / 1000L
        val saved = VpnWidgetSnapshot(
            profileName = "Work VPN",
            activeNode = "SG-01",
            activeDelayMs = 42,
            onlineDevices = 2,
            deviceLimit = 5,
            expireEpochSec = expireEpoch,
            securityLevel = "caution",
            securityScore = 75,
            speedBoost = true,
            expiryAlertsEnabled = true,
            optimize4gPreset = true,
            autoDecoySni = true,
        )
        VpnWidgetStore.saveTo(storage, saved)
        assertEquals(saved, VpnWidgetStore.loadFrom(storage))

        val pending = VpnWidgetStore.pendingExpiryAlertFrom(storage, nowMs)
        assertNotNull(pending)
        assertEquals("HOURS", pending!!.bucketKey)

        VpnWidgetStore.markExpiryAlertDispatchedTo(storage, pending.bucketKey, nowMs)
        assertNull(VpnWidgetStore.pendingExpiryAlertFrom(storage, nowMs + 2L * 3_600_000L))
    }
}
