package com.follow.clash.tether

import android.content.Context
import com.follow.clash.HotspotTileService
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import java.io.File
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

object RootTetherLauncher {
    private const val PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_ROOT_GRANTED_ONCE = "root_granted_once"
    private const val LOG_FILE = "/data/local/tmp/flclash_tether.log"
    private const val BINDER_TIMEOUT_SECONDS = 12L
    private val launchRefreshStarted = AtomicBoolean(false)

    @Volatile
    var isRootConfirmed: Boolean = false
        private set

    fun hasSuBinary(): Boolean {
        val dirs = System.getenv("PATH").orEmpty().split(':') +
            listOf("/system/bin", "/system/xbin", "/sbin", "/debug_ramdisk")
        return dirs.any { dir -> dir.isNotEmpty() && File(dir, "su").exists() }
    }

    fun wasRootGrantedOnce(context: Context): Boolean = runCatching {
        context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getBoolean(KEY_ROOT_GRANTED_ONCE, false)
    }.getOrDefault(false)

    private fun setRootGrantedOnce(context: Context?, granted: Boolean) {
        if (context == null) return
        runCatching {
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ROOT_GRANTED_ONCE, granted)
                .apply()
        }
    }

    internal fun shouldRefreshRootOnLaunch(
        hasSu: Boolean,
        wasGrantedOnce: Boolean,
        preferredMode: String,
        waitMode: String,
    ): Boolean = hasSu && (
        wasGrantedOnce ||
            preferredMode == ShizukuTetherPrefs.MODE_ROOT_IPTABLES ||
            waitMode == HotspotAutoHookController.MODE_ROOT_IPTABLES
        )

    fun refreshRootConfirmedOnLaunchAsync(context: Context) {
        val app = context.applicationContext
        if (!launchRefreshStarted.compareAndSet(false, true)) return
        thread(name = "flclash-root-refresh", isDaemon = true) {
            runCatching {
                val shouldRefresh = shouldRefreshRootOnLaunch(
                    hasSu = hasSuBinary(),
                    wasGrantedOnce = wasRootGrantedOnce(app),
                    preferredMode = ShizukuTetherPrefs.readPreferredShareMode(app),
                    waitMode = HotspotAutoHookController.getMode(app),
                )
                if (shouldRefresh) {
                    val before = isRootConfirmed
                    val after = checkRootAccess(app, prompt = false)
                    if (before != after) {
                        HotspotTileService.requestSync(app)
                    }
                }
            }
        }
    }

    fun canUseRoot(): Boolean = isRootConfirmed || checkRootAccess()

    fun checkRootAccessIfGrantedBefore(context: Context): Boolean =
        isRootConfirmed || (wasRootGrantedOnce(context) && checkRootAccess(context, prompt = false))

    fun checkRootAccess(prompt: Boolean = false): Boolean = checkRootAccess(context = null, prompt = prompt)

    fun checkRootAccess(context: Context?, prompt: Boolean = false): Boolean = checkRootAccessWith(
        hasSu = hasSuBinary(),
        probeRoot = {
            val proc = ProcessBuilder("su", "-c", "id -u").redirectErrorStream(true).start()
            try {
                val finished = proc.waitFor(if (prompt) 15_000L else 2500L, TimeUnit.MILLISECONDS)
                if (!finished) {
                    proc.destroyForcibly()
                    null
                } else {
                    val out = proc.inputStream.bufferedReader().use { it.readText() }.trim()
                    proc.exitValue() == 0 && out.lines().any { it.trim() == "0" }
                }
            } finally {
                runCatching { proc.inputStream.close() }
                runCatching { proc.errorStream.close() }
            }
        },
        persistGrantedOnce = { granted -> setRootGrantedOnce(context, granted) },
    )

    internal fun checkRootAccessWith(
        hasSu: Boolean,
        probeRoot: () -> Boolean?,
        persistGrantedOnce: (Boolean) -> Unit,
    ): Boolean {
        if (!hasSu) {
            isRootConfirmed = false
            persistGrantedOnce(false)
            return false
        }
        val probeResult = runCatching(probeRoot).getOrDefault(false)
        val granted = probeResult == true
        isRootConfirmed = granted
        if (probeResult != null) {
            persistGrantedOnce(granted)
        }
        return granted
    }

    fun launchOrAttach(context: Context): ITetherService = synchronized(AdbHelperRegistry.binderLaunchLock) {
        val app = context.applicationContext
        AdbHelperRegistry.live()?.let { existing ->
            if (isCurrentContract(existing)) return@synchronized existing
            AdbTetherLauncher.retireAndRespawn(app, existing)?.let { return@synchronized it }
        }
        AdbHelperRegistry.wakeExistingDaemon(app, 2000L)?.let { woken ->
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
        val pkg = app.packageName
        if (!TetherLaunchCommands.isValidPackageName(pkg) || !TetherLaunchCommands.isValidSecret(secret)) {
            error("Invalid package name or helper secret format")
        }
        val (apk, libs, appProc) = AdbTetherLauncher.buildLaunchPaths(app)
        val script = TetherLaunchCommands.buildRootLaunchScript(
            apkPath = apk,
            libPath = libs,
            appProc = appProc,
            packageName = pkg,
            secret = secret,
            logFile = LOG_FILE,
        ) ?: error("Invalid root helper launch parameters")
        val binderFuture = AdbHelperRegistry.expectNew()

        val proc = ProcessBuilder("su").redirectErrorStream(true).start()
        finishLaunchProcess(proc, script)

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

    internal fun finishLaunchProcess(
        proc: Process,
        script: String,
        timeoutMs: Long = 5_000L,
    ): Boolean = try {
        proc.outputStream.bufferedWriter().use { writer ->
            writer.write(script)
            writer.write("\n")
        }
        val finished = proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)
        if (!finished) {
            proc.destroyForcibly()
        }
        finished
    } finally {
        runCatching { proc.inputStream.close() }
        runCatching { proc.errorStream.close() }
    }

    private fun isCurrentContract(service: ITetherService): Boolean {
        return runCatching { service.contractVersion == TetherUserService.CONTRACT_VERSION }
            .getOrDefault(false)
    }
}
