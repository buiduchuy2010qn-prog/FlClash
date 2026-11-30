package com.follow.clash.adbpair

import android.annotation.SuppressLint
import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import com.follow.clash.service.VpnService
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.InetSocketAddress
import java.net.Socket
import java.util.ArrayDeque
import java.util.concurrent.atomic.AtomicInteger

object AdbPorts {
    private const val TLS_CONNECT_SERVICE = "_adb-tls-connect._tcp"

    fun isPortListening(port: Int, timeoutMs: Int = 400): Boolean {
        if (port !in 1..65535) return false
        return runCatching {
            Socket().use { socket ->
                runCatching { socket.bind(null) }
                VpnService.protectSocket(socket)
                socket.connect(InetSocketAddress("127.0.0.1", port), timeoutMs)
                true
            }
        }.getOrDefault(false)
    }

    @Suppress("DEPRECATION")
    fun findWirelessConnectPort(context: Context, timeoutMs: Long = 8000L): Int {
        val quickProp = readTlsPortProperty()
        if (quickProp in 1..65535 && isPortListening(quickProp)) return quickProp

        val found = AtomicInteger(-1)
        val nsd = context.applicationContext.getSystemService(Context.NSD_SERVICE) as? NsdManager
        val queue = ArrayDeque<NsdServiceInfo>()
        val queueLock = Any()
        val handler = Handler(Looper.getMainLooper())
        var resolving = false
        var stopped = false

        fun resolveNext() {
            val next: NsdServiceInfo
            synchronized(queueLock) {
                if (stopped || resolving || queue.isEmpty() || found.get() > 0) return
                next = queue.poll() ?: return
                resolving = true
            }
            runCatching {
                nsd?.resolveService(
                    next,
                    object : NsdManager.ResolveListener {
                        override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) {
                            synchronized(queueLock) { resolving = false }
                            handler.postDelayed(::resolveNext, 250L)
                        }

                        override fun onServiceResolved(resolved: NsdServiceInfo) {
                            val p = resolved.port
                            if (p in 1..65535 && isPortListening(p)) {
                                found.compareAndSet(-1, p)
                            }
                            synchronized(queueLock) { resolving = false }
                            resolveNext()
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
                synchronized(queueLock) { queue.add(serviceInfo) }
                resolveNext()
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
                val p = found.get()
                if (p > 0) return p
                val propPort = readTlsPortProperty()
                if (propPort in 1..65535 && isPortListening(propPort)) return propPort
                runCatching { Thread.sleep(250L) }
            }
            found.get()
        } finally {
            stopped = true
            if (nsd != null) {
                runCatching { nsd.stopServiceDiscovery(listener) }
            }
        }
    }

    @SuppressLint("PrivateApi")
    private fun readTlsPortProperty(): Int {
        runCatching {
            val sp = Class.forName("android.os.SystemProperties")
            val raw = sp.getMethod("get", String::class.java, String::class.java)
                .invoke(null, "service.adb.tls.port", "") as? String
            val parsed = raw?.trim()?.toIntOrNull()
            if (parsed != null && parsed in 1..65535) return parsed
        }
        return runCatching {
            val proc = ProcessBuilder("getprop", "service.adb.tls.port")
                .redirectErrorStream(true)
                .start()
            val line = BufferedReader(InputStreamReader(proc.inputStream)).use { it.readLine() }
            proc.destroy()
            line?.trim()?.toIntOrNull() ?: -1
        }.getOrDefault(-1)
    }
}
