package com.follow.clash.tether

import android.content.Context
import android.os.SystemClock
import com.follow.clash.common.GlobalState
import com.follow.clash.core.Core
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.min

internal object CellularIpHunter {
    const val DEFAULT_MAX_ROUNDS = 10
    const val MAX_ALLOWED_ROUNDS = 10
    const val INITIAL_BACKOFF_MS = 3_000L
    const val MAX_BACKOFF_MS = 300_000L
    private const val RADIO_RECOVERY_WAIT_MS = 12_000L
    private const val CANCEL_SLICE_MS = 200L
    private const val STOP_JOIN_WAIT_MS = 250L
    private val UID_1001_REGEX = Regex("""^Uid:\s+1001\b""", RegexOption.MULTILINE)
    private val NON_RETRYABLE_ERRORS = setOf(
        "mobile_data_disabled",
        "airplane_mode_active",
        "airplane_restore_failed",
        "svc_data_restore_failed",
    )

    data class Snapshot(
        val running: Boolean = false,
        val round: Int = 0,
        val maxRounds: Int = DEFAULT_MAX_ROUNDS,
        val currentIp: String = "",
        val matched: Boolean = false,
        val matchedPrefix: String = "",
        val mode: String = "",
        val cancelled: Boolean = false,
        val needPrivilege: Boolean = false,
        val rootAvailable: Boolean = false,
        val error: String = "",
        val nextWaitSec: Int = 0,
    ) {
        fun toMap(): Map<String, Any?> = mapOf(
            "running" to running,
            "round" to round,
            "maxRounds" to maxRounds,
            "currentIp" to currentIp,
            "matched" to matched,
            "matchedPrefix" to matchedPrefix,
            "mode" to mode,
            "cancelled" to cancelled,
            "needPrivilege" to needPrivilege,
            "rootAvailable" to rootAvailable,
            "error" to error,
            "nextWaitSec" to nextWaitSec,
        )
    }

    private val running = AtomicBoolean(false)
    private val cancelRequested = AtomicBoolean(false)
    private val runGeneration = AtomicLong(0L)
    private val stateLock = Any()

    @Volatile
    private var workerThread: Thread? = null

    @Volatile
    private var lastSnapshot = Snapshot()

    @Volatile
    private var lastRootCheckResult: Boolean? = null

    private fun updateSnapshotIfCurrent(gen: Long, transform: (Snapshot) -> Snapshot) {
        synchronized(stateLock) {
            if (runGeneration.get() == gen) {
                lastSnapshot = transform(lastSnapshot)
            }
        }
    }

    internal fun isNonRetryableError(error: String): Boolean =
        error.trim() in NON_RETRYABLE_ERRORS

    internal fun cachedRootAvailable(
        rootConfirmed: Boolean = RootTetherLauncher.isRootConfirmed,
        lastCheck: Boolean? = lastRootCheckResult,
        suBinaryPresent: Boolean = RootTetherLauncher.hasSuBinary(),
    ): Boolean = when {
        rootConfirmed -> true
        lastCheck != null -> lastCheck
        else -> suBinaryPresent
    }

    internal fun buildRootKillPhoneCommand(localPids: List<Int>): String {
        if (localPids.isNotEmpty()) {
            return "kill -9 ${localPids.joinToString(" ")}"
        }
        // Android 11+ hidepid fallback: verify exact UID 1001 and exact cmdline inside root shell,
        // exiting non-zero if zero com.android.phone processes were actually killed.
        return "killed=0; " +
            "for p in /proc/[0-9]*; do " +
            "pid=\${p#/proc/}; " +
            "grep -Eq '^Uid:[[:space:]]+1001([[:space:]]|\$)' \"\$p/status\" 2>/dev/null || continue; " +
            "cmd=\$(tr '\\0' ' ' < \"\$p/cmdline\" 2>/dev/null | sed 's/ .*//'); " +
            "if [ \"\$cmd\" = \"com.android.phone\" ] && kill -9 \"\$pid\" 2>/dev/null; then killed=1; fi; " +
            "done; " +
            "[ \"\$killed\" -eq 1 ]"
    }

    fun parsePrefixes(raw: String): List<String> =
        raw.split(';', ',', '\n', '\r', ' ', '\t')
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .distinct()

    fun matchesPrefix(ip: String, prefixes: List<String>): String? {
        val cleanIp = ip.trim()
        if (cleanIp.isEmpty() || prefixes.isEmpty()) return null
        return prefixes.firstOrNull { prefix -> cleanIp.startsWith(prefix) }
    }

    fun backoffDelayMs(round: Int): Long {
        if (round <= 1) return INITIAL_BACKOFF_MS
        val shift = min(round - 1, 10)
        val candidate = INITIAL_BACKOFF_MS shl shift
        return min(candidate, MAX_BACKOFF_MS)
    }

