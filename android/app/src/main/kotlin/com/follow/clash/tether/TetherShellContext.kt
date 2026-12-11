package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import java.lang.reflect.Field
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

internal object TetherShellContext {
    const val SHELL_PACKAGE = "com.android.shell"
    private val SAFE_PACKAGE_REGEX = Regex("^[a-zA-Z0-9._]+$")

    @SuppressLint("PrivateApi")
    fun exemptHiddenApis() {
        runCatching {
            val vm = Class.forName("dalvik.system.VMRuntime")
            val rt = vm.getMethod("getRuntime").invoke(null)
            vm.getMethod("setHiddenApiExemptions", Array<String>::class.java)
                .invoke(rt, arrayOf("L"))
        }
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    fun acquireBaseContextOnMainLooper(): Context? {
        exemptHiddenApis()
        val mainLooper = Looper.getMainLooper()
        if (mainLooper == null) {
            runCatching { Looper.prepareMainLooper() }
            return acquireBaseContextCurrentThread()
        }
        if (Looper.myLooper() === mainLooper) {
            return acquireBaseContextCurrentThread()
        }
        val slot = AtomicReference<Context?>(null)
        val latch = CountDownLatch(1)
        Handler(mainLooper).post {
            try {
                slot.set(acquireBaseContextCurrentThread())
            } finally {
                latch.countDown()
            }
        }
        runCatching { latch.await(5000L, TimeUnit.MILLISECONDS) }
        slot.get()?.let { return it }
        if (Looper.myLooper() == null) {
            runCatching { Looper.prepare() }
        }
        return acquireBaseContextCurrentThread()
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    private fun acquireBaseContextCurrentThread(): Context? {
        val atClass = runCatching { Class.forName("android.app.ActivityThread") }.getOrNull()
            ?: return null
        val existing = runCatching {
            atClass.getMethod("currentActivityThread").invoke(null)
        }.getOrNull()
        extractSystemContext(atClass, existing)?.let { return it }

        val sysThread = runCatching {
            atClass.getMethod("systemMain").invoke(null)
        }.getOrNull()
        extractSystemContext(atClass, sysThread)?.let { return it }

        val fallbackThread = runCatching {
            atClass.getMethod("currentActivityThread").invoke(null)
        }.getOrNull() ?: runCatching {
            atClass.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
        }.getOrNull()
        return extractSystemContext(atClass, fallbackThread)
    }

    @SuppressLint("PrivateApi")
    private fun extractSystemContext(atClass: Class<*>, thread: Any?): Context? {
        if (thread == null) return null
        runCatching {
            atClass.getMethod("getSystemContext").invoke(thread) as? Context
        }.getOrNull()?.let { return it }
        return runCatching {
            val ciClass = Class.forName("android.app.ContextImpl")
            val method = ciClass.getDeclaredMethod("createSystemContext", atClass)
            method.isAccessible = true
            method.invoke(null, thread) as? Context
        }.getOrNull()
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    fun buildShellContext(base: Context): Context {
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
        return ShellContextWrapper(impl, targetPkg)
    }

    @SuppressLint("PrivateApi", "NewApi")
    private fun patchContextIdentity(impl: Context, uid: Int, targetPkg: String) {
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

    private fun findDeclaredField(clazz: Class<*>, name: String): Field? {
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

    private class ShellContextWrapper(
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

    /**
     * Never writes Settings.Global.ADB_ENABLED = 1 (invariant from flclash-android-hotspot).
     */
    fun keepAdbPersistentInShell(shellContext: Context, appPackageName: String? = null) {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return
        runCatching {
            val cr = shellContext.contentResolver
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

    fun grantWriteSecureSettings(packageName: String?): Boolean {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return false
        val pkg = packageName?.trim().orEmpty()
        if (pkg.isEmpty() || !SAFE_PACKAGE_REGEX.matches(pkg)) return false
        return TetherClientDiscovery.runShellExit(
            "pm grant $pkg android.permission.WRITE_SECURE_SETTINGS 2>&1 && (appops set $pkg GET_USAGE_STATS allow 2>/dev/null || true)",
            timeoutMs = 4000L,
        ) == 0
    }

    fun applyDeveloperSettings(
        shellContext: Context?,
        devEnabled: Int,
        adbEnabled: Int,
        adbWifiEnabled: Int,
    ): Boolean {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return false
        val writes = mutableListOf<Pair<String, Int>>()
        if (devEnabled == 0 || adbEnabled == 0 || adbWifiEnabled == 0) {
            writes.add("wait_for_debugger" to 0)
        }
        if (devEnabled == 0) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && adbWifiEnabled >= 0) {
                writes.add("adb_wifi_enabled" to if (adbWifiEnabled == 0) 0 else 1)
            }
            if (adbEnabled >= 0) {
                writes.add("adb_enabled" to if (adbEnabled == 0) 0 else 1)
            }
            writes.add("development_settings_enabled" to 0)
        } else {
            if (devEnabled > 0) writes.add("development_settings_enabled" to 1)
            if (adbEnabled >= 0) writes.add("adb_enabled" to if (adbEnabled == 0) 0 else 1)
            if (adbWifiEnabled >= 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                writes.add("adb_wifi_enabled" to if (adbWifiEnabled == 0) 0 else 1)
            }
        }
        if (writes.isEmpty()) return false
        val cr = shellContext?.contentResolver
        var anyWritten = false
        for ((key, value) in writes) {
            val wroteDirect = cr != null && runCatching {
                Settings.Global.putInt(cr, key, value)
            }.getOrDefault(false)
            if (wroteDirect) {
                anyWritten = true
            } else {
                val wroteShell = TetherClientDiscovery.runShellExit(
                    "settings put global $key $value >/dev/null 2>&1",
                    timeoutMs = 2500L,
                ) == 0
                if (wroteShell) anyWritten = true
            }
        }
        return anyWritten
    }

    fun resetCellularNetwork(shellContext: Context?, airplaneMode: Boolean, holdMs: Int): String {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) {
            return "{\"ok\":false,\"mode\":\"none\",\"downgraded\":false,\"error\":\"privileged_uid_required\"}"
        }
        val delayMs = holdMs.coerceIn(1000, 4000).toLong()
        val adbEnabled = runCatching {
            val cr = shellContext?.contentResolver ?: return@runCatching 0
            Settings.Global.getInt(cr, Settings.Global.ADB_ENABLED, 0)
        }.getOrDefault(0)
        val wifiConnected = runCatching {
            val cm = shellContext?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return@runCatching adbEnabled == 0
            @Suppress("DEPRECATION")
            cm.allNetworks.any { network ->
                val caps = cm.getNetworkCapabilities(network) ?: return@any false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            }
        }.getOrDefault(adbEnabled == 0)

        val (strategy, downgraded) = TetherClientDiscovery.resolveCellularResetStrategy(
            requestedAirplane = airplaneMode,
            uid = uid,
            adbEnabled = adbEnabled,
            wifiConnected = wifiConnected,
        )

        var lastCmdError = ""
        val ok = if (strategy == "airplane") {
            val enabledOk = TetherClientDiscovery.runShellExit("cmd connectivity airplane-mode enable >/dev/null 2>&1") == 0
            var restoredOk = false
            if (enabledOk) {
                try {
                    Thread.sleep(delayMs)
                } finally {
                    val offExit = TetherClientDiscovery.runShellExit("cmd connectivity airplane-mode disable >/dev/null 2>&1")
                    restoredOk = if (offExit == 0) {
                        true
                    } else {
                        runCatching { Thread.sleep(300L) }
                        TetherClientDiscovery.runShellExit("cmd connectivity airplane-mode disable >/dev/null 2>&1") == 0
                    }
                }
            }
            if (!enabledOk || !restoredOk) lastCmdError = "airplane_toggle_failed"
            enabledOk && restoredOk
        } else {
            val offExit = TetherClientDiscovery.runShellExit("svc data disable >/dev/null 2>&1")
            var restoredOk = false
            try {
                Thread.sleep(delayMs)
            } finally {
                val onExit = TetherClientDiscovery.runShellExit("svc data enable >/dev/null 2>&1")
                restoredOk = if (onExit == 0) {
                    true
                } else {
                    runCatching { Thread.sleep(300L) }
                    TetherClientDiscovery.runShellExit("svc data enable >/dev/null 2>&1") == 0
                }
            }
            if (offExit != 0 || !restoredOk) lastCmdError = "svc_data_toggle_failed"
            offExit == 0 && restoredOk
        }

        return "{\"ok\":$ok,\"mode\":\"${TetherClientDiscovery.escapeJson(strategy)}\"," +
            "\"downgraded\":$downgraded,\"error\":\"${TetherClientDiscovery.escapeJson(lastCmdError)}\"}"
    }
}
