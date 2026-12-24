package com.follow.clash.service.modules

import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import java.util.concurrent.atomic.AtomicBoolean

internal interface SmartFailoverGateway {
    suspend fun listProxiesJson(): String?
    suspend fun testProxyDelay(name: String, url: String, timeoutMs: Int, expected: String?): Int
    suspend fun selectProxy(group: String, name: String): Boolean
    suspend fun listConnectionsJson(): String?
    suspend fun closeConnection(id: String): Boolean
    fun isAutoFailoverEnabled(): Boolean
    fun isGlobalMode(parsedMode: String?): Boolean
    fun isDirectMode(parsedMode: String?): Boolean = false
    fun isRunning(): Boolean
    fun monotonicNowMs(): Long
    fun wallNowMs(): Long
    fun log(message: String)
}

internal class SmartFailoverEngine(
    private val gateway: SmartFailoverGateway,
    internal val quarantine: QuarantineTracker = QuarantineTracker(),
    private val confirmWaitMs: Long = SMART_FAILOVER_CONFIRM_WAIT_MS,
) {
    private val rescueInFlight = AtomicBoolean(false)

    @Volatile
    private var lastPeriodicProbeAtMs = 0L

    @Volatile
    private var lastAutoSwitchAtMs = 0L

    fun reset() {
        lastPeriodicProbeAtMs = 0L
        lastAutoSwitchAtMs = 0L
        quarantine.clear()
    }

    suspend fun probeLeafWithFallback(
        name: String,
        timeoutMs: Int = SMART_FAILOVER_PROBE_TIMEOUT_MS,
    ): Int {
        val first = gateway.testProxyDelay(
            name = name,
            url = SMART_FAILOVER_PRIMARY_PROBE_URL,
            timeoutMs = timeoutMs,
            expected = SMART_FAILOVER_EXPECTED_STATUS,
        )
        if (first > 0 || !currentCoroutineContext().isActive || !gateway.isRunning()) {
            return first
        }
        return gateway.testProxyDelay(
            name = name,
            url = SMART_FAILOVER_FALLBACK_PROBE_URL,
            timeoutMs = timeoutMs,
            expected = SMART_FAILOVER_EXPECTED_STATUS,
        )
    }

    suspend fun runCheck(deadOnly: Boolean, forceProbe: Boolean): SwitchOutcome? {
        if (!gateway.isRunning() || !currentCoroutineContext().isActive) return null
        val monoNowMs = gateway.monotonicNowMs()
        if (!forceProbe &&
            lastAutoSwitchAtMs > 0L &&
            monoNowMs - lastAutoSwitchAtMs < SMART_FAILOVER_SWITCH_COOLDOWN_MS
        ) {
            return null
        }
        val periodicDue = lastPeriodicProbeAtMs == 0L ||
            monoNowMs - lastPeriodicProbeAtMs >= SMART_FAILOVER_PERIODIC_PROBE_INTERVAL_MS
        val suspectDue = lastPeriodicProbeAtMs == 0L ||
            monoNowMs - lastPeriodicProbeAtMs >= SMART_FAILOVER_SUSPECT_PROBE_INTERVAL_MS
        if (!rescueInFlight.compareAndSet(false, true)) return null
        try {
            val snapshot = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return null
            if (gateway.isDirectMode(snapshot.mode)) return null
            val primary = findPrimarySelectorGroup(snapshot, gateway.isGlobalMode(snapshot.mode)) ?: return null
            val groupName = primary.groupName
            val currentPick = primary.currentPick
            if (!snapshot.isLeafSwitchTarget(currentPick)) return null

            val stalledSuspected = if (!deadOnly && suspectDue) {
                val conns = parseConnectionsSnapshot(gateway.listConnectionsJson())
                detectStalledProxy(conns, currentPick, gateway.wallNowMs()) == currentPick
            } else {
                false
            }
            if (!forceProbe && !periodicDue && !stalledSuspected) return null
            if (!forceProbe) lastPeriodicProbeAtMs = monoNowMs

            val firstDelay = probeLeafWithFallback(currentPick, SMART_FAILOVER_PROBE_TIMEOUT_MS)
            if (deadOnly) {
                if (firstDelay > 0) return null
            } else if (firstDelay in 1 until SMART_FAILOVER_SLOW_DELAY_MS && !stalledSuspected) {
                return null
            }

            if (confirmWaitMs > 0L) delay(confirmWaitMs)
            if (!currentCoroutineContext().isActive || !gateway.isRunning()) return null
            if (!deadOnly && !gateway.isAutoFailoverEnabled()) return null
            val midSnapshot = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return null
            if (midSnapshot.currentGroupPick(groupName) != currentPick) return null

            val confirmedDelay = probeLeafWithFallback(currentPick, SMART_FAILOVER_PROBE_TIMEOUT_MS)
            if (!currentCoroutineContext().isActive || !gateway.isRunning()) return null
            if (deadOnly) {
                if (confirmedDelay > 0) return null
            } else if (confirmedDelay in 1 until SMART_FAILOVER_SLOW_DELAY_MS && !stalledSuspected) {
                return null
            }
            if (confirmedDelay <= 0 || stalledSuspected) {
                quarantine.quarantine(currentPick, gateway.monotonicNowMs())
            }

            val candidates = primary.group.all.filter { name ->
                snapshot.isLeafSwitchTarget(name) && !isDummyInfoProxyName(name)
            }
            if (candidates.size <= 1) return null

            val batchSize = if (deadOnly) 1 else SMART_FAILOVER_PROBE_BATCH_SIZE
            val best = selectFailoverCandidateBatched(
                candidates = candidates,
                currentPick = currentPick,
                nowMs = gateway.monotonicNowMs(),
                batchSize = batchSize,
                quarantine = quarantine,
            ) { name ->
                val d = probeLeafWithFallback(name, SMART_FAILOVER_PROBE_TIMEOUT_MS)
                if (d <= 0 && currentCoroutineContext().isActive && gateway.isRunning()) {
                    quarantine.quarantine(name, gateway.monotonicNowMs())
                }
                d
            } ?: return null
            if (best.name == currentPick) return null
            if (!deadOnly && !shouldSwitchForDegradedPing(confirmedDelay, best.delayMs, stalledSuspected)) {
                return null
            }

            // Re-verify active pick immediately before switching so user manual overrides win.
            if (!currentCoroutineContext().isActive || !gateway.isRunning()) return null
            if (!deadOnly && !gateway.isAutoFailoverEnabled()) return null
            val preSwitchSnapshot = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return null
            if (preSwitchSnapshot.currentGroupPick(groupName) != currentPick) return null

            if (!gateway.selectProxy(groupName, best.name)) return null
            alignMirroredSelectorGroups(preSwitchSnapshot, groupName, currentPick, best.name, deadOnly)
            lastAutoSwitchAtMs = gateway.monotonicNowMs()
            closeConnectionsForReplacedLeaf(groupName, currentPick)
            gateway.log("[SmartFailover] switched $groupName: $currentPick -> ${best.name} (${best.delayMs}ms)")
            return SwitchOutcome(groupName, currentPick, best.name, best.delayMs)
        } finally {
            rescueInFlight.set(false)
        }
    }

    suspend fun switchFastest(): SwitchOutcome? {
        if (!gateway.isRunning() || !currentCoroutineContext().isActive) return null
        if (!rescueInFlight.compareAndSet(false, true)) return null
        try {
            val snapshot = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return null
            if (gateway.isDirectMode(snapshot.mode)) return null
            val primary = findPrimarySelectorGroup(snapshot, gateway.isGlobalMode(snapshot.mode)) ?: return null
            val groupName = primary.groupName
            val currentPick = primary.currentPick
            val candidates = primary.group.all.filter { name ->
                snapshot.isLeafSwitchTarget(name) && !isDummyInfoProxyName(name)
            }
            if (candidates.isEmpty()) return null

            val best = probeFastestCandidateBatched(
                candidates = candidates,
                batchSize = SMART_FAILOVER_PROBE_BATCH_SIZE,
            ) { name ->
                val d = probeLeafWithFallback(name, SMART_FAILOVER_PROBE_TIMEOUT_MS)
                if (d <= 0 && currentCoroutineContext().isActive && gateway.isRunning()) {
                    quarantine.quarantine(name, gateway.monotonicNowMs())
                }
                d
            } ?: return null

            if (best.name == currentPick) return null
            if (!currentCoroutineContext().isActive || !gateway.isRunning()) return null
            val preSwitchSnapshot = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return null
            val activePickNow = preSwitchSnapshot.currentGroupPick(groupName).orEmpty()
            if (activePickNow.isNotEmpty() && activePickNow != currentPick) return null

            if (!gateway.selectProxy(groupName, best.name)) return null
            alignMirroredSelectorGroups(
                snapshot = preSwitchSnapshot,
                switchedGroupName = groupName,
                deadLeaf = currentPick,
                nextLeaf = best.name,
                deadOnly = true,
            )
            lastAutoSwitchAtMs = gateway.monotonicNowMs()
            if (currentPick.isNotEmpty()) {
                closeConnectionsForReplacedLeaf(groupName, currentPick)
            }
            gateway.log("[SmartFailover] manual fastest $groupName: $currentPick -> ${best.name} (${best.delayMs}ms)")
            return SwitchOutcome(groupName, currentPick, best.name, best.delayMs)
        } finally {
            rescueInFlight.set(false)
        }
    }

    private suspend fun alignMirroredSelectorGroups(
        snapshot: ProxiesSnapshot,
        switchedGroupName: String,
        deadLeaf: String,
        nextLeaf: String,
        deadOnly: Boolean,
    ) {
        suspend fun shouldReplace(otherNow: String): Boolean {
            if (otherNow == nextLeaf || otherNow == "DIRECT" || otherNow == "COMPATIBLE") return false
            if (otherNow.isEmpty() ||
                otherNow == deadLeaf ||
                quarantine.isQuarantined(otherNow, gateway.monotonicNowMs())
            ) {
                return true
            }
            if (!snapshot.isLeafSwitchTarget(otherNow)) return false
            val delay = probeLeafWithFallback(otherNow, SMART_FAILOVER_MIRROR_PROBE_TIMEOUT_MS)
            if (delay <= 0 && currentCoroutineContext().isActive && gateway.isRunning()) {
                quarantine.quarantine(otherNow, gateway.monotonicNowMs())
                return true
            }
            return false
        }

        suspend fun selectIfUnchanged(targetGroup: String, expectedNow: String) {
            if (!currentCoroutineContext().isActive || !gateway.isRunning()) return
            if (!deadOnly && !gateway.isAutoFailoverEnabled()) return
            val latest = parseProxiesSnapshot(gateway.listProxiesJson()) ?: return
            if (latest.currentGroupPick(targetGroup) == expectedNow) {
                gateway.selectProxy(targetGroup, nextLeaf)
            }
        }

        if (switchedGroupName == GLOBAL_PROXY_NAME) {
            val orderedNames = LinkedHashSet<String>().apply {
                addAll(snapshot.order)
                addAll(snapshot.groups.keys)
            }
            for (otherName in orderedNames) {
                if (!currentCoroutineContext().isActive || !gateway.isRunning()) return
                if (otherName.isEmpty() || otherName == switchedGroupName) continue
                val group = snapshot.groups[otherName] ?: continue
                if (!group.isSelector || group.hidden || nextLeaf !in group.all) continue
                if (shouldReplace(group.now)) selectIfUnchanged(otherName, group.now)
            }
            return
        }

        val globalGroup = snapshot.groups[GLOBAL_PROXY_NAME] ?: return
        if (!globalGroup.isSelector || nextLeaf !in globalGroup.all) return
        if (snapshot.isLeafSwitchTarget(globalGroup.now) && shouldReplace(globalGroup.now)) {
            selectIfUnchanged(GLOBAL_PROXY_NAME, globalGroup.now)
        }
    }

    private suspend fun closeConnectionsForReplacedLeaf(groupName: String, leafName: String) {
        val connections = parseConnectionsSnapshot(gateway.listConnectionsJson())
        for (conn in connectionsMatchingGroupLeaf(connections, groupName, leafName)) {
            if (conn.id.isNotEmpty()) {
                gateway.closeConnection(conn.id)
            }
        }
    }
}
