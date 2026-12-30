package com.follow.clash.service.modules

import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.util.Locale
import kotlin.coroutines.coroutineContext

internal const val SMART_FAILOVER_TICK_INTERVAL_MS = 15_000L
internal const val SMART_FAILOVER_PERIODIC_PROBE_INTERVAL_MS = 180_000L
internal const val SMART_FAILOVER_SUSPECT_PROBE_INTERVAL_MS = 60_000L
internal const val SMART_FAILOVER_SWITCH_COOLDOWN_MS = 20_000L
internal const val STARTUP_DEAD_NODE_CHECK_DELAY_MS = 800L
internal const val WAKE_CHECK_DELAY_MS = 500L
internal const val SMART_FAILOVER_CONFIRM_WAIT_MS = 500L
internal const val SMART_FAILOVER_PROBE_TIMEOUT_MS = 4_000
internal const val SMART_FAILOVER_MIRROR_PROBE_TIMEOUT_MS = 2_500
internal const val SMART_FAILOVER_PROBE_BATCH_SIZE = 4
internal const val SMART_FAILOVER_FAST_CANDIDATE_MS = 350
internal const val SMART_FAILOVER_SLOW_DELAY_MS = 1_200
internal const val SMART_FAILOVER_FAST_ENOUGH_MS = 650
internal const val SMART_FAILOVER_DEGRADED_IMPROVE_MS = 300
internal const val SMART_FAILOVER_QUARANTINE_TTL_MS = 180_000L
internal const val SMART_FAILOVER_QUARANTINE_PENALTY_MS = 1_500

internal const val SMART_FAILOVER_PRIMARY_PROBE_URL = "https://www.gstatic.com/generate_204"
internal const val SMART_FAILOVER_FALLBACK_PROBE_URL = "https://cp.cloudflare.com/generate_204"
internal const val SMART_FAILOVER_EXPECTED_STATUS = "204"

internal const val STALLED_ZERO_DOWN_AGE_MS = 8_000L
internal const val STALLED_ZERO_DOWN_MIN_UPLOAD = 256L
internal const val STALLED_THROTTLED_AGE_MS = 12_000L
internal const val STALLED_THROTTLED_MIN_UPLOAD = 1_024L
internal const val STALLED_MAX_TOTAL_DOWNLOAD = 2_048L
internal const val STALLED_UPLOAD_MAX_BYTES = 65_536L
internal const val STALLED_HEALTHY_DOWN_BYTES = 8_192L

private val PUSH_NOTIFICATION_PORTS = setOf(2197, 5222, 5223, 5228, 5229, 5230)

private val PUSH_NOTIFICATION_EXACT_HOSTS = setOf(
    "mtalk.google.com",
    "mtalk4.google.com",
    "mtalk-staging.google.com",
    "mtalk-dev.google.com",
    "fcm.googleapis.com",
    "push.apple.com",
    "courier-push-apple.com.akadns.net",
    "push.samsungosp.com",
    "spp.samsung.com",
    "edge-mqtt.facebook.com",
    "mqtt.c10r.facebook.com",
    "push.zaloapp.com",
    "onesignal.com",
)

private val PUSH_NOTIFICATION_HOST_SUFFIXES = listOf(
    ".mtalk.google.com",
    "-mtalk.google.com",
    ".push.apple.com",
    ".push-apple.com.akadns.net",
    ".push.samsungosp.com",
    ".spp.samsung.com",
    ".mqtt-mini.facebook.com",
    ".mqtt.facebook.com",
    ".push.zaloapp.com",
    ".onesignal.com",
)

private data class CarrierPlanTagRule(val tag: String, val keywords: List<String>)

