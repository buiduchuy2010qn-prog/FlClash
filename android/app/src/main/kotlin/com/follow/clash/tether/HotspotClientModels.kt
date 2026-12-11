package com.follow.clash.tether

import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser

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

internal object HotspotClientJsonCodec {
    private val DAY_KEY_REGEX = Regex("^\\d{4}-\\d{2}-\\d{2}$")

    fun encode(
        config: HotspotAutomationConfig,
        rules: Map<String, ClientQuotaRule>,
        days: Map<String, Map<String, DailyClientRecord>>,
    ): String {
        val root = JsonObject()
        root.addProperty("v", 1)
        root.add(
            "config",
            JsonObject().apply {
                addProperty("notifyNewClient", config.notifyNewClient)
                addProperty("guestTimeLimitMinutes", config.guestTimeLimitMinutes)
                addProperty("guestDataLimitMb", config.guestDataLimitMb)
                addProperty("warnAt80Percent", config.warnAt80Percent)
                addProperty("batteryGuardPercent", config.batteryGuardPercent)
                addProperty("sleepTimerEndMs", config.sleepTimerEndMs)
                addProperty("idleAutoStopMinutes", config.idleAutoStopMinutes)
            },
        )
        val rulesArr = JsonArray()
        for (rule in rules.values) {
            rulesArr.add(
                JsonObject().apply {
                    addProperty("mac", rule.mac)
                    addProperty("nickname", rule.nickname)
                    addProperty("timeLimitMinutes", rule.timeLimitMinutes)
                    addProperty("dataLimitMb", rule.dataLimitMb)
                    addProperty("manualBlocked", rule.manualBlocked)
                    addProperty("quotaBlockedDayKey", rule.quotaBlockedDayKey)
                    addProperty("quotaBlockReason", rule.quotaBlockReason)
                },
            )
        }
        root.add("rules", rulesArr)

        val daysObj = JsonObject()
        for ((dayKey, map) in days) {
            val devArr = JsonArray()
            for (rec in map.values) {
                devArr.add(
                    JsonObject().apply {
                        addProperty("mac", rec.mac)
                        addProperty("ip", rec.ip)
                        addProperty("hostname", rec.hostname)
                        addProperty("firstSeenMs", rec.firstSeenMs)
                        addProperty("lastSeenMs", rec.lastSeenMs)
                        addProperty("onlineSeconds", rec.onlineSeconds)
                        addProperty("rxBytes", rec.rxBytes)
                        addProperty("txBytes", rec.txBytes)
                        addProperty("estimatedTraffic", rec.estimatedTraffic)
                        addProperty("sessionCount", rec.sessionCount)
                    },
                )
            }
            daysObj.add(dayKey, devArr)
        }
        root.add("days", daysObj)
        return root.toString()
    }

    data class DecodedState(
        val config: HotspotAutomationConfig?,
        val rules: List<ClientQuotaRule>,
        val days: Map<String, MutableMap<String, DailyClientRecord>>,
    )

