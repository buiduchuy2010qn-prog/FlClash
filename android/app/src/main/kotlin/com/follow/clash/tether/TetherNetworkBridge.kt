package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.RouteInfo
import android.os.Binder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.Process
import android.os.SystemClock
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

internal enum class UpstreamHealthDecision {
    HEALTHY,
    HOLD_COOLDOWN,
    RELOCK_PREFER_TEST,
    HEAL_REQUIRED,
}

internal class UpstreamLeakTracker(
    private val startupGraceMs: Long = DEFAULT_STARTUP_GRACE_MS,
    private val leakStrikeLimit: Int = DEFAULT_LEAK_STRIKE_LIMIT,
    private val minStrikeIntervalMs: Long = DEFAULT_MIN_STRIKE_INTERVAL_MS,
    private val missingStrikeLimit: Int = DEFAULT_MISSING_STRIKE_LIMIT,
) {
    private var readyAtElapsedMs: Long = 0L
    private var consecutiveLeakStrikes: Int = 0
    private var lastStrikeElapsedMs: Long = Long.MIN_VALUE
    private var consecutiveMissingStrikes: Int = 0
    private var lastMissingStrikeElapsedMs: Long = Long.MIN_VALUE

    fun markReady(elapsedMs: Long) {
        readyAtElapsedMs = elapsedMs
        consecutiveLeakStrikes = 0
        lastStrikeElapsedMs = Long.MIN_VALUE
        consecutiveMissingStrikes = 0
        lastMissingStrikeElapsedMs = Long.MIN_VALUE
    }

    fun reset() {
        readyAtElapsedMs = 0L
        consecutiveLeakStrikes = 0
        lastStrikeElapsedMs = Long.MIN_VALUE
        consecutiveMissingStrikes = 0
        lastMissingStrikeElapsedMs = Long.MIN_VALUE
    }

    fun evaluate(
        expectedIface: String?,
        observedIface: String?,
        nowElapsedMs: Long,
    ): UpstreamHealthDecision {
        val expected = expectedIface?.trim().orEmpty()
        if (expected.isEmpty() || readyAtElapsedMs <= 0L) {
            consecutiveLeakStrikes = 0
            lastStrikeElapsedMs = Long.MIN_VALUE
            consecutiveMissingStrikes = 0
            lastMissingStrikeElapsedMs = Long.MIN_VALUE
            return UpstreamHealthDecision.HEALTHY
        }
        if (nowElapsedMs - readyAtElapsedMs < startupGraceMs) {
            consecutiveLeakStrikes = 0
            lastStrikeElapsedMs = Long.MIN_VALUE
            consecutiveMissingStrikes = 0
            lastMissingStrikeElapsedMs = Long.MIN_VALUE
            return UpstreamHealthDecision.HEALTHY
        }
        val observed = observedIface?.trim().orEmpty()
        if (observed.equals(expected, ignoreCase = true)) {
            consecutiveLeakStrikes = 0
            lastStrikeElapsedMs = Long.MIN_VALUE
            consecutiveMissingStrikes = 0
            lastMissingStrikeElapsedMs = Long.MIN_VALUE
            return UpstreamHealthDecision.HEALTHY
        }
        if (observed.isEmpty()) {
            consecutiveLeakStrikes = 0
            lastStrikeElapsedMs = Long.MIN_VALUE
            if (consecutiveMissingStrikes >= missingStrikeLimit) {
                return UpstreamHealthDecision.HEAL_REQUIRED
            }
            if (lastMissingStrikeElapsedMs != Long.MIN_VALUE &&
                (nowElapsedMs - lastMissingStrikeElapsedMs) in 0L until minStrikeIntervalMs
            ) {
                return UpstreamHealthDecision.HOLD_COOLDOWN
            }
            consecutiveMissingStrikes++
            lastMissingStrikeElapsedMs = nowElapsedMs
            return when {
                consecutiveMissingStrikes == 1 -> UpstreamHealthDecision.HEALTHY
                consecutiveMissingStrikes >= missingStrikeLimit -> UpstreamHealthDecision.HEAL_REQUIRED
                else -> UpstreamHealthDecision.RELOCK_PREFER_TEST
            }
        }
        consecutiveMissingStrikes = 0
        lastMissingStrikeElapsedMs = Long.MIN_VALUE
        if (consecutiveLeakStrikes >= leakStrikeLimit) {
            return UpstreamHealthDecision.HEAL_REQUIRED
        }
        if (lastStrikeElapsedMs != Long.MIN_VALUE &&
            (nowElapsedMs - lastStrikeElapsedMs) in 0L until minStrikeIntervalMs
        ) {
            return UpstreamHealthDecision.HOLD_COOLDOWN
        }
        consecutiveLeakStrikes++
        lastStrikeElapsedMs = nowElapsedMs
        return if (consecutiveLeakStrikes >= leakStrikeLimit) {
            UpstreamHealthDecision.HEAL_REQUIRED
        } else {
            UpstreamHealthDecision.RELOCK_PREFER_TEST
        }
    }

    companion object {
        const val DEFAULT_STARTUP_GRACE_MS = 6_000L
        const val DEFAULT_LEAK_STRIKE_LIMIT = 3
        const val DEFAULT_MISSING_STRIKE_LIMIT = 4
        const val DEFAULT_MIN_STRIKE_INTERVAL_MS = 1_500L
    }
}