    /**
     * Scans a procfs root for exact `com.android.phone` processes running as radio UID 1001.
     */
    fun findPhoneProcessPids(procDir: File = File("/proc")): List<Int> {
        val entries = procDir.listFiles() ?: return emptyList()
        val pids = mutableListOf<Int>()
        for (entry in entries) {
            if (!entry.isDirectory) continue
            val pid = entry.name.toIntOrNull() ?: continue
            if (pid <= 1) continue
            val statusText = runCatching { File(entry, "status").readText() }.getOrNull() ?: continue
            if (!UID_1001_REGEX.containsMatchIn(statusText)) continue
            val cmdBytes = runCatching { File(entry, "cmdline").readBytes() }.getOrNull() ?: continue
            val nulIdx = cmdBytes.indexOf(0.toByte())
            val cmd = (if (nulIdx >= 0) cmdBytes.copyOfRange(0, nulIdx) else cmdBytes)
                .toString(Charsets.UTF_8)
                .trim()
            if (cmd == "com.android.phone") {
                pids.add(pid)
            }
        }
        return pids.sorted()
    }

    fun status(context: Context): Map<String, Any?> {
        val current = lastSnapshot
        val liveIp = if (current.running) {
            current.currentIp
        } else {
            TetherCellularReset.readCellularIp(context)
        }
        return current.copy(
            currentIp = liveIp.ifEmpty { current.currentIp },
            rootAvailable = cachedRootAvailable(),
        ).toMap()
    }

    internal fun currentSnapshot(): Map<String, Any?> = synchronized(stateLock) {
        lastSnapshot.toMap()
    }

    fun stop(context: Context? = null): Map<String, Any?> {
        val liveIp = context?.let { TetherCellularReset.readCellularIp(it) }.orEmpty()
        val (targetGen, thread) = synchronized(stateLock) {
            cancelRequested.set(true)
            runGeneration.get() to workerThread
        }
        if (thread != null && thread.isAlive) {
            thread.interrupt()
            if (Thread.currentThread() !== thread) {
                runCatching { thread.join(STOP_JOIN_WAIT_MS) }
            }
        }
        val snap = synchronized(stateLock) {
            if (runGeneration.get() != targetGen) {
                return@synchronized lastSnapshot
            }
            val stillAlive = workerThread?.isAlive == true
            if (!stillAlive) {
                workerThread = null
                running.set(false)
            }
            val updated = lastSnapshot.copy(
                running = stillAlive && running.get(),
                cancelled = true,
                nextWaitSec = 0,
                currentIp = liveIp.ifEmpty { lastSnapshot.currentIp },
                rootAvailable = cachedRootAvailable(),
            )
            lastSnapshot = updated
            updated
        }
        return snap.toMap()
    }

