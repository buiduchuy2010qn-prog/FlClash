package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.LinkAddress
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.RouteInfo
import android.net.wifi.WifiManager
import android.os.Binder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import androidx.annotation.Keep
import java.io.File
import java.lang.reflect.Field
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Proxy
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.system.exitProcess


@Keep
class TetherUserService() : ITetherService.Stub() {
    internal var injectedContext: Context? = null
    internal val lock = Any()
    internal val shutdownHook = Thread {
        runCatching { stopTether() }
    }

    @Volatile
    internal var cachedShellContext: Context? = null
    @Volatile
    internal var adbDaemonMode = false
    @Volatile
    internal var parentDeathGeneration = 0L
    internal var parentToken: IBinder? = null
    internal val parentDeathRecipient = IBinder.DeathRecipient {
        if (!adbDaemonMode) {
            runCatching { stopTether() }
            exitProcess(0)
        } else {
            val gen = synchronized(lock) { ++parentDeathGeneration }
            val worker = Thread {
                runCatching { Thread.sleep(PARENT_DEATH_GRACE_MS) }
                synchronized(lock) {
                    if (parentDeathGeneration == gen &&
                        runCatching { parentToken?.pingBinder() == true }.getOrDefault(false).not()
                    ) {
                        runCatching { stopTetherLocked() }
                    }
                }
            }
            worker.isDaemon = true
            worker.start()
        }
    }

    internal var shellWakeLock: PowerManager.WakeLock? = null
    internal var shellWifiLock: WifiManager.WifiLock? = null
    internal var savedSoftApTimeoutEnabled: Int? = null
    internal var savedSoftApAutoShutdown: Boolean? = null
    internal var testNetworkManager: Any? = null
    internal var testNetworkBinder: Binder? = null
    internal var testNetworkCallback: ConnectivityManager.NetworkCallback? = null
    internal var testTunInterface: Any? = null
    internal var testNetwork: Network? = null
    @Volatile
    internal var testNetworkLost = false
    @Volatile
    internal var tetherReadyAtMs: Long = 0L
    internal var tunPfd: ParcelFileDescriptor? = null
    internal var testInterfaceName: String? = null
    internal var activeTetheringTypes: MutableSet<Int> = mutableSetOf()
    internal var tetheringEventCallback: Any? = null
    internal var softApCallback: Any? = null
    internal val liveWifiApState = AtomicInteger(-1)
    internal val liveTetheredIfaces = AtomicReference<Set<String>>(emptySet())
    internal val liveUpstreamNetwork = AtomicReference<Network?>(null)
    internal val liveUpstreamIface = AtomicReference<String?>(null)
    internal val callbackClients = AtomicReference<List<Triple<String, String, String>>>(emptyList())
    internal val softApClientsByInstance = ConcurrentHashMap<String, List<Triple<String, String, String>>>()
    internal val knownClientMetaByMac = ConcurrentHashMap<String, Pair<String, String>>()
    @Volatile
    internal var blockedClientMacs: Set<String> = emptySet()
    internal val iwStatsLock = Any()
    @Volatile
    internal var iwStatsCacheAtMs: Long = 0L
    @Volatile
    internal var iwStatsCache: Map<String, Pair<Long, Long>> = emptyMap()
    @Volatile
    internal var dumpsysClientsCacheAtMs: Long = 0L
    @Volatile
    internal var dumpsysClientsCache: List<Triple<String, String, String>> = emptyList()
    internal var lastErrorMessage: String = ""

    constructor(context: Context) : this() {
        injectedContext = context
    }

    init {
        exemptHiddenApis()
        runCatching { Runtime.getRuntime().addShutdownHook(shutdownHook) }
    }

    override fun bindParentDeath(clientToken: IBinder?) {
        synchronized(lock) {
            parentDeathGeneration++
            runCatching { parentToken?.unlinkToDeath(parentDeathRecipient, 0) }
            parentToken = clientToken
            if (clientToken != null) {
                runCatching { clientToken.linkToDeath(parentDeathRecipient, 0) }
            }
        }
    }

