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

class HotspotClientTracker {
    private val rules = linkedMapOf<String, ClientQuotaRule>()
    private val days = linkedMapOf<String, MutableMap<String, DailyClientRecord>>()
    private var automationConfig = HotspotAutomationConfig()

    private var lastPollMs: Long = -1L
    private var pendingTimeMs: Long = 0L
    private var hasTunBaseline: Boolean = false
    private var prevTunUp: Long = 0L
    private var prevTunDown: Long = 0L
    private val prevPerMac = mutableMapOf<String, Pair<Long, Long>>()
    private val lastOnlineKeys = mutableSetOf<String>()
    private val sessionSeenMacs = mutableSetOf<String>()
    private val warnedTodayKeys = mutableSetOf<String>()

    fun resetLiveBaselines() {
        lastPollMs = -1L
        pendingTimeMs = 0L
        hasTunBaseline = false
        prevTunUp = 0L
        prevTunDown = 0L
        prevPerMac.clear()
        lastOnlineKeys.clear()
        sessionSeenMacs.clear()
    }

    fun getAutomationConfig(): HotspotAutomationConfig = automationConfig

    fun setAutomationConfig(config: HotspotAutomationConfig) {
        automationConfig = config.copy(
            guestTimeLimitMinutes = config.guestTimeLimitMinutes.coerceIn(0, 1440),
            guestDataLimitMb = config.guestDataLimitMb.coerceIn(0, 102400),
            batteryGuardPercent = config.batteryGuardPercent.coerceIn(0, 50),
            sleepTimerEndMs = config.sleepTimerEndMs.coerceAtLeast(0L),
            idleAutoStopMinutes = config.idleAutoStopMinutes.coerceIn(0, 240),
        )
    }

    fun clearExpiredSleepTimer() {
        if (automationConfig.sleepTimerEndMs > 0L) {
            automationConfig = automationConfig.copy(sleepTimerEndMs = 0L)
        }
    }

