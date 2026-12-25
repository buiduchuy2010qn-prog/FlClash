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
import kotlin.math.min

internal object CellularIpHunter {
    const val DEFAULT_MAX_ROUNDS = 10
    const val MAX_ALLOWED_ROUNDS = 10
    const val INITIAL_BACKOFF_MS = 3_000L
    const val MAX_BACKOFF_MS = 300_000L
    private const val RADIO_RECOVERY_WAIT_MS = 12_000L
    private const val CANCEL_SLICE_MS = 200L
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

    @Volatile
    private var lastSnapshot = Snapshot()

    @Volatile
    private var lastRootCheckResult: Boolean? = null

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

    fun stop(context: Context? = null): Map<String, Any?> {
        cancelRequested.set(true)
        val liveIp = context?.let { TetherCellularReset.readCellularIp(it) }.orEmpty()
        val snap = lastSnapshot.copy(
            cancelled = true,
            nextWaitSec = 0,
            currentIp = liveIp.ifEmpty { lastSnapshot.currentIp },
            rootAvailable = cachedRootAvailable(),
        )
        lastSnapshot = snap
        return snap.toMap()
    }

    fun start(
        context: Context,
        prefixesRaw: String,
        maxRounds: Int = DEFAULT_MAX_ROUNDS,
        useRootRadioRestart: Boolean = false,
        airplaneMode: Boolean = false,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ): Map<String, Any?> {
        val prefixes = parsePrefixes(prefixesRaw)
        val clampedRounds = maxRounds.coerceIn(1, MAX_ALLOWED_ROUNDS)
        if (prefixes.isEmpty()) {
            val errSnap = Snapshot(
                running = false,
                maxRounds = clampedRounds,
                currentIp = TetherCellularReset.readCellularIp(context),
                rootAvailable = cachedRootAvailable(),
                error = "empty_prefixes",
            )
            lastSnapshot = errSnap
            return errSnap.toMap()
        }
        if (!running.compareAndSet(false, true)) {
            return status(context)
        }
        val rootReady = if (useRootRadioRestart) {
            RootTetherLauncher.canUseRoot().also { lastRootCheckResult = it }
        } else {
            cachedRootAvailable()
        }
        cancelRequested.set(false)
        val initialIp = TetherCellularReset.readCellularIp(context)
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
            lastSnapshot = done
            running.set(false)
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
        lastSnapshot = started

        val appCtx = context.applicationContext
        Thread(
            {
                runHuntLoop(
                    context = appCtx,
                    prefixes = prefixes,
                    maxRounds = clampedRounds,
                    useRootRadioRestart = useRootRadioRestart,
                    rootReady = rootReady,
                    airplaneMode = airplaneMode,
                    fallbackReset = fallbackReset,
                )
            },
            "flclash-ip-hunter",
        ).apply {
            isDaemon = true
            start()
        }
        return started.toMap()
    }