    override fun startTetherTun(includeUsb: Boolean, mtu: Int): ParcelFileDescriptor? {
        synchronized(lock) {
            lastErrorMessage = ""
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                stopTetherLocked()
                lastErrorMessage = "Shizuku tethering requires Android 11+"
                return null
            }
            return try {
                val context = resolveShellContext()
                val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                    ?: error("ConnectivityManager unavailable")
                val tm = context.getSystemService("tethering")
                    ?: error("TetheringManager unavailable")

                val existingPfd = tunPfd
                val existingIface = testInterfaceName
                if (existingPfd != null &&
                    testNetworkBinder != null &&
                    testNetwork != null &&
                    !testNetworkLost &&
                    isTunInterfaceUp(existingIface) &&
                    !isUpstreamLeaked(existingIface, liveUpstreamIface.get())
                ) {
                    registerTetheringEventCallback(tm, cm)
                    registerSoftApCallback(context)
                    setPreferTestNetworks(tm, cm, true)
                    acquireShellKeepAwakeLocks(context)
                    disableSoftApIdleTimeout(context)
                    if (!isWifiHotspotActiveInternal(context, tm)) {
                        startTetheringTypes(context, tm, includeUsb)
                    } else {
                        activeTetheringTypes.add(TETHERING_WIFI)
                        if (includeUsb) {
                            startExtraTetheringTypes(tm)
                        }
                    }
                    return ParcelFileDescriptor.dup(existingPfd.fileDescriptor)
                }

                val hotspotAlreadyUp = isWifiHotspotActiveInternal(context, tm)
                val reuseHotspot = hotspotAlreadyUp
                if (reuseHotspot) {
                    stopTestNetworkOnlyLocked(keepPreferTest = true, context = context)
                } else {
                    stopTetherLocked()
                }
                registerTetheringEventCallback(tm, cm)
                registerSoftApCallback(context)
                setPreferTestNetworks(tm, cm, true)
                val tnm = resolveTestNetworkManager(context)
                testNetworkManager = tnm

                val linkAddr = createLinkAddress(InetAddress.getByName(TEST_TUN_IP), TEST_TUN_PREFIX)
                val testIface = createTestTun(tnm, linkAddr)
                testTunInterface = testIface
                val pfd = extractTunPfd(testIface)
                val ifaceName = extractIfaceName(testIface)
                tunPfd = pfd
                testInterfaceName = ifaceName

                applyInterfaceMtu(ifaceName, mtu.coerceIn(1280, 1500))
                val networkSlot = AtomicReference<Network?>(null)
                val keepalive = registerTestNetworkRequest(cm, networkSlot)
                testNetworkCallback = keepalive

                val binder = Binder()
                testNetworkBinder = binder
                testNetworkLost = false
                setupTestNetwork(tnm, ifaceName, linkAddr, binder)
                val resolvedTestNet = awaitTestNetwork(cm, ifaceName, networkSlot, 6000L)
                    ?: throw IllegalStateException("Test network ($ifaceName) did not become ready")
                testNetwork = resolvedTestNet

                setPreferTestNetworks(tm, cm, true)
                acquireShellKeepAwakeLocks(context)
                disableSoftApIdleTimeout(context)
                if (!reuseHotspot || !isWifiHotspotActiveInternal(context, tm)) {
                    startTetheringTypes(context, tm, includeUsb)
                } else if (!awaitUpstreamInterface(cm, ifaceName, timeoutMs = 2200L)) {
                    startTetheringTypes(context, tm, includeUsb)
                } else {
                    activeTetheringTypes.add(TETHERING_WIFI)
                    if (includeUsb) {
                        startExtraTetheringTypes(tm)
                    }
                }
                tetherReadyAtMs = System.currentTimeMillis()
                ParcelFileDescriptor.dup(pfd.fileDescriptor)
            } catch (error: Throwable) {
                lastErrorMessage = unwrapThrowableMessage(error)
                stopTetherLocked()
                null
            }
        }
    }

    override fun stopTether() {
        synchronized(lock) {
            stopTetherLocked()
        }
    }

    override fun isTetheringActive(): Boolean {
        synchronized(lock) {
            if (testNetworkBinder == null || tunPfd == null || testNetworkLost) return false
            val iface = testInterfaceName
            if (!iface.isNullOrBlank() && !isTunInterfaceUp(iface)) return false
            if (!iface.isNullOrBlank() &&
                tetherReadyAtMs > 0L &&
                System.currentTimeMillis() - tetherReadyAtMs >= 3000L &&
                isUpstreamLeaked(iface, liveUpstreamIface.get())
            ) {
                return false
            }
            return true
        }
    }

    override fun isWifiHotspotActive(): Boolean {
        return runCatching {
            val context = resolveShellContext()
            val tm = context.getSystemService("tethering")
            isWifiHotspotActiveInternal(context, tm)
        }.getOrDefault(false)
    }

    override fun getUpstreamStatusJson(): String {
        synchronized(lock) {
            val expected = testInterfaceName?.trim().orEmpty()
            val lost = testNetworkLost
            var observed = liveUpstreamIface.get()?.trim().orEmpty()
            if (expected.isNotEmpty() && observed.isEmpty()) {
                val dump = readCommandOutput(
                    listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep 'Current upstream interface' | head -n 1"),
                )
                val upstreams = parseDumpsysCurrentUpstreams(dump)
                if (upstreams.isNotEmpty()) {
                    observed = upstreams.first()
                    liveUpstreamIface.set(observed)
                }
            }
            val state = classifyUpstreamState(expected, observed, lost)
            return "{\"expected\":\"${escapeJson(expected)}\"," +
                "\"observed\":\"${escapeJson(observed)}\"," +
                "\"state\":\"${escapeJson(state)}\"}"
        }
    }

    override fun grantWriteSecureSettings(packageName: String?): Boolean {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return false
        val pkg = packageName?.trim().orEmpty()
        if (pkg.isEmpty() || !SAFE_PACKAGE_REGEX.matches(pkg)) return false
        return runCatching {
            val proc = ProcessBuilder(
                "sh",
                "-c",
                "pm grant $pkg android.permission.WRITE_SECURE_SETTINGS 2>&1 && (appops set $pkg GET_USAGE_STATS allow 2>/dev/null || true)",
            ).redirectErrorStream(true).start()
            val finished = proc.waitFor(4000L, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                false
            } else {
                proc.exitValue() == 0
            }
        }.getOrDefault(false)
    }

    override fun applyDeveloperSettings(
        devEnabled: Int,
        adbEnabled: Int,
        adbWifiEnabled: Int,
    ): Boolean {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return false
        val writes = mutableListOf<Pair<String, Int>>()
        if (devEnabled == 0) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && adbWifiEnabled >= 0) {
                writes.add("adb_wifi_enabled" to if (adbWifiEnabled == 0) 0 else 1)
            }
            if (adbEnabled >= 0) {
                writes.add("adb_enabled" to if (adbEnabled == 0) 0 else 1)
            }
            writes.add("development_settings_enabled" to 0)
        } else {
            if (devEnabled > 0) {
                writes.add("development_settings_enabled" to 1)
            }
            if (adbEnabled >= 0) {
                writes.add("adb_enabled" to if (adbEnabled == 0) 0 else 1)
            }
            if (adbWifiEnabled >= 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                writes.add("adb_wifi_enabled" to if (adbWifiEnabled == 0) 0 else 1)
            }
        }
        if (writes.isEmpty()) return false
        val cr = runCatching { resolveShellContext().contentResolver }.getOrNull()
        var anyWritten = false
        for ((key, value) in writes) {
            val wroteDirect = cr != null && runCatching {
                Settings.Global.putInt(cr, key, value)
            }.getOrDefault(false)
            if (wroteDirect) {
                anyWritten = true
            } else {
                val wroteShell = runCatching {
                    val proc = ProcessBuilder(
                        "sh",
                        "-c",
                        "settings put global $key $value >/dev/null 2>&1",
                    ).redirectErrorStream(true).start()
                    val finished = proc.waitFor(2500L, TimeUnit.MILLISECONDS)
                    if (!finished) {
                        proc.destroyForcibly()
                        false
                    } else {
                        proc.exitValue() == 0
                    }
                }.getOrDefault(false)
                if (wroteShell) {
                    anyWritten = true
                }
            }
        }
        return anyWritten
    }

    override fun resetCellularNetwork(airplaneMode: Boolean, holdMs: Int): String {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) {
            return "{\"ok\":false,\"mode\":\"none\",\"downgraded\":false,\"error\":\"privileged_uid_required\"}"
        }
        val delayMs = holdMs.coerceIn(1000, 4000).toLong()
        val ctx = runCatching { resolveShellContext() }.getOrNull()
        val adbEnabled = runCatching {
            val cr = ctx?.contentResolver ?: return@runCatching 0
            Settings.Global.getInt(cr, Settings.Global.ADB_ENABLED, 0)
        }.getOrDefault(0)
        val wifiConnected = runCatching {
            val cm = ctx?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return@runCatching adbEnabled == 0
            @Suppress("DEPRECATION")
            cm.allNetworks.any { network ->
                val caps = cm.getNetworkCapabilities(network) ?: return@any false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            }
        }.getOrDefault(adbEnabled == 0)

        val (strategy, downgraded) = resolveCellularResetStrategy(
            requestedAirplane = airplaneMode,
            uid = uid,
            adbEnabled = adbEnabled,
            wifiConnected = wifiConnected,
        )

        var lastCmdError = ""
        val ok = if (strategy == "airplane") {
            val enabledOk = runShellExit("cmd connectivity airplane-mode enable >/dev/null 2>&1") == 0
            var restoredOk = false
            if (enabledOk) {
                try {
                    Thread.sleep(delayMs)
                } finally {
                    val offExit = runShellExit("cmd connectivity airplane-mode disable >/dev/null 2>&1")
                    restoredOk = if (offExit == 0) {
                        true
                    } else {
                        runCatching { Thread.sleep(300L) }
                        runShellExit("cmd connectivity airplane-mode disable >/dev/null 2>&1") == 0
                    }
                }
            }
            if (!enabledOk || !restoredOk) {
                lastCmdError = "airplane_toggle_failed"
            }
            enabledOk && restoredOk
        } else {
            val offExit = runShellExit("svc data disable >/dev/null 2>&1")
            var restoredOk = false
            try {
                Thread.sleep(delayMs)
            } finally {
                val onExit = runShellExit("svc data enable >/dev/null 2>&1")
                restoredOk = if (onExit == 0) {
                    true
                } else {
                    runCatching { Thread.sleep(300L) }
                    runShellExit("svc data enable >/dev/null 2>&1") == 0
                }
            }
            if (offExit != 0 || !restoredOk) {
                lastCmdError = "svc_data_toggle_failed"
            }
            offExit == 0 && restoredOk
        }

        return "{\"ok\":$ok,\"mode\":\"${escapeJson(strategy)}\",\"downgraded\":$downgraded,\"error\":\"${escapeJson(lastCmdError)}\"}"
    }


    override fun getLastError(): String {
        synchronized(lock) {
            return lastErrorMessage
        }
    }

    override fun getContractVersion(): Int = CONTRACT_VERSION

    override fun attachClient(client: IBinder?) {
        if (client != null) {
            TetherMain.onAttached(client)
        }
    }

    override fun destroyService() {
        runCatching { stopTether() }
        exitProcess(0)
    }

    override fun respawnFromApk(
        apkPath: String?,
        libPath: String?,
        packageName: String?,
        secret: String?,
    ): Boolean {
        runCatching { stopTether() }
        return TetherMain.respawnFromApk(apkPath, libPath, packageName, secret)
    }

    override fun getConnectedClientsJson(): String {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val cbList = callbackClients.get()
        val apList = softApClientsByInstance.values.flatten()
        val semList = if (context != null) readSemWifiApStaList(context) else emptyList()
        val iwList = readIwStationClients()
        val includeWlan0 = isWlan0HostingSoftAp(context)
        val ipNeigh = readCommandOutput(listOf("sh", "-c", "ip -4 neigh show 2>/dev/null"))
        val ip6Neigh = readCommandOutput(listOf("sh", "-c", "ip -6 neigh show 2>/dev/null"))
        val procArp = readTextFileSafe("/proc/net/arp")
        val leases = readTextFileSafe("/data/misc/dhcp/dnsmasq.leases")
            .ifBlank { readTextFileSafe("/data/misc/wifi/dnsmasq.leases") }
        val neighborList = parseNeighborClients(
            ipNeighOutput = ipNeigh,
            procArpOutput = procArp,
            leasesOutput = leases,
            includeWlan0 = includeWlan0,
        )
        val ipv6NeighborList = parseIpv6NeighborClients(
            ip6NeighOutput = ip6Neigh,
            includeWlan0 = includeWlan0,
        )
        val tetheringDumpClients = if (cbList.isNotEmpty() || apList.isNotEmpty() || semList.isNotEmpty()) {
            val nowElapsed = SystemClock.elapsedRealtime()
            val cachedAt = dumpsysClientsCacheAtMs
            if (cachedAt > 0L && nowElapsed - cachedAt < DUMPSYS_CLIENTS_CACHE_MS) {
                dumpsysClientsCache
            } else {
                val rawDump = readCommandOutput(
                    listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep -i 'client:' | head -n 40"),
                )
                parseDumpsysTetheringClients(rawDump).also {
                    dumpsysClientsCache = it
                    dumpsysClientsCacheAtMs = nowElapsed
                }
            }
        } else {
            val rawDump = readCommandOutput(
                listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep -i 'client:' | head -n 40"),
            )
            parseDumpsysTetheringClients(rawDump).also {
                dumpsysClientsCache = it
                dumpsysClientsCacheAtMs = SystemClock.elapsedRealtime()
            }
        }
        val merged = mergeConnectedClients(
            cbList + neighborList + tetheringDumpClients,
            apList + semList + iwList + ipv6NeighborList,
        )
        val enriched = enrichClientsWithMetaCache(merged, knownClientMetaByMac)
        return encodeClientsJson(enriched)
    }

    override fun getClientTrafficStatsJson(): String = getClientTrafficStatsJsonImpl()

    override fun setBlockedClientMacs(macs: Array<String>?): Boolean = setBlockedClientMacsImpl(macs)

    override fun getBlockedClientMacsJson(): String = getBlockedClientMacsJsonImpl()

    override fun isClientBlockingSupported(): Boolean = isClientBlockingSupportedImpl()

    override fun getSoftApConfigJson(): String = getSoftApConfigJsonImpl()

    override fun updateSoftApConfig(ssid: String?, passphrase: String?, hidden: Boolean): Boolean =
        updateSoftApConfigImpl(ssid, passphrase, hidden)

    internal companion object {
        const val CONTRACT_VERSION = com.follow.clash.tether.CONTRACT_VERSION
        const val SHELL_PACKAGE = com.follow.clash.tether.SHELL_PACKAGE
        internal val tetheringCallbackExecutor: Executor
            get() = com.follow.clash.tether.tetheringCallbackExecutor
        const val TEST_TUN_IP = com.follow.clash.tether.TEST_TUN_IP
        const val TEST_TUN_DNS_IP = com.follow.clash.tether.TEST_TUN_DNS_IP
        const val FALLBACK_PUBLIC_DNS_IP = com.follow.clash.tether.FALLBACK_PUBLIC_DNS_IP
        const val TEST_TUN_PREFIX = com.follow.clash.tether.TEST_TUN_PREFIX
        const val TRANSPORT_TEST_FALLBACK = com.follow.clash.tether.TRANSPORT_TEST_FALLBACK
        const val TETHERING_WIFI = com.follow.clash.tether.TETHERING_WIFI
        const val TETHERING_USB = com.follow.clash.tether.TETHERING_USB
        const val TETHERING_ETHERNET = com.follow.clash.tether.TETHERING_ETHERNET

        internal fun resolveCellularResetStrategy(requestedAirplane: Boolean, uid: Int, adbEnabled: Int, wifiConnected: Boolean) =
            com.follow.clash.tether.resolveCellularResetStrategy(requestedAirplane, uid, adbEnabled, wifiConnected)
        fun exemptHiddenApis() = com.follow.clash.tether.exemptHiddenApis()
        fun acquireBaseContextOnMainLooper(): Context? = com.follow.clash.tether.acquireBaseContextOnMainLooper()
        fun unwrapThrowableMessage(error: Throwable): String = com.follow.clash.tether.unwrapThrowableMessage(error)
        fun isDownstreamHotspotInterfaceName(name: String): Boolean = com.follow.clash.tether.isDownstreamHotspotInterfaceName(name)
        internal fun classifyUpstreamState(expectedIface: String?, observedUpstreamIface: String?, tetheringStarted: Boolean = false) =
            com.follow.clash.tether.classifyUpstreamState(expectedIface, observedUpstreamIface, tetheringStarted)
        internal fun isPrivateHotspotIpv4(host: String): Boolean = com.follow.clash.tether.isPrivateHotspotIpv4(host)
        internal fun isWlan0HotspotIpv4(host: String, wifiTetheringStarted: Boolean, apExplicitlyDisabled: Boolean = false) =
            com.follow.clash.tether.isWlan0HotspotIpv4(host, wifiTetheringStarted, apExplicitlyDisabled)
        internal fun isHotspotActiveFromShellOutputs(ipLinkUpOutput: String, dumpsysOutput: String) =
            com.follow.clash.tether.isHotspotActiveFromShellOutputs(ipLinkUpOutput, dumpsysOutput)
        internal fun parseNeighborClients(ipNeighOutput: String, procArpOutput: String, leasesOutput: String = "", includeWlan0: Boolean = false) =
            com.follow.clash.tether.parseNeighborClients(ipNeighOutput, procArpOutput, leasesOutput, includeWlan0)
        internal fun parseIpv6NeighborClients(ip6NeighOutput: String, includeWlan0: Boolean = false) =
            com.follow.clash.tether.parseIpv6NeighborClients(ip6NeighOutput, includeWlan0)
        internal fun parseDumpsysTetheringClients(dumpsysOutput: String) =
            com.follow.clash.tether.parseDumpsysTetheringClients(dumpsysOutput)
        internal fun parseSemWifiApStaList(raw: Any?) = com.follow.clash.tether.parseSemWifiApStaList(raw)
        internal fun enrichClientsWithMetaCache(clients: List<Triple<String, String, String>>, metaCache: MutableMap<String, Pair<String, String>>) =
            com.follow.clash.tether.enrichClientsWithMetaCache(clients, metaCache)
        internal fun mergeConnectedClients(primary: List<Triple<String, String, String>>, secondary: List<Triple<String, String, String>>) =
            com.follow.clash.tether.mergeConnectedClients(primary, secondary)
        internal fun parseDumpsysCurrentUpstreams(dumpsysOutput: String) =
            com.follow.clash.tether.parseDumpsysCurrentUpstreams(dumpsysOutput)
        internal fun isUpstreamLeaked(expectedIface: String?, observedUpstreamIface: String?) =
            com.follow.clash.tether.isUpstreamLeaked(expectedIface, observedUpstreamIface)
        internal fun normalizeMac(raw: String): String? = com.follow.clash.tether.normalizeMac(raw)
        internal fun parseProcNetDevBytes(content: String, ifaceName: String) =
            com.follow.clash.tether.parseProcNetDevBytes(content, ifaceName)
        internal fun parseIwStationDump(output: String) = com.follow.clash.tether.parseIwStationDump(output)
        internal fun formatWifiQrPayload(ssid: String, passphrase: String, hidden: Boolean = false) =
            com.follow.clash.tether.formatWifiQrPayload(ssid, passphrase, hidden)
        internal fun encodeClientsJson(clients: List<Triple<String, String, String>>) =
            com.follow.clash.tether.encodeClientsJson(clients)
    }
}
