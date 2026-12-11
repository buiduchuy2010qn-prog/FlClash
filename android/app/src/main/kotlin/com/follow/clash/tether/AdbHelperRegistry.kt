package com.follow.clash.tether

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.service.VpnService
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
        prefs.getString(KEY_SECRET, null)?.let { if (TetherLaunchCommands.isValidSecret(it)) return it }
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

    private fun connectLoopbackSocket(
        port: Int,
        connectTimeoutMs: Int,
        readTimeoutMs: Int,
    ): Socket {
        val sock = Socket()
        try {
            runCatching { sock.bind(null) }
            VpnService.protectSocket(sock)
            sock.connect(InetSocketAddress("127.0.0.1", port), connectTimeoutMs)
            sock.soTimeout = readTimeoutMs
            return sock
        } catch (err: Throwable) {
            runCatching { sock.close() }
            throw err
        }
    }

    fun isDaemonWakePortAlive(context: Context): Boolean {
        val token = secret(context)
        for (port in orderedWakePorts()) {
            val ok = runCatching {
                connectLoopbackSocket(port, connectTimeoutMs = 250, readTimeoutMs = 800).use { sock ->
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

    private fun sendWakeAttempt(context: Context): Pair<Boolean, Boolean> {
        val token = secret(context.applicationContext)
        var connectedAny = false
        for (port in orderedWakePorts()) {
            val ok = runCatching {
                connectLoopbackSocket(port, connectTimeoutMs = 300, readTimeoutMs = 1500).use { sock ->
                    connectedAny = true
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
                return true to true
            }
        }
        return false to connectedAny
    }

    fun sendWakeSignal(context: Context): Boolean = sendWakeAttempt(context).first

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

    fun wakeExistingDaemon(context: Context, timeoutMs: Long = 3500L): ITetherService? {
        live()?.let { return it }
        val app = context.applicationContext
        val future = expectNew(clearLatest = false)
        try {
            val (wakeAck, connectedAny) = sendWakeAttempt(app)
            if (!wakeAck && !connectedAny) {
                return live()
            }
            val effectiveWait = if (wakeAck) timeoutMs else minOf(timeoutMs, 1500L)
            val firstSlice = (effectiveWait / 2L).coerceAtLeast(300L)
            val firstGot = runCatching { future.get(firstSlice, TimeUnit.MILLISECONDS) }.getOrNull()
            val binder = firstGot ?: run {
                live()?.asBinder()?.let { return ITetherService.Stub.asInterface(it) }
                sendWakeSignal(app)
                val remaining = (effectiveWait - firstSlice).coerceAtLeast(300L)
                runCatching { future.get(remaining, TimeUnit.MILLISECONDS) }.getOrNull()
                    ?: live()?.asBinder()
            }
            if (binder != null) {
                AdbPairClient.markHelperLaunchedThisBoot(app)
                return ITetherService.Stub.asInterface(binder)
            }
            return null
        } finally {
            cancelWaiting(future)
        }
    }

    fun expectNew(clearLatest: Boolean = true): CompletableFuture<IBinder> = synchronized(lock) {
        if (clearLatest) {
            latest = null
        }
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
