package com.follow.clash.tether

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.follow.clash.adbpair.AdbPairClient
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.CompletableFuture
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

object AdbHelperRegistry {
    const val ACTION_HELPER_BINDER = "com.follow.clash.action.ADB_TETHER_BINDER"
    const val EXTRA_BUNDLE = "bundle"
    const val EXTRA_SECRET = "secret"
    const val KEY_BINDER = "binder"
    val WAKE_PORTS = intArrayOf(41937, 41938, 41939)

    private const val PREFS_NAME = "flclash_adb_helper"
    private const val KEY_SECRET = "helper_secret"

    private val lock = Any()
    internal val binderLaunchLock = Any()
    private var latest: IBinder? = null
    private var waiter: CompletableFuture<IBinder>? = null
    private val clientToken = Binder()
    @Volatile
    private var lastWakePort: Int = WAKE_PORTS.first()

    fun secret(context: Context): String {
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.getString(KEY_SECRET, null)?.let { if (it.length >= 16) return it }
        val bytes = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val created = bytes.joinToString("") { "%02x".format(it) }
        prefs.edit().putString(KEY_SECRET, created).apply()
        return created
    }

    fun live(): ITetherService? = synchronized(lock) {
        val binder = latest?.takeIf { it.pingBinder() } ?: return null
        ITetherService.Stub.asInterface(binder)
    }

    private fun orderedWakePorts(): List<Int> {
        val preferred = lastWakePort
        return listOf(preferred) + WAKE_PORTS.filter { it != preferred }
    }

    fun isDaemonWakePortAlive(context: Context): Boolean {
        val token = secret(context)
        for (port in orderedWakePorts()) {
            val ok = runCatching {
                Socket().use { sock ->
                    sock.connect(InetSocketAddress("127.0.0.1", port), 100)
                    sock.soTimeout = 300
                    sock.getOutputStream().write("PING $token\n".toByteArray(StandardCharsets.UTF_8))
                    sock.getOutputStream().flush()
                    val reply = BufferedReader(
                        InputStreamReader(sock.getInputStream(), StandardCharsets.UTF_8),
                    ).readLine()
                    reply?.startsWith("OK ") == true
                }
            }.getOrDefault(false)
            if (ok) {
                lastWakePort = port
                return true
            }
        }
        return false
    }

    fun sendWakeSignal(context: Context): Boolean {
        val token = secret(context.applicationContext)
        for (port in orderedWakePorts()) {
            val ok = runCatching {
                Socket().use { sock ->
                    sock.connect(InetSocketAddress("127.0.0.1", port), 120)
                    sock.soTimeout = 350
                    sock.getOutputStream().write("WAKE $token\n".toByteArray(StandardCharsets.UTF_8))
                    sock.getOutputStream().flush()
                    val reply = BufferedReader(
                        InputStreamReader(sock.getInputStream(), StandardCharsets.UTF_8),
                    ).readLine()
                    reply?.startsWith("OK ") == true
                }
            }.getOrDefault(false)
            if (ok) {
                lastWakePort = port
                return true
            }
        }
        return false
    }

    internal fun waitForBinder(
        app: Context,
        future: CompletableFuture<IBinder>,
        timeoutSeconds: Long,
    ): IBinder? {
        val deadline = System.currentTimeMillis() + timeoutSeconds * 1000L
        while (System.currentTimeMillis() < deadline) {
            val remaining = (deadline - System.currentTimeMillis()).coerceIn(50L, 600L)
            val got = runCatching { future.get(remaining, TimeUnit.MILLISECONDS) }.getOrNull()
            if (got != null) return got
            live()?.asBinder()?.let { return it }
            sendWakeSignal(app)
        }
        return runCatching { future.get(50L, TimeUnit.MILLISECONDS) }.getOrNull()
            ?: live()?.asBinder()
    }

    fun wakeExistingDaemon(context: Context, timeoutMs: Long = 2000L): ITetherService? {
        live()?.let { return it }
        val app = context.applicationContext
        val future = expectNew()
        try {
            if (!sendWakeSignal(app)) return null
            val binder = runCatching { future.get(timeoutMs, TimeUnit.MILLISECONDS) }.getOrNull() ?: return null
            AdbPairClient.markHelperLaunchedThisBoot(app)
            return ITetherService.Stub.asInterface(binder)
        } finally {
            cancelWaiting(future)
        }
    }

    fun expectNew(): CompletableFuture<IBinder> = synchronized(lock) {
        latest = null
        waiter?.cancel(false)
        CompletableFuture<IBinder>().also { waiter = it }
    }

    fun awaitExisting(timeoutMs: Long): ITetherService? {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (System.currentTimeMillis() < deadline) {
            live()?.let { return it }
            runCatching { Thread.sleep(100L) }
        }
        return live()
    }

    fun cancelWaiting(expected: CompletableFuture<IBinder>? = null) = synchronized(lock) {
        if (expected == null || waiter === expected) {
            waiter?.cancel(false)
            waiter = null
        }
    }

    internal fun accept(binder: IBinder) {
        synchronized(lock) {
            latest = binder
            waiter?.complete(binder)
            waiter = null
        }
        runCatching { ITetherService.Stub.asInterface(binder).attachClient(clientToken) }
    }

    internal fun matches(context: Context, given: String?): Boolean {
        if (given.isNullOrEmpty()) return false
        return MessageDigest.isEqual(
            secret(context).toByteArray(StandardCharsets.UTF_8),
            given.toByteArray(StandardCharsets.UTF_8),
        )
    }
}

class AdbHelperReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != AdbHelperRegistry.ACTION_HELPER_BINDER) return
        if (!AdbHelperRegistry.matches(context, intent.getStringExtra(AdbHelperRegistry.EXTRA_SECRET))) return
        val binder = intent.getBundleExtra(AdbHelperRegistry.EXTRA_BUNDLE)
            ?.getBinder(AdbHelperRegistry.KEY_BINDER) ?: return

        val pending = goAsync()
        thread(name = "flclash-adb-attach") {
            try {
                AdbHelperRegistry.accept(binder)
            } finally {
                pending.finish()
            }
        }
    }
}
