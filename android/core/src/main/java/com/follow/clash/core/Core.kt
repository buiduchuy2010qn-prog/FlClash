package com.follow.clash.core

import android.util.Log
import com.google.gson.JsonElement
import com.google.gson.JsonParser
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.URI
import java.util.concurrent.CompletableFuture
import java.util.concurrent.atomic.AtomicBoolean

data class TunOptions(
    val mtu: Int,
    val address: List<String>,
    val dns: List<String>,
    val congestionController: String?,
    val allowQuic: Boolean = false,
) {
    fun params(handle: Long): Map<String, Any?> =
        buildMap {
            put("source", mapOf("kind" to "inherited", "handle" to handle))
            put("mtu", mtu)
            put("address", address)
            put("dns", dns)
            congestionController?.takeIf { it.isNotEmpty() }?.let { put("congestionController", it) }
            put("allowQuic", allowQuic)
        }
}

object Core {
    private val client by lazy {
        CoreClient(NativeCore, log = { message -> Log.w(TAG, message) })
    }

    private val releasing = AtomicBoolean()
    private val bridgeLock = Any()
    private val tunLock = Any()
    private val tetherLock = Any()
    private var bridgeSession = 0L

    fun load() = NativeCore.load()

    fun forceGC() {
        if (!releasing.compareAndSet(false, true)) return
        client.callAsync("core.releaseMemory").whenComplete { _, _ -> releasing.set(false) }
    }

    fun setMitmPressure(level: Int) {
        client.send("core.setPressure", mapOf("level" to level))
    }

    /** The batch the Core holds, as the Core answered it; it comes again until acked. */
    fun takeUsage(): String = client.call("usage.take").toString()

    fun ackUsage(id: Long) {
        client.call("usage.ack", mapOf("id" to id))
    }

    /** Ends the Core's recording and drops what it holds; no Core running holds nothing. */
    fun stopUsage() = client.callIfRunning("usage.stop")

    fun updateNetwork(dns: List<String>?, interfaceChanged: Boolean): Boolean =
        client.send(
            "network.update",
            buildMap<String, Any> {
                if (dns != null) put("dnsServers", dns)
                if (interfaceChanged) put("interfaceChanged", true)
            },
        )

    fun updateDns(servers: List<String>): Boolean = updateNetwork(servers, interfaceChanged = false)

    fun resetNetwork(): Boolean = updateNetwork(dns = null, interfaceChanged = true)

    fun refreshNetwork(): Boolean = updateNetwork(dns = null, interfaceChanged = false)

    fun wakeFromSleep(): Boolean = resetNetwork()

    // The descriptor is the Core's from the adoption on, whatever the start does.
    fun startTun(
        fd: Int,
        protect: (Int) -> Boolean,
        resolveUid: (protocol: Int, source: InetSocketAddress, target: InetSocketAddress) -> Int,
        resolvePackage: (uid: Int) -> String,
        options: TunOptions,
    ) = synchronized(tunLock) {
        NativeCore.setPlatformHost(Host(protect, resolveUid, resolvePackage))
        var handle = 0L
        try {
            handle = NativeCore.adoptFd(fd)
            check(handle != 0L) { "the core is not running" }
            client.call("tun.start", options.params(handle))
        } catch (error: Exception) {
            if (handle != 0L) runCatching { NativeCore.discardFd(handle) }
            NativeCore.setPlatformHost(null)
            throw error
        }
    }

    fun pauseTun() {
        stopTetherTun()
        synchronized(tunLock) {
            try {
                client.call("tun.pause")
            } catch (error: CoreCallException) {
                if (error.kind != CoreCallException.NOT_RUNNING && error.kind != "conflict") {
                    Log.w(TAG, "tun.pause failed: ${error.message}")
                }
            } catch (error: Exception) {
                if (error is InterruptedException) Thread.currentThread().interrupt()
                Log.w(TAG, "tun.pause failed: ${error.message}")
            }
        }
    }

    fun stopTun() {
        stopTetherTun()
        synchronized(tunLock) {
            try {
                client.call("tun.stop")
            } catch (error: CoreCallException) {
                if (error.kind != CoreCallException.NOT_RUNNING && error.kind != "conflict") {
                    Log.w(TAG, "tun.stop failed: ${error.message}")
                }
            } catch (error: Exception) {
                if (error is InterruptedException) Thread.currentThread().interrupt()
                Log.w(TAG, "tun.stop failed: ${error.message}")
            } finally {
                NativeCore.setPlatformHost(null)
            }
        }
    }

    fun startTetherTun(
        fd: Int,
        mtu: Int = 1400,
        address: String = "10.129.0.1/24",
        dns: String = "0.0.0.0",
        allowQuic: Boolean = false,
    ): String =
        synchronized(tetherLock) {
            if (fd < 0) return "invalid tun descriptor"
            var handle = 0L
            try {
                handle = NativeCore.adoptFd(fd)
                check(handle != 0L) { "the core is not running" }
                client.call("tun.startTether", tetherStartParams(handle, mtu, address, dns, allowQuic))
                ""
            } catch (error: Exception) {
                if (handle != 0L) runCatching { NativeCore.discardFd(handle) }
                if (error is InterruptedException) Thread.currentThread().interrupt()
                Log.w(TAG, "tun.startTether failed: ${error.message}")
                error.message.orEmpty().ifEmpty { "tun.startTether failed" }
            }
        }

