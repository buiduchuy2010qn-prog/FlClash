package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.IBinder
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import androidx.annotation.Keep
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.lang.reflect.Method
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import kotlin.concurrent.thread
import kotlin.system.exitProcess

@Keep
object TetherMain {
    private const val RESEND_MS = 2_500L
    private const val INITIAL_BROADCAST_WINDOW_MS = 60_000L
    private const val POLL_MS = 500L
    internal val WAKE_PORTS = intArrayOf(41937, 41938, 41939)

    @Volatile
    private var wakeServer: ServerSocket? = null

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
        val packageName = args[0].trim()
        val secret = args[1].trim()
        if (!TetherLaunchCommands.isValidPackageName(packageName) ||
            !TetherLaunchCommands.isValidSecret(secret)
        ) {
            System.err.println("invalid package or secret format")
            exitProcess(2)
        }

        TetherUserService.exemptHiddenApis()
        Looper.prepareMainLooper()
        val baseContext = runCatching { TetherUserService.acquireBaseContextOnMainLooper() }.getOrNull()
        val service = try {
            (if (baseContext != null) TetherUserService(baseContext) else TetherUserService()).apply {
                setAdbDaemonMode(true)
            }
        } catch (failure: Throwable) {
            System.err.println("cannot create TetherUserService: $failure")
            failure.printStackTrace()
            exitProcess(1)
        }