    fun onPoll(
        nowMs: Long,
        dayKey: String,
        connectedClients: List<Map<String, String>>,
        traffic: ClientTrafficSnapshot,
    ): PollEnforcementResult {
        expireStaleQuotaBlocksLocked(dayKey)

        val rawElapsedMs = if (lastPollMs >= 0L && nowMs > lastPollMs) {
            (nowMs - lastPollMs).coerceAtMost(60_000L)
        } else {
            0L
        }
        val totalMs = pendingTimeMs + rawElapsedMs
        val dtSec = totalMs / 1000L
        pendingTimeMs = totalMs % 1000L

        val tunUpDelta: Long
        val tunDownDelta: Long
        if (hasTunBaseline) {
            tunUpDelta = if (traffic.tunUpBytes >= prevTunUp) {
                traffic.tunUpBytes - prevTunUp
            } else {
                traffic.tunUpBytes.coerceAtLeast(0L)
            }
            tunDownDelta = if (traffic.tunDownBytes >= prevTunDown) {
                traffic.tunDownBytes - prevTunDown
            } else {
                traffic.tunDownBytes.coerceAtLeast(0L)
            }
        } else {
            tunUpDelta = 0L
            tunDownDelta = 0L
        }
        prevTunUp = traffic.tunUpBytes.coerceAtLeast(0L)
        prevTunDown = traffic.tunDownBytes.coerceAtLeast(0L)
        hasTunBaseline = true

        val dayMap = days.getOrPut(dayKey) { linkedMapOf() }
        val normalizedClients = connectedClients.mapNotNull { entry ->
            val rawMac = entry["mac"].orEmpty().trim()
            val normMac = TetherUserService.normalizeMac(rawMac).orEmpty()
            val ip = entry["ip"].orEmpty().trim()
            val key = normMac.ifEmpty { if (ip.isNotEmpty()) "ip:$ip" else "" }
            if (key.isEmpty()) null else NormalizedClient(key, normMac, ip, entry["hostname"].orEmpty().trim())
        }.distinctBy { it.key }

        val clientCount = normalizedClients.size
        val nextOnlineKeys = linkedSetOf<String>()
        val perMacDeltas = linkedMapOf<String, Pair<Long, Long>>()

        if (traffic.perMac.isNotEmpty()) {
            for ((rawMac, curr) in traffic.perMac) {
                val mac = TetherUserService.normalizeMac(rawMac) ?: continue
                val currUp = curr.first.coerceAtLeast(0L)
                val currDown = curr.second.coerceAtLeast(0L)
                if (lastPollMs >= 0L) {
                    val prev = prevPerMac[mac]
                    val upDelta = if (prev == null) currUp else if (currUp >= prev.first) currUp - prev.first else currUp
                    val downDelta = if (prev == null) currDown else if (currDown >= prev.second) currDown - prev.second else currDown
                    perMacDeltas[mac] = upDelta to downDelta
                }
                prevPerMac[mac] = currUp to currDown
            }
            prevPerMac.keys.retainAll(traffic.perMac.keys.mapNotNull { TetherUserService.normalizeMac(it) }.toSet())
        } else {
            prevPerMac.clear()
        }

        val newlyBlocked = mutableListOf<QuotaBlockEvent>()
        val newlyConnectedClients = mutableListOf<NewClientAlertEvent>()
        val quotaWarnings = mutableListOf<QuotaWarningEvent>()
        val activeNonPerMac = normalizedClients.filter { it.mac.isEmpty() || !perMacDeltas.containsKey(it.mac) }
        val fallbackCount = activeNonPerMac.size.coerceAtLeast(1)

        // Subtract exact per-MAC bytes if only some clients have iw counters, else split tun deltas.
        val perMacUpSum = perMacDeltas.values.sumOf { it.first }
        val perMacDownSum = perMacDeltas.values.sumOf { it.second }
        val remainingTunUp = (tunUpDelta - perMacUpSum).coerceAtLeast(0L)
        val remainingTunDown = (tunDownDelta - perMacDownSum).coerceAtLeast(0L)
        val splitUp = if (activeNonPerMac.isNotEmpty()) remainingTunUp / fallbackCount else 0L
        val splitDown = if (activeNonPerMac.isNotEmpty()) remainingTunDown / fallbackCount else 0L

        var fallbackRemainderAssigned = false
        for (client in normalizedClients) {
            nextOnlineKeys.add(client.key)
            val existing = dayMap[client.key]
            val newSession = existing == null ||
                (client.key !in lastOnlineKeys && (nowMs - existing.lastSeenMs) > SESSION_GAP_MS)
            val perMacDelta = if (client.mac.isNotEmpty()) perMacDeltas[client.mac] else null

            val addUp: Long
            val addDown: Long
            val estimated: Boolean
            if (perMacDelta != null) {
                addUp = perMacDelta.first
                addDown = perMacDelta.second
                estimated = existing?.estimatedTraffic == true && addUp == 0L && addDown == 0L && existing.totalBytes > 0L
            } else {
                val assignRemainder = !fallbackRemainderAssigned
                fallbackRemainderAssigned = true
                val upRem = if (assignRemainder) remainingTunUp - splitUp * activeNonPerMac.size else 0L
                val downRem = if (assignRemainder) remainingTunDown - splitDown * activeNonPerMac.size else 0L
                addUp = (splitUp + upRem).coerceAtLeast(0L)
                addDown = (splitDown + downRem).coerceAtLeast(0L)
                estimated = (existing?.estimatedTraffic == true) ||
                    (clientCount > 1 && (addUp > 0L || addDown > 0L || existing == null))
            }

            val updated = if (existing == null) {
                DailyClientRecord(
                    mac = client.key,
                    ip = client.ip,
                    hostname = client.hostname,
                    firstSeenMs = nowMs,
                    lastSeenMs = nowMs,
                    onlineSeconds = dtSec,
                    rxBytes = addDown,
                    txBytes = addUp,
                    estimatedTraffic = estimated,
                    sessionCount = 1,
                )
            } else {
                DailyClientRecord(
                    mac = client.key,
                    ip = client.ip.ifEmpty { existing.ip },
                    hostname = client.hostname.ifEmpty { existing.hostname },
                    firstSeenMs = if (existing.firstSeenMs > 0L) existing.firstSeenMs else nowMs,
                    lastSeenMs = maxOf(existing.lastSeenMs, nowMs),
                    onlineSeconds = existing.onlineSeconds + dtSec,
                    rxBytes = existing.rxBytes + addDown,
                    txBytes = existing.txBytes + addUp,
                    estimatedTraffic = estimated,
                    sessionCount = existing.sessionCount + (if (newSession) 1 else 0),
                )
            }
            val isFirstSeenToday = existing == null
            dayMap[client.key] = updated

            if (client.mac.isNotEmpty()) {
                val existingRule = rules[client.mac]
                if (automationConfig.notifyNewClient &&
                    client.mac !in sessionSeenMacs &&
                    isFirstSeenToday &&
                    existingRule?.nickname.isNullOrEmpty() &&
                    existingRule?.manualBlocked != true
                ) {
                    val display = client.hostname.ifEmpty {
                        client.ip.ifEmpty { client.mac.uppercase(Locale.ROOT) }
                    }
                    newlyConnectedClients.add(
                        NewClientAlertEvent(
                            mac = client.mac,
                            displayName = display,
                            ip = client.ip.ifEmpty { client.mac.uppercase(Locale.ROOT) },
                        ),
                    )
                }
                sessionSeenMacs.add(client.mac)
                val eval = evaluateQuotaForRecordLocked(client.mac, updated, dayKey)
                eval.blockEvent?.let { newlyBlocked.add(it) }
                eval.warningEvent?.let { quotaWarnings.add(it) }
            }
        }

        lastPollMs = nowMs
        lastOnlineKeys.clear()
        lastOnlineKeys.addAll(nextOnlineKeys)
        pruneOldDaysLocked()
        return PollEnforcementResult(
            blockedMacs = effectiveBlockedMacs(dayKey),
            newlyBlocked = newlyBlocked,
            newlyConnectedClients = newlyConnectedClients,
            quotaWarnings = quotaWarnings,
        )
    }