    fun stopTetherTun() =
        synchronized(tetherLock) {
            try {
                client.callIfRunning("tun.stopTether")
            } catch (error: Exception) {
                Log.w(TAG, "tun.stopTether failed: ${error.message}")
            }
        }

    fun isTetherTunRunning(): Boolean = client.isTetherTunRunning { Log.w(TAG, it) }

    fun listProxiesJson(): String? = client.listProxiesJson { Log.w(TAG, it) }

    fun testProxyDelay(
        name: String,
        url: String,
        timeoutMs: Int,
        expected: String? = "204",
    ): Int = client.testProxyDelay(name, url, timeoutMs, expected) { Log.w(TAG, it) }

    fun selectProxy(
        group: String,
        name: String,
    ): Boolean = client.selectProxy(group, name) { Log.w(TAG, it) }

    fun listConnectionsJson(): String? = client.listConnectionsJson { Log.w(TAG, it) }

    fun closeConnection(id: String): Boolean = client.closeConnection(id) { Log.w(TAG, it) }

    fun closeAllConnections(): Boolean = client.closeAllConnections { Log.w(TAG, it) }

    fun getMode(): String? = client.getMode { Log.w(TAG, it) }

    fun setMode(mode: String): Boolean = client.setMode(mode) { Log.w(TAG, it) }

    fun startListener(): Result<Unit> = client.startEngine()

    fun stopListener() {
        stopTetherTun()
        try {
            client.call("engine.stop")
        } catch (error: CoreCallException) {
            if (error.kind != CoreCallException.NOT_RUNNING && error.kind != "conflict") {
                Log.w(TAG, "engine.stop failed: ${error.message}")
            }
        } catch (error: Exception) {
            if (error is InterruptedException) Thread.currentThread().interrupt()
            Log.w(TAG, "engine.stop failed: ${error.message}")
        }
    }

    fun watchTunFault(onLost: () -> Unit, onFault: (String) -> Unit): AutoCloseable =
        client.watchTunFault(onLost, onFault)

    fun watchTraffic(
        onlyProxy: Boolean,
        onLost: () -> Unit,
        onTraffic: (up: Long, down: Long) -> Unit,
    ): AutoCloseable = client.watchTraffic(onlyProxy, onLost, onTraffic)

    fun quickSetup(
        initParams: String,
        setupParams: String,
        trustsCa: (String) -> Boolean,
        callback: (String) -> Unit,
    ) {
        val steps: CompletableFuture<JsonElement?> =
            try {
                client.quickSetup(JsonParser.parseString(initParams), JsonParser.parseString(setupParams), trustsCa)
            } catch (error: Exception) {
                CompletableFuture.failedFuture(error)
            }
        steps.whenComplete { _, error ->
            callback(error?.let { (it.cause ?: it).message.orEmpty().ifEmpty { "unknown error" } }.orEmpty())
        }
    }

    fun updateEventListener(callback: ((ByteArray) -> Unit)?) {
        synchronized(bridgeLock) {
            val previous = bridgeSession
            bridgeSession = 0L
            if (previous != 0L) NativeCore.close(previous)
            if (callback != null) {
                bridgeSession = NativeCore.open(
                    object : FrameReceiver {
                        override fun onFrame(frame: ByteArray): Boolean {
                            try {
                                callback(frame)
                            } catch (error: Throwable) {
                                Log.w(TAG, "event listener callback failed: ${error.message}")
                            }
                            return true
                        }

                        override fun onClosed() = Unit
                    },
                )
            }
        }
    }

    fun sendFrame(data: ByteArray) {
        val session = synchronized(bridgeLock) { bridgeSession }
        check(session != 0L && NativeCore.send(session, data)) { "no session to take the frame" }
    }

    private class Host(
        private val protect: (Int) -> Boolean,
        private val resolveUid: (Int, InetSocketAddress, InetSocketAddress) -> Int,
        private val resolvePackage: (Int) -> String,
    ) : PlatformHost {
        override fun protect(fd: Int): Boolean = runCatching { protect.invoke(fd) }.getOrDefault(false)

        override fun resolveUid(
            protocol: Int,
            source: String,
            target: String,
        ): Int =
            runCatching {
                resolveUid.invoke(protocol, socketAddress(source), socketAddress(target))
            }.getOrDefault(-1)

        override fun resolvePackage(uid: Int): String = runCatching { resolvePackage.invoke(uid) }.getOrDefault("")
    }

    private fun socketAddress(address: String): InetSocketAddress {
        val uri = URI("tcp://$address")
        val host = requireNotNull(uri.host) { "Missing host in address: $address" }
        require(uri.port >= 0) { "Missing port in address: $address" }
        return InetSocketAddress(InetAddress.getByName(host), uri.port)
    }

    private const val TAG = "FlClash"
}

// The certificate's answer completes on the Core's frame thread, and the trust check reads the device's key store.
internal fun CoreClient.quickSetup(
    init: JsonElement,
    setup: JsonElement,
    trustsCa: (String) -> Boolean,
): CompletableFuture<JsonElement?> =
    callAsync("core.init", init)
        .thenCompose { callAsync("mitm.certificate").exceptionally { null } }
        .thenApplyAsync { answer -> withTrustedCa(setup, answer, trustsCa) }
        .thenCompose { params -> callAsync("config.apply", params) }
        .thenCompose { callAsync("engine.start") }
