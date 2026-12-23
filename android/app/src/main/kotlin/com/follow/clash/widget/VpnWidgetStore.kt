package com.follow.clash.widget

import android.content.Context
import androidx.core.content.edit
import kotlin.math.ceil
import kotlin.math.max

data class VpnWidgetSnapshot(
    val profileName: String = "",
    val activeNode: String = "",
    val activeDelayMs: Int? = null,
    val onlineDevices: Int? = null,
    val deviceLimit: Int? = null,
    val expireEpochSec: Long? = null,
    val securityLevel: String = "safe",
    val securityScore: Int = 100,
    val speedBoost: Boolean = false,
    val expiryAlertsEnabled: Boolean = true,
    val optimize4gPreset: Boolean = false,
    val autoDecoySni: Boolean = false,
)

enum class ExpiryUrgency {
    NONE,
    DAYS,
    HOURS,
    EXPIRED,
}

data class ExpiryAlertDecision(
    val urgency: ExpiryUrgency,
    val value: Int,
    val bucketKey: String,
)

internal interface WidgetPrefsStorage {
    fun getString(key: String, defaultValue: String?): String?

    fun getInt(key: String, defaultValue: Int): Int

    fun getLong(key: String, defaultValue: Long): Long

    fun getBoolean(key: String, defaultValue: Boolean): Boolean

    fun putString(key: String, value: String)

    fun putInt(key: String, value: Int)

    fun putLong(key: String, value: Long)

    fun putBoolean(key: String, value: Boolean)
}

internal fun evaluateExpiryStatus(
    expireEpochSec: Long?,
    nowMillis: Long,
): Pair<ExpiryUrgency, Int> {
    if (expireEpochSec == null || expireEpochSec <= 0L) {
        return ExpiryUrgency.NONE to 0
    }
    val diffMs = expireEpochSec * 1000L - nowMillis
    if (diffMs <= 0L) {
        return ExpiryUrgency.EXPIRED to 0
    }
    val hoursLeft = diffMs / 3_600_000L
    if (hoursLeft < 24L) {
        return ExpiryUrgency.HOURS to max(1, hoursLeft.toInt())
    }
    val daysLeft = ceil(diffMs.toDouble() / 86_400_000.0).toInt().coerceAtLeast(1)
    return ExpiryUrgency.DAYS to daysLeft
}

internal fun evaluateNativeExpiryAlert(
    snapshot: VpnWidgetSnapshot,
    lastBucket: String?,
    lastAlertMs: Long,
    nowMillis: Long,
    thresholdDays: Int = 3,
    cooldownMs: Long = 12L * 3_600_000L,
): ExpiryAlertDecision? {
    if (!snapshot.expiryAlertsEnabled) return null
    val (urgency, value) = evaluateExpiryStatus(snapshot.expireEpochSec, nowMillis)
    val shouldWarn = when (urgency) {
        ExpiryUrgency.EXPIRED, ExpiryUrgency.HOURS -> true
        ExpiryUrgency.DAYS -> value <= thresholdDays
        ExpiryUrgency.NONE -> false
    }
    if (!shouldWarn) return null
    val bucket = when (urgency) {
        ExpiryUrgency.HOURS -> "HOURS"
        ExpiryUrgency.EXPIRED -> "EXPIRED"
        else -> "${urgency.name}:$value"
    }
    val escalated = urgency == ExpiryUrgency.EXPIRED && lastBucket?.startsWith("EXPIRED") != true ||
        urgency == ExpiryUrgency.HOURS && lastBucket?.startsWith("DAYS") == true
    val elapsed = nowMillis - lastAlertMs
    if (lastAlertMs > 0L && !escalated && elapsed < cooldownMs && lastBucket == bucket) {
        return null
    }
    return ExpiryAlertDecision(urgency = urgency, value = value, bucketKey = bucket)
}

object VpnWidgetStore {
    private const val PREFS_NAME = "flclash_home_widget"
    private const val KEY_PROFILE_NAME = "profile_name"
    private const val KEY_ACTIVE_NODE = "active_node"
    private const val KEY_ACTIVE_DELAY = "active_delay"
    private const val KEY_ONLINE_DEVICES = "online_devices"
    private const val KEY_DEVICE_LIMIT = "device_limit"
    private const val KEY_EXPIRE_EPOCH = "expire_epoch"
    private const val KEY_SECURITY_LEVEL = "security_level"
    private const val KEY_SECURITY_SCORE = "security_score"
    private const val KEY_SPEED_BOOST = "speed_boost"
    private const val KEY_EXPIRY_ALERTS = "expiry_alerts"
    private const val KEY_OPTIMIZE_4G = "optimize_4g_preset"
    private const val KEY_AUTO_DECOY_SNI = "auto_decoy_sni"
    private const val KEY_LAST_ALERT_BUCKET = "last_alert_bucket"
    private const val KEY_LAST_ALERT_MS = "last_alert_ms"

    internal fun loadFrom(storage: WidgetPrefsStorage): VpnWidgetSnapshot {
        val delay = storage.getInt(KEY_ACTIVE_DELAY, -1).takeIf { it > 0 }
        val online = storage.getInt(KEY_ONLINE_DEVICES, -1).takeIf { it >= 0 }
        val limit = storage.getInt(KEY_DEVICE_LIMIT, -1).takeIf { it > 0 }
        val expire = storage.getLong(KEY_EXPIRE_EPOCH, 0L).takeIf { it > 0L }
        return VpnWidgetSnapshot(
            profileName = storage.getString(KEY_PROFILE_NAME, "").orEmpty(),
            activeNode = storage.getString(KEY_ACTIVE_NODE, "").orEmpty(),
            activeDelayMs = delay,
            onlineDevices = online,
            deviceLimit = limit,
            expireEpochSec = expire,
            securityLevel = storage.getString(KEY_SECURITY_LEVEL, "safe").orEmpty().ifBlank { "safe" },
            securityScore = storage.getInt(KEY_SECURITY_SCORE, 100),
            speedBoost = storage.getBoolean(KEY_SPEED_BOOST, false),
            expiryAlertsEnabled = storage.getBoolean(KEY_EXPIRY_ALERTS, true),
            optimize4gPreset = storage.getBoolean(KEY_OPTIMIZE_4G, false),
            autoDecoySni = storage.getBoolean(KEY_AUTO_DECOY_SNI, false),
        )
    }