    fun setClientLimit(
        mac: String,
        timeLimitMinutes: Int,
        dataLimitMb: Int,
        nickname: String?,
        dayKey: String,
    ): Set<String> {
        val normMac = TetherUserService.normalizeMac(mac) ?: return effectiveBlockedMacs(dayKey)
        expireStaleQuotaBlocksLocked(dayKey)
        val safeMinutes = timeLimitMinutes.coerceAtLeast(0)
        val safeMb = dataLimitMb.coerceAtLeast(0)
        val existingRule = rules[normMac]
        val nextNickname = nickname?.trim() ?: existingRule?.nickname.orEmpty()
        var nextRule = (existingRule ?: ClientQuotaRule(mac = normMac)).copy(
            nickname = nextNickname,
            timeLimitMinutes = safeMinutes,
            dataLimitMb = safeMb,
        )

        val todayRecord = days[dayKey]?.get(normMac)
        val timeExceeded = safeMinutes > 0 && todayRecord != null && todayRecord.onlineSeconds >= safeMinutes * 60L
        val dataExceeded = safeMb > 0 && todayRecord != null && todayRecord.totalBytes >= safeMb.toLong() * BYTES_PER_MB

        nextRule = when {
            timeExceeded -> nextRule.copy(quotaBlockedDayKey = dayKey, quotaBlockReason = REASON_TIME_LIMIT)
            dataExceeded -> nextRule.copy(quotaBlockedDayKey = dayKey, quotaBlockReason = REASON_DATA_LIMIT)
            else -> nextRule.copy(quotaBlockedDayKey = "", quotaBlockReason = "")
        }

        if (isRuleEmpty(nextRule)) {
            rules.remove(normMac)
        } else {
            rules[normMac] = nextRule
        }
        return effectiveBlockedMacs(dayKey)
    }