    internal fun startWithIpReader(
        readIp: () -> String,
        prefixesRaw: String,
        maxRounds: Int = DEFAULT_MAX_ROUNDS,
        useRootRadioRestart: Boolean = false,
        rootReadyOverride: Boolean? = null,
        airplaneMode: Boolean = false,
        radioRestartAction: (() -> RotateOutcome)? = null,
        clockMs: () -> Long = { SystemClock.elapsedRealtime() },
        onFinished: (() -> Unit)? = null,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ): Map<String, Any?> {
        val prefixes = parsePrefixes(prefixesRaw)
        val clampedRounds = maxRounds.coerceIn(1, MAX_ALLOWED_ROUNDS)
        if (prefixes.isEmpty()) {
            val errSnap = Snapshot(
                running = false,
                maxRounds = clampedRounds,
                currentIp = readIp(),
                rootAvailable = rootReadyOverride ?: cachedRootAvailable(),
                error = "empty_prefixes",
            )
            synchronized(stateLock) {
                lastSnapshot = errSnap
            }
            return errSnap.toMap()
        }
        val myGen = synchronized(stateLock) {
            if (running.get()) {
                val current = lastSnapshot
                val liveIp = if (current.running) current.currentIp else readIp()
                return current.copy(
                    currentIp = liveIp.ifEmpty { current.currentIp },
                    rootAvailable = rootReadyOverride ?: cachedRootAvailable(),
                ).toMap()
            }
            running.set(true)
            cancelRequested.set(false)
            runGeneration.incrementAndGet()
        }
        val rootReady = rootReadyOverride ?: if (useRootRadioRestart) {
            RootTetherLauncher.canUseRoot().also { lastRootCheckResult = it }
        } else {
            cachedRootAvailable()
        }
        val initialIp = readIp()
        val initialMatch = matchesPrefix(initialIp, prefixes)
        if (initialMatch != null) {
            val done = Snapshot(
                running = false,
                round = 0,
                maxRounds = clampedRounds,
                currentIp = initialIp,
                matched = true,
                matchedPrefix = initialMatch,
                mode = "already_matched",
                rootAvailable = rootReady,
            )
            synchronized(stateLock) {
                if (runGeneration.get() == myGen) {
                    lastSnapshot = done
                    workerThread = null
                    running.set(false)
                }
            }
            onFinished?.invoke()
            return done.toMap()
        }

        val initialMode = if (useRootRadioRestart && rootReady) {
            "root_radio_restart"
        } else if (airplaneMode) {
            "airplane"
        } else {
            "cellular_data"
        }
        val started = Snapshot(
            running = true,
            round = 1,
            maxRounds = clampedRounds,
            currentIp = initialIp,
            mode = initialMode,
            rootAvailable = rootReady,
        )
        val thread = Thread(
            {
                runHuntLoop(
                    gen = myGen,
                    readIp = readIp,
                    prefixes = prefixes,
                    maxRounds = clampedRounds,
                    useRootRadioRestart = useRootRadioRestart,
                    rootReady = rootReady,
                    airplaneMode = airplaneMode,
                    radioRestartAction = radioRestartAction,
                    clockMs = clockMs,
                    onFinished = onFinished,
                    fallbackReset = fallbackReset,
                )
            },
            "flclash-ip-hunter",
        ).apply {
            isDaemon = true
        }
        val cancelledBeforeStart = synchronized(stateLock) {
            if (runGeneration.get() != myGen || cancelRequested.get()) {
                val cancelledSnap = started.copy(
                    running = false,
                    cancelled = true,
                    nextWaitSec = 0,
                )
                if (runGeneration.get() == myGen) {
                    lastSnapshot = cancelledSnap
                    workerThread = null
                    running.set(false)
                }
                cancelledSnap
            } else {
                lastSnapshot = started
                workerThread = thread
                null
            }
        }
        if (cancelledBeforeStart != null) {
            onFinished?.invoke()
            return cancelledBeforeStart.toMap()
        }
        thread.start()
        return started.toMap()
    }

    fun start(
        context: Context,
        prefixesRaw: String,
        maxRounds: Int = DEFAULT_MAX_ROUNDS,
        useRootRadioRestart: Boolean = false,
        airplaneMode: Boolean = false,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ): Map<String, Any?> {
        val appCtx = context.applicationContext
        return startWithIpReader(
            readIp = { TetherCellularReset.readCellularIp(appCtx) },
            prefixesRaw = prefixesRaw,
            maxRounds = maxRounds,
            useRootRadioRestart = useRootRadioRestart,
            airplaneMode = airplaneMode,
            radioRestartAction = { restartPhoneRadioViaRoot(appCtx) },
            fallbackReset = fallbackReset,
        )
    }

