package com.follow.clash.tether

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.CompletableFuture
import kotlin.concurrent.thread

object AdbHelperRegistry {
    const val ACTION_HELPER_BINDER = "com.follow.clash.action.ADB_TETHER_BINDER"
    const val EXTRA_BUNDLE = "bundle"
    const val EXTRA_SECRET = "secret"
    const val KEY_BINDER = "binder"

    private const val PREFS_NAME = "flclash_adb_helper"
    private const val KEY_SECRET = "helper_secret"

    private val lock = Any()
    private var latest: IBinder? = null
    private var waiter: CompletableFuture<IBinder>? = null
    private val clientToken = Binder()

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

    fun cancelWaiting() = synchronized(lock) {
        waiter?.cancel(false)
        waiter = null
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