    fun setClientBlocked(
        mac: String,
        blocked: Boolean,
        resetTodayQuota: Boolean,
        dayKey: String,
    ): Set<String> {
        val normMac = TetherUserService.normalizeMac(mac) ?: return effectiveBlockedMacs(dayKey)
        expireStaleQuotaBlocksLocked(dayKey)
        val existingRule = rules[normMac] ?: ClientQuotaRule(mac = normMac)
        val nextRule = if (blocked) {
            existingRule.copy(manualBlocked = true)
        } else {
            existingRule.copy(
                manualBlocked = false,
                quotaBlockedDayKey = "",
                quotaBlockReason = "",
            )
        }
        if (!blocked && resetTodayQuota) {
            val dayMap = days[dayKey]
            val prev = dayMap?.get(normMac)
            if (prev != null) {
                dayMap[normMac] = prev.copy(onlineSeconds = 0L, rxBytes = 0L, txBytes = 0L)
            }
        }
        if (isRuleEmpty(nextRule)) {
            rules.remove(normMac)
        } else {
            rules[normMac] = nextRule
        }
        return effectiveBlockedMacs(dayKey)
    }

    fun clearHistory(dayKey: String? = null) {
        if (dayKey.isNullOrBlank()) {
            days.clear()
        } else {
            days.remove(dayKey.trim())
        }
    }

    fun effectiveBlockedMacs(dayKey: String): Set<String> {
        val blocked = linkedSetOf<String>()
        for ((mac, rule) in rules) {
            if (rule.manualBlocked || rule.quotaBlockedDayKey == dayKey) {
                blocked.add(mac)
            }
        }
        return blocked
    }

    fun buildStatusPayload(
        connectedClients: List<Map<String, String>>,
        dayKey: String,
    ): Map<String, Any?> {
        expireStaleQuotaBlocksLocked(dayKey)
        val todayMap = days[dayKey].orEmpty()

        val enrichedConnected = connectedClients.mapNotNull { entry ->
            val rawMac = entry["mac"].orEmpty().trim()
            val normMac = TetherUserService.normalizeMac(rawMac).orEmpty()
            val ip = entry["ip"].orEmpty().trim()
            val key = normMac.ifEmpty { if (ip.isNotEmpty()) "ip:$ip" else "" }
            if (key.isEmpty()) return@mapNotNull null
            val record = todayMap[key]
            val rule = if (normMac.isNotEmpty()) rules[normMac] else null
            clientPayloadMap(
                mac = normMac.ifEmpty { rawMac },
                ip = ip.ifEmpty { record?.ip.orEmpty() },
                hostname = entry["hostname"].orEmpty().trim().ifEmpty { record?.hostname.orEmpty() },
                rule = rule,
                record = record,
                dayKey = dayKey,
            )
        }

        val connectedKeys = enrichedConnected.mapNotNull {
            TetherUserService.normalizeMac(it["mac"]?.toString().orEmpty())
        }.toSet()

        val blockedList = rules.values
            .filter { it.manualBlocked || it.quotaBlockedDayKey == dayKey }
            .map { rule ->
                val record = findLatestRecordLocked(rule.mac, dayKey)
                clientPayloadMap(
                    mac = rule.mac,
                    ip = record?.ip.orEmpty(),
                    hostname = record?.hostname.orEmpty(),
                    rule = rule,
                    record = days[dayKey]?.get(rule.mac),
                    dayKey = dayKey,
                ) + mapOf("onlineNow" to (rule.mac in connectedKeys))
            }

        val sortedDays = days.entries
            .sortedByDescending { it.key }
            .map { (dKey, records) ->
                val sortedDevices = records.values
                    .sortedByDescending { it.lastSeenMs }
                    .map { rec ->
                        val normMac = TetherUserService.normalizeMac(rec.mac).orEmpty()
                        val rule = if (normMac.isNotEmpty()) rules[normMac] else null
                        clientPayloadMap(
                            mac = normMac.ifEmpty { rec.mac },
                            ip = rec.ip,
                            hostname = rec.hostname,
                            rule = rule,
                            record = rec,
                            dayKey = dayKey,
                            recordDayKey = dKey,
                        )
                    }
                val totalBytes = records.values.sumOf { it.totalBytes }
                val totalSeconds = records.values.sumOf { it.onlineSeconds }
                mapOf(
                    "dayKey" to dKey,
                    "deviceCount" to sortedDevices.size,
                    "totalBytes" to totalBytes,
                    "totalOnlineSeconds" to totalSeconds,
                    "devices" to sortedDevices,
                )
            }

        val todayTotalBytes = todayMap.values.sumOf { it.totalBytes }
        return mapOf(
            "connectedClients" to enrichedConnected,
            "blockedClients" to blockedList,
            "dailyClientHistory" to sortedDays,
            "todayHotspotBytes" to todayTotalBytes,
            "automationConfig" to automationConfig.toPayloadMap(),
        )
    }

