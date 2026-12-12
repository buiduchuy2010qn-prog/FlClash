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

data class ParsedPairingInput(
    val code: String,
    val host: String? = null,
    val port: Int? = null,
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

    internal fun isValidPort(port: Int): Boolean = port in 1..65535

    internal fun isValidPairingCode(raw: String?): Boolean {
        val s = raw?.trim() ?: return false
        return s.length == 6 && s.all { it in '0'..'9' }
    }

    internal fun parsePort(raw: String?): Int? {
        val parsed = raw?.trim()?.toIntOrNull() ?: return null
        return parsed.takeIf(::isValidPort)
    }

    internal fun parsePairingInput(raw: String?): ParsedPairingInput? {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isEmpty()) return null
        val tokens = trimmed.split(Regex("\\s+")).filter { it.isNotEmpty() }
        if (tokens.size == 1) {
            val single = tokens[0]
            if (isValidPairingCode(single)) {
                return ParsedPairingInput(code = single)
            }
            for (sep in charArrayOf(':', '-', ',')) {
                val idx = single.indexOf(sep)
                if (idx > 0 && single.indexOf(sep, idx + 1) == -1) {
                    val left = single.substring(0, idx)
                    val right = single.substring(idx + 1)
                    val portLeft = parsePort(left)
                    if (portLeft != null && isValidPairingCode(right)) {
                        return ParsedPairingInput(code = right, port = portLeft)
                    }
                    val portRight = parsePort(right)
                    if (isValidPairingCode(left) && portRight != null) {
                        return ParsedPairingInput(code = left, port = portRight)
                    }
                }
            }
            return null
        }
        if (tokens.size == 2) {
            val t1 = tokens[0]
            val t2 = tokens[1]
            val ep1 = parseHostPort(t1)
            if (ep1 != null && isValidPairingCode(t2)) {
                return ParsedPairingInput(code = t2, host = ep1.host, port = ep1.port)
            }
            val ep2 = parseHostPort(t2)
            if (ep2 != null && isValidPairingCode(t1)) {
                return ParsedPairingInput(code = t1, host = ep2.host, port = ep2.port)
            }
            val p1 = parsePort(t1)
            if (p1 != null && isValidPairingCode(t2)) {
                return ParsedPairingInput(code = t2, port = p1)
            }
            val p2 = parsePort(t2)
            if (isValidPairingCode(t1) && p2 != null) {
                return ParsedPairingInput(code = t1, port = p2)
            }
        }
        return null
    }

    internal fun parseHostPort(raw: String?): AdbEndpoint? {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isEmpty() || trimmed.any { it.isWhitespace() }) return null
        val hostPart: String
        val portPart: String
        if (trimmed.startsWith("[")) {
            val closeBracket = trimmed.indexOf(']')
            if (closeBracket <= 1 || closeBracket + 2 > trimmed.length || trimmed[closeBracket + 1] != ':') {
                return null
            }
            hostPart = trimmed.substring(1, closeBracket).substringBefore('%').trim()
            portPart = trimmed.substring(closeBracket + 2)
        } else {
            val colonIdx = trimmed.lastIndexOf(':')
            if (colonIdx <= 0 || trimmed.indexOf(':') != colonIdx) return null
            hostPart = trimmed.substring(0, colonIdx).substringBefore('%').trim()
            portPart = trimmed.substring(colonIdx + 1)
        }
        val port = parsePort(portPart) ?: return null
        if (hostPart.isEmpty()) return null
        return AdbEndpoint(host = hostPart, port = port)
    }

    fun isEndpointListening(host: String, port: Int, timeoutMs: Int = 400): Boolean {
        val targetHost = host.trim().ifEmpty { "127.0.0.1" }
        if (!isValidPort(port)) return false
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
        if (isValidPort(quickProp) && isPortListening(quickProp)) {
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
            if (!isValidPort(port) || found.get() != null) return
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
            parsePort(raw) ?: -1
        }.getOrDefault(-1)
    }
}
