package com.follow.clash.tether

import android.content.Context
import com.google.gson.JsonParser
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object HotspotClientStore {
    private const val PREFS_NAME = "flclash_hotspot_clients_v1"
    private const val KEY_STATE_JSON = "state_json"
    private const val KEY_CLEANED_LAN_GHOSTS_V1 = "cleaned_lan_ghosts_v1"
    private const val PERSIST_INTERVAL_MS = 15_000L

    private val lock = Any()
    private val tracker = HotspotClientTracker()
    private var loaded = false
    private var lastPersistMs = 0L
    private var dirty = false

    private fun ensureLoadedLocked(context: Context) {
        if (loaded) return
        loaded = true
        val p = prefs(context)
        val raw = p.getString(KEY_STATE_JSON, null)
        tracker.loadJson(raw)
        if (!p.getBoolean(KEY_CLEANED_LAN_GHOSTS_V1, false)) {
            val pruned = tracker.pruneLegacyUpstreamLanGhosts()
            val editor = p.edit().putBoolean(KEY_CLEANED_LAN_GHOSTS_V1, true)
            if (pruned) {
                editor.putString(KEY_STATE_JSON, tracker.encodeJson())
            }
            editor.apply()
        }
    }

    internal fun shouldPersistPoll(
        hasNewlyBlocked: Boolean,
        lastPersistMs: Long,
        nowMs: Long,
        intervalMs: Long = PERSIST_INTERVAL_MS,
    ): Boolean = hasNewlyBlocked ||
        lastPersistMs <= 0L ||
        nowMs < lastPersistMs ||
        nowMs - lastPersistMs >= intervalMs

    private fun persistLocked(context: Context, nowMs: Long = System.currentTimeMillis()) {
        prefs(context).edit().putString(KEY_STATE_JSON, tracker.encodeJson()).apply()
        lastPersistMs = nowMs
        dirty = false
    }

    private fun dayKeyFor(nowMs: Long): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(nowMs))

    fun resetLiveBaselines() {
        synchronized(lock) {
            tracker.resetLiveBaselines()
        }
    }

    fun flushAndResetLiveBaselines(context: Context) {
        synchronized(lock) {
            ensureLoadedLocked(context)
            if (dirty) {
                persistLocked(context)
            }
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
            dirty = true
            if (shouldPersistPoll(result.newlyBlocked.isNotEmpty(), lastPersistMs, nowMs)) {
                persistLocked(context, nowMs)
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
            persistLocked(context, nowMs)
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
            persistLocked(context, nowMs)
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
            persistLocked(context, nowMs)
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
            val raw = tracker.encodeJson()
            val obj = runCatching { JsonParser.parseString(raw).asJsonObject }.getOrNull()
                ?: return raw
            obj.addProperty("strictKillSwitch", ShizukuTetherPrefs.isStrictKillSwitch(context))
            obj.toString()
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
            obj.get("strictKillSwitch")?.takeUnless { it.isJsonNull }?.let { el ->
                runCatching { el.asBoolean }.getOrNull()?.let { strict ->
                    ShizukuTetherPrefs.setStrictKillSwitch(context, strict)
                }
            }
            persistLocked(context, nowMs)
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