    fun encodeJson(): String {
        val root = JsonObject()
        root.addProperty("v", 1)
        root.add(
            "config",
            JsonObject().apply {
                addProperty("notifyNewClient", automationConfig.notifyNewClient)
                addProperty("guestTimeLimitMinutes", automationConfig.guestTimeLimitMinutes)
                addProperty("guestDataLimitMb", automationConfig.guestDataLimitMb)
                addProperty("warnAt80Percent", automationConfig.warnAt80Percent)
                addProperty("batteryGuardPercent", automationConfig.batteryGuardPercent)
                addProperty("sleepTimerEndMs", automationConfig.sleepTimerEndMs)
                addProperty("idleAutoStopMinutes", automationConfig.idleAutoStopMinutes)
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

    fun loadJson(raw: String?) {
        rules.clear()
        days.clear()
        automationConfig = HotspotAutomationConfig()
        warnedTodayKeys.clear()
        if (raw.isNullOrBlank()) return
        runCatching {
            val elem = JsonParser.parseString(raw)
            if (!elem.isJsonObject) return@runCatching
            val root = elem.asJsonObject
            val cfgObj = root.optObj("config")
            if (cfgObj != null) {
                setAutomationConfig(
                    HotspotAutomationConfig(
                        notifyNewClient = cfgObj.optBoolean("notifyNewClient", true),
                        guestTimeLimitMinutes = cfgObj.optInt("guestTimeLimitMinutes", 0),
                        guestDataLimitMb = cfgObj.optInt("guestDataLimitMb", 0),
                        warnAt80Percent = cfgObj.optBoolean("warnAt80Percent", true),
                        batteryGuardPercent = cfgObj.optInt("batteryGuardPercent", 0),
                        sleepTimerEndMs = cfgObj.optLong("sleepTimerEndMs", 0L),
                        idleAutoStopMinutes = cfgObj.optInt("idleAutoStopMinutes", 0),
                    ),
                )
            }
            val rulesArr = root.optArr("rules")
            if (rulesArr != null) {
                for (item in rulesArr) {
                    if (!item.isJsonObject) continue
                    val o = item.asJsonObject
                    val mac = TetherUserService.normalizeMac(o.optString("mac")) ?: continue
                    val rule = ClientQuotaRule(
                        mac = mac,
                        nickname = o.optString("nickname").trim(),
                        timeLimitMinutes = o.optInt("timeLimitMinutes", 0).coerceAtLeast(0),
                        dataLimitMb = o.optInt("dataLimitMb", 0).coerceAtLeast(0),
                        manualBlocked = o.optBoolean("manualBlocked", false),
                        quotaBlockedDayKey = o.optString("quotaBlockedDayKey").trim(),
                        quotaBlockReason = o.optString("quotaBlockReason").trim(),
                    )
                    if (!isRuleEmpty(rule)) {
                        rules[mac] = rule
                    }
                }
            }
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
                        days[dKey] = dayMap
                    }
                }
            }
            pruneOldDaysLocked()
        }
    }

