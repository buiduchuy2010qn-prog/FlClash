package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.RouteInfo
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import androidx.annotation.Keep
import java.io.File
import java.lang.reflect.Field
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess


internal fun TetherUserService.runShellExit(cmd: String, timeoutMs: Long = 3500L): Int = runCatching {
    val proc = ProcessBuilder("sh", "-c", cmd).redirectErrorStream(true).start()
    if (!proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)) {
        proc.destroyForcibly()
        -1
    } else {
        proc.exitValue()
    }
}.getOrDefault(-1)

internal fun TetherUserService.readCommandOutput(command: List<String>): String {
    return runCatching {
        val proc = ProcessBuilder(command).redirectErrorStream(false).start()
        val text = proc.inputStream.bufferedReader().use { it.readText() }
        if (!proc.waitFor(1500L, TimeUnit.MILLISECONDS)) {
            proc.destroyForcibly()
        }
        text
    }.getOrDefault("")
}

internal fun TetherUserService.readTextFileSafe(path: String): String {
    return runCatching {
        val file = File(path)
        if (file.exists() && file.canRead()) file.readText() else ""
    }.getOrDefault("")
}

internal fun TetherUserService.keepAdbPersistentInShell(appPackageName: String? = null) {
    val uid = Process.myUid()
    if (uid != 2000 && uid != 0) return
    runCatching {
        val cr = resolveShellContext().contentResolver
        Settings.Global.putLong(cr, "adb_allowed_connection_time", 0L)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            runCatching {
                Settings.Global.putString(cr, "settings_enable_monitor_phantom_procs", "false")
            }
        }
    }
    val commands = mutableListOf<String>()
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        commands.add("device_config set_sync_disabled_for_tests persistent >/dev/null 2>&1")
        commands.add("device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1")
    }
    commands.add("cmd appops set com.android.shell WAKE_LOCK allow >/dev/null 2>&1")
    val pkg = appPackageName?.trim().orEmpty()
    if (pkg.isNotEmpty() && SAFE_PACKAGE_REGEX.matches(pkg)) {
        commands.add("dumpsys deviceidle whitelist +$pkg >/dev/null 2>&1")
        commands.add("cmd appops set $pkg RUN_IN_BACKGROUND allow >/dev/null 2>&1")
        commands.add("cmd appops set $pkg RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1")
        commands.add("cmd appops set $pkg START_FOREGROUND allow >/dev/null 2>&1")
        commands.add("cmd appops set $pkg WAKE_LOCK allow >/dev/null 2>&1")
        commands.add("cmd activity set-standby-bucket $pkg active >/dev/null 2>&1")
        commands.add("pm grant $pkg android.permission.WRITE_SECURE_SETTINGS >/dev/null 2>&1")
        commands.add("cmd appops set $pkg GET_USAGE_STATS allow >/dev/null 2>&1")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            commands.add("pm grant $pkg android.permission.POST_NOTIFICATIONS >/dev/null 2>&1")
        }
        commands.add("pm grant $pkg android.permission.ACCESS_FINE_LOCATION >/dev/null 2>&1")
        commands.add("pm grant $pkg android.permission.ACCESS_COARSE_LOCATION >/dev/null 2>&1")
    }
    if (commands.isEmpty()) return
    val script = commands.joinToString("; ")
    val worker = Thread {
        runCatching {
            val proc = ProcessBuilder("sh", "-c", script)
                .redirectErrorStream(true)
                .start()
            if (!proc.waitFor(4000L, TimeUnit.MILLISECONDS)) {
                proc.destroyForcibly()
            }
        }
    }
    worker.isDaemon = true
    worker.start()
}

internal fun TetherUserService.setAdbDaemonMode(enabled: Boolean) {
    adbDaemonMode = enabled
}

internal fun TetherUserService.shellContextForBroadcast(): Context = resolveShellContext()

@SuppressLint("PrivateApi", "DiscouragedPrivateApi")
internal fun TetherUserService.resolveShellContext(): Context {
    cachedShellContext?.let { return it }
    val base = resolveBaseSystemContext()
    val uid = Process.myUid()
    val targetPkg = when (uid) {
        2000 -> SHELL_PACKAGE
        1000 -> "android"
        0 -> runCatching {
            base.packageManager?.getPackagesForUid(0)?.firstOrNull()
        }.getOrNull()?.takeIf { it.isNotEmpty() } ?: "root"
        else -> runCatching {
            base.packageManager?.getPackagesForUid(uid)?.firstOrNull()
        }.getOrNull()?.takeIf { it.isNotEmpty() } ?: SHELL_PACKAGE
    }
    val pkgCtx = runCatching {
        base.createPackageContext(targetPkg, Context.CONTEXT_IGNORE_SECURITY)
    }.getOrDefault(base)

    var impl: Context = pkgCtx
    while (impl is ContextWrapper) {
        impl = impl.baseContext ?: break
    }
    patchContextIdentity(impl, uid, targetPkg)
    val wrapped = ShellContextWrapper(impl, targetPkg)
    cachedShellContext = wrapped
    return wrapped
}

internal fun TetherUserService.resolveBaseSystemContext(): Context {
    injectedContext?.let { return it }
    acquireBaseContextOnMainLooper()?.let { return it }
    error("Unable to acquire Android Context in shell process")
}