    fun decode(raw: String?): DecodedState? {
        if (raw.isNullOrBlank()) return null
        return runCatching {
            val elem = JsonParser.parseString(raw)
            if (!elem.isJsonObject) return@runCatching null
            val root = elem.asJsonObject
            val cfgObj = root.optObj("config")
            val config = cfgObj?.let {
                HotspotAutomationConfig(
                    notifyNewClient = it.optBoolean("notifyNewClient", true),
                    guestTimeLimitMinutes = it.optInt("guestTimeLimitMinutes", 0),
                    guestDataLimitMb = it.optInt("guestDataLimitMb", 0),
                    warnAt80Percent = it.optBoolean("warnAt80Percent", true),
                    batteryGuardPercent = it.optInt("batteryGuardPercent", 0),
                    sleepTimerEndMs = it.optLong("sleepTimerEndMs", 0L),
                    idleAutoStopMinutes = it.optInt("idleAutoStopMinutes", 0),
                )
            }
            val parsedRules = mutableListOf<ClientQuotaRule>()
            root.optArr("rules")?.forEach { item ->
                if (!item.isJsonObject) return@forEach
                val o = item.asJsonObject
                val mac = TetherUserService.normalizeMac(o.optString("mac")) ?: return@forEach
                parsedRules.add(
                    ClientQuotaRule(
                        mac = mac,
                        nickname = o.optString("nickname").trim(),
                        timeLimitMinutes = o.optInt("timeLimitMinutes", 0).coerceAtLeast(0),
                        dataLimitMb = o.optInt("dataLimitMb", 0).coerceAtLeast(0),
                        manualBlocked = o.optBoolean("manualBlocked", false),
                        quotaBlockedDayKey = o.optString("quotaBlockedDayKey").trim(),
                        quotaBlockReason = o.optString("quotaBlockReason").trim(),
                    ),
                )
            }
            val parsedDays = linkedMapOf<String, MutableMap<String, DailyClientRecord>>()
            val daysObj = root.optObj("days")
            if (daysObj != null) {
                for (dKey in daysObj.keySet()) {
                    if (!DAY_KEY_REGEX.matches(dKey)) continue
                    val arr = daysObj.optArr(dKey) ?: continue
                    val dayMap = linkedMapOf<String, DailyClientRecord>()
                    for (item in arr) {
                        if (!item.isJsonObject) continue
                        val o = item.asJsonObject
                        val rawMac = o.optString("mac").trim()
                        val key = TetherUserService.normalizeMac(rawMac) ?: rawMac
                        if (key.isEmpty()) continue
                        dayMap[key] = DailyClientRecord(
                            mac = key,
                            ip = o.optString("ip").trim(),
                            hostname = o.optString("hostname").trim(),
                            firstSeenMs = o.optLong("firstSeenMs", 0L).coerceAtLeast(0L),
                            lastSeenMs = o.optLong("lastSeenMs", 0L).coerceAtLeast(0L),
                            onlineSeconds = o.optLong("onlineSeconds", 0L).coerceAtLeast(0L),
                            rxBytes = o.optLong("rxBytes", 0L).coerceAtLeast(0L),
                            txBytes = o.optLong("txBytes", 0L).coerceAtLeast(0L),
                            estimatedTraffic = o.optBoolean("estimatedTraffic", false),
                            sessionCount = o.optInt("sessionCount", 1).coerceAtLeast(1),
                        )
                    }
                    if (dayMap.isNotEmpty()) {
                        parsedDays[dKey] = dayMap
                    }
                }
            }
            DecodedState(config = config, rules = parsedRules, days = parsedDays)
        }.getOrNull()
    }

    fun parseTrafficSnapshotJson(raw: String?): ClientTrafficSnapshot {
        if (raw.isNullOrBlank()) return ClientTrafficSnapshot()
        return runCatching {
            val elem = JsonParser.parseString(raw)
            if (!elem.isJsonObject) return@runCatching ClientTrafficSnapshot()
            val obj = elem.asJsonObject
            val tunUp = obj.optLong("tunUpBytes", 0L).coerceAtLeast(0L)
            val tunDown = obj.optLong("tunDownBytes", 0L).coerceAtLeast(0L)
            val perMacObj = obj.optObj("perMac")
            val perMac = linkedMapOf<String, Pair<Long, Long>>()
            if (perMacObj != null) {
                for (rawMac in perMacObj.keySet()) {
                    val norm = TetherUserService.normalizeMac(rawMac) ?: continue
                    val entry = perMacObj.optObj(rawMac) ?: continue
                    perMac[norm] = entry.optLong("up", 0L).coerceAtLeast(0L) to
                        entry.optLong("down", 0L).coerceAtLeast(0L)
                }
            }
            ClientTrafficSnapshot(tunUp, tunDown, perMac)
        }.getOrDefault(ClientTrafficSnapshot())
    }

    private fun JsonObject.optObj(name: String): JsonObject? {
        val elem = get(name) ?: return null
        return if (elem.isJsonObject) elem.asJsonObject else null
    }

    private fun JsonObject.optArr(name: String): JsonArray? {
        val elem = get(name) ?: return null
        return if (elem.isJsonArray) elem.asJsonArray else null
    }

    private fun JsonObject.optString(name: String, default: String = ""): String {
        val elem = get(name) ?: return default
        return if (elem.isJsonPrimitive) runCatching { elem.asString }.getOrDefault(default) else default
    }

    private fun JsonObject.optInt(name: String, default: Int = 0): Int {
        val elem = get(name) ?: return default
        return if (elem.isJsonPrimitive) runCatching { elem.asInt }.getOrDefault(default) else default
    }

    private fun JsonObject.optLong(name: String, default: Long = 0L): Long {
        val elem = get(name) ?: return default
        return if (elem.isJsonPrimitive) runCatching { elem.asLong }.getOrDefault(default) else default
    }

    private fun JsonObject.optBoolean(name: String, default: Boolean = false): Boolean {
        val elem = get(name) ?: return default
        return if (elem.isJsonPrimitive) runCatching { elem.asBoolean }.getOrDefault(default) else default
    }
}