private val CARRIER_PLAN_TAG_RULES = listOf(
    CarrierPlanTagRule("tiktok", listOf("tiktok", "bytedance", "byteoversea")),
    CarrierPlanTagRule("lienquan", listOf("lien quan", "lienquan", "liên quân", "kgvn", "garena", "garenanow")),
    CarrierPlanTagRule("youtube", listOf("youtube", "youtu.be", "googlevideo")),
    CarrierPlanTagRule("facebook", listOf("facebook", "fb.com", "fbcdn", "instagram")),
    CarrierPlanTagRule("zalo", listOf("zalo", "zadn")),
    CarrierPlanTagRule("tv360", listOf("tv360")),
    CarrierPlanTagRule("mytv", listOf("mytv")),
    CarrierPlanTagRule("vieon", listOf("vieon", "cliptv")),
    CarrierPlanTagRule("fptplay", listOf("fptplay", "fpt play")),
    CarrierPlanTagRule("spotify", listOf("spotify", "scdn.co")),
    CarrierPlanTagRule("netflix", listOf("netflix", "fast.com", "nflx")),
    CarrierPlanTagRule(
        "zero_dong",
        listOf(
            "0đ", "0d", "nền", "nen ", "klvtlt", "kll", "khong luu luong",
            "viettel", "vtl", "vina", "vnpt", "vnp", "mobi", "mbf",
            "wintel", "reddi", "itel", "itelecom", "saymee", "mylocal",
            "vnsky", "vietnamobile", "gmobile", "bug host",
        ),
    ),
)

private val DUMMY_PROXY_NAME_REGEX = Regex(
    "(剩余流量|套餐到期|距离下次重置|官网|群组|频道|traffic\\s*[:：]|expire\\s*[:：]|dung\\s*lượng\\s*[:：]|hạn\\s*(?:sử\\s*)?d[uùụ]ng\\s*[:：])",
    RegexOption.IGNORE_CASE,
)

internal fun isDummyInfoProxyName(name: String): Boolean {
    val trimmed = name.trim()
    return trimmed.isNotEmpty() && DUMMY_PROXY_NAME_REGEX.containsMatchIn(trimmed)
}

internal fun isPushNotificationPort(port: Int): Boolean = port in PUSH_NOTIFICATION_PORTS

internal fun isPushNotificationHost(host: String): Boolean {
    val h = host.trim().trimEnd('.').lowercase(Locale.ROOT)
    if (h.isEmpty()) return false
    if (h in PUSH_NOTIFICATION_EXACT_HOSTS) return true
    return PUSH_NOTIFICATION_HOST_SUFFIXES.any { suffix -> h.endsWith(suffix) }
}

internal fun isPushNotificationConnection(conn: ConnectionRecord): Boolean =
    isPushNotificationPort(conn.destinationPort) ||
        isPushNotificationHost(conn.host) ||
        isPushNotificationHost(conn.sniffHost)

private class LeafStreamStats(
    var zeroDownConns: Int = 0,
    var throttledConns: Int = 0,
    var healthyDownConns: Int = 0,
    var totalDown: Long = 0L,
) {
    fun isStalled(): Boolean =
        healthyDownConns == 0 &&
            (zeroDownConns >= 2 || (throttledConns >= 3 && totalDown < STALLED_MAX_TOTAL_DOWNLOAD))
}

internal fun detectStalledProxy(
    connections: List<ConnectionRecord>,
    activeLeaf: String,
    nowMs: Long,
): String? {
    val statsByLeaf = HashMap<String, LeafStreamStats>()
    for (conn in connections) {
        if (conn.chains.isEmpty() || isPushNotificationConnection(conn)) continue
        val leaf = conn.chains.first()
        if (leaf.isBlank() || isSmartFailoverBuiltinName(leaf)) continue
        if (activeLeaf.isNotEmpty() && leaf != activeLeaf) continue
        val entry = statsByLeaf.getOrPut(leaf) { LeafStreamStats() }
        val ageMs = nowMs - conn.startMs
        if (conn.download >= STALLED_HEALTHY_DOWN_BYTES) {
            entry.healthyDownConns++
        }
        if (conn.upload < STALLED_UPLOAD_MAX_BYTES) {
            if (ageMs >= STALLED_ZERO_DOWN_AGE_MS &&
                conn.upload >= STALLED_ZERO_DOWN_MIN_UPLOAD &&
                conn.download == 0L
            ) {
                entry.zeroDownConns++
            }
            if (ageMs >= STALLED_THROTTLED_AGE_MS && conn.upload >= STALLED_THROTTLED_MIN_UPLOAD) {
                entry.throttledConns++
                entry.totalDown += conn.download
            }
        }
    }
    if (activeLeaf.isNotEmpty()) {
        return activeLeaf.takeIf { statsByLeaf[activeLeaf]?.isStalled() == true }
    }
    return statsByLeaf.keys.sorted().firstOrNull { leaf -> statsByLeaf[leaf]?.isStalled() == true }
}

