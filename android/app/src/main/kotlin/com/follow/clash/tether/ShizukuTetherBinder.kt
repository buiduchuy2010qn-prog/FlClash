package com.follow.clash.tether

import android.content.ComponentName
import android.content.Context
import android.content.ServiceConnection
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import rikka.shizuku.Shizuku
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

internal class ShizukuTetherBinder(
    private val parentDeathToken: IBinder? = null,
) {
    private val bindLock = Any()

    @Volatile
    var service: ITetherService? = null

    @Volatile
    var isAdbBound = false

    @Volatile
    private var serviceConnection: ServiceConnection? = null

    @Volatile
    private var boundArgs: Shizuku.UserServiceArgs? = null

    private var appWakeLock: PowerManager.WakeLock? = null
    private var appWifiLock: WifiManager.WifiLock? = null
    @Volatile
    private var lastWakeLockAcquireMonoMs: Long = 0L

    fun isServiceHealthy(candidate: ITetherService?): Boolean {
        if (candidate == null) return false
        return runCatching {
            candidate.asBinder().pingBinder() &&
                candidate.contractVersion == TetherUserService.CONTRACT_VERSION
        }.getOrDefault(false)
    }

    fun currentLiveHelper(): ITetherService? {
        service?.let { existing ->
            if (isServiceHealthy(existing)) return existing
        }
        return AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
    }

    fun bindHelperService(
        context: Context,
        onError: (String) -> Unit,
    ): ITetherService? = synchronized(bindLock) {
        service?.let { existing ->
            if (isServiceHealthy(existing)) return@synchronized existing
            service = null
        }
        AdbHelperRegistry.live()?.let { live ->
            val current = runCatching {
                live.contractVersion == TetherUserService.CONTRACT_VERSION
            }.getOrDefault(false)
            if (current) {
                isAdbBound = true
                service = live
                return@synchronized live
            }
        }
        if (ShizukuTetherStatusAndDiag.isShizukuUsable()) {
            isAdbBound = false
            return@synchronized bindShizukuUserService(context, onError)
        }
        if (RootTetherLauncher.hasSuBinary() &&
            (RootTetherLauncher.isRootConfirmed || !ShizukuTetherStatusAndDiag.isAdbReady(context))
        ) {
            runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                isAdbBound = true
                service = rootSvc
                return@synchronized rootSvc
            }
        }
        return@synchronized runCatching {
            val adbSvc = AdbTetherLauncher.launchOrAttach(context)
            isAdbBound = true
            service = adbSvc
            adbSvc
        }.getOrElse { err ->
            if (RootTetherLauncher.hasSuBinary()) {
                runCatching { RootTetherLauncher.launchOrAttach(context) }.getOrNull()?.let { rootSvc ->
                    isAdbBound = true
                    service = rootSvc
                    return@synchronized rootSvc
                }
            }
            onError(
                ShizukuTetherStatusAndDiag.sanitizeErrorMessage(
                    context,
                    TetherUserService.unwrapThrowableMessage(err),
                ),
            )
            null
        }
    }

    fun bindShizukuExistingIfUsable(context: Context): ITetherService? = synchronized(bindLock) {
        if (!isAdbBound) {
            service?.let { existing ->
                if (isServiceHealthy(existing)) return@synchronized existing
                unbindShizukuIfBoundLocked(remove = true)
            }
        }
        if (!ShizukuTetherStatusAndDiag.isShizukuUsable()) return@synchronized null
        isAdbBound = false
        bindShizukuUserService(context) {}
    }

    fun findLiveHelperForReattach(appCtx: Context): Pair<ITetherService, Boolean>? {
        val existing = currentLiveHelper()
        if (existing != null) {
            return existing to (isAdbBound || existing === AdbHelperRegistry.live())
        }
        if (!isAdbBound && ShizukuTetherStatusAndDiag.isShizukuUsable()) {
            val svc = bindShizukuExistingIfUsable(appCtx)?.takeIf(::isServiceHealthy) ?: return null
            return svc to false
        }
        val adb = AdbHelperRegistry.live()?.takeIf(::isServiceHealthy)
            ?: AdbHelperRegistry.wakeExistingDaemon(appCtx, 1500L)?.takeIf(::isServiceHealthy)
            ?: return null
        return adb to true
    }

    fun reattachDetachedHelperForStop(appCtx: Context, wasSessionActive: Boolean) {
        if (!wasSessionActive || service != null || AdbHelperRegistry.live() != null) return
        if (AdbHelperRegistry.isDaemonWakePortAlive(appCtx)) {
            runCatching { AdbHelperRegistry.wakeExistingDaemon(appCtx, 1200L) }
            return
        }
        if (ShizukuTetherStatusAndDiag.isShizukuUsable()) {
            runCatching { bindShizukuExistingIfUsable(appCtx) }
        }
    }

    fun retireUnhealthyService(candidate: ITetherService) {
        val retiredShizuku = synchronized(bindLock) {
            val wasShizuku = !isAdbBound
            if (wasShizuku) {
                val hadConn = serviceConnection != null && boundArgs != null
                val hadSameService = service === candidate
                unbindShizukuIfBoundLocked(remove = true)
                if (!hadConn && !hadSameService) {
                    runCatching { candidate.destroy() }
                }
            } else if (service === candidate) {
                service = null
            }
            wasShizuku
        }
        if (retiredShizuku) {
            runCatching { Thread.sleep(150L) }
        }
    }

    fun unbindShizukuIfBound(remove: Boolean = true) = synchronized(bindLock) {
        if (isAdbBound) return@synchronized
        unbindShizukuIfBoundLocked(remove)
    }

    private fun unbindShizukuIfBoundLocked(remove: Boolean) {
        val svc = service
        val conn = serviceConnection
        val args = boundArgs
        service = null
        serviceConnection = null
        boundArgs = null
        if (conn != null && args != null) {
            runCatching { Shizuku.unbindUserService(args, conn, remove) }
        } else if (remove && svc != null) {
            runCatching { svc.destroy() }
        }
    }

    @Suppress("DEPRECATION")
    fun acquireAppKeepAwakeLocks(appContext: Context) {
        runCatching {
            val pm = appContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (appWakeLock == null && pm != null) {
                appWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "FlClash:HotspotWakeLock").apply {
                    setReferenceCounted(false)
                }
            }
            appWakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
            lastWakeLockAcquireMonoMs = SystemClock.elapsedRealtime()
        }
        runCatching {
            val wm = appContext.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (appWifiLock == null && wm != null) {
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                appWifiLock = wm.createWifiLock(mode, "FlClash:HotspotWifiLock").apply {
                    setReferenceCounted(false)
                }
            }
            if (appWifiLock?.isHeld == false) appWifiLock?.acquire()
        }
    }

    fun refreshAppWakeLockIfNeeded(nowMonoMs: Long = SystemClock.elapsedRealtime()) {
        val lock = appWakeLock ?: return
        if (!lock.isHeld ||
            nowMonoMs < lastWakeLockAcquireMonoMs ||
            nowMonoMs - lastWakeLockAcquireMonoMs >= WAKE_LOCK_REFRESH_INTERVAL_MS
        ) {
            runCatching {
                lock.acquire(WAKE_LOCK_TIMEOUT_MS)
                lastWakeLockAcquireMonoMs = nowMonoMs
            }
        }
    }

    fun releaseAppKeepAwakeLocks() {
        runCatching {
            if (appWakeLock?.isHeld == true) appWakeLock?.release()
        }
        appWakeLock = null
        lastWakeLockAcquireMonoMs = 0L
        runCatching {
            if (appWifiLock?.isHeld == true) appWifiLock?.release()
        }
        appWifiLock = null
    }

    private fun bindShizukuUserService(
        context: Context,
        onError: (String) -> Unit,
    ): ITetherService? {
        val versionCode = resolveVersionCode(context)
        val debuggable = (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val args = Shizuku.UserServiceArgs(
            ComponentName(context.packageName, TetherUserService::class.java.name),
        )
            .tag(SHIZUKU_USER_SERVICE_TAG)
            .daemon(true)
            .processNameSuffix("tether")
            .debuggable(debuggable)
            .version(computeShizukuServiceVersion(versionCode))

        val prevConn = serviceConnection
        val prevArgs = boundArgs
        val prevSvc = service
        if (prevConn != null && prevArgs != null) {
            val removePrev = prevSvc != null && !isServiceHealthy(prevSvc)
            runCatching { Shizuku.unbindUserService(prevArgs, prevConn, removePrev) }
            serviceConnection = null
            boundArgs = null
            if (removePrev) service = null
        }

        val latch = CountDownLatch(1)
        val bindState = AtomicInteger(0)
        val connectedRef = AtomicReference<ITetherService?>(null)
        val conn = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
                val svc = ITetherService.Stub.asInterface(binder)
                if (!bindState.compareAndSet(0, 1)) {
                    runCatching { Shizuku.unbindUserService(args, this, false) }
                    return
                }
                connectedRef.set(svc)
                service = svc
                latch.countDown()
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                if (serviceConnection === this) {
                    service = null
                }
            }
        }
        boundArgs = args
        serviceConnection = conn
        runCatching {
            Shizuku.bindUserService(args, conn)
        }.onFailure { err ->
            bindState.set(2)
            if (serviceConnection === conn) {
                serviceConnection = null
                boundArgs = null
            }
            onError(err.message ?: "Shizuku.bindUserService failed")
            return null
        }
        val completed = latch.await(8000, TimeUnit.MILLISECONDS)
        if (!completed && bindState.compareAndSet(0, 2)) {
            if (serviceConnection === conn) {
                serviceConnection = null
                boundArgs = null
            }
            runCatching { Shizuku.unbindUserService(args, conn, false) }
            return null
        }
        val connected = connectedRef.get()
        if (connected == null) {
            bindState.set(2)
            if (serviceConnection === conn) {
                serviceConnection = null
                boundArgs = null
            }
            runCatching { Shizuku.unbindUserService(args, conn, false) }
            return null
        }
        parentDeathToken?.let { token -> runCatching { connected.bindParentDeath(token) } }
        return connected
    }

    private fun resolveVersionCode(context: Context): Int = runCatching {
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.getPackageInfo(
                context.packageName,
                PackageManager.PackageInfoFlags.of(0),
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(context.packageName, 0)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            info.versionCode
        }
    }.getOrDefault(1)

    companion object {
        const val WAKE_LOCK_TIMEOUT_MS = 10 * 60_000L
        const val WAKE_LOCK_REFRESH_INTERVAL_MS = 4 * 60_000L
        const val SHIZUKU_USER_SERVICE_TAG = "flclash_tether"

        internal fun computeShizukuServiceVersion(
            appVersionCode: Int,
            contractVersion: Int = TetherUserService.CONTRACT_VERSION,
        ): Int = ((appVersionCode and 0x00FFFFFF) shl 7) or (contractVersion and 0x7F)

        internal fun resolveHealthyBoundService(
            bindOnce: () -> ITetherService?,
            isHealthy: (ITetherService?) -> Boolean,
            onUnhealthy: (ITetherService) -> Unit,
        ): ITetherService? {
            var bound = bindOnce()
            if (bound == null || !isHealthy(bound)) {
                if (bound != null) onUnhealthy(bound)
                bound = bindOnce()
            }
            if (bound == null || !isHealthy(bound)) {
                if (bound != null) onUnhealthy(bound)
                return null
            }
            return bound
        }
    }
}
