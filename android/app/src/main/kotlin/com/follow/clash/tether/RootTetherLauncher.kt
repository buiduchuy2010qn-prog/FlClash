package com.follow.clash.tether

import android.content.Context
import android.os.Build
import android.os.Process
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import java.io.File
import java.util.concurrent.TimeUnit

object RootTetherLauncher {
    private const val LOG_FILE = "/data/local/tmp/flclash_tether.log"
    private const val BINDER_TIMEOUT_SECONDS = 12L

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

    fun launchOrAttach(context: Context): ITetherService {
        val app = context.applicationContext
        AdbHelperRegistry.live()?.let { existing ->
            if (runCatching { existing.contractVersion == TetherUserService.CONTRACT_VERSION }.getOrDefault(false)) {
                return existing
            }
            runCatching { existing.destroyService() }
            AdbHelperRegistry.expectNew()
            AdbHelperRegistry.cancelWaiting()
            runCatching { Thread.sleep(350L) }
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

        val apk = app.applicationInfo.sourceDir
        val abi = if (Process.is64Bit()) {
            Build.SUPPORTED_64_BIT_ABIS.firstOrNull() ?: "arm64-v8a"
        } else {
            Build.SUPPORTED_32_BIT_ABIS.firstOrNull() ?: "armeabi-v7a"
        }
        val appProc = if (Process.is64Bit()) "app_process64" else "app_process32"
        val libs = "$apk!/lib/$abi:${app.applicationInfo.nativeLibraryDir}"
        val innerCmd = "(CLASSPATH='$apk' setsid $appProc -Djava.library.path='$libs' /system/bin " +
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

        return try {
            val binder = binderFuture.get(BINDER_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            AdbPairClient.markHelperLaunchedThisBoot(app)
            ITetherService.Stub.asInterface(binder)
        } catch (_: Throwable) {
            error(
                app.localizedString(
                    CommonR.string.adb_err_daemon_no_reply,
                    "Helper process started via root but did not respond in time.",
                ),
            )
        } finally {
            AdbHelperRegistry.cancelWaiting()
        }
    }
}
