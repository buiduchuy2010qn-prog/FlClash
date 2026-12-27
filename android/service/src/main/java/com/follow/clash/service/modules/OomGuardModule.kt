package com.follow.clash.service.modules

import android.app.Service
import android.content.Context
import android.os.PowerManager
import android.os.Process
import androidx.core.content.getSystemService
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.io.File
import java.util.concurrent.TimeUnit

internal const val TARGET_OOM_SCORE_ADJ = -1000
internal const val OOM_GUARD_PREF_KEY = "flutter.oom_guard_root_v1"
internal const val MAX_CONSECUTIVE_SU_FAILURES = 3
internal const val OOM_GUARD_STOP_POLLING_MS = -1L
private const val FLUTTER_PREFS = "FlutterSharedPreferences"
private const val POLL_INTERVAL_MS = 10_000L
private const val FAILURE_BACKOFF_MS = 60_000L

internal enum class OomGuardStep {
    SKIP,
    WRITE,
    STOP,
}

internal fun parseOomScoreAdj(raw: String?): Int? = raw?.trim()?.toIntOrNull()

internal fun shouldWriteOomScoreAdj(
    enabled: Boolean,
    screenInteractive: Boolean,
    currentScoreAdj: Int?,
): Boolean {
    if (!enabled || !screenInteractive) return false
    return currentScoreAdj != TARGET_OOM_SCORE_ADJ
}

internal fun resolveOomGuardStep(
    enabled: Boolean,
    screenInteractive: Boolean,
    bankPrivacyActive: Boolean,
    hasSuBinary: Boolean,
    consecutiveFailures: Int,
    currentScoreAdj: Int?,
): OomGuardStep {
    if (!enabled) return OomGuardStep.SKIP
    if (!hasSuBinary || consecutiveFailures >= MAX_CONSECUTIVE_SU_FAILURES) {
        return OomGuardStep.STOP
    }
    if (bankPrivacyActive) return OomGuardStep.SKIP
    return if (shouldWriteOomScoreAdj(enabled = true, screenInteractive = screenInteractive, currentScoreAdj = currentScoreAdj)) {
        OomGuardStep.WRITE
    } else {
        OomGuardStep.SKIP
    }
}

internal fun computeOomFailureBackoffMs(consecutiveFailures: Int): Long =
    if (consecutiveFailures >= MAX_CONSECUTIVE_SU_FAILURES) {
        OOM_GUARD_STOP_POLLING_MS
    } else {
        FAILURE_BACKOFF_MS * consecutiveFailures.coerceAtLeast(1)
    }

internal fun buildOomScoreWriteCommand(pid: Int): String =
    "echo $TARGET_OOM_SCORE_ADJ > /proc/$pid/oom_score_adj"

private fun defaultHasSuBinary(): Boolean {
    val dirs = System.getenv("PATH").orEmpty().split(':') +
        listOf("/system/xbin", "/sbin", "/system/bin", "/debug_ramdisk", "/system/sbin", "/vendor/bin", "/su/bin")
    return dirs.any { it.isNotEmpty() && File(it, "su").exists() }
}

/**
 * Opt-in Root anti-LMK guard: while the device screen is interactive (and Bank
 * Privacy is inactive on a rooted device), checks `/proc/<pid>/oom_score_adj`
 * and only invokes `su` when the kernel score has drifted away from `-1000`.
 * Disables polling cleanly when no `su` binary exists or root is repeatedly denied.
 */
internal class OomGuardModule(
    service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    private val appContext: Context = service.applicationContext
    private val powerManager: PowerManager? by lazy { appContext.getSystemService() }
    private var job: Job? = null
    private var consecutiveFailures = 0

    override fun start() {
        if (job?.isActive == true) return
        consecutiveFailures = 0
        job = scope.launch(Dispatchers.IO) {
            var nextDelayMs = POLL_INTERVAL_MS
            while (isActive) {
                nextDelayMs = runCatching { tickOnce() }.getOrDefault(POLL_INTERVAL_MS)
                if (nextDelayMs == OOM_GUARD_STOP_POLLING_MS) {
                    break
                }
                delay(nextDelayMs)
            }
        }
    }

    override fun stop() {
        job?.cancel()
        job = null
        consecutiveFailures = 0
    }

    private fun isEnabled(): Boolean = runCatching {
        appContext
            .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getBoolean(OOM_GUARD_PREF_KEY, false)
    }.getOrDefault(false)

    private fun readCurrentScoreAdj(pid: Int): Int? = runCatching {
        parseOomScoreAdj(File("/proc/$pid/oom_score_adj").readText())
    }.getOrNull()

    private fun writeOomScoreAdjWithSu(pid: Int): Boolean = runCatching {
        val process = ProcessBuilder("su", "-c", buildOomScoreWriteCommand(pid))
            .redirectErrorStream(true)
            .start()
        val finished = process.waitFor(3, TimeUnit.SECONDS)
        if (!finished) {
            process.destroyForcibly()
            return@runCatching false
        }
        process.exitValue() == 0
    }.getOrDefault(false)

    private fun hasSuBinary(): Boolean =
        ServiceRuntimeHooks.hasSuBinary() ?: defaultHasSuBinary()

    private fun tickOnce(): Long {
        val enabled = isEnabled()
        if (!enabled) {
            consecutiveFailures = 0
            return POLL_INTERVAL_MS
        }
        val interactive = runCatching { powerManager?.isInteractive != false }.getOrDefault(true)
        val bankPrivacyActive = ServiceRuntimeHooks.isBankPrivacyActive()
        val hasSu = hasSuBinary()
        val pid = Process.myPid()
        val current = if (hasSu && !bankPrivacyActive && interactive) readCurrentScoreAdj(pid) else null
        return when (
            resolveOomGuardStep(
                enabled = true,
                screenInteractive = interactive,
                bankPrivacyActive = bankPrivacyActive,
                hasSuBinary = hasSu,
                consecutiveFailures = consecutiveFailures,
                currentScoreAdj = current,
            )
        ) {
            OomGuardStep.STOP -> {
                GlobalState.log(
                    if (!hasSu) {
                        "OomGuard: no su binary present; stopping polling"
                    } else {
                        "OomGuard: su denied/failed $consecutiveFailures times; stopping polling"
                    },
                )
                OOM_GUARD_STOP_POLLING_MS
            }
            OomGuardStep.SKIP -> POLL_INTERVAL_MS
            OomGuardStep.WRITE -> {
                if (writeOomScoreAdjWithSu(pid)) {
                    consecutiveFailures = 0
                    POLL_INTERVAL_MS
                } else {
                    consecutiveFailures++
                    val backoffMs = computeOomFailureBackoffMs(consecutiveFailures)
                    GlobalState.log(
                        if (backoffMs == OOM_GUARD_STOP_POLLING_MS) {
                            "OomGuard: su write failed $consecutiveFailures times for pid=$pid; stopping polling"
                        } else {
                            "OomGuard: su write failed ($consecutiveFailures/$MAX_CONSECUTIVE_SU_FAILURES) for pid=$pid; backing off ${backoffMs}ms"
                        },
                    )
                    backoffMs
                }
            }
        }
    }
}
