package com.follow.clash.adbpair

import android.annotation.SuppressLint
import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import com.follow.clash.service.VpnService
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.util.ArrayDeque
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference

data class AdbEndpoint(
    val host: String,
    val port: Int,
)

object AdbPorts {
    private const val TLS_CONNECT_SERVICE = "_adb-tls-connect._tcp"

    private val sharedNsdThreadPool: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "flclash-nsd").apply { isDaemon = true }
    }

    internal fun createSafeCallbackExecutor(delegate: Executor): Executor = Executor { command ->
        runCatching { delegate.execute(command) }
    }

    internal val safeNsdExecutor: Executor = createSafeCallbackExecutor(sharedNsdThreadPool)

    fun isEndpointListening(host: String, port: Int, timeoutMs: Int = 400): Boolean {
        val targetHost = host.trim().ifEmpty { "127.0.0.1" }
        if (port !in 1..65535) return false
        return runCatching {
            Socket().use { socket ->
                runCatching { socket.bind(null) }
                VpnService.protectSocket(socket)
                socket.connect(InetSocketAddress(targetHost, port), timeoutMs)
                true
            }
        }.getOrDefault(false)
    }

    fun isPortListening(port: Int, timeoutMs: Int = 400): Boolean =
        isEndpointListening("127.0.0.1", port, timeoutMs)

    internal fun preferIpv4Address(addresses: Collection<InetAddress>): String? {
        val cleaned = addresses.mapNotNull { addr ->
            val raw = addr.hostAddress?.substringBefore('%')?.trim().orEmpty()
            if (raw.isEmpty()) null else addr to raw
        }
        cleaned.firstOrNull { (addr, _) -> addr is Inet4Address && !addr.isLoopbackAddress }
            ?.let { return it.second }
        cleaned.firstOrNull { (addr, _) -> addr is Inet4Address }
            ?.let { return it.second }
        cleaned.firstOrNull { (addr, _) -> !addr.isLinkLocalAddress && !addr.isLoopbackAddress }
            ?.let { return it.second }
        return cleaned.firstOrNull()?.second
    }

    @Suppress("DEPRECATION")
    @SuppressLint("WifiManagerPotentialLeak")
    fun findWirelessConnectEndpoint(context: Context, timeoutMs: Long = 8000L): AdbEndpoint? {
        val quickProp = readTlsPortProperty()
        if (quickProp in 1..65535 && isPortListening(quickProp)) {
            return AdbEndpoint("127.0.0.1", quickProp)
        }

        val appCtx = context.applicationContext
        val wm = appCtx.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        val multicastLock = runCatching {
            wm?.createMulticastLock("flclash:adb_connect_mdns")?.apply {
                setReferenceCounted(false)
                acquire()
            }
        }.getOrNull()

        val found = AtomicReference<AdbEndpoint?>(null)
        val nsd = appCtx.getSystemService(Context.NSD_SERVICE) as? NsdManager
        val queue = ArrayDeque<NsdServiceInfo>()
        val queueLock = Any()
        val handler = Handler(Looper.getMainLooper())
        val activeCallbacks = mutableListOf<Any>()
        var resolving = false
        var stopped = false

        fun acceptResolved(port: Int, hostCandidate: String?) {
            if (port !in 1..65535 || found.get() != null) return
            if (isEndpointListening("127.0.0.1", port, 250)) {
                found.compareAndSet(null, AdbEndpoint("127.0.0.1", port))
                return
            }
            val cleanHost = hostCandidate?.substringBefore('%')?.trim().orEmpty()
            if (cleanHost.isNotEmpty() &&
                cleanHost != "127.0.0.1" &&
                isEndpointListening(cleanHost, port, 350)
            ) {
                found.compareAndSet(null, AdbEndpoint(cleanHost, port))
            }
        }

        fun resolveNextLegacy() {
            val next: NsdServiceInfo
            synchronized(queueLock) {
                if (stopped || resolving || queue.isEmpty() || found.get() != null) return
                next = queue.poll() ?: return
                resolving = true
            }
            runCatching {
                nsd?.resolveService(
                    next,
                    object : NsdManager.ResolveListener {
                        override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) {
                            synchronized(queueLock) { resolving = false }
                            handler.postDelayed(::resolveNextLegacy, 250L)
                        }

                        override fun onServiceResolved(resolved: NsdServiceInfo) {
                            val host = resolved.host?.let { preferIpv4Address(listOf(it)) }
                            acceptResolved(resolved.port, host)
                            synchronized(queueLock) { resolving = false }
                            resolveNextLegacy()
                        }
                    },
                )
            }.onFailure {
                synchronized(queueLock) { resolving = false }
            }
        }

        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) = Unit
            override fun onDiscoveryStopped(serviceType: String) = Unit
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) = Unit
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) = Unit
            override fun onServiceLost(serviceInfo: NsdServiceInfo) = Unit

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                if (stopped || found.get() != null) return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && nsd != null) {
                    val cb = object : NsdManager.ServiceInfoCallback {
                        override fun onServiceInfoCallbackRegistrationFailed(errorCode: Int) = Unit
                        override fun onServiceInfoCallbackUnregistered() = Unit
                        override fun onServiceLost() = Unit

                        override fun onServiceUpdated(updated: NsdServiceInfo) {
                            if (stopped || found.get() != null) return
                            val host = preferIpv4Address(updated.hostAddresses)
                            acceptResolved(updated.port, host)
                        }
                    }
                    synchronized(queueLock) {
                        if (stopped) return
                        activeCallbacks.add(cb)
                    }
                    runCatching { nsd.registerServiceInfoCallback(serviceInfo, safeNsdExecutor, cb) }
                    return
                }
                synchronized(queueLock) { queue.add(serviceInfo) }
                resolveNextLegacy()
            }
        }

        if (nsd != null) {
            runCatching {
                nsd.discoverServices(TLS_CONNECT_SERVICE, NsdManager.PROTOCOL_DNS_SD, listener)
            }
        }
        return try {
            val deadline = SystemClock.elapsedRealtime() + timeoutMs
            while (SystemClock.elapsedRealtime() < deadline) {
                found.get()?.let { return it }
                runCatching { Thread.sleep(200L) }
            }
            found.get()
        } finally {
            stopped = true
            if (nsd != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    val toUnreg = synchronized(queueLock) {
                        activeCallbacks.toList().also { activeCallbacks.clear() }
                    }
                    for (cb in toUnreg) {
                        runCatching {
                            nsd.unregisterServiceInfoCallback(cb as NsdManager.ServiceInfoCallback)
                        }
                    }
                }
                runCatching { nsd.stopServiceDiscovery(listener) }
            }
            runCatching {
                if (multicastLock?.isHeld == true) {
                    multicastLock.release()
                }
            }
        }
    }

    fun findWirelessConnectPort(context: Context, timeoutMs: Long = 8000L): Int =
        findWirelessConnectEndpoint(context, timeoutMs)?.port ?: -1

    @SuppressLint("PrivateApi")
    private fun readTlsPortProperty(): Int {
        val uid = runCatching { Process.myUid() }.getOrDefault(Process.FIRST_APPLICATION_UID)
        if (uid >= Process.FIRST_APPLICATION_UID) {
            return -1
        }
        return runCatching {
            val sp = Class.forName("android.os.SystemProperties")
            val raw = sp.getMethod("get", String::class.java, String::class.java)
                .invoke(null, "service.adb.tls.port", "") as? String
            val parsed = raw?.trim()?.toIntOrNull()
            if (parsed != null && parsed in 1..65535) parsed else -1
        }.getOrDefault(-1)
    }
}