    private data class QuotaEvalResult(
        val blockEvent: QuotaBlockEvent? = null,
        val warningEvent: QuotaWarningEvent? = null,
    )

    private fun evaluateQuotaForRecordLocked(
        mac: String,
        record: DailyClientRecord,
        dayKey: String,
    ): QuotaEvalResult {
        val rule = rules[mac]
        if (rule?.quotaBlockedDayKey == dayKey || rule?.manualBlocked == true) {
            return QuotaEvalResult()
        }

        val isNicknamed = rule?.nickname?.isNotEmpty() == true
        val hasExplicitLimit = (rule?.timeLimitMinutes ?: 0) > 0 || (rule?.dataLimitMb ?: 0) > 0
        val effTimeMinutes = when {
            hasExplicitLimit -> rule?.timeLimitMinutes ?: 0
            isNicknamed -> 0
            else -> automationConfig.guestTimeLimitMinutes
        }
        val effDataMb = when {
            hasExplicitLimit -> rule?.dataLimitMb ?: 0
            isNicknamed -> 0
            else -> automationConfig.guestDataLimitMb
        }
        if (effTimeMinutes <= 0 && effDataMb <= 0) return QuotaEvalResult()

        val display = rule?.nickname.orEmpty().ifEmpty {
            record.hostname.ifEmpty {
                record.ip.ifEmpty { mac.uppercase(Locale.ROOT) }
            }
        }

        val hitTime = effTimeMinutes > 0 && record.onlineSeconds >= effTimeMinutes * 60L
        val hitData = effDataMb > 0 && record.totalBytes >= effDataMb.toLong() * BYTES_PER_MB
        if (hitTime || hitData) {
            val reason = if (hitTime) REASON_TIME_LIMIT else REASON_DATA_LIMIT
            val limitValue = if (hitTime) effTimeMinutes else effDataMb
            val baseRule = rule ?: ClientQuotaRule(mac = mac)
            rules[mac] = baseRule.copy(
                quotaBlockedDayKey = dayKey,
                quotaBlockReason = reason,
            )
            return QuotaEvalResult(
                blockEvent = QuotaBlockEvent(
                    mac = mac,
                    displayName = display,
                    reason = reason,
                    limitValue = limitValue,
                ),
            )
        }

        if (!automationConfig.warnAt80Percent) return QuotaEvalResult()
        if (effTimeMinutes > 0) {
            val thresholdSec = effTimeMinutes * 60L
            val warnKey = "$dayKey|$mac|$REASON_TIME_LIMIT"
            if (warnKey !in warnedTodayKeys && record.onlineSeconds * 100L >= thresholdSec * 80L) {
                warnedTodayKeys.add(warnKey)
                val pct = ((record.onlineSeconds * 100L) / thresholdSec).toInt().coerceIn(80, 99)
                return QuotaEvalResult(
                    warningEvent = QuotaWarningEvent(
                        mac = mac,
                        displayName = display,
                        reason = REASON_TIME_LIMIT,
                        percentUsed = pct,
                        limitValue = effTimeMinutes,
                    ),
                )
            }
        }
        if (effDataMb > 0) {
            val thresholdBytes = effDataMb.toLong() * BYTES_PER_MB
            val warnKey = "$dayKey|$mac|$REASON_DATA_LIMIT"
            if (warnKey !in warnedTodayKeys && record.totalBytes * 100L >= thresholdBytes * 80L) {
                warnedTodayKeys.add(warnKey)
                val pct = ((record.totalBytes * 100L) / thresholdBytes).toInt().coerceIn(80, 99)
                return QuotaEvalResult(
                    warningEvent = QuotaWarningEvent(
                        mac = mac,
                        displayName = display,
                        reason = REASON_DATA_LIMIT,
                        percentUsed = pct,
                        limitValue = effDataMb,
                    ),
                )
            }
        }
        return QuotaEvalResult()
    }