    internal fun saveTo(storage: WidgetPrefsStorage, snapshot: VpnWidgetSnapshot) {
        storage.putString(KEY_PROFILE_NAME, snapshot.profileName)
        storage.putString(KEY_ACTIVE_NODE, snapshot.activeNode)
        storage.putInt(KEY_ACTIVE_DELAY, snapshot.activeDelayMs ?: -1)
        storage.putInt(KEY_ONLINE_DEVICES, snapshot.onlineDevices ?: -1)
        storage.putInt(KEY_DEVICE_LIMIT, snapshot.deviceLimit ?: -1)
        storage.putLong(KEY_EXPIRE_EPOCH, snapshot.expireEpochSec ?: 0L)
        storage.putString(KEY_SECURITY_LEVEL, snapshot.securityLevel.ifBlank { "safe" })
        storage.putInt(KEY_SECURITY_SCORE, snapshot.securityScore)
        storage.putBoolean(KEY_SPEED_BOOST, snapshot.speedBoost)
        storage.putBoolean(KEY_EXPIRY_ALERTS, snapshot.expiryAlertsEnabled)
        storage.putBoolean(KEY_OPTIMIZE_4G, snapshot.optimize4gPreset)
        storage.putBoolean(KEY_AUTO_DECOY_SNI, snapshot.autoDecoySni)
    }

    internal fun pendingExpiryAlertFrom(
        storage: WidgetPrefsStorage,
        nowMillis: Long,
    ): ExpiryAlertDecision? {
        val snapshot = loadFrom(storage)
        val lastBucket = storage.getString(KEY_LAST_ALERT_BUCKET, null)
        val lastAlertMs = storage.getLong(KEY_LAST_ALERT_MS, 0L)
        return evaluateNativeExpiryAlert(
            snapshot = snapshot,
            lastBucket = lastBucket,
            lastAlertMs = lastAlertMs,
            nowMillis = nowMillis,
        )
    }

    internal fun markExpiryAlertDispatchedTo(
        storage: WidgetPrefsStorage,
        bucketKey: String,
        nowMillis: Long,
    ) {
        storage.putString(KEY_LAST_ALERT_BUCKET, bucketKey)
        storage.putLong(KEY_LAST_ALERT_MS, nowMillis)
    }

    fun load(context: Context): VpnWidgetSnapshot = loadFrom(AndroidWidgetPrefsStorage(context))

    fun save(context: Context, snapshot: VpnWidgetSnapshot) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit {
            putString(KEY_PROFILE_NAME, snapshot.profileName)
            putString(KEY_ACTIVE_NODE, snapshot.activeNode)
            putInt(KEY_ACTIVE_DELAY, snapshot.activeDelayMs ?: -1)
            putInt(KEY_ONLINE_DEVICES, snapshot.onlineDevices ?: -1)
            putInt(KEY_DEVICE_LIMIT, snapshot.deviceLimit ?: -1)
            putLong(KEY_EXPIRE_EPOCH, snapshot.expireEpochSec ?: 0L)
            putString(KEY_SECURITY_LEVEL, snapshot.securityLevel.ifBlank { "safe" })
            putInt(KEY_SECURITY_SCORE, snapshot.securityScore)
            putBoolean(KEY_SPEED_BOOST, snapshot.speedBoost)
            putBoolean(KEY_EXPIRY_ALERTS, snapshot.expiryAlertsEnabled)
            putBoolean(KEY_OPTIMIZE_4G, snapshot.optimize4gPreset)
            putBoolean(KEY_AUTO_DECOY_SNI, snapshot.autoDecoySni)
        }
    }

    fun pendingExpiryAlert(
        context: Context,
        nowMillis: Long = System.currentTimeMillis(),
    ): ExpiryAlertDecision? = pendingExpiryAlertFrom(AndroidWidgetPrefsStorage(context), nowMillis)

    fun markExpiryAlertDispatched(
        context: Context,
        bucketKey: String,
        nowMillis: Long = System.currentTimeMillis(),
    ) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit {
            putString(KEY_LAST_ALERT_BUCKET, bucketKey)
            putLong(KEY_LAST_ALERT_MS, nowMillis)
        }
    }

    private class AndroidWidgetPrefsStorage(context: Context) : WidgetPrefsStorage {
        private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        override fun getString(key: String, defaultValue: String?): String? =
            prefs.getString(key, defaultValue)

        override fun getInt(key: String, defaultValue: Int): Int =
            prefs.getInt(key, defaultValue)

        override fun getLong(key: String, defaultValue: Long): Long =
            prefs.getLong(key, defaultValue)

        override fun getBoolean(key: String, defaultValue: Boolean): Boolean =
            prefs.getBoolean(key, defaultValue)

        override fun putString(key: String, value: String) {
            prefs.edit { putString(key, value) }
        }

        override fun putInt(key: String, value: Int) {
            prefs.edit { putInt(key, value) }
        }

        override fun putLong(key: String, value: Long) {
            prefs.edit { putLong(key, value) }
        }

        override fun putBoolean(key: String, value: Boolean) {
            prefs.edit { putBoolean(key, value) }
        }
    }
}
