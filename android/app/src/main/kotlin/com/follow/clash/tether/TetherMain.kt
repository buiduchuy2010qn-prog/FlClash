package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Intent
import android.os.Bundle
import android.os.IBinder
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import androidx.annotation.Keep
import java.lang.reflect.Method
import kotlin.concurrent.thread
import kotlin.system.exitProcess

@Keep
object TetherMain {
    private const val RESEND_MS = 2_500L
    private const val NOBODY_CAME_MS = 90_000L
    private const val ORPHAN_IDLE_MS = 30 * 60_000L
    private const val POLL_MS = 500L

    @Volatile
    private var lastClientSeen = SystemClock.elapsedRealtime()

    @Volatile
    var isAttached = false
        private set

    @Volatile
    var hasEverBeenAttached = false
        private set

    fun onAttached(client: IBinder) {
        isAttached = true
        hasEverBeenAttached = true
        runCatching {
            client.linkToDeath(
                {
                    isAttached = false
                    lastClientSeen = SystemClock.elapsedRealtime()
                },
                0,
            )
        }.onFailure { isAttached = false }
    }

    @JvmStatic
    @Suppress("DEPRECATION")
    fun main(args: Array<String>) {
        if (args.size < 2) {
            System.err.println("usage: TetherMain <package> <secret>")
            exitProcess(2)
        }
        val packageName = args[0]
        val secret = args[1]

        TetherUserService.exemptHiddenApis()
        Looper.prepareMainLooper()
        val baseContext = TetherUserService.acquireBaseContextOnMainLooper()
        val service = try {
            (if (baseContext != null) TetherUserService(baseContext) else TetherUserService()).apply {
                setAdbDaemonMode(true)
            }
        } catch (failure: Throwable) {
            System.err.println("cannot create TetherUserService: $failure")
            failure.printStackTrace()
            exitProcess(1)
        }

        thread(name = "flclash-adb-supervisor", isDaemon = true) {
            supervise(service, packageName, secret)
        }
        println("flclash tether helper up, uid=${Process.myUid()}, pid=${Process.myPid()}")
        Looper.loop()
    }

    private fun supervise(service: TetherUserService, packageName: String, secret: String) {
        val started = SystemClock.elapsedRealtime()
        var lastSent = 0L
        while (true) {
            val now = SystemClock.elapsedRealtime()
            if (!isAttached && (lastSent == 0L || now - lastSent >= RESEND_MS)) {
                lastSent = now
                runCatching { sendBinderToApp(service, packageName, secret) }
                    .onFailure { System.err.println("binder broadcast failed: $it") }
            }
            if (!isAttached) {
                val waitedFor = if (hasEverBeenAttached) now - lastClientSeen else now - started
                val limit = if (hasEverBeenAttached) ORPHAN_IDLE_MS else NOBODY_CAME_MS
                if (waitedFor > limit && !service.isTetheringActive) {
                    System.err.println("no app attached for ${waitedFor / 1000}s, exiting")
                    exitProcess(0)
                }
            }
            runCatching { Thread.sleep(POLL_MS) }
        }
    }

    private fun sendBinderToApp(service: TetherUserService, packageName: String, secret: String) {
        val intent = Intent(AdbHelperRegistry.ACTION_HELPER_BINDER).apply {
            component = ComponentName(packageName, AdbHelperReceiver::class.java.name)
            putExtra(
                AdbHelperRegistry.EXTRA_BUNDLE,
                Bundle().apply { putBinder(AdbHelperRegistry.KEY_BINDER, service) },
            )
            putExtra(AdbHelperRegistry.EXTRA_SECRET, secret)
            addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
        }
        try {
            broadcastAsShell(intent)
            return
        } catch (failure: Throwable) {
            System.err.println("IActivityManager broadcast failed: ${TetherUserService.unwrapThrowableMessage(failure)}")
        }
        service.shellContextForBroadcast().sendBroadcast(intent)
    }

    @SuppressLint("PrivateApi")
    private fun broadcastAsShell(intent: Intent) {
        val amBinder = Class.forName("android.os.ServiceManager")
            .getMethod("getService", String::class.java)
            .invoke(null, "activity") as? IBinder
            ?: error("activity service unavailable")
        val amClass = Class.forName("android.app.IActivityManager")
        val am = Class.forName("android.app.IActivityManager\$Stub")
            .getMethod("asInterface", IBinder::class.java)
            .invoke(null, amBinder)

        val target: Method = amClass.methods.firstOrNull { it.name == "broadcastIntentWithFeature" }
            ?: amClass.methods.firstOrNull { it.name == "broadcastIntent" }
            ?: error("broadcastIntent method unavailable")
        target.isAccessible = true

        val types = target.parameterTypes
        val intCount = types.count { it == Int::class.javaPrimitiveType }
        var intIndex = 0
        val args = arrayOfNulls<Any>(types.size)
        types.forEachIndexed { index, type ->
            args[index] = when (type) {
                Intent::class.java -> intent
                Int::class.javaPrimitiveType -> {
                    val value = when (intIndex) {
                        intCount - 1 -> -2
                        0 -> 0
                        else -> -1
                    }
                    intIndex++
                    value
                }
                Boolean::class.javaPrimitiveType -> false
                else -> null
            }
        }
        target.invoke(am, *args)
    }
}