    private fun expireStaleQuotaBlocksLocked(todayKey: String) {
        val iterator = rules.entries.iterator()
        while (iterator.hasNext()) {
            val (mac, rule) = iterator.next()
            if (rule.quotaBlockedDayKey.isNotEmpty() && rule.quotaBlockedDayKey != todayKey) {
                val cleared = rule.copy(quotaBlockedDayKey = "", quotaBlockReason = "")
                if (isRuleEmpty(cleared)) {
                    iterator.remove()
                } else {
                    rules[mac] = cleared
                }
            }
        }
    }

    private fun pruneOldDaysLocked() {
        if (days.size <= MAX_HISTORY_DAYS) return
        val oldestKeys = days.keys.sorted().take(days.size - MAX_HISTORY_DAYS)
        for (oldKey in oldestKeys) {
            days.remove(oldKey)
        }
    }

    private fun findLatestRecordLocked(mac: String, preferDayKey: String): DailyClientRecord? {
        days[preferDayKey]?.get(mac)?.let { return it }
        return days.entries
            .sortedByDescending { it.key }
            .firstNotNullOfOrNull { it.value[mac] }
    }

    private fun clientPayloadMap(
        mac: String,
        ip: String,
        hostname: String,
        rule: ClientQuotaRule?,
        record: DailyClientRecord?,
        dayKey: String,
        recordDayKey: String = dayKey,
    ): Map<String, Any?> {
        val quotaReason = if (rule != null && rule.quotaBlockedDayKey == dayKey && recordDayKey == dayKey) {
            rule.quotaBlockReason
        } else {
            ""
        }
        val manualActive = rule?.manualBlocked == true
        val blocked = manualActive || quotaReason.isNotEmpty()
        val blockReason = when {
            manualActive -> REASON_MANUAL
            quotaReason.isNotEmpty() -> quotaReason
            else -> ""
        }
        return mapOf(
            "ip" to ip,
            "mac" to mac,
            "hostname" to hostname,
            "nickname" to rule?.nickname.orEmpty(),
            "onlineSeconds" to (record?.onlineSeconds ?: 0L),
            "rxBytes" to (record?.rxBytes ?: 0L),
            "txBytes" to (record?.txBytes ?: 0L),
            "estimatedTraffic" to (record?.estimatedTraffic ?: false),
            "timeLimitMinutes" to (rule?.timeLimitMinutes ?: 0),
            "dataLimitMb" to (rule?.dataLimitMb ?: 0),
            "blocked" to blocked,
            "blockReason" to blockReason,
            "firstSeenMs" to (record?.firstSeenMs ?: 0L),
            "lastSeenMs" to (record?.lastSeenMs ?: 0L),
            "sessionCount" to (record?.sessionCount ?: 1),
        )
    }

    private fun isRuleEmpty(rule: ClientQuotaRule): Boolean {
        return rule.nickname.isEmpty() &&
            rule.timeLimitMinutes <= 0 &&
            rule.dataLimitMb <= 0 &&
            !rule.manualBlocked &&
            rule.quotaBlockedDayKey.isEmpty()
    }

    private data class NormalizedClient(
        val key: String,
        val mac: String,
        val ip: String,
        val hostname: String,
    )

    companion object {
        const val REASON_TIME_LIMIT = "time_limit"
        const val REASON_DATA_LIMIT = "data_limit"
        const val REASON_MANUAL = "manual"
        const val MAX_HISTORY_DAYS = 30
        private const val BYTES_PER_MB = 1024L * 1024L
        private const val SESSION_GAP_MS = 30_000L
        private val DAY_KEY_REGEX = Regex("^\\d{4}-\\d{2}-\\d{2}$")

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
    }
}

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
