package com.follow.clash.service.modules

import android.app.Service
import android.content.Context
import android.os.SystemClock
import com.follow.clash.common.GlobalState
import com.follow.clash.core.Core
import com.follow.clash.service.ServiceConfig
import com.google.gson.JsonParser
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

internal const val SMART_FAILOVER_STARTUP_CHECK_MS = 1_200L
internal const val SMART_FAILOVER_TICK_MS = 15_000L
internal const val SMART_FAILOVER_PERIODIC_PROBE_MS = 180_000L
internal const val SMART_FAILOVER_SUSPECT_PROBE_MS = 60_000L
internal const val SMART_FAILOVER_SWITCH_COOLDOWN_MS = 20_000L
internal const val SMART_FAILOVER_QUARANTINE_TTL_MS = 180_000L
internal const val SMART_FAILOVER_QUARANTINE_PENALTY_MS = 1_500
internal const val SMART_FAILOVER_SLOW_DELAY_MS = 1_200
internal const val SMART_FAILOVER_FAST_ENOUGH_MS = 650
internal const val SMART_FAILOVER_MIN_IMPROVE_MS = 300
internal const val SMART_FAILOVER_CONFIRM_WAIT_MS = 500L
internal const val SMART_FAILOVER_STALL_MS = 8_000L

private const val DEFAULT_TEST_URL = "https://www.gstatic.com/generate_204"
private const val FLUTTER_PREFS = "FlutterSharedPreferences"
private const val KEY_AUTO_FAILOVER = "flutter.smart_auto_failover_v2"
private val INFO_NODE_REGEX = Regex(
    """(hạn\s*sử\s*dụng|ngày\s*hết\s*hạn|dung\s*lượng|còn\s*lại|expire|remaining|traffic|reset\s*day|gb\b|mb\b|tb\b)""",
    RegexOption.IGNORE_CASE,
)
private val SKIP_NODE_NAMES = setOf("DIRECT", "REJECT", "REJECT-DROP", "PASS", "COMPATIBLE")

internal data class NativeSelectorGroup(
    val name: String,
    val type: String,
    val now: String,
    val all: List<String>,
    val testUrl: String,
    val hidden: Boolean,
)

internal class SmartFailoverTracker {
    private val quarantinedUntil = HashMap<String, Long>()
    private var lastPeriodicProbeAtMs: Long = 0L
    private var lastAutoSwitchAtMs: Long = 0L
    private var zeroDownSinceMs: Long = 0L
    private var prevUp: Long = 0L
    private var prevDown: Long = 0L

    fun recordTrafficSample(up: Long, down: Long, nowMs: Long) {
        val upDelta = (up - prevUp).coerceAtLeast(0L)
        val downDelta = (down - prevDown).coerceAtLeast(0L)
        prevUp = up
        prevDown = down
        if (downDelta > 0L) {
            zeroDownSinceMs = 0L
        } else if (upDelta > 0L) {
            if (zeroDownSinceMs == 0L) {
                zeroDownSinceMs = nowMs
            }
        }
    }

    fun isStalled(nowMs: Long): Boolean =
        zeroDownSinceMs > 0L && nowMs - zeroDownSinceMs >= SMART_FAILOVER_STALL_MS

    fun isInCooldown(nowMs: Long): Boolean =
        lastAutoSwitchAtMs > 0L && nowMs - lastAutoSwitchAtMs < SMART_FAILOVER_SWITCH_COOLDOWN_MS

    fun shouldRunCheck(nowMs: Long, force: Boolean): Boolean {
        if (!force && isInCooldown(nowMs)) return false
        if (force) return true
        if (lastPeriodicProbeAtMs == 0L || nowMs - lastPeriodicProbeAtMs >= SMART_FAILOVER_PERIODIC_PROBE_MS) {
            return true
        }
        return isStalled(nowMs) && (nowMs - lastPeriodicProbeAtMs >= SMART_FAILOVER_SUSPECT_PROBE_MS)
    }

    fun markProbed(nowMs: Long) {
        lastPeriodicProbeAtMs = nowMs
    }

    fun markSwitched(nowMs: Long) {
        lastAutoSwitchAtMs = nowMs
        zeroDownSinceMs = 0L
    }

    fun quarantine(name: String, nowMs: Long) {
        quarantinedUntil[name] = nowMs + SMART_FAILOVER_QUARANTINE_TTL_MS
    }

    fun isQuarantined(name: String, nowMs: Long): Boolean {
        val until = quarantinedUntil[name] ?: return false
        if (nowMs >= until) {
            quarantinedUntil.remove(name)
            return false
        }
        return true
    }