@SuppressLint("PrivateApi", "NewApi")
internal fun TetherUserService.patchContextIdentity(impl: Context, uid: Int, targetPkg: String) {
    findDeclaredField(impl.javaClass, "mOpPackageName")?.let { field ->
        runCatching { field.set(impl, targetPkg) }
    }
    findDeclaredField(impl.javaClass, "mBasePackageName")?.let { field ->
        runCatching { field.set(impl, targetPkg) }
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        findDeclaredField(impl.javaClass, "mAttributionSource")?.let { field ->
            val existing = runCatching { field.get(impl) }.getOrNull()
            val updated = runCatching {
                AttributionSource.Builder(uid)
                    .setPid(Process.myPid())
                    .setPackageName(targetPkg)
                    .build()
            }.getOrElse {
                if (existing == null) null else runCatching {
                    existing.javaClass.getMethod("withPackageName", String::class.java)
                        .invoke(existing, targetPkg)
                }.getOrNull()
            }
            if (updated != null) {
                runCatching { field.set(impl, updated) }
            }
        }
    }
}

internal fun TetherUserService.findDeclaredField(clazz: Class<*>, name: String): Field? {
    var cur: Class<*>? = clazz
    while (cur != null) {
        val field = runCatching { cur.getDeclaredField(name) }.getOrNull()
        if (field != null) {
            field.isAccessible = true
            return field
        }
        cur = cur.superclass
    }
    return null
}

internal class ShellContextWrapper(
    private val impl: Context,
    private val targetPkg: String,
) : ContextWrapper(impl) {
    override fun getOpPackageName(): String = targetPkg
    override fun getPackageName(): String = targetPkg
    override fun getSystemService(name: String): Any? = impl.getSystemService(name)

    @SuppressLint("NewApi")
    override fun getAttributionSource(): AttributionSource {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            impl.attributionSource
        } else {
            super.getAttributionSource()
        }
    }
}

@Suppress("DEPRECATION")
internal fun TetherUserService.acquireShellKeepAwakeLocks(context: Context) {
    runCatching {
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        if (shellWakeLock == null && pm != null) {
            shellWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "com.android.shell:FlClashTether").apply {
                setReferenceCounted(false)
            }
        }
        if (shellWakeLock?.isHeld == false) {
            shellWakeLock?.acquire()
        }
    }
    runCatching {
        val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        if (shellWifiLock == null && wm != null) {
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                WifiManager.WIFI_MODE_FULL_LOW_LATENCY
            } else {
                WifiManager.WIFI_MODE_FULL_HIGH_PERF
            }
            shellWifiLock = wm.createWifiLock(mode, "com.android.shell:FlClashTetherWifi").apply {
                setReferenceCounted(false)
            }
        }
        if (shellWifiLock?.isHeld == false) {
            shellWifiLock?.acquire()
        }
    }
}

internal fun TetherUserService.releaseShellKeepAwakeLocks() {
    runCatching {
        if (shellWakeLock?.isHeld == true) {
            shellWakeLock?.release()
        }
    }
    shellWakeLock = null
    runCatching {
        if (shellWifiLock?.isHeld == true) {
            shellWifiLock?.release()
        }
    }
    shellWifiLock = null
}

internal fun TetherUserService.disableSoftApIdleTimeout(context: Context) {
    runCatching {
        val cr = context.contentResolver
        if (savedSoftApTimeoutEnabled == null) {
            val existing = Settings.Global.getInt(cr, SOFT_AP_TIMEOUT_ENABLED_KEY, -1)
            if (existing >= 0) {
                savedSoftApTimeoutEnabled = existing
            }
        }
        Settings.Global.putInt(cr, SOFT_AP_TIMEOUT_ENABLED_KEY, 0)
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return@runCatching
            val getCfg = wm.javaClass.methods.firstOrNull {
                it.name == "getSoftApConfiguration" && it.parameterTypes.isEmpty()
            } ?: return@runCatching
            val setCfg = wm.javaClass.methods.firstOrNull {
                it.name == "setSoftApConfiguration" && it.parameterTypes.size == 1
            } ?: return@runCatching
            val current = getCfg.invoke(wm) ?: return@runCatching
            val isAutoMethod = current.javaClass.methods.firstOrNull {
                it.name == "isAutoShutdownEnabled" && it.parameterTypes.isEmpty()
            } ?: return@runCatching
            val currentAuto = isAutoMethod.invoke(current) as? Boolean ?: return@runCatching
            if (currentAuto) {
                if (savedSoftApAutoShutdown == null) {
                    savedSoftApAutoShutdown = true
                }
                val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                builderClass.getMethod("setAutoShutdownEnabled", Boolean::class.javaPrimitiveType)
                    .invoke(builder, false)
                val updated = builderClass.getMethod("build").invoke(builder)
                setCfg.invoke(wm, updated)
            }
        }
    }
}

internal fun TetherUserService.restoreSoftApIdleTimeout(context: Context?) {
    val prev = savedSoftApTimeoutEnabled
    savedSoftApTimeoutEnabled = null
    if (prev != null && context != null) {
        runCatching {
            Settings.Global.putInt(context.contentResolver, SOFT_AP_TIMEOUT_ENABLED_KEY, prev)
        }
    }
    val prevAutoShutdown = savedSoftApAutoShutdown
    savedSoftApAutoShutdown = null
    if (prevAutoShutdown == true && context != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return@runCatching
            val getCfg = wm.javaClass.methods.firstOrNull {
                it.name == "getSoftApConfiguration" && it.parameterTypes.isEmpty()
            } ?: return@runCatching
            val setCfg = wm.javaClass.methods.firstOrNull {
                it.name == "setSoftApConfiguration" && it.parameterTypes.size == 1
            } ?: return@runCatching
            val current = getCfg.invoke(wm) ?: return@runCatching
            val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
            val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
            builderClass.getMethod("setAutoShutdownEnabled", Boolean::class.javaPrimitiveType)
                .invoke(builder, true)
            val updated = builderClass.getMethod("build").invoke(builder)
            setCfg.invoke(wm, updated)
        }
    }
}