internal object TetherNetworkBridge {
    internal const val START_TETHERING_CALLBACK_TIMEOUT_MS = 15_000L
    internal const val EXTRA_TETHERING_CALLBACK_TIMEOUT_MS = 3_000L

    private val tetheringCallbackPool: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "flclash-tether-cb").apply { isDaemon = true }
    }

    // Long-lived daemon executor — NEVER call shutdownNow() (Android 14+ late callback invariant).
    val tetheringCallbackExecutor: Executor = Executor { command ->
        runCatching { tetheringCallbackPool.execute(command) }
    }

    fun canMutateNetlink(uid: Int = runCatching { Process.myUid() }.getOrDefault(-1)): Boolean = uid == 0

    @SuppressLint("WrongConstant", "PrivateApi")
    fun resolveTestNetworkManager(context: Context): Any {
        context.getSystemService("test_network")?.let { return it }
        runCatching {
            val sm = Class.forName("android.os.ServiceManager")
            val binder = sm.getMethod("getService", String::class.java)
                .invoke(null, "test_network") as? IBinder ?: return@runCatching null
            val stub = Class.forName("android.net.ITestNetworkManager\$Stub")
            val iface = stub.getMethod("asInterface", IBinder::class.java)
                .invoke(null, binder) ?: return@runCatching null
            val mgrClass = Class.forName("android.net.TestNetworkManager")
            mgrClass.declaredConstructors.firstOrNull { it.parameterTypes.size == 2 }?.let { ctor ->
                ctor.isAccessible = true
                return@runCatching ctor.newInstance(context, iface)
            }
            mgrClass.declaredConstructors.firstOrNull { it.parameterTypes.size == 1 }?.let { ctor ->
                ctor.isAccessible = true
                return@runCatching ctor.newInstance(iface)
            }
            null
        }.getOrNull()?.let { return it }
        error("TestNetworkManager system service unavailable")
    }

    fun createTestTun(tnm: Any, linkAddr: LinkAddress): Any {
        val methods = tnm.javaClass.methods.filter { it.name == "createTunInterface" }
        methods.firstOrNull {
            it.parameterTypes.size == 1 && Collection::class.java.isAssignableFrom(it.parameterTypes[0])
        }?.let { method ->
            method.isAccessible = true
            return method.invoke(tnm, listOf(linkAddr))
                ?: error("createTunInterface(Collection) returned null")
        }
        methods.firstOrNull {
            it.parameterTypes.size == 1 && it.parameterTypes[0].isArray
        }?.let { method ->
            method.isAccessible = true
            return method.invoke(tnm, arrayOf(linkAddr))
                ?: error("createTunInterface(Array) returned null")
        }
        error("No compatible TestNetworkManager.createTunInterface method found")
    }

    fun extractTunPfd(testIface: Any): ParcelFileDescriptor {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getFileDescriptor" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getFileDescriptor not found")
        method.isAccessible = true
        return method.invoke(testIface) as? ParcelFileDescriptor
            ?: error("TestNetworkInterface returned null file descriptor")
    }

    fun extractIfaceName(testIface: Any): String {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getInterfaceName" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getInterfaceName not found")
        method.isAccessible = true
        return method.invoke(testIface) as? String ?: "test0"
    }

    fun applyInterfaceMtu(ifaceName: String, mtu: Int) {
        if (!canMutateNetlink()) return
        runCatching {
            val proc = ProcessBuilder("ip", "link", "set", "dev", ifaceName, "mtu", mtu.toString())
                .redirectErrorStream(true)
                .start()
            proc.waitFor(1500, TimeUnit.MILLISECONDS)
        }
    }

    fun registerTestNetworkRequest(
        cm: ConnectivityManager,
        networkSlot: AtomicReference<Network?>,
        onTestNetworkLost: (Network) -> Unit,
    ): ConnectivityManager.NetworkCallback {
        val builder = NetworkRequest.Builder()
        runCatching {
            builder.javaClass.getMethod("clearCapabilities").invoke(builder)
        }.onFailure {
            builder.removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            builder.removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
        }
        val transportTest = runCatching {
            NetworkCapabilities::class.java.getField("TRANSPORT_TEST").getInt(null)
        }.getOrDefault(TetherUserService.TRANSPORT_TEST_FALLBACK)
        builder.addTransportType(transportTest)
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                networkSlot.compareAndSet(null, network)
            }

            override fun onLost(network: Network) {
                onTestNetworkLost(network)
            }
        }
        val request = builder.build()
        val mainLooper = Looper.getMainLooper()
        if (mainLooper != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            runCatching {
                cm.requestNetwork(request, callback, Handler(mainLooper))
            }.onFailure {
                cm.requestNetwork(request, callback)
            }
        } else {
            cm.requestNetwork(request, callback)
        }
        return callback
    }

    @Suppress("DEPRECATION")
    fun awaitTestNetwork(
        cm: ConnectivityManager,
        ifaceName: String,
        networkSlot: AtomicReference<Network?>,
        timeoutMs: Long,
    ): Network? {
        val deadline = System.currentTimeMillis() + timeoutMs
        var found: Network? = null
        while (System.currentTimeMillis() < deadline) {
            val matched = runCatching {
                cm.allNetworks.firstOrNull { net ->
                    cm.getLinkProperties(net)?.interfaceName == ifaceName
                }
            }.getOrNull()
            if (matched != null) {
                found = matched
                break
            }
            val fromCb = networkSlot.get()
            if (fromCb != null) {
                val cbIface = runCatching { cm.getLinkProperties(fromCb)?.interfaceName }.getOrNull()
                if (cbIface == null || cbIface == ifaceName) {
                    found = fromCb
                    break
                }
            }
            runCatching { Thread.sleep(80) }
        }
        return found ?: networkSlot.get()
    }

    fun isTunInterfaceUp(ifaceName: String?): Boolean {
        val name = ifaceName?.trim().orEmpty()
        if (!TetherUpstreamInspector.isSafeNetdevName(name)) return false
        val sysUp = runCatching {
            val ni = NetworkInterface.getByName(name)
            ni != null && ni.isUp
        }.getOrDefault(false)
        if (sysUp) return true
        TetherUpstreamInspector.isSysClassNetUp(name)?.let { return it }
        val linkOut = TetherClientDiscovery.readCommandOutput(
            listOf("ip", "-o", "link", "show", "dev", name, "up"),
        )
        return linkOut.contains("$name:", ignoreCase = false)
    }

    fun isAnyUsbTetherInterfaceUp(): Boolean = runCatching {
        val ifaces = NetworkInterface.getNetworkInterfaces() ?: return false
        while (ifaces.hasMoreElements()) {
            val ni = ifaces.nextElement()
            val up = runCatching { ni.isUp && !ni.isLoopback }.getOrDefault(false)
            if (up && TetherClientDiscovery.isUsbOrEthInterfaceName(ni.name.orEmpty())) {
                return true
            }
        }
        false
    }.getOrDefault(false)

    private fun clearStaleUpstreamNetwork(
        cm: ConnectivityManager?,
        liveUpstreamNetwork: AtomicReference<Network?>,
        dumped: String?,
    ) {
        val net = liveUpstreamNetwork.get() ?: return
        val netIface = runCatching { cm?.getLinkProperties(net)?.interfaceName }.getOrNull()
        if (dumped == null || !dumped.equals(netIface, ignoreCase = true)) {
            liveUpstreamNetwork.compareAndSet(net, null)
        }
    }

    internal fun resolveForcedDumpUpstream(
        expectedIface: String?,
        probe: DumpsysUpstreamProbe,
        callbackIface: String?,
        isCallbackIfaceLive: (String) -> Boolean = TetherUpstreamInspector::isSysClassNetPresent,
    ): Pair<String?, Boolean> {
        if (probe.upstreams.isNotEmpty()) {
            return TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, probe.upstreams) to true
        }
        if (probe.explicitEmptyReported) {
            return null to true
        }
        val cb = callbackIface?.trim().orEmpty()
        if (cb.isNotEmpty() &&
            !expectedIface.isNullOrBlank() &&
            cb.equals(expectedIface.trim(), ignoreCase = true) &&
            isCallbackIfaceLive(cb)
        ) {
            return cb to false
        }
        return null to true
    }

    private fun applyDumpObservation(
        cm: ConnectivityManager?,
        expectedIface: String?,
        liveUpstreamNetwork: AtomicReference<Network?>,
        liveUpstreamIface: AtomicReference<String?>,
    ): String? {
        val probe = TetherUpstreamInspector.queryObservedUpstreamsProbe()
        val cbIface = liveUpstreamNetwork.get()?.let { net ->
            runCatching { cm?.getLinkProperties(net)?.interfaceName }.getOrNull()
        }
        val (resolved, shouldClearStaleNet) = resolveForcedDumpUpstream(
            expectedIface = expectedIface,
            probe = probe,
            callbackIface = cbIface,
        )
        liveUpstreamIface.set(resolved)
        if (shouldClearStaleNet) {
            clearStaleUpstreamNetwork(cm, liveUpstreamNetwork, resolved)
        }
        return resolved
    }

    fun refreshObservedUpstream(
        cm: ConnectivityManager?,
        expectedIface: String?,
        liveUpstreamNetwork: AtomicReference<Network?>,
        liveUpstreamIface: AtomicReference<String?>,
        lastDumpElapsedMs: AtomicLong,
        forceDump: Boolean = false,
    ): String? {
        if (forceDump) {
            lastDumpElapsedMs.set(SystemClock.elapsedRealtime())
            return applyDumpObservation(cm, expectedIface, liveUpstreamNetwork, liveUpstreamIface)
        }
        val cached = liveUpstreamIface.get()?.trim().orEmpty()
        if (cached.isNotEmpty() && !TetherClientDiscovery.isUpstreamLeaked(expectedIface, cached)) {
            return cached
        }
        if (cached.isEmpty()) {
            val fromNet = liveUpstreamNetwork.get()?.let { net ->
                runCatching { cm?.getLinkProperties(net)?.interfaceName }.getOrNull()
            }?.takeIf { it.isNotBlank() }
            if (fromNet != null && !TetherClientDiscovery.isUpstreamLeaked(expectedIface, fromNet)) {
                liveUpstreamIface.set(fromNet)
                return fromNet
            }
        }
        val now = SystemClock.elapsedRealtime()
        if (now - lastDumpElapsedMs.get() >= 1500L) {
            lastDumpElapsedMs.set(now)
            return applyDumpObservation(cm, expectedIface, liveUpstreamNetwork, liveUpstreamIface)
        }
        return cached.ifEmpty { null }
    }

    fun awaitUpstreamInterface(
        cm: ConnectivityManager,
        expectedIface: String,
        timeoutMs: Long,
        liveUpstreamIface: AtomicReference<String?>,
        liveUpstreamNetwork: AtomicReference<Network?>,
        onMidWaitNudge: (() -> Unit)? = null,
        expectedNetwork: Network? = null,
    ): Boolean {
        val start = SystemClock.elapsedRealtime()
        val deadline = start + timeoutMs
        var nudged = false
        while (SystemClock.elapsedRealtime() < deadline) {
            if (!nudged && onMidWaitNudge != null && SystemClock.elapsedRealtime() - start >= timeoutMs / 2) {
                nudged = true
                onMidWaitNudge()
            }
            val probe = TetherUpstreamInspector.queryObservedUpstreamsProbe()
            if (probe.upstreams.isNotEmpty()) {
                val primary = TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, probe.upstreams)
                liveUpstreamIface.set(primary)
                if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(expectedIface, probe.upstreams)) {
                    return true
                }
            } else if (probe.explicitEmptyReported) {
                liveUpstreamIface.set(null)
            } else {
                val cbNet = liveUpstreamNetwork.get()
                if (cbNet != null && (expectedNetwork == null || cbNet == expectedNetwork)) {
                    val cbIface = runCatching { cm.getLinkProperties(cbNet)?.interfaceName }.getOrNull()?.trim().orEmpty()
                    if (cbIface.equals(expectedIface, ignoreCase = true) &&
                        TetherUpstreamInspector.isSysClassNetPresent(cbIface)
                    ) {
                        liveUpstreamIface.set(cbIface)
                        return true
                    }
                }
            }
            runCatching { Thread.sleep(200) }
        }
        return false
    }

    fun shouldBounceSoftApAfterUpstreamWait(
        expectedIface: String,
        observedUpstreamIface: String?,
    ): Boolean = TetherClientDiscovery.isUpstreamLeaked(expectedIface, observedUpstreamIface)

    fun setupTestNetwork(
        tnm: Any,
        ifaceName: String,
        linkAddr: LinkAddress,
        binder: Binder,
        mtu: Int = 1400,
    ) {
        val lp = LinkProperties().apply {
            interfaceName = ifaceName
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                runCatching { this.mtu = mtu.coerceIn(1280, 1500) }
            }
            runCatching { setLinkAddresses(listOf(linkAddr)) }
            runCatching {
                val anyV4 = Inet4Address.getByAddress(byteArrayOf(0, 0, 0, 0))
                val ipPrefix = IpPrefix(anyV4, 0)
                val routeCtor = Class.forName("android.net.RouteInfo")
                    .getDeclaredConstructor(
                        IpPrefix::class.java,
                        InetAddress::class.java,
                        String::class.java,
                    )
                routeCtor.isAccessible = true
                addRoute(routeCtor.newInstance(ipPrefix, null, ifaceName) as RouteInfo)
            }
            setDnsServers(
                listOf(
                    InetAddress.getByName(TetherUserService.TEST_TUN_DNS_IP),
                    InetAddress.getByName(TetherUserService.FALLBACK_PUBLIC_DNS_IP),
                ),
            )
        }
        val methods = tnm.javaClass.methods.filter { it.name == "setupTestNetwork" }
        var lastErr: Throwable? = null

        methods.firstOrNull {
            val p = it.parameterTypes
            p.size == 3 &&
                p[0] == LinkProperties::class.java &&
                p[1] == Boolean::class.javaPrimitiveType &&
                IBinder::class.java.isAssignableFrom(p[2])
        }?.let { method ->
            runCatching {
                method.isAccessible = true
                method.invoke(tnm, lp, true, binder)
                return
            }.onFailure { lastErr = it }
        }

        methods.firstOrNull {
            val p = it.parameterTypes
            p.size == 4 &&
                p[0] == LinkProperties::class.java &&
                p[1] == Boolean::class.javaPrimitiveType &&
                IBinder::class.java.isAssignableFrom(p[3])
        }?.let { method ->
            runCatching {
                method.isAccessible = true
                method.invoke(tnm, lp, true, intArrayOf(), binder)
                return
            }.onFailure { lastErr = it }
        }

        methods.firstOrNull {
            val p = it.parameterTypes
            p.size == 2 && p[0] == String::class.java && IBinder::class.java.isAssignableFrom(p[1])
        }?.let { method ->
            method.isAccessible = true
            method.invoke(tnm, ifaceName, binder)
            return
        }

        lastErr?.let { throw it }
        error("No compatible TestNetworkManager.setupTestNetwork overload found")
    }

    fun teardownTestNetwork(tnm: Any?, net: Network?, binder: Binder?) {
        if (tnm == null) return
        var tornDown = false
        if (net != null) {
            tornDown = runCatching {
                val teardown = tnm.javaClass.methods.firstOrNull {
                    it.name == "teardownTestNetwork" &&
                        it.parameterTypes.size == 1 &&
                        it.parameterTypes[0] == Network::class.java
                } ?: return@runCatching false
                teardown.isAccessible = true
                teardown.invoke(tnm, net)
                true
            }.getOrDefault(false)
        }
        if (!tornDown && binder != null) {
            runCatching {
                val teardown = tnm.javaClass.methods.firstOrNull {
                    it.name == "teardownTestNetwork" &&
                        it.parameterTypes.size == 1 &&
                        IBinder::class.java.isAssignableFrom(it.parameterTypes[0])
                }
                teardown?.isAccessible = true
                teardown?.invoke(tnm, binder)
            }
        }
    }

    fun createLinkAddress(address: InetAddress, prefixLen: Int): LinkAddress {
        val ctor = LinkAddress::class.java.getDeclaredConstructor(
            InetAddress::class.java,
            Int::class.javaPrimitiveType,
        )
        ctor.isAccessible = true
        return ctor.newInstance(address, prefixLen)
    }

    fun isPreferTestNetworksAvailable(tm: Any?, cm: Any?): Boolean {
        val hasMethod = { target: Any? ->
            target?.javaClass?.methods?.any {
                it.name == "setPreferTestNetworks" &&
                    it.parameterTypes.size == 1 &&
                    it.parameterTypes[0] == Boolean::class.javaPrimitiveType
            } == true
        }
        return hasMethod(tm) || hasMethod(cm)
    }

    fun setPreferTestNetworks(
        tm: Any,
        cm: ConnectivityManager,
        prefer: Boolean,
    ) {
        val tmMethod = tm.javaClass.methods.firstOrNull {
            it.name == "setPreferTestNetworks" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Boolean::class.javaPrimitiveType
        }
        if (tmMethod != null) {
            try {
                tmMethod.isAccessible = true
                tmMethod.invoke(tm, prefer)
                return
            } catch (err: Throwable) {
                if (!prefer) return
                throw IllegalStateException(
                    "setPreferTestNetworks failed (Android ${Build.VERSION.SDK_INT}): " +
                        TetherClientDiscovery.unwrapThrowableMessage(err),
                    err,
                )
            }
        }
        val cmMethod = cm.javaClass.methods.firstOrNull {
            it.name == "setPreferTestNetworks" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Boolean::class.javaPrimitiveType
        }
        if (cmMethod != null) {
            try {
                cmMethod.isAccessible = true
                cmMethod.invoke(cm, prefer)
                return
            } catch (err: Throwable) {
                if (!prefer) return
                throw IllegalStateException(
                    "setPreferTestNetworks failed (Android ${Build.VERSION.SDK_INT}): " +
                        TetherClientDiscovery.unwrapThrowableMessage(err),
                    err,
                )
            }
        }
        if (prefer) {
            error("setPreferTestNetworks API unavailable on this ROM (Android ${Build.VERSION.SDK_INT})")
        }
    }

    fun invokeStartTethering(
        tm: Any,
        type: Int,
        executor: Executor,
        exemptEntitlement: Boolean,
        timeoutMs: Long = START_TETHERING_CALLBACK_TIMEOUT_MS,
    ): String? {
        return try {
            val reqBuilderClass = Class.forName("android.net.TetheringManager\$TetheringRequest\$Builder")
            val builder = runCatching {
                reqBuilderClass.getConstructor(Int::class.javaPrimitiveType).newInstance(type)
            }.getOrElse {
                val b = reqBuilderClass.getConstructor().newInstance()
                reqBuilderClass.getMethod("setTetheringType", Int::class.javaPrimitiveType)
                    .invoke(b, type)
                b
            }
            if (exemptEntitlement) {
                runCatching {
                    reqBuilderClass.getMethod("setExemptFromEntitlementCheck", Boolean::class.javaPrimitiveType)
                        .invoke(builder, true)
                }
                runCatching {
                    reqBuilderClass.getMethod("setShouldShowEntitlementUi", Boolean::class.javaPrimitiveType)
                        .invoke(builder, false)
                }
            }
            val request = reqBuilderClass.getMethod("build").invoke(builder)
            val callbackClass = Class.forName("android.net.TetheringManager\$StartTetheringCallback")
            val latch = CountDownLatch(1)
            var failureReason: String? = "timed out"
            val callback = Proxy.newProxyInstance(
                callbackClass.classLoader,
                arrayOf(callbackClass),
            ) { proxy, method, args ->
                when (method.name) {
                    "onTetheringStarted" -> {
                        failureReason = null
                        latch.countDown()
                        null
                    }
                    "onTetheringFailed" -> {
                        val code = args?.firstOrNull()?.toString() ?: "?"
                        failureReason = "onTetheringFailed(error=$code)"
                        latch.countDown()
                        null
                    }
                    "hashCode" -> System.identityHashCode(proxy)
                    "equals" -> proxy === args?.firstOrNull()
                    "toString" -> "StartTetheringCallback"
                    else -> null
                }
            }
            val startMethod = tm.javaClass.methods.first {
                it.name == "startTethering" &&
                    it.parameterTypes.size == 3 &&
                    it.parameterTypes[0].name.endsWith("TetheringRequest")
            }
            startMethod.isAccessible = true
            startMethod.invoke(tm, request, executor, callback)
            latch.await(timeoutMs, TimeUnit.MILLISECONDS)
            failureReason
        } catch (error: Throwable) {
            TetherClientDiscovery.unwrapThrowableMessage(error)
        }
    }

    fun stopTetheringType(tm: Any, type: Int) {
        runCatching {
            val stopMethod = tm.javaClass.methods.firstOrNull {
                it.name == "stopTethering" &&
                    it.parameterTypes.size == 1 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType
            }
            if (stopMethod != null) {
                stopMethod.isAccessible = true
                stopMethod.invoke(tm, type)
            } else {
                val reqBuilderClass =
                    Class.forName("android.net.TetheringManager\$TetheringRequest\$Builder")
                val builder = reqBuilderClass.getConstructor(Int::class.javaPrimitiveType)
                    .newInstance(type)
                val request = reqBuilderClass.getMethod("build").invoke(builder)
                val cbClass = Class.forName("android.net.TetheringManager\$StopTetheringCallback")
                val cb = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { _, _, _ -> null }
                val stopReqMethod = tm.javaClass.methods.firstOrNull {
                    it.name == "stopTethering" && it.parameterTypes.size == 3
                }
                stopReqMethod?.isAccessible = true
                stopReqMethod?.invoke(tm, request, Executor { it.run() }, cb)
            }
        }
    }

    fun hasTetheredIfaces(manager: Any?): Boolean {
        if (manager == null) return false
        return runCatching {
            val method = manager.javaClass.methods.firstOrNull {
                it.name == "getTetheredIfaces" && it.parameterTypes.isEmpty()
            } ?: return false
            method.isAccessible = true
            val value = method.invoke(manager)
            when {
                value is Array<*> -> value.any { (it as? String)?.isNotBlank() == true }
                value is Collection<*> -> value.any { (it as? String)?.isNotBlank() == true }
                else -> false
            }
        }.getOrDefault(false)
    }

    fun extractCallbackClients(raw: Any?): List<Triple<String, String, String>> {
        val items = when (raw) {
            is Iterable<*> -> raw
            is Array<*> -> raw.asList()
            else -> return emptyList()
        }
        val out = mutableListOf<Triple<String, String, String>>()
        for (client in items) {
            if (client == null) continue
            val mac = runCatching {
                client.javaClass.getMethod("getMacAddress").invoke(client)?.toString()
            }.getOrNull()?.trim()?.lowercase(Locale.ROOT).orEmpty()
            var bestIp = ""
            var bestHostname = ""
            val addresses = runCatching {
                client.javaClass.getMethod("getAddresses").invoke(client) as? Iterable<*>
            }.getOrNull()
            if (addresses != null) {
                for (addrInfo in addresses) {
                    if (addrInfo == null) continue
                    val host = runCatching {
                        addrInfo.javaClass.getMethod("getHostname").invoke(addrInfo)?.toString()
                    }.getOrNull()?.trim().orEmpty()
                    if (host.isNotEmpty() && host != "*" && bestHostname.isEmpty()) {
                        bestHostname = host
                    }
                    val linkAddr = runCatching {
                        addrInfo.javaClass.getMethod("getAddress").invoke(addrInfo)
                    }.getOrNull()
                    val inet = runCatching {
                        linkAddr?.javaClass?.getMethod("getAddress")?.invoke(linkAddr) as? InetAddress
                    }.getOrNull()
                    val ipStr = inet?.hostAddress?.substringBefore('%')?.trim().orEmpty()
                    if (ipStr.isNotEmpty() && (inet is Inet4Address || bestIp.isEmpty())) {
                        bestIp = ipStr
                    }
                }
            }
            if (bestIp.isNotEmpty() || mac.isNotEmpty()) {
                out.add(Triple(bestIp, mac, bestHostname))
            }
        }
        return out
    }
}
