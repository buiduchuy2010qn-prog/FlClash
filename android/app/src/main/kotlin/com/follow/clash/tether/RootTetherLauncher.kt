package com.follow.clash.tether

import android.content.Context
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import java.io.File
import java.util.concurrent.TimeUnit

object RootTetherLauncher {
    private const val LOG_FILE = "/data/local/tmp/flclash_tether.log"
    private const val BINDER_TIMEOUT_SECONDS = 12L
    private val rootLaunchLock = Any()

    @Volatile
    var isRootConfirmed: Boolean = false
        private set

    fun hasSuBinary(): Boolean {
        val dirs = System.getenv("PATH").orEmpty().split(':') +
            listOf("/system/bin", "/system/xbin", "/sbin", "/debug_ramdisk")
        return dirs.any { dir -> dir.isNotEmpty() && File(dir, "su").exists() }
    }

    fun canUseRoot(): Boolean {
        if (isRootConfirmed) return true
        if (!hasSuBinary()) return false
        return runCatching {
            val proc = ProcessBuilder("su", "-c", "id -u").redirectErrorStream(true).start()
            val finished = proc.waitFor(2500L, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                return false
            }
            val out = proc.inputStream.bufferedReader().use { it.readText() }.trim()
            val ok = proc.exitValue() == 0 && out.lines().any { it.trim() == "0" }
            if (ok) isRootConfirmed = true
            ok
        }.getOrDefault(false)
    }

    fun launchOrAttach(context: Context): ITetherService = synchronized(rootLaunchLock) {
        val app = context.applicationContext
        AdbHelperRegistry.live()?.let { existing ->
            if (isCurrentContract(existing)) return@synchronized existing
            AdbTetherLauncher.retireAndRespawn(app, existing)?.let { return@synchronized it }
        }
        AdbHelperRegistry.wakeExistingDaemon(app, 2500L)?.let { woken ->
            if (isCurrentContract(woken)) return@synchronized woken
            AdbTetherLauncher.retireAndRespawn(app, woken)?.let { return@synchronized it }
        }
        if (!canUseRoot()) {
            error(
                app.localizedString(
                    CommonR.string.tether_err_need_privilege,
                    "Root permission not granted.",
                ),
            )
        }
        val secret = AdbHelperRegistry.secret(app)
        val binderFuture = AdbHelperRegistry.expectNew()

        val (apk, libs, appProc) = AdbTetherLauncher.buildLaunchPaths(app)
        val innerCmd = "(trap '' HUP; CLASSPATH='$apk' setsid $appProc -Djava.library.path='$libs' /system/bin " +
            "--nice-name=${app.packageName}:adb ${TetherMain::class.java.name} " +
            "${app.packageName} $secret >$LOG_FILE 2>&1 </dev/null &)"
        val script = """
            if su 2000 -c 'id -u' 2>/dev/null | grep -q '^2000$'; then
              su 2000 -c "$innerCmd"
            else
              $innerCmd
            fi
            exit 0
        """.trimIndent()

        val proc = ProcessBuilder("su").redirectErrorStream(true).start()
        proc.outputStream.bufferedWriter().use { writer ->
            writer.write(script)
            writer.write("\n")
        }
        proc.waitFor(5000L, TimeUnit.MILLISECONDS)

        try {
            val binder = AdbHelperRegistry.waitForBinder(app, binderFuture, BINDER_TIMEOUT_SECONDS)
                ?: error(
                    app.localizedString(
                        CommonR.string.adb_err_daemon_no_reply,
                        "Helper process started via root but did not respond in time.",
                    ),
                )
            AdbPairClient.markHelperLaunchedThisBoot(app)
            ITetherService.Stub.asInterface(binder)
        } finally {
            AdbHelperRegistry.cancelWaiting(binderFuture)
        }
    }

    private fun isCurrentContract(service: ITetherService): Boolean {
        return runCatching { service.contractVersion == TetherUserService.CONTRACT_VERSION }
            .getOrDefault(false)
    }
}