    fun scoreCandidate(name: String, rawDelayMs: Int, nowMs: Long): Int? {
        if (rawDelayMs <= 0) return null
        val penalty = if (isQuarantined(name, nowMs)) SMART_FAILOVER_QUARANTINE_PENALTY_MS else 0
        return rawDelayMs + penalty
    }

    fun shouldSwitch(
        deadOnly: Boolean,
        currentDelayMs: Int,
        bestDelayMs: Int,
        stalled: Boolean,
    ): Boolean {
        if (bestDelayMs <= 0) return false
        if (deadOnly) return currentDelayMs <= 0
        if (currentDelayMs <= 0 || stalled) return true
        if (currentDelayMs < SMART_FAILOVER_SLOW_DELAY_MS) return false
        return bestDelayMs <= SMART_FAILOVER_FAST_ENOUGH_MS ||
            currentDelayMs - bestDelayMs >= SMART_FAILOVER_MIN_IMPROVE_MS
    }

    companion object {
        fun isLeafSwitchTarget(name: String): Boolean {
            val trimmed = name.trim()
            if (trimmed.isEmpty()) return false
            if (SKIP_NODE_NAMES.contains(trimmed.uppercase())) return false
            return !INFO_NODE_REGEX.containsMatchIn(trimmed)
        }

        fun parseGroups(json: String): List<NativeSelectorGroup> {
            if (json.isBlank()) return emptyList()
            return runCatching {
                val obj = JsonParser.parseString(json).asJsonObject
                val order = obj.getAsJsonArray("order")?.mapNotNull { it.asString } ?: emptyList()
                val rawGroups = obj.getAsJsonArray("groups") ?: return emptyList()
                val byName = HashMap<String, NativeSelectorGroup>()
                rawGroups.forEach { el ->
                    val g = el.asJsonObject
                    val name = g.get("name")?.takeUnless { it.isJsonNull }?.asString.orEmpty()
                    val type = g.get("type")?.takeUnless { it.isJsonNull }?.asString.orEmpty()
                    val now = g.get("now")?.takeUnless { it.isJsonNull }?.asString.orEmpty()
                    val testUrl = g.get("testUrl")?.takeUnless { it.isJsonNull }?.asString.orEmpty()
                    val hidden = g.get("hidden")?.takeUnless { it.isJsonNull }?.asBoolean == true
                    val all = g.getAsJsonArray("all")?.mapNotNull {
                        it.takeUnless { j -> j.isJsonNull }?.asString
                    } ?: emptyList()
                    if (name.isNotEmpty()) {
                        byName[name] = NativeSelectorGroup(name, type, now, all, testUrl, hidden)
                    }
                }
                if (order.isEmpty()) byName.values.toList()
                else order.mapNotNull { byName[it] }
            }.getOrDefault(emptyList())
        }

        fun findPrimarySelectorGroup(groups: List<NativeSelectorGroup>): NativeSelectorGroup? {
            val selectors = groups.filter { it.type.equals("Selector", ignoreCase = true) }
            val visibleNonGlobal = selectors.firstOrNull { g ->
                !g.hidden && g.name != "GLOBAL" && g.all.count(::isLeafSwitchTarget) >= 2 &&
                    isLeafSwitchTarget(g.now)
            }
            if (visibleNonGlobal != null) return visibleNonGlobal
            return selectors.firstOrNull { g ->
                g.name == "GLOBAL" && g.all.count(::isLeafSwitchTarget) >= 2 &&
                    isLeafSwitchTarget(g.now)
            } ?: selectors.firstOrNull { g ->
                !g.hidden && g.all.count(::isLeafSwitchTarget) >= 1
            }
        }
    }
}