internal fun classifyCarrierPlanTag(name: String): String {
    val lower = name.trim().lowercase(Locale.ROOT)
    if (lower.isEmpty()) return ""
    for (rule in CARRIER_PLAN_TAG_RULES) {
        if (rule.keywords.any { kw -> lower.contains(kw) }) {
            return rule.tag
        }
    }
    return ""
}

internal fun orderFailoverCandidatesByAffinity(
    candidates: List<String>,
    currentPick: String,
): List<List<String>> {
    val currentTag = classifyCarrierPlanTag(currentPick)
    if (currentTag.isEmpty()) return listOf(candidates)
    val samePlan = mutableListOf<String>()
    val otherZeroRated = mutableListOf<String>()
    val standard = mutableListOf<String>()
    for (name in candidates) {
        val tag = classifyCarrierPlanTag(name)
        when {
            tag == currentTag -> samePlan += name
            tag.isNotEmpty() -> otherZeroRated += name
            else -> standard += name
        }
    }
    return listOf(samePlan, otherZeroRated, standard)
}

internal fun shouldSwitchForDegradedPing(
    confirmedDelay: Int,
    bestRawDelay: Int,
    stalledSuspected: Boolean,
): Boolean {
    if (stalledSuspected || confirmedDelay <= 0) {
        return bestRawDelay > 0
    }
    if (confirmedDelay < SMART_FAILOVER_SLOW_DELAY_MS) {
        return false
    }
    return bestRawDelay in 1 until SMART_FAILOVER_FAST_ENOUGH_MS &&
        bestRawDelay + SMART_FAILOVER_DEGRADED_IMPROVE_MS <= confirmedDelay
}

internal class QuarantineTracker(
    private val ttlMs: Long = SMART_FAILOVER_QUARANTINE_TTL_MS,
    private val penaltyMs: Int = SMART_FAILOVER_QUARANTINE_PENALTY_MS,
) {
    private val entries = HashMap<String, Long>()

    @Synchronized
    fun quarantine(name: String, nowMs: Long) {
        if (name.isBlank()) return
        pruneLocked(nowMs)
        entries[name] = nowMs + ttlMs
    }

    @Synchronized
    fun isQuarantined(name: String, nowMs: Long): Boolean {
        pruneLocked(nowMs)
        val until = entries[name] ?: return false
        return nowMs < until
    }

    fun effectiveScore(name: String, rawDelayMs: Int, nowMs: Long): Int =
        if (isQuarantined(name, nowMs)) rawDelayMs + penaltyMs else rawDelayMs

    fun selectBestFromDelays(
        delays: Map<String, Int>,
        orderedCandidates: List<String>,
        nowMs: Long,
    ): CandidateDelay? {
        var bestScore = Int.MAX_VALUE
        var bestRaw = Int.MAX_VALUE
        var bestName: String? = null
        for (name in orderedCandidates) {
            val raw = delays[name] ?: continue
            if (raw <= 0) continue
            val score = effectiveScore(name, raw, nowMs)
            if (score < bestScore || (score == bestScore && raw < bestRaw)) {
                bestScore = score
                bestRaw = raw
                bestName = name
            }
        }
        return bestName?.let { CandidateDelay(it, bestRaw) }
    }

    @Synchronized
    fun clear() = entries.clear()

    private fun pruneLocked(nowMs: Long) {
        val it = entries.entries.iterator()
        while (it.hasNext()) {
            if (nowMs >= it.next().value) it.remove()
        }
    }
}

