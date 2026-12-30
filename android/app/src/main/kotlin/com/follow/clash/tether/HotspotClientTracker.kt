package com.follow.clash.tether

import java.util.Locale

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

        val rawElapsedMs = if (lastPollMs >= 0L && nowMs > lastPollMs && lastOnlineKeys.isNotEmpty()) {
            (nowMs - lastPollMs).coerceAtMost(60_000L)
        } else {
            0L
        }
        if (lastOnlineKeys.isEmpty()) {
            pendingTimeMs = 0L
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

        val connectedMacs = normalizedClients.mapNotNull { it.mac.takeIf { mac -> mac.isNotEmpty() } }.toSet()
        if (traffic.perMac.isNotEmpty()) {
            val observedMacs = linkedSetOf<String>()
            for ((rawMac, curr) in traffic.perMac) {
                val mac = TetherUserService.normalizeMac(rawMac) ?: continue
                observedMacs.add(mac)
                val currUp = curr.first.coerceAtLeast(0L)
                val currDown = curr.second.coerceAtLeast(0L)
                val prev = prevPerMac[mac]
                if (lastPollMs >= 0L && prev != null) {
                    val upDelta = if (currUp >= prev.first) currUp - prev.first else currUp
                    val downDelta = if (currDown >= prev.second) currDown - prev.second else currDown
                    perMacDeltas[mac] = upDelta to downDelta
                } else if (lastPollMs >= 0L) {
                    perMacDeltas[mac] = 0L to 0L
                }
                prevPerMac[mac] = currUp to currDown
            }
            prevPerMac.keys.retainAll(observedMacs + connectedMacs)
        } else if (connectedMacs.isEmpty()) {
            prevPerMac.clear()
        } else {
            prevPerMac.keys.retainAll(connectedMacs)
        }

        val newlyBlocked = mutableListOf<QuotaBlockEvent>()
        val newlyConnectedClients = mutableListOf<NewClientAlertEvent>()
        val quotaWarnings = mutableListOf<QuotaWarningEvent>()
        val activeNonPerMac = normalizedClients.filter { it.mac.isEmpty() || !perMacDeltas.containsKey(it.mac) }
        val fallbackCount = activeNonPerMac.size.coerceAtLeast(1)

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
                    onlineSeconds = 0L,
                    rxBytes = addDown,
                    txBytes = addUp,
                    estimatedTraffic = estimated,
                    sessionCount = 1,
                )
            } else {
                val addOnlineSec = if (client.key in lastOnlineKeys) dtSec else 0L
                DailyClientRecord(
                    mac = client.key,
                    ip = client.ip.ifEmpty { existing.ip },
                    hostname = client.hostname.ifEmpty { existing.hostname },
                    firstSeenMs = if (existing.firstSeenMs > 0L) existing.firstSeenMs else nowMs,
                    lastSeenMs = maxOf(existing.lastSeenMs, nowMs),
                    onlineSeconds = existing.onlineSeconds + addOnlineSec,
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

        if (safeMinutes <= 0 || todayRecord == null || todayRecord.onlineSeconds * 100L < safeMinutes * 60L * 80L) {
            warnedTodayKeys.remove("$dayKey|$normMac|$REASON_TIME_LIMIT")
        }
        if (safeMb <= 0 || todayRecord == null || todayRecord.totalBytes * 100L < safeMb.toLong() * BYTES_PER_MB * 80L) {
            warnedTodayKeys.remove("$dayKey|$normMac|$REASON_DATA_LIMIT")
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
            warnedTodayKeys.removeAll { it.startsWith("$dayKey|$normMac|") }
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
            warnedTodayKeys.clear()
        } else {
            val trimmed = dayKey.trim()
            days.remove(trimmed)
            warnedTodayKeys.removeAll { it.startsWith("$trimmed|") }
        }
    }

    fun pruneLegacyUpstreamLanGhosts(): Boolean {
        var changed = false
        val dayIterator = days.entries.iterator()
        while (dayIterator.hasNext()) {
            val (_, records) = dayIterator.next()
            val recIterator = records.entries.iterator()
            while (recIterator.hasNext()) {
                val (key, rec) = recIterator.next()
                val normMac = TetherUserService.normalizeMac(rec.mac).orEmpty()
                val rule = if (normMac.isNotEmpty()) rules[normMac] else null
                if (rule != null &&
                    (rule.nickname.isNotEmpty() ||
                        rule.manualBlocked ||
                        rule.timeLimitMinutes > 0 ||
                        rule.dataLimitMb > 0)
                ) {
                    continue
                }
                val ip = rec.ip.trim()
                val isCommonHomeRouterLan = ip.startsWith("192.168.0.") ||
                    ip.startsWith("192.168.1.") ||
                    key.startsWith("ip:192.168.0.") ||
                    key.startsWith("ip:192.168.1.")
                val isTinyBareMacGhost = ip.isEmpty() && rec.hostname.isBlank() && rec.totalBytes < 4096L
                if (isCommonHomeRouterLan || isTinyBareMacGhost) {
                    recIterator.remove()
                    changed = true
                }
            }
            if (records.isEmpty()) {
                dayIterator.remove()
                changed = true
            }
        }
        return changed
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

    fun encodeJson(): String = HotspotClientJsonCodec.encode(automationConfig, rules, days)

    fun loadJson(raw: String?) {
        rules.clear()
        days.clear()
        automationConfig = HotspotAutomationConfig()
        warnedTodayKeys.clear()
        val decoded = HotspotClientJsonCodec.decode(raw) ?: return
        decoded.config?.let(::setAutomationConfig)
        for (rule in decoded.rules) {
            if (!isRuleEmpty(rule)) {
                rules[rule.mac] = rule
            }
        }
        days.putAll(decoded.days)
        pruneOldDaysLocked()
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
        warnedTodayKeys.retainAll { it.startsWith("$todayKey|") }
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

        fun parseTrafficSnapshotJson(raw: String?): ClientTrafficSnapshot =
            HotspotClientJsonCodec.parseTrafficSnapshotJson(raw)
    }
}
