package com.follow.clash.service.modules

import android.app.Service
import android.content.Context
import android.os.PowerManager
import android.os.Process
import androidx.core.content.getSystemService
import com.follow.clash.common.GlobalState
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
private const val FLUTTER_PREFS = "FlutterSharedPreferences"
private const val POLL_INTERVAL_MS = 10_000L
private const val FAILURE_BACKOFF_MS = 60_000L

internal fun parseOomScoreAdj(raw: String?): Int? = raw?.trim()?.toIntOrNull()

internal fun shouldWriteOomScoreAdj(
    enabled: Boolean,
    screenInteractive: Boolean,
    currentScoreAdj: Int?,
): Boolean {
    if (!enabled || !screenInteractive) return false
    return currentScoreAdj != TARGET_OOM_SCORE_ADJ
}

internal fun buildOomScoreWriteCommand(pid: Int): String =
    "echo $TARGET_OOM_SCORE_ADJ > /proc/$pid/oom_score_adj"

/**
 * Opt-in Root anti-LMK guard: while the device screen is interactive, checks
 * `/proc/<pid>/oom_score_adj` every 10 s and only invokes `su` when the kernel
 * score has drifted away from `-1000`, avoiding Magisk log spam and wakeups.
 */
internal class OomGuardModule(
    service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    private val appContext: Context = service.applicationContext
    private val powerManager: PowerManager? by lazy { appContext.getSystemService() }
    private var job: Job? = null

    override fun start() {
        if (job?.isActive == true) return
        job = scope.launch(Dispatchers.IO) {
            var nextDelayMs = POLL_INTERVAL_MS
            while (isActive) {
                nextDelayMs = runCatching { tickOnce() }.getOrDefault(POLL_INTERVAL_MS)
                delay(nextDelayMs)
            }
        }
    }

    override fun stop() {
        job?.cancel()
        job = null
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

    private fun tickOnce(): Long {
        val enabled = isEnabled()
        val interactive = runCatching { powerManager?.isInteractive != false }.getOrDefault(true)
        if (!enabled || !interactive) return POLL_INTERVAL_MS

        val pid = Process.myPid()
        val current = readCurrentScoreAdj(pid)
        if (!shouldWriteOomScoreAdj(enabled = true, screenInteractive = true, currentScoreAdj = current)) {
            return POLL_INTERVAL_MS
        }
        val ok = writeOomScoreAdjWithSu(pid)
        if (!ok) {
            GlobalState.log("OomGuard: su write failed for pid=$pid; backing off")
            return FAILURE_BACKOFF_MS
        }
        return POLL_INTERVAL_MS
    }
}