internal class SmartFailoverModule(
    private val service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    private val tracker = SmartFailoverTracker()
    @Volatile
    private var inFlight = false

    override fun start() {
        scope.launch(Dispatchers.IO) {
            runCatching {
                delay(SMART_FAILOVER_STARTUP_CHECK_MS)
                if (isActive) {
                    runCheck(force = true, deadOnly = !isAutoFailoverEnabled())
                }
            }
            Core.watchTraffic(
                onlyProxy = ServiceConfig.notificationParams.value.onlyStatisticsProxy,
                onLost = {},
                onTraffic = { up, down ->
                    tracker.recordTrafficSample(up, down, SystemClock.elapsedRealtime())
                },
            ).use {
                while (isActive) {
                    delay(SMART_FAILOVER_TICK_MS)
                    if (!isActive) break
                    val autoEnabled = isAutoFailoverEnabled()
                    if (autoEnabled) {
                        runCheck(force = false, deadOnly = false)
                    }
                }
            }
        }
    }

    override fun stop() = Unit

    private fun isAutoFailoverEnabled(): Boolean = runCatching {
        service.applicationContext
            .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_AUTO_FAILOVER, false)
    }.getOrDefault(false)

    private suspend fun runCheck(force: Boolean, deadOnly: Boolean) {
        if (inFlight) return
        val nowMs = SystemClock.elapsedRealtime()
        if (!tracker.shouldRunCheck(nowMs, force)) return
        inFlight = true
        try {
            tracker.markProbed(nowMs)
            val initialGroups = SmartFailoverTracker.parseGroups(Core.getProxyGroupsJson())
            val primary = SmartFailoverTracker.findPrimarySelectorGroup(initialGroups) ?: return
            val currentPick = primary.now
            if (!SmartFailoverTracker.isLeafSwitchTarget(currentPick)) return
            val probeUrl = primary.testUrl.ifBlank { DEFAULT_TEST_URL }
            val stalled = !deadOnly && tracker.isStalled(SystemClock.elapsedRealtime())

            val firstDelay = Core.probeProxyDelayMs(currentPick, probeUrl, 3_500L)
            if (deadOnly && firstDelay > 0) return
            if (!deadOnly && firstDelay > 0 && firstDelay < SMART_FAILOVER_SLOW_DELAY_MS && !stalled) return

            delay(SMART_FAILOVER_CONFIRM_WAIT_MS)
            val recheckedGroups = SmartFailoverTracker.parseGroups(Core.getProxyGroupsJson())
            val recheckedPrimary = SmartFailoverTracker.findPrimarySelectorGroup(recheckedGroups) ?: return
            if (recheckedPrimary.name != primary.name || recheckedPrimary.now != currentPick) return

            val confirmDelay = Core.probeProxyDelayMs(currentPick, probeUrl, 3_500L)
            if (deadOnly && confirmDelay > 0) return
            if (!deadOnly && confirmDelay > 0 && confirmDelay < SMART_FAILOVER_SLOW_DELAY_MS && !stalled) return

            val checkMs = SystemClock.elapsedRealtime()
            if (confirmDelay <= 0 || stalled) {
                tracker.quarantine(currentPick, checkMs)
            }

            val candidates = recheckedPrimary.all.filter {
                it != currentPick && SmartFailoverTracker.isLeafSwitchTarget(it)
            }.take(6)
            if (candidates.isEmpty()) return

            var bestName: String? = null
            var bestScore = Int.MAX_VALUE
            var bestRaw = -1
            for (candidate in candidates) {
                val delayMs = Core.probeProxyDelayMs(candidate, probeUrl, 3_000L)
                if (delayMs <= 0) {
                    tracker.quarantine(candidate, SystemClock.elapsedRealtime())
                    continue
                }
                val score = tracker.scoreCandidate(candidate, delayMs, checkMs) ?: continue
                if (score < bestScore) {
                    bestScore = score
                    bestName = candidate
                    bestRaw = delayMs
                }
            }

            val winner = bestName ?: return
            if (!tracker.shouldSwitch(deadOnly, confirmDelay, bestRaw, stalled)) return

            val latestGroups = SmartFailoverTracker.parseGroups(Core.getProxyGroupsJson())
            val latestPrimary = SmartFailoverTracker.findPrimarySelectorGroup(latestGroups) ?: return
            if (latestPrimary.name != primary.name || latestPrimary.now != currentPick) return

            if (Core.selectProxy(primary.name, winner)) {
                tracker.markSwitched(SystemClock.elapsedRealtime())
                alignMirroredGroups(latestGroups, primary.name, currentPick, winner)
                GlobalState.log("[SmartFailover] ${primary.name}: $currentPick -> $winner (${bestRaw}ms)")
            }
        } finally {
            inFlight = false
        }
    }

    private fun alignMirroredGroups(
        groups: List<NativeSelectorGroup>,
        switchedGroup: String,
        deadLeaf: String,
        winner: String,
    ) {
        groups.forEach { other ->
            if (other.name == switchedGroup) return@forEach
            if (!other.type.equals("Selector", ignoreCase = true)) return@forEach
            if (other.hidden && other.name != "GLOBAL") return@forEach
            if (!other.all.contains(winner)) return@forEach
            if (other.now == deadLeaf) {
                Core.selectProxy(other.name, winner)
            }
        }
    }
}