        thread(name = "flclash-tether-wake", isDaemon = true) {
            runWakeServer(service, packageName, secret)
        }
        thread(name = "flclash-adb-supervisor", isDaemon = true) {
            superviseInitialAttach(service, packageName, secret)
        }
        thread(name = "flclash-adb-persist", isDaemon = true) {
            runCatching { service.keepAdbPersistentInShell(packageName) }
        }
        println("flclash tether helper up, uid=${Process.myUid()}, pid=${Process.myPid()}")
        Looper.loop()
    }

    internal fun respawnFromApk(
        apkPath: String?,
        libPath: String?,
        packageName: String?,
        secret: String?,
        onSpawned: () -> Unit = {},
    ): Boolean {
        val apk = apkPath?.trim().orEmpty()
        val libs = libPath?.trim().orEmpty()
        val pkg = packageName?.trim().orEmpty()
        val tok = secret?.trim().orEmpty()
        if (apk.isEmpty() || libs.isEmpty() || pkg.isEmpty() || tok.isEmpty()) return false
        if (!TetherLaunchCommands.isValidPackageName(pkg) || !TetherLaunchCommands.isValidSecret(tok)) return false
        if (!File(apk).exists()) return false

        val appProc = if (Process.is64Bit()) "app_process64" else "app_process32"
        val cmd = TetherLaunchCommands.buildRespawnCommand(
            apkPath = apk,
            libPath = libs,
            appProc = appProc,
            packageName = pkg,
            secret = tok,
        ) ?: return false

        return executeRespawn(
            spawn = { ProcessBuilder("sh", "-c", cmd).start() },
            closeWakeServer = {
                val serverToClose = wakeServer
                wakeServer = null
                runCatching { serverToClose?.close() }
            },
            onSpawned = onSpawned,
            scheduleExit = {
                thread(name = "flclash-tether-respawn-exit", isDaemon = true) {
                    runCatching { Thread.sleep(600L) }
                    exitProcess(0)
                }
            },
        )
    }

    internal fun executeRespawn(
        spawn: () -> Unit,
        closeWakeServer: () -> Unit,
        onSpawned: () -> Unit,
        scheduleExit: () -> Unit,
    ): Boolean {
        val spawned = runCatching { spawn() }.isSuccess
        if (!spawned) return false
        runCatching { closeWakeServer() }
        runCatching { onSpawned() }
        scheduleExit()
        return true
    }

    private fun runWakeServer(service: TetherUserService, packageName: String, secret: String) {
        val server = bindWakeServer() ?: return
        wakeServer = server
        val expectedBytes = secret.toByteArray(StandardCharsets.UTF_8)
        while (!server.isClosed) {
            val client = runCatching { server.accept() }.getOrNull() ?: continue
            runCatching {
                client.use { sock ->
                    sock.soTimeout = 1500
                    val reader = BufferedReader(InputStreamReader(sock.getInputStream(), StandardCharsets.UTF_8))
                    val line = reader.readLine()?.trim().orEmpty()
                    val splitIdx = line.indexOf(' ')
                    if (splitIdx <= 0) return@use
                    val cmd = line.substring(0, splitIdx)
                    val given = line.substring(splitIdx + 1).trim()
                    if (!MessageDigest.isEqual(expectedBytes, given.toByteArray(StandardCharsets.UTF_8))) {
                        return@use
                    }
                    when (cmd) {
                        "PING" -> {
                            sock.getOutputStream().write(
                                "OK ${TetherUserService.CONTRACT_VERSION}\n".toByteArray(StandardCharsets.UTF_8),
                            )
                            sock.getOutputStream().flush()
                        }
                        "WAKE" -> {
                            sock.getOutputStream().write(
                                "OK ${TetherUserService.CONTRACT_VERSION}\n".toByteArray(StandardCharsets.UTF_8),
                            )
                            sock.getOutputStream().flush()
                            thread(name = "flclash-tether-wake-deliver", isDaemon = true) {
                                runCatching { sendBinderToApp(service, packageName, secret) }
                                    .onFailure {
                                        System.err.println(
                                            "wake binder deliver failed: ${TetherUserService.unwrapThrowableMessage(it)}",
                                        )
                                    }
                            }
                        }
                    }
                }
            }
        }
    }

    private fun bindWakeServer(): ServerSocket? {
        val loopback = InetAddress.getByName("127.0.0.1")
        for (port in WAKE_PORTS) {
            val bound = runCatching {
                ServerSocket().apply {
                    reuseAddress = true
                    bind(InetSocketAddress(loopback, port), 8)
                }
            }.getOrNull()
            if (bound != null) return bound
        }
        return null
    }

    private fun superviseInitialAttach(service: TetherUserService, packageName: String, secret: String) {
        val started = SystemClock.elapsedRealtime()
        var lastSent = 0L
        while (!hasEverBeenAttached && SystemClock.elapsedRealtime() - started <= INITIAL_BROADCAST_WINDOW_MS) {
            val now = SystemClock.elapsedRealtime()
            if (!isAttached && (lastSent == 0L || now - lastSent >= RESEND_MS)) {
                lastSent = now
                runCatching { sendBinderToApp(service, packageName, secret) }
                    .onFailure { System.err.println("binder broadcast failed: $it") }
            }
            runCatching { Thread.sleep(POLL_MS) }
        }
    }

    private fun sendBinderToApp(service: TetherUserService, packageName: String, secret: String) {
        val deliveredDirect = runCatching {
            val extras = Bundle().apply { putBinder(AdbHelperRegistry.KEY_BINDER, service) }
            val uri = Uri.parse("content://$packageName.tether_binder")
            val res = service.shellContextForBroadcast().contentResolver.call(
                uri,
                TetherBinderProvider.METHOD_DELIVER_BINDER,
                secret,
                extras,
            )
            res?.getBoolean(TetherBinderProvider.KEY_OK) == true
        }.getOrDefault(false)
        if (deliveredDirect) return

        val intent = Intent(AdbHelperRegistry.ACTION_HELPER_BINDER).apply {
            component = ComponentName(packageName, AdbHelperReceiver::class.java.name)
            putExtra(
                AdbHelperRegistry.EXTRA_BUNDLE,
                Bundle().apply { putBinder(AdbHelperRegistry.KEY_BINDER, service) },
            )
            putExtra(AdbHelperRegistry.EXTRA_SECRET, secret)
            addFlags(Intent.FLAG_RECEIVER_FOREGROUND or Intent.FLAG_INCLUDE_STOPPED_PACKAGES)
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