    private fun runHuntLoop(
        context: Context,
        prefixes: List<String>,
        maxRounds: Int,
        useRootRadioRestart: Boolean,
        rootReady: Boolean,
        airplaneMode: Boolean,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ) {
        try {
            for (round in 1..maxRounds) {
                if (cancelRequested.get()) {
                    lastSnapshot = lastSnapshot.copy(running = false, cancelled = true, nextWaitSec = 0)
                    return
                }
                val activeMode = if (useRootRadioRestart && rootReady) {
                    "root_radio_restart"
                } else if (airplaneMode) {
                    "airplane"
                } else {
                    "cellular_data"
                }
                lastSnapshot = lastSnapshot.copy(
                    running = true,
                    round = round,
                    maxRounds = maxRounds,
                    mode = activeMode,
                    nextWaitSec = 0,
                    error = "",
                )

                val rotateResult = if (useRootRadioRestart && rootReady) {
                    restartPhoneRadioViaRoot(context)
                } else {
                    rotateViaReset(context, airplaneMode, fallbackReset)
                }

                if (rotateResult.needPrivilege) {
                    lastSnapshot = lastSnapshot.copy(
                        running = false,
                        currentIp = rotateResult.ip.ifEmpty { lastSnapshot.currentIp },
                        needPrivilege = true,
                        error = rotateResult.error.ifEmpty { "need_privilege" },
                        nextWaitSec = 0,
                    )
                    return
                }

                if (isNonRetryableError(rotateResult.error)) {
                    lastSnapshot = lastSnapshot.copy(
                        running = false,
                        round = round,
                        currentIp = rotateResult.ip.ifEmpty { lastSnapshot.currentIp },
                        error = rotateResult.error,
                        nextWaitSec = 0,
                    )
                    return
                }

                val ip = rotateResult.ip.ifEmpty { TetherCellularReset.readCellularIp(context) }
                val matchedPrefix = matchesPrefix(ip, prefixes)
                if (matchedPrefix != null) {
                    lastSnapshot = lastSnapshot.copy(
                        running = false,
                        round = round,
                        currentIp = ip,
                        matched = true,
                        matchedPrefix = matchedPrefix,
                        error = "",
                        nextWaitSec = 0,
                    )
                    return
                }

                lastSnapshot = lastSnapshot.copy(
                    currentIp = ip,
                    error = rotateResult.error,
                )

                if (round >= maxRounds || cancelRequested.get()) {
                    break
                }
                val waitMs = backoffDelayMs(round)
                if (!sleepInterruptible(waitMs)) {
                    lastSnapshot = lastSnapshot.copy(running = false, cancelled = true, nextWaitSec = 0)
                    return
                }
            }
            lastSnapshot = lastSnapshot.copy(
                running = false,
                cancelled = cancelRequested.get(),
                nextWaitSec = 0,
            )
        } finally {
            running.set(false)
        }
    }

    private data class RotateOutcome(
        val ip: String,
        val needPrivilege: Boolean = false,
        val error: String = "",
    )

    private fun rotateViaReset(
        context: Context,
        airplaneMode: Boolean,
        fallbackReset: (airplane: Boolean, holdMs: Int) -> Map<String, Any?>,
    ): RotateOutcome {
        val map = runCatching { fallbackReset(airplaneMode, 3200) }.getOrNull()
            ?: return RotateOutcome(ip = TetherCellularReset.readCellularIp(context), error = "reset_failed")
        val afterIp = map["afterIp"]?.toString().orEmpty()
        val needPriv = map["needPrivilege"] == true
        val err = map["error"]?.toString().orEmpty()
        return RotateOutcome(
            ip = afterIp.ifEmpty { TetherCellularReset.readCellularIp(context) },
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

    private fun waitForNewCellularIp(context: Context, beforeIp: String): String {
        val deadline = SystemClock.elapsedRealtime() + RADIO_RECOVERY_WAIT_MS
        var sawDrop = false
        while (SystemClock.elapsedRealtime() < deadline && !cancelRequested.get()) {
            val current = TetherCellularReset.readCellularIp(context)
            if (current.isEmpty()) {
                sawDrop = true
            } else if (current != beforeIp || sawDrop) {
                return current
            }
            runCatching { Thread.sleep(CANCEL_SLICE_MS) }
        }
        return TetherCellularReset.readCellularIp(context)
    }

    private fun sleepInterruptible(totalMs: Long): Boolean {
        val end = SystemClock.elapsedRealtime() + totalMs
        while (true) {
            if (cancelRequested.get()) return false
            val rem = end - SystemClock.elapsedRealtime()
            if (rem <= 0L) return true
            val remSec = ((rem + 999L) / 1000L).toInt()
            if (lastSnapshot.nextWaitSec != remSec) {
                lastSnapshot = lastSnapshot.copy(nextWaitSec = remSec)
            }
            runCatching { Thread.sleep(min(CANCEL_SLICE_MS, rem)) }
        }
    }
}