    private fun runHuntLoop(
        gen: Long,
        readIp: () -> String,
        prefixes: List<String>,
        maxRounds: Int,
        useRootRadioRestart: Boolean,
        rootReady: Boolean,
        airplaneMode: Boolean,
        radioRestartAction: (() -> RotateOutcome)?,
        clockMs: () -> Long,
        onFinished: (() -> Unit)?,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ) {
        try {
            for (round in 1..maxRounds) {
                if (cancelRequested.get() || Thread.currentThread().isInterrupted) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(running = false, cancelled = true, nextWaitSec = 0)
                    }
                    return
                }
                val activeMode = if (useRootRadioRestart && rootReady) {
                    "root_radio_restart"
                } else if (airplaneMode) {
                    "airplane"
                } else {
                    "cellular_data"
                }
                updateSnapshotIfCurrent(gen) {
                    it.copy(
                        running = true,
                        round = round,
                        maxRounds = maxRounds,
                        mode = activeMode,
                        nextWaitSec = 0,
                        error = "",
                    )
                }

                val rotateResult = if (useRootRadioRestart && rootReady && radioRestartAction != null) {
                    radioRestartAction()
                } else {
                    rotateViaReset(readIp, airplaneMode, fallbackReset)
                }

                if (cancelRequested.get() || Thread.currentThread().isInterrupted) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(
                            running = false,
                            round = round,
                            currentIp = rotateResult.ip.ifEmpty { it.currentIp },
                            cancelled = true,
                            nextWaitSec = 0,
                        )
                    }
                    return
                }

                if (rotateResult.needPrivilege) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(
                            running = false,
                            currentIp = rotateResult.ip.ifEmpty { it.currentIp },
                            needPrivilege = true,
                            error = rotateResult.error.ifEmpty { "need_privilege" },
                            nextWaitSec = 0,
                        )
                    }
                    return
                }

                if (isNonRetryableError(rotateResult.error)) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(
                            running = false,
                            round = round,
                            currentIp = rotateResult.ip.ifEmpty { it.currentIp },
                            error = rotateResult.error,
                            nextWaitSec = 0,
                        )
                    }
                    return
                }

                val ip = rotateResult.ip.ifEmpty { readIp() }
                val matchedPrefix = matchesPrefix(ip, prefixes)
                if (matchedPrefix != null) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(
                            running = false,
                            round = round,
                            currentIp = ip,
                            matched = true,
                            matchedPrefix = matchedPrefix,
                            error = "",
                            nextWaitSec = 0,
                        )
                    }
                    return
                }

                updateSnapshotIfCurrent(gen) {
                    it.copy(
                        currentIp = ip,
                        error = rotateResult.error,
                    )
                }

                if (round >= maxRounds || cancelRequested.get() || Thread.currentThread().isInterrupted) {
                    break
                }
                val waitMs = backoffDelayMs(round)
                if (!sleepInterruptible(gen, waitMs, clockMs)) {
                    updateSnapshotIfCurrent(gen) {
                        it.copy(running = false, cancelled = true, nextWaitSec = 0)
                    }
                    return
                }
            }
            updateSnapshotIfCurrent(gen) {
                it.copy(
                    running = false,
                    cancelled = cancelRequested.get() || Thread.currentThread().isInterrupted,
                    nextWaitSec = 0,
                )
            }
        } finally {
            synchronized(stateLock) {
                if (runGeneration.get() == gen) {
                    workerThread = null
                    running.set(false)
                }
            }
            onFinished?.invoke()
        }
    }

    internal data class RotateOutcome(
        val ip: String,
        val needPrivilege: Boolean = false,
        val error: String = "",
    )

    private fun rotateViaReset(
        readIp: () -> String,
        airplaneMode: Boolean,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ): RotateOutcome {
        val map = runCatching { fallbackReset(airplaneMode, 3200) }.getOrNull()
            ?: return RotateOutcome(ip = readIp(), error = "reset_failed")
        val afterIp = map["afterIp"]?.toString().orEmpty()
        val needPriv = map["needPrivilege"] == true
        val err = map["error"]?.toString().orEmpty()
        return RotateOutcome(
            ip = afterIp.ifEmpty { readIp() },
            needPrivilege = needPriv,
            error = err,
        )
    }

    /**
     * Non-disruptive Root cellular IP renewal: kills ONLY exact `com.android.phone` (UID 1001)
     * so Wi-Fi, Bluetooth, and active Hotspot stay untouched while the radio daemon re-registers.
     */
    private fun restartPhoneRadioViaRoot(context: Context): RotateOutcome {
        val beforeIp = TetherCellularReset.readCellularIp(context)
        val killCmd = buildRootKillPhoneCommand(findPhoneProcessPids())
        val res = TetherClientDiscovery.executeCommand(listOf("su", "-c", killCmd), 5_000L)
        if (res.exitCode != 0) {
            return RotateOutcome(ip = beforeIp, error = "radio_restart_failed")
        }
        val afterIp = waitForNewCellularIp(context, beforeIp)
        // Flush stale cellular sockets and DNS in Concord after the radio daemon restarts.
        runCatching { Core.resetNetwork() }
        GlobalState.launch(Dispatchers.IO) {
            delay(1500L)
            runCatching { Core.resetNetwork() }
        }
        return RotateOutcome(ip = afterIp)
    }

    private fun waitForNewCellularIp(
        context: Context,
        beforeIp: String,
        clockMs: () -> Long = { SystemClock.elapsedRealtime() },
    ): String {
        val deadline = clockMs() + RADIO_RECOVERY_WAIT_MS
        var sawDrop = false
        while (clockMs() < deadline &&
            !cancelRequested.get() &&
            !Thread.currentThread().isInterrupted
        ) {
            val current = TetherCellularReset.readCellularIp(context)
            if (current.isEmpty()) {
                sawDrop = true
            } else if (current != beforeIp || sawDrop) {
                return current
            }
            try {
                Thread.sleep(CANCEL_SLICE_MS)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
                break
            }
        }
        return TetherCellularReset.readCellularIp(context)
    }

    private fun sleepInterruptible(
        gen: Long,
        totalMs: Long,
        clockMs: () -> Long = { SystemClock.elapsedRealtime() },
    ): Boolean {
        val end = clockMs() + totalMs
        while (true) {
            if (cancelRequested.get() || Thread.currentThread().isInterrupted) return false
            val rem = end - clockMs()
            if (rem <= 0L) return true
            val remSec = ((rem + 999L) / 1000L).toInt()
            updateSnapshotIfCurrent(gen) { current ->
                if (current.nextWaitSec == remSec) current else current.copy(nextWaitSec = remSec)
            }
            try {
                Thread.sleep(min(CANCEL_SLICE_MS, rem))
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
                return false
            }
        }
    }
}