internal suspend fun selectFailoverCandidateBatched(
    candidates: List<String>,
    currentPick: String,
    nowMs: Long,
    batchSize: Int,
    quarantine: QuarantineTracker,
    probe: suspend (name: String) -> Int,
): CandidateDelay? {
    if (candidates.isEmpty()) return null
    val effectiveBatch = batchSize.coerceAtLeast(1)

    suspend fun probePool(pool: List<String>): CandidateDelay? {
        if (pool.isEmpty()) return null
        var best: CandidateDelay? = null
        if (effectiveBatch == 1) {
            for (name in pool) {
                if (!currentCoroutineContext().isActive) break
                val delay = probe(name)
                if (delay <= 0) continue
                if (delay < SMART_FAILOVER_FAST_CANDIDATE_MS) return CandidateDelay(name, delay)
                if (best == null || delay < best.delayMs) best = CandidateDelay(name, delay)
            }
            return best
        }

        for (wave in pool.chunked(effectiveBatch)) {
            if (!currentCoroutineContext().isActive) break
            val results = Channel<CandidateDelay>(capacity = wave.size)
            val waveScope = CoroutineScope(coroutineContext + SupervisorJob(coroutineContext[Job]))
            try {
                for (name in wave) {
                    waveScope.launch {
                        val d = try {
                            probe(name)
                        } catch (cancelled: CancellationException) {
                            if (!waveScope.isActive) throw cancelled
                            -2
                        } catch (_: Throwable) {
                            -2
                        }
                        results.trySend(CandidateDelay(name, d))
                    }
                }
                var waveFast: CandidateDelay? = null
                repeat(wave.size) {
                    val res = results.receive()
                    if (res.delayMs > 0) {
                        val prevFast = waveFast
                        if (res.delayMs < SMART_FAILOVER_FAST_CANDIDATE_MS &&
                            (prevFast == null || res.delayMs < prevFast.delayMs)
                        ) {
                            waveFast = res
                        }
                        val prevBest = best
                        if (prevBest == null || res.delayMs < prevBest.delayMs) {
                            best = res
                        }
                        val initialFast = waveFast
                        if (initialFast != null) {
                            var fastWin: CandidateDelay = initialFast
                            while (true) {
                                val extra = results.tryReceive().getOrNull() ?: break
                                if (extra.delayMs in 1 until SMART_FAILOVER_FAST_CANDIDATE_MS &&
                                    extra.delayMs < fastWin.delayMs
                                ) {
                                    fastWin = extra
                                }
                            }
                            return fastWin
                        }
                    }
                }
            } finally {
                waveScope.cancel()
                results.close()
            }
        }
        return best
    }

    val tiers = orderFailoverCandidatesByAffinity(candidates, currentPick)
    val quarantinedByTier = MutableList(tiers.size) { mutableListOf<String>() }
    for ((index, tier) in tiers.withIndex()) {
        val clean = mutableListOf<String>()
        for (name in tier) {
            if (name.isBlank() || name == currentPick) continue
            if (quarantine.isQuarantined(name, nowMs)) {
                quarantinedByTier[index] += name
            } else {
                clean += name
            }
        }
        probePool(clean)?.let { return it }
    }
    for (quarantined in quarantinedByTier) {
        probePool(quarantined)?.let { return it }
    }
    return null
}

internal suspend fun probeFastestCandidateBatched(
    candidates: List<String>,
    batchSize: Int = SMART_FAILOVER_PROBE_BATCH_SIZE,
    probe: suspend (name: String) -> Int,
): CandidateDelay? {
    val pool = candidates.filter { it.isNotBlank() }.distinct()
    if (pool.isEmpty()) return null
    val effectiveBatch = batchSize.coerceAtLeast(1)
    val delays = LinkedHashMap<String, Int>(pool.size)

    for (wave in pool.chunked(effectiveBatch)) {
        if (!currentCoroutineContext().isActive) break
        val results = Channel<CandidateDelay>(capacity = wave.size)
        val waveScope = CoroutineScope(coroutineContext + SupervisorJob(coroutineContext[Job]))
        try {
            for (name in wave) {
                waveScope.launch {
                    val d = try {
                        probe(name)
                    } catch (cancelled: CancellationException) {
                        if (!waveScope.isActive) throw cancelled
                        -2
                    } catch (_: Throwable) {
                        -2
                    }
                    results.trySend(CandidateDelay(name, d))
                }
            }
            repeat(wave.size) {
                val res = results.receive()
                if (res.delayMs > 0) {
                    delays[res.name] = res.delayMs
                }
            }
        } finally {
            waveScope.cancel()
            results.close()
        }
    }

    var best: CandidateDelay? = null
    for (name in pool) {
        val d = delays[name] ?: continue
        if (d > 0 && (best == null || d < best.delayMs)) {
            best = CandidateDelay(name, d)
        }
    }
    return best
}
