package com.follow.clash.tether

import android.content.Context
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class ClientQuotaRule(
    val mac: String,
    val nickname: String = "",
    val timeLimitMinutes: Int = 0,
    val dataLimitMb: Int = 0,
    val manualBlocked: Boolean = false,
    val quotaBlockedDayKey: String = "",
    val quotaBlockReason: String = "",
)

data class DailyClientRecord(
    val mac: String,
    val ip: String = "",
    val hostname: String = "",
    val firstSeenMs: Long = 0L,
    val lastSeenMs: Long = 0L,
    val onlineSeconds: Long = 0L,
    val rxBytes: Long = 0L,
    val txBytes: Long = 0L,
    val estimatedTraffic: Boolean = false,
    val sessionCount: Int = 1,
) {
    val totalBytes: Long
        get() = rxBytes + txBytes
}

data class ClientTrafficSnapshot(
    val tunUpBytes: Long = 0L,
    val tunDownBytes: Long = 0L,
    val perMac: Map<String, Pair<Long, Long>> = emptyMap(),
)

data class QuotaBlockEvent(
    val mac: String,
    val displayName: String,
    val reason: String,
    val limitValue: Int,
)

data class HotspotAutomationConfig(
    val notifyNewClient: Boolean = true,
    val guestTimeLimitMinutes: Int = 0,
    val guestDataLimitMb: Int = 0,
    val warnAt80Percent: Boolean = true,
    val batteryGuardPercent: Int = 0,
    val sleepTimerEndMs: Long = 0L,
    val idleAutoStopMinutes: Int = 0,
) {
    fun toPayloadMap(): Map<String, Any?> = mapOf(
        "notifyNewClient" to notifyNewClient,
        "guestTimeLimitMinutes" to guestTimeLimitMinutes,
        "guestDataLimitMb" to guestDataLimitMb,
        "warnAt80Percent" to warnAt80Percent,
        "batteryGuardPercent" to batteryGuardPercent,
        "sleepTimerEndMs" to sleepTimerEndMs,
        "idleAutoStopMinutes" to idleAutoStopMinutes,
    )
}

data class NewClientAlertEvent(
    val mac: String,
    val displayName: String,
    val ip: String,
)

data class QuotaWarningEvent(
    val mac: String,
    val displayName: String,
    val reason: String,
    val percentUsed: Int,
    val limitValue: Int,
)

data class PollEnforcementResult(
    val blockedMacs: Set<String>,
    val newlyBlocked: List<QuotaBlockEvent>,
    val newlyConnectedClients: List<NewClientAlertEvent> = emptyList(),
    val quotaWarnings: List<QuotaWarningEvent> = emptyList(),
)

object HotspotClientStore {
    private const val PREFS_NAME = "flclash_hotspot_clients_v1"
    private const val KEY_STATE_JSON = "state_json"
    private const val PERSIST_INTERVAL_MS = 15_000L

    private val lock = Any()
    private val tracker = HotspotClientTracker()
    private var loaded = false
    private var lastPersistMs = 0L

    private fun ensureLoadedLocked(context: Context) {
        if (loaded) return
        loaded = true
        val raw = prefs(context).getString(KEY_STATE_JSON, null)
        tracker.loadJson(raw)
    }

    private fun persistLocked(context: Context) {
        prefs(context).edit().putString(KEY_STATE_JSON, tracker.encodeJson()).apply()
        lastPersistMs = System.currentTimeMillis()
    }

    private fun dayKeyFor(nowMs: Long): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(nowMs))

    fun resetLiveBaselines() {
        synchronized(lock) {
            tracker.resetLiveBaselines()
        }
    }

    fun recordPoll(
        context: Context,
        connectedClients: List<Map<String, String>>,
        trafficJson: String?,
        nowMs: Long = System.currentTimeMillis(),
    ): PollEnforcementResult {
        val snapshot = HotspotClientTracker.parseTrafficSnapshotJson(trafficJson)
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            val result = tracker.onPoll(nowMs, dayKey, connectedClients, snapshot)
            if (result.newlyBlocked.isNotEmpty() || nowMs - lastPersistMs >= PERSIST_INTERVAL_MS) {
                persistLocked(context)
            }
            result
        }
    }

    fun setClientLimit(
        context: Context,
        mac: String,
        timeLimitMinutes: Int,
        dataLimitMb: Int,
        nickname: String?,
        nowMs: Long = System.currentTimeMillis(),
    ): Set<String> {
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            val blocked = tracker.setClientLimit(mac, timeLimitMinutes, dataLimitMb, nickname, dayKey)
            persistLocked(context)
            blocked
        }
    }

    fun setClientBlocked(
        context: Context,
        mac: String,
        blocked: Boolean,
        resetTodayQuota: Boolean,
        nowMs: Long = System.currentTimeMillis(),
    ): Set<String> {
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            val updated = tracker.setClientBlocked(mac, blocked, resetTodayQuota, dayKey)
            persistLocked(context)
            updated
        }
    }

    fun clearHistory(context: Context, dayKey: String? = null) {
        synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.clearHistory(dayKey)
            persistLocked(context)
        }
    }

    fun getAutomationConfig(context: Context): HotspotAutomationConfig {
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.getAutomationConfig()
        }
    }

    fun setAutomationConfig(
        context: Context,
        config: HotspotAutomationConfig,
        nowMs: Long = System.currentTimeMillis(),
    ): Set<String> {
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.setAutomationConfig(config)
            persistLocked(context)
            tracker.effectiveBlockedMacs(dayKey)
        }
    }

    fun clearSleepTimer(context: Context) {
        synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.clearExpiredSleepTimer()
            persistLocked(context)
        }
    }

    fun exportStateJson(context: Context): String {
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.encodeJson()
        }
    }

    fun importStateJson(
        context: Context,
        raw: String,
        nowMs: Long = System.currentTimeMillis(),
    ): Boolean {
        val elem = runCatching { JsonParser.parseString(raw) }.getOrNull() ?: return false
        if (!elem.isJsonObject) return false
        val obj = elem.asJsonObject
        if (!obj.has("v") && !obj.has("rules") && !obj.has("days") && !obj.has("config")) {
            return false
        }
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.loadJson(raw)
            tracker.resetLiveBaselines()
            persistLocked(context)
            true
        }
    }

    fun effectiveBlockedMacs(
        context: Context,
        nowMs: Long = System.currentTimeMillis(),
    ): Set<String> {
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.effectiveBlockedMacs(dayKey)
        }
    }

    fun buildStatusPayload(
        context: Context,
        connectedClients: List<Map<String, String>>,
        nowMs: Long = System.currentTimeMillis(),
    ): Map<String, Any?> {
        val dayKey = dayKeyFor(nowMs)
        return synchronized(lock) {
            ensureLoadedLocked(context)
            tracker.buildStatusPayload(connectedClients, dayKey)
        }
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
