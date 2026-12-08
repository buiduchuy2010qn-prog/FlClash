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
    private var injectedContext: Context? = null
    private val lock = Any()
    private val shutdownHook = Thread {
        runCatching { stopTether() }
    }

    @Volatile
    private var cachedShellContext: Context? = null
    @Volatile
    private var adbDaemonMode = false
    @Volatile
    private var parentDeathGeneration = 0L
    private var parentToken: IBinder? = null
    private val parentDeathRecipient = IBinder.DeathRecipient {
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

    private var shellWakeLock: PowerManager.WakeLock? = null
    private var shellWifiLock: WifiManager.WifiLock? = null
    private var savedSoftApTimeoutEnabled: Int? = null
    private var savedSoftApAutoShutdown: Boolean? = null
    private var testNetworkManager: Any? = null
    private var testNetworkBinder: Binder? = null
    private var testNetworkCallback: ConnectivityManager.NetworkCallback? = null
    private var testTunInterface: Any? = null
    private var testNetwork: Network? = null
    @Volatile
    private var testNetworkLost = false
    @Volatile
    private var tetherReadyAtMs: Long = 0L
    private var tunPfd: ParcelFileDescriptor? = null
    private var testInterfaceName: String? = null
    private var activeTetheringTypes: MutableSet<Int> = mutableSetOf()
    private var tetheringEventCallback: Any? = null
    private var softApCallback: Any? = null
    private val liveWifiApState = AtomicInteger(-1)
    private val liveTetheredIfaces = AtomicReference<Set<String>>(emptySet())
    private val liveUpstreamNetwork = AtomicReference<Network?>(null)
    private val liveUpstreamIface = AtomicReference<String?>(null)
    private val callbackClients = AtomicReference<List<Triple<String, String, String>>>(emptyList())
    private val softApClientsByInstance = ConcurrentHashMap<String, List<Triple<String, String, String>>>()
    private val knownClientMetaByMac = ConcurrentHashMap<String, Pair<String, String>>()
    @Volatile
    private var blockedClientMacs: Set<String> = emptySet()
    private val iwStatsLock = Any()
    @Volatile
    private var iwStatsCacheAtMs: Long = 0L
    @Volatile
    private var iwStatsCache: Map<String, Pair<Long, Long>> = emptyMap()
    @Volatile
    private var dumpsysClientsCacheAtMs: Long = 0L
    @Volatile
    private var dumpsysClientsCache: List<Triple<String, String, String>> = emptyList()
    private var lastErrorMessage: String = ""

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

    private fun runShellExit(cmd: String, timeoutMs: Long = 3500L): Int = runCatching {
        val proc = ProcessBuilder("sh", "-c", cmd).redirectErrorStream(true).start()
        if (!proc.waitFor(timeoutMs, TimeUnit.MILLISECONDS)) {
            proc.destroyForcibly()
            -1
        } else {
            proc.exitValue()
        }
    }.getOrDefault(-1)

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

    private fun readSemWifiApStaList(context: Context): List<Triple<String, String, String>> {
        return runCatching {
            val managers = listOfNotNull(
                context.getSystemService("sem_wifi"),
                context.getSystemService(Context.WIFI_SERVICE),
            )
            for (mgr in managers) {
                for (name in listOf(
                    "semGetWifiApStaList",
                    "getWifiApStaList",
                    "getWifiApStaListDetail",
                    "getSoftApConnectedClients",
                    "getWifiApClientList",
                    "semGetWifiApClientList",
                )) {
                    val m = mgr.javaClass.methods.firstOrNull {
                        it.name == name && it.parameterTypes.isEmpty()
                    } ?: continue
                    val raw = runCatching { m.invoke(mgr) }.getOrNull() ?: continue
                    val parsed = parseSemWifiApStaList(raw)
                    if (parsed.isNotEmpty()) return@runCatching parsed
                }
            }
            emptyList()
        }.getOrDefault(emptyList())
    }

    private fun readIwStationStatsCached(): Map<String, Pair<Long, Long>> {
        val nowElapsed = SystemClock.elapsedRealtime()
        synchronized(iwStatsLock) {
            if (iwStatsCacheAtMs > 0L && nowElapsed - iwStatsCacheAtMs < IW_STATS_CACHE_MS) {
                return iwStatsCache
            }
            val mergedPerMac = linkedMapOf<String, Pair<Long, Long>>()
            for (apIface in resolveDownstreamWifiApIfaces()) {
                val dump = readCommandOutput(listOf("sh", "-c", "iw dev '$apIface' station dump 2>/dev/null"))
                for ((mac, stats) in parseIwStationDump(dump)) {
                    val prev = mergedPerMac[mac]
                    mergedPerMac[mac] = if (prev == null) {
                        stats
                    } else {
                        (prev.first + stats.first) to (prev.second + stats.second)
                    }
                }
            }
            iwStatsCache = mergedPerMac
            iwStatsCacheAtMs = nowElapsed
            return mergedPerMac
        }
    }

    private fun readIwStationClients(): List<Triple<String, String, String>> =
        readIwStationStatsCached().keys.map { mac -> Triple("", mac, "") }

    private fun isWlan0HostingSoftAp(context: Context?): Boolean {
        val apActive = context != null && isWifiManagerApActive(context)
        val explicitDisabled = context != null && isWifiManagerApExplicitlyDisabled(context)
        if (!apActive && explicitDisabled) return false
        return runCatching {
            val ni = NetworkInterface.getByName("wlan0") ?: return@runCatching false
            if (!ni.isUp) return@runCatching false
            ni.interfaceAddresses.any { addr ->
                val host = (addr.address as? Inet4Address)?.hostAddress.orEmpty()
                isWlan0HotspotIpv4(
                    host = host,
                    wifiTetheringStarted = TETHERING_WIFI in activeTetheringTypes || apActive,
                    apExplicitlyDisabled = explicitDisabled,
                )
            }
        }.getOrDefault(false)
    }

    override fun getClientTrafficStatsJson(): String {
        val iface = synchronized(lock) { testInterfaceName }
        val (tunUp, tunDown) = if (!iface.isNullOrBlank()) {
            parseProcNetDevBytes(readTextFileSafe("/proc/net/dev"), iface)
        } else {
            0L to 0L
        }
        val mergedPerMac = readIwStationStatsCached()
        val sb = StringBuilder()
        sb.append("{\"tunUpBytes\":").append(tunUp)
        sb.append(",\"tunDownBytes\":").append(tunDown)
        sb.append(",\"perMac\":{")
        var first = true
        for ((mac, stats) in mergedPerMac) {
            if (!first) sb.append(',')
            first = false
            sb.append('"').append(escapeJson(mac)).append("\":{\"up\":")
            sb.append(stats.first)
            sb.append(",\"down\":").append(stats.second).append('}')
        }
        sb.append("}}")
        return sb.toString()
    }

    override fun setBlockedClientMacs(macs: Array<String>?): Boolean {
        val normalized = linkedSetOf<String>()
        if (macs != null) {
            for (raw in macs) {
                normalizeMac(raw)?.let { normalized.add(it) }
            }
        }
        blockedClientMacs = normalized
        val softApOk = runCatching { applySoftApBlockedClients(normalized) }.getOrDefault(false)
        val iptablesOk = if (Process.myUid() == 0) {
            applyIptablesBlockedClients(normalized)
        } else {
            false
        }
        return softApOk || iptablesOk
    }

    override fun getBlockedClientMacsJson(): String {
        val sb = StringBuilder("[")
        blockedClientMacs.forEachIndexed { idx, mac ->
            if (idx > 0) sb.append(',')
            sb.append('"').append(escapeJson(mac)).append('"')
        }
        sb.append(']')
        return sb.toString()
    }

    override fun isClientBlockingSupported(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R || Process.myUid() == 0

    private fun resolveDownstreamWifiApIfaces(): List<String> {
        val names = linkedSetOf<String>()
        for (iface in liveTetheredIfaces.get()) {
            if (isWifiApInterfaceName(iface)) names.add(iface)
        }
        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val ni = ifaces.nextElement()
                val name = ni.name?.trim().orEmpty()
                if (ni.isUp && isWifiApInterfaceName(name)) {
                    names.add(name)
                }
            }
        }
        return names.toList()
    }

    @SuppressLint("PrivateApi")
    private fun resolveSoftApManagers(context: Context): List<Any> = listOfNotNull(
        context.getSystemService(Context.WIFI_SERVICE),
        context.getSystemService("sem_wifi"),
    )

    @SuppressLint("PrivateApi")
    private fun readSoftApConfiguration(context: Context): Tuple3<Any, Any, Class<*>>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        for (mgr in resolveSoftApManagers(context)) {
            val getCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                    it.parameterTypes.isEmpty()
            } ?: continue
            val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
            return Tuple3(mgr, current, current.javaClass)
        }
        return null
    }

    private data class Tuple3<A, B, C>(val first: A, val second: B, val third: C)

    @SuppressLint("PrivateApi")
    override fun getSoftApConfigJson(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return "{\"supported\":false}"
        }
        return runCatching {
            val context = resolveShellContext()
            val tuple = readSoftApConfiguration(context) ?: return@runCatching "{\"supported\":false}"
            val cfg = tuple.second
            val wifiSsidStr = runCatching {
                cfg.javaClass.getMethod("getWifiSsid").invoke(cfg)?.toString()
            }.getOrNull()
            @Suppress("DEPRECATION")
            val legacySsid = runCatching {
                cfg.javaClass.getMethod("getSsid").invoke(cfg) as? String
            }.getOrNull()
            val ssid = (wifiSsidStr ?: legacySsid).orEmpty().trim().removeSurrounding("\"")
            val passphrase = runCatching {
                cfg.javaClass.getMethod("getPassphrase").invoke(cfg) as? String
            }.getOrNull().orEmpty()
            val hidden = runCatching {
                cfg.javaClass.getMethod("isHiddenSsid").invoke(cfg) as? Boolean
            }.getOrNull() ?: false
            val securityType = runCatching {
                cfg.javaClass.getMethod("getSecurityType").invoke(cfg) as? Int
            }.getOrNull() ?: if (passphrase.isEmpty()) 0 else 1
            val qrPayload = formatWifiQrPayload(ssid, passphrase, hidden)
            val sb = StringBuilder()
            sb.append("{\"supported\":true")
            sb.append(",\"ssid\":\"").append(escapeJson(ssid)).append('"')
            sb.append(",\"passphrase\":\"").append(escapeJson(passphrase)).append('"')
            sb.append(",\"hidden\":").append(hidden)
            sb.append(",\"securityType\":").append(securityType)
            sb.append(",\"qrPayload\":\"").append(escapeJson(qrPayload)).append('"')
            sb.append('}')
            sb.toString()
        }.getOrDefault("{\"supported\":false}")
    }

    @SuppressLint("PrivateApi")
    override fun updateSoftApConfig(ssid: String?, passphrase: String?, hidden: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            lastErrorMessage = "Requires Android 11+"
            return false
        }
        val cleanSsid = ssid?.trim().orEmpty()
        val ssidBytes = cleanSsid.toByteArray(Charsets.UTF_8)
        if (cleanSsid.isEmpty() || ssidBytes.size > 32) {
            lastErrorMessage = "Wi-Fi SSID must be 1 to 32 bytes"
            return false
        }
        val cleanPass = passphrase?.trim().orEmpty()
        if (cleanPass.isNotEmpty() && (cleanPass.length < 8 || cleanPass.length > 63)) {
            lastErrorMessage = "Wi-Fi password must be empty or 8 to 63 characters"
            return false
        }
        return runCatching {
            val context = resolveShellContext()
            val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
            for (mgr in resolveSoftApManagers(context)) {
                val getCfg = mgr.javaClass.methods.firstOrNull {
                    (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                        it.parameterTypes.isEmpty()
                } ?: continue
                val setCfg = mgr.javaClass.methods.firstOrNull {
                    (it.name == "setSoftApConfiguration" || it.name == "semSetSoftApConfiguration") &&
                        it.parameterTypes.size == 1
                } ?: continue
                val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                val setWifiSsidOk = runCatching {
                    val wifiSsidClass = Class.forName("android.net.wifi.WifiSsid")
                    val fromBytes = wifiSsidClass.getMethod("fromBytes", ByteArray::class.java)
                    val wifiSsidObj = fromBytes.invoke(null, ssidBytes)
                    builderClass.getMethod("setWifiSsid", wifiSsidClass).invoke(builder, wifiSsidObj)
                    true
                }.getOrDefault(false)
                if (!setWifiSsidOk) {
                    runCatching {
                        builderClass.getMethod("setSsid", String::class.java).invoke(builder, cleanSsid)
                    }
                }
                val secType = if (cleanPass.isEmpty()) 0 else 1
                runCatching {
                    builderClass.getMethod(
                        "setPassphrase",
                        String::class.java,
                        Int::class.javaPrimitiveType,
                    ).invoke(builder, if (cleanPass.isEmpty()) null else cleanPass, secType)
                }
                runCatching {
                    builderClass.getMethod(
                        "setHiddenSsid",
                        Boolean::class.javaPrimitiveType,
                    ).invoke(builder, hidden)
                }
                val updated = builderClass.getMethod("build").invoke(builder)
                val ok = setCfg.invoke(mgr, updated) as? Boolean ?: true
                if (ok) {
                    lastErrorMessage = ""
                    return@runCatching true
                }
            }
            lastErrorMessage = "Failed to update SoftAP configuration"
            false
        }.getOrElse { err ->
            lastErrorMessage = unwrapThrowableMessage(err)
            false
        }
    }

    @SuppressLint("PrivateApi")
    private fun applySoftApBlockedClients(macs: Set<String>): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val context = resolveShellContext()
        val macClass = Class.forName("android.net.MacAddress")
        val fromString = macClass.getMethod("fromString", String::class.java)
        val macObjects = macs.mapNotNull { mac ->
            runCatching { fromString.invoke(null, mac) }.getOrNull()
        }
        val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
        for (mgr in resolveSoftApManagers(context)) {
            val getCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                    it.parameterTypes.isEmpty()
            } ?: continue
            val setCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "setSoftApConfiguration" || it.name == "semSetSoftApConfiguration") &&
                    it.parameterTypes.size == 1
            } ?: continue
            val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
            val applied = runCatching {
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                builderClass.getMethod("setBlockedClientList", List::class.java)
                    .invoke(builder, macObjects)
                val updated = builderClass.getMethod("build").invoke(builder)
                setCfg.invoke(mgr, updated) as? Boolean ?: true
            }.getOrDefault(false)
            if (applied) return true
        }
        return false
    }

    private fun applyIptablesBlockedClients(macs: Set<String>): Boolean {
        val sb = StringBuilder()
        sb.append("iptables -N $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; ")
        sb.append("iptables -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; ")
        sb.append("iptables -C FORWARD -j $IPTABLES_BLOCK_CHAIN 2>/dev/null || iptables -I FORWARD 1 -j $IPTABLES_BLOCK_CHAIN; ")
        for (mac in macs) {
            sb.append("iptables -A $IPTABLES_BLOCK_CHAIN -m mac --mac-source '$mac' -j DROP; ")
        }
        return runCatching {
            val proc = ProcessBuilder("sh", "-c", sb.toString())
                .redirectErrorStream(true)
                .start()
            val finished = proc.waitFor(3000L, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                false
            } else {
                proc.exitValue() == 0
            }
        }.getOrDefault(false)
    }

    private fun readCommandOutput(command: List<String>): String {
        return runCatching {
            val proc = ProcessBuilder(command).redirectErrorStream(false).start()
            val text = proc.inputStream.bufferedReader().use { it.readText() }
            if (!proc.waitFor(1500L, TimeUnit.MILLISECONDS)) {
                proc.destroyForcibly()
            }
            text
        }.getOrDefault("")
    }

    private fun readTextFileSafe(path: String): String {
        return runCatching {
            val file = File(path)
            if (file.exists() && file.canRead()) file.readText() else ""
        }.getOrDefault("")
    }

    internal fun keepAdbPersistentInShell(appPackageName: String? = null) {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) return
        runCatching {
            val cr = resolveShellContext().contentResolver
            Settings.Global.putLong(cr, "adb_allowed_connection_time", 0L)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                runCatching {
                    Settings.Global.putString(cr, "settings_enable_monitor_phantom_procs", "false")
                }
            }
        }
        val commands = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            commands.add("device_config set_sync_disabled_for_tests persistent >/dev/null 2>&1")
            commands.add("device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1")
        }
        commands.add("cmd appops set com.android.shell WAKE_LOCK allow >/dev/null 2>&1")
        val pkg = appPackageName?.trim().orEmpty()
        if (pkg.isNotEmpty() && SAFE_PACKAGE_REGEX.matches(pkg)) {
            commands.add("dumpsys deviceidle whitelist +$pkg >/dev/null 2>&1")
            commands.add("cmd appops set $pkg RUN_IN_BACKGROUND allow >/dev/null 2>&1")
            commands.add("cmd appops set $pkg RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1")
            commands.add("cmd appops set $pkg START_FOREGROUND allow >/dev/null 2>&1")
            commands.add("cmd appops set $pkg WAKE_LOCK allow >/dev/null 2>&1")
            commands.add("cmd activity set-standby-bucket $pkg active >/dev/null 2>&1")
            commands.add("pm grant $pkg android.permission.WRITE_SECURE_SETTINGS >/dev/null 2>&1")
            commands.add("cmd appops set $pkg GET_USAGE_STATS allow >/dev/null 2>&1")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                commands.add("pm grant $pkg android.permission.POST_NOTIFICATIONS >/dev/null 2>&1")
            }
            commands.add("pm grant $pkg android.permission.ACCESS_FINE_LOCATION >/dev/null 2>&1")
            commands.add("pm grant $pkg android.permission.ACCESS_COARSE_LOCATION >/dev/null 2>&1")
        }
        if (commands.isEmpty()) return
        val script = commands.joinToString("; ")
        val worker = Thread {
            runCatching {
                val proc = ProcessBuilder("sh", "-c", script)
                    .redirectErrorStream(true)
                    .start()
                if (!proc.waitFor(4000L, TimeUnit.MILLISECONDS)) {
                    proc.destroyForcibly()
                }
            }
        }
        worker.isDaemon = true
        worker.start()
    }

    internal fun setAdbDaemonMode(enabled: Boolean) {
        adbDaemonMode = enabled
    }

    internal fun shellContextForBroadcast(): Context = resolveShellContext()

    private fun isTunInterfaceUp(ifaceName: String?): Boolean {
        val name = ifaceName?.trim().orEmpty()
        if (name.isEmpty()) return false
        val sysUp = runCatching {
            val ni = NetworkInterface.getByName(name)
            ni != null && ni.isUp
        }.getOrDefault(false)
        if (sysUp) return true
        val linkOut = readCommandOutput(listOf("sh", "-c", "ip -o link show dev '$name' up 2>/dev/null"))
        return linkOut.contains("$name:", ignoreCase = false)
    }

    private fun isUsbOrEthInterfaceName(name: String): Boolean {
        val lower = name.trim().lowercase(Locale.ROOT)
        return lower.startsWith("rndis") ||
            lower.startsWith("ncm") ||
            lower.startsWith("usb") ||
            lower == "eth1" ||
            lower == "eth2" ||
            lower.startsWith("enx")
    }

    private fun isWifiHotspotActiveInternal(context: Context, tm: Any?): Boolean {
        val apState = readWifiManagerApState(context)
        if (apState == 12 || apState == 13) return true
        if (apState == 10 || apState == 11) {
            if (TETHERING_USB in activeTetheringTypes || TETHERING_ETHERNET in activeTetheringTypes) {
                if (liveTetheredIfaces.get().any { isUsbOrEthInterfaceName(it) }) return true
                if (hasTetheredIfaces(tm)) return true
            }
            return false
        }
        val reported = liveTetheredIfaces.get()
        if (reported.any { isDownstreamHotspotInterfaceName(it) || it.startsWith("wlan", true) }) {
            return true
        }
        if (hasTetheredIfaces(tm)) return true
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE)
        if (hasTetheredIfaces(cm)) return true
        if (hasDownstreamNetworkInterface(allowWlan0GenericPrivate = true)) return true
        val ipLinkUp = readCommandOutput(listOf("sh", "-c", "ip -o link show up 2>/dev/null"))
        return isHotspotActiveFromShellOutputs(ipLinkUp, "")
    }

    @SuppressLint("PrivateApi")
    private fun registerSoftApCallback(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || softApCallback != null) return
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
            val cbClass = Class.forName("android.net.wifi.WifiManager\$SoftApCallback")
            val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
                when (method.name) {
                    "onStateChanged" -> {
                        val st = args?.firstOrNull() as? Int
                        if (st != null) {
                            liveWifiApState.set(st)
                            if (st == 10 || st == 11) {
                                softApClientsByInstance.clear()
                            }
                        }
                        null
                    }
                    "onConnectedClientsChanged" -> {
                        val rawList = (args?.lastOrNull() as? Iterable<*>)
                            ?: (args?.firstOrNull { it is Iterable<*> } as? Iterable<*>)
                        val list = mutableListOf<Triple<String, String, String>>()
                        if (rawList != null) {
                            for (client in rawList) {
                                if (client == null) continue
                                val rawMac = runCatching {
                                    client.javaClass.getMethod("getMacAddress").invoke(client)?.toString()
                                }.getOrNull().orEmpty()
                                val mac = normalizeMac(rawMac) ?: continue
                                list.add(Triple("", mac, ""))
                            }
                        }
                        if (args != null && args.size >= 2) {
                            val info = args[0]
                            val instanceKey = runCatching {
                                info?.javaClass?.getMethod("getApInstanceIdentifier")?.invoke(info)?.toString()
                            }.getOrNull()?.takeIf { it.isNotBlank() }
                                ?: info?.toString()?.takeIf { it.isNotBlank() }
                                ?: "default"
                            softApClientsByInstance[instanceKey] = list
                        } else {
                            softApClientsByInstance.clear()
                            softApClientsByInstance["default"] = list
                        }
                        null
                    }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.firstOrNull()
                    "toString" -> "SoftApCallback"
                    else -> null
                }
            }
            val reg = wm.javaClass.methods.firstOrNull {
                it.name == "registerSoftApCallback" &&
                    it.parameterTypes.size == 2 &&
                    Executor::class.java.isAssignableFrom(it.parameterTypes[0])
            } ?: return
            reg.isAccessible = true
            reg.invoke(wm, tetheringCallbackExecutor, proxy)
            softApCallback = proxy
        }
    }

    private fun unregisterSoftApCallback(context: Context?) {
        val cb = softApCallback ?: run {
            liveWifiApState.set(-1)
            softApClientsByInstance.clear()
            knownClientMetaByMac.clear()
            return
        }
        softApCallback = null
        liveWifiApState.set(-1)
        softApClientsByInstance.clear()
        knownClientMetaByMac.clear()
        if (context == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
            val unreg = wm.javaClass.methods.firstOrNull {
                it.name == "unregisterSoftApCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(wm, cb)
        }
    }

    private fun registerTetheringEventCallback(tm: Any, cm: ConnectivityManager? = null) {
        if (tetheringEventCallback != null) return
        runCatching {
            val cbClass = Class.forName("android.net.TetheringManager\$TetheringEventCallback")
            val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
                when (method.name) {
                    "onTetheredInterfacesChanged" -> {
                        val raw = args?.firstOrNull()
                        val names = when (raw) {
                            is Collection<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                            is Array<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                            else -> emptySet()
                        }
                        liveTetheredIfaces.set(names)
                        null
                    }
                    "onUpstreamChanged" -> {
                        val net = args?.firstOrNull() as? Network
                        liveUpstreamNetwork.set(net)
                        val upstreamIface = net?.let { n ->
                            runCatching { cm?.getLinkProperties(n)?.interfaceName }.getOrNull()
                        }
                        liveUpstreamIface.set(upstreamIface)
                        null
                    }
                    "onClientsChanged" -> {
                        val raw = args?.firstOrNull()
                        callbackClients.set(extractCallbackClients(raw))
                        null
                    }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.firstOrNull()
                    "toString" -> "TetheringEventCallback"
                    else -> null
                }
            }
            val reg = tm.javaClass.methods.firstOrNull {
                it.name == "registerTetheringEventCallback" && it.parameterTypes.size == 2
            } ?: return
            reg.isAccessible = true
            reg.invoke(tm, Executor { it.run() }, proxy)
            tetheringEventCallback = proxy
        }
    }

    private fun extractCallbackClients(raw: Any?): List<Triple<String, String, String>> {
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
                    if (ipStr.isNotEmpty()) {
                        if (inet is Inet4Address || bestIp.isEmpty()) {
                            bestIp = ipStr
                        }
                    }
                }
            }
            if (bestIp.isNotEmpty() || mac.isNotEmpty()) {
                out.add(Triple(bestIp, mac, bestHostname))
            }
        }
        return out
    }

    private fun unregisterTetheringEventCallback(tm: Any?) {
        val cb = tetheringEventCallback ?: return
        tetheringEventCallback = null
        liveTetheredIfaces.set(emptySet())
        liveUpstreamNetwork.set(null)
        liveUpstreamIface.set(null)
        callbackClients.set(emptyList())
        if (tm == null) return
        runCatching {
            val unreg = tm.javaClass.methods.firstOrNull {
                it.name == "unregisterTetheringEventCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(tm, cb)
        }
    }

    private fun hasTetheredIfaces(manager: Any?): Boolean {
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

    private fun readWifiManagerApState(context: Context): Int {
        return runCatching {
            val managers = listOfNotNull(
                context.getSystemService("sem_wifi"),
                context.getSystemService(Context.WIFI_SERVICE),
            )
            var disabledState = -1
            for (mgr in managers) {
                for (methodName in listOf("semGetWifiApState", "getWifiApState")) {
                    val stateMethod = mgr.javaClass.methods.firstOrNull {
                        it.name == methodName && it.parameterTypes.isEmpty()
                    }
                    if (stateMethod != null) {
                        val state = runCatching { stateMethod.invoke(mgr) as? Int }.getOrNull()
                        if (state == 12 || state == 13) return@runCatching state
                        if ((state == 10 || state == 11) && disabledState == -1) {
                            disabledState = state
                        }
                    }
                }
                val enabledMethod = mgr.javaClass.methods.firstOrNull {
                    it.name == "isWifiApEnabled" && it.parameterTypes.isEmpty()
                }
                if ((enabledMethod?.invoke(mgr) as? Boolean) == true) return@runCatching 13
            }
            if (disabledState >= 10) return@runCatching disabledState
            val cbState = liveWifiApState.get()
            if (cbState >= 10) cbState else -1
        }.getOrDefault(-1)
    }

    private fun isWifiManagerApActive(context: Context): Boolean {
        val st = readWifiManagerApState(context)
        return st == 12 || st == 13
    }

    private fun isWifiManagerApExplicitlyDisabled(context: Context): Boolean {
        val st = readWifiManagerApState(context)
        return st == 10 || st == 11
    }

    private fun hasDownstreamNetworkInterface(allowWlan0GenericPrivate: Boolean = true): Boolean {
        return runCatching {
            val wifiTetheringStarted = TETHERING_WIFI in activeTetheringTypes
            val interfaces = NetworkInterface.getNetworkInterfaces() ?: return false
            while (interfaces.hasMoreElements()) {
                val ni = interfaces.nextElement()
                if (!ni.isUp || ni.isLoopback) continue
                val name = ni.name ?: continue
                if (isDownstreamHotspotInterfaceName(name)) return true
                if (name.equals("wlan0", ignoreCase = true)) {
                    val hasHotspotIp = ni.interfaceAddresses.any { addr ->
                        val host = (addr.address as? Inet4Address)?.hostAddress.orEmpty()
                        isWlan0HotspotIpv4(
                            host = host,
                            wifiTetheringStarted = wifiTetheringStarted,
                            apExplicitlyDisabled = !allowWlan0GenericPrivate,
                        )
                    }
                    if (hasHotspotIp) return true
                }
            }
            false
        }.getOrDefault(false)
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    private fun resolveShellContext(): Context {
        cachedShellContext?.let { return it }
        val base = resolveBaseSystemContext()
        val uid = Process.myUid()
        val targetPkg = when (uid) {
            2000 -> SHELL_PACKAGE
            1000 -> "android"
            0 -> runCatching {
                base.packageManager?.getPackagesForUid(0)?.firstOrNull()
            }.getOrNull()?.takeIf { it.isNotEmpty() } ?: "root"
            else -> runCatching {
                base.packageManager?.getPackagesForUid(uid)?.firstOrNull()
            }.getOrNull()?.takeIf { it.isNotEmpty() } ?: SHELL_PACKAGE
        }
        val pkgCtx = runCatching {
            base.createPackageContext(targetPkg, Context.CONTEXT_IGNORE_SECURITY)
        }.getOrDefault(base)

        var impl: Context = pkgCtx
        while (impl is ContextWrapper) {
            impl = impl.baseContext ?: break
        }
        patchContextIdentity(impl, uid, targetPkg)
        val wrapped = ShellContextWrapper(impl, targetPkg)
        cachedShellContext = wrapped
        return wrapped
    }

    private fun resolveBaseSystemContext(): Context {
        injectedContext?.let { return it }
        acquireBaseContextOnMainLooper()?.let { return it }
        error("Unable to acquire Android Context in shell process")
    }

    @SuppressLint("PrivateApi", "NewApi")
    private fun patchContextIdentity(impl: Context, uid: Int, targetPkg: String) {
        findDeclaredField(impl.javaClass, "mOpPackageName")?.let { field ->
            runCatching { field.set(impl, targetPkg) }
        }
        findDeclaredField(impl.javaClass, "mBasePackageName")?.let { field ->
            runCatching { field.set(impl, targetPkg) }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            findDeclaredField(impl.javaClass, "mAttributionSource")?.let { field ->
                val existing = runCatching { field.get(impl) }.getOrNull()
                val updated = runCatching {
                    AttributionSource.Builder(uid)
                        .setPid(Process.myPid())
                        .setPackageName(targetPkg)
                        .build()
                }.getOrElse {
                    if (existing == null) null else runCatching {
                        existing.javaClass.getMethod("withPackageName", String::class.java)
                            .invoke(existing, targetPkg)
                    }.getOrNull()
                }
                if (updated != null) {
                    runCatching { field.set(impl, updated) }
                }
            }
        }
    }

    private fun findDeclaredField(clazz: Class<*>, name: String): Field? {
        var cur: Class<*>? = clazz
        while (cur != null) {
            val field = runCatching { cur.getDeclaredField(name) }.getOrNull()
            if (field != null) {
                field.isAccessible = true
                return field
            }
            cur = cur.superclass
        }
        return null
    }

    private class ShellContextWrapper(
        private val impl: Context,
        private val targetPkg: String,
    ) : ContextWrapper(impl) {
        override fun getOpPackageName(): String = targetPkg
        override fun getPackageName(): String = targetPkg
        override fun getSystemService(name: String): Any? = impl.getSystemService(name)

        @SuppressLint("NewApi")
        override fun getAttributionSource(): AttributionSource {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                impl.attributionSource
            } else {
                super.getAttributionSource()
            }
        }
    }

    @SuppressLint("WrongConstant", "PrivateApi")
    private fun resolveTestNetworkManager(context: Context): Any {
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

    private fun createTestTun(tnm: Any, linkAddr: LinkAddress): Any {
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

    private fun extractTunPfd(testIface: Any): ParcelFileDescriptor {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getFileDescriptor" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getFileDescriptor not found")
        method.isAccessible = true
        return method.invoke(testIface) as? ParcelFileDescriptor
            ?: error("TestNetworkInterface returned null file descriptor")
    }

    private fun extractIfaceName(testIface: Any): String {
        val method = testIface.javaClass.methods.firstOrNull {
            it.name == "getInterfaceName" && it.parameterTypes.isEmpty()
        } ?: error("TestNetworkInterface.getInterfaceName not found")
        method.isAccessible = true
        return method.invoke(testIface) as? String ?: "test0"
    }

    private fun applyInterfaceMtu(ifaceName: String, mtu: Int) {
        runCatching {
            val proc = ProcessBuilder("ip", "link", "set", "dev", ifaceName, "mtu", mtu.toString())
                .redirectErrorStream(true)
                .start()
            proc.waitFor(1500, TimeUnit.MILLISECONDS)
        }
    }

    private fun registerTestNetworkRequest(
        cm: ConnectivityManager,
        networkSlot: AtomicReference<Network?>,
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
        }.getOrDefault(TRANSPORT_TEST_FALLBACK)
        builder.addTransportType(transportTest)
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                networkSlot.compareAndSet(null, network)
            }

            override fun onLost(network: Network) {
                if (network == testNetwork) {
                    testNetworkLost = true
                }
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
    private fun awaitTestNetwork(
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
        val net = found ?: networkSlot.get() ?: return null
        val validatedDeadline = minOf(deadline, System.currentTimeMillis() + 1200L)
        while (System.currentTimeMillis() < validatedDeadline) {
            val validated = runCatching {
                cm.getNetworkCapabilities(net)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
            }.getOrDefault(false)
            if (validated) break
            runCatching { Thread.sleep(80) }
        }
        return net
    }

    private fun awaitUpstreamInterface(
        cm: ConnectivityManager,
        expectedIface: String,
        timeoutMs: Long,
    ): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (System.currentTimeMillis() < deadline) {
            val liveIface = liveUpstreamIface.get()
                ?: liveUpstreamNetwork.get()?.let { net ->
                    runCatching { cm.getLinkProperties(net)?.interfaceName }.getOrNull()
                }
            if (liveIface.equals(expectedIface, ignoreCase = true)) {
                liveUpstreamIface.set(expectedIface)
                return true
            }
            val dump = readCommandOutput(
                listOf("sh", "-c", "dumpsys tethering 2>/dev/null | grep 'Current upstream interface' | head -n 1"),
            )
            val upstreams = parseDumpsysCurrentUpstreams(dump)
            if (upstreams.any { it.equals(expectedIface, ignoreCase = true) }) {
                liveUpstreamIface.set(expectedIface)
                return true
            }
            runCatching { Thread.sleep(200) }
        }
        return false
    }

    private fun setupTestNetwork(
        tnm: Any,
        ifaceName: String,
        linkAddr: LinkAddress,
        binder: Binder,
    ) {
        val lp = LinkProperties().apply {
            interfaceName = ifaceName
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
                    InetAddress.getByName(TEST_TUN_DNS_IP),
                    InetAddress.getByName(FALLBACK_PUBLIC_DNS_IP),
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

    private fun createLinkAddress(address: InetAddress, prefixLen: Int): LinkAddress {
        val ctor = LinkAddress::class.java.getDeclaredConstructor(
            InetAddress::class.java,
            Int::class.javaPrimitiveType,
        )
        ctor.isAccessible = true
        return ctor.newInstance(address, prefixLen)
    }

    private fun setPreferTestNetworks(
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
            tmMethod.isAccessible = true
            tmMethod.invoke(tm, prefer)
            return
        }
        val cmMethod = cm.javaClass.methods.firstOrNull {
            it.name == "setPreferTestNetworks" &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Boolean::class.javaPrimitiveType
        }
        if (cmMethod != null) {
            cmMethod.isAccessible = true
            cmMethod.invoke(cm, prefer)
            return
        }
        if (prefer) {
            error("setPreferTestNetworks API unavailable on this ROM")
        }
    }

    private fun startTetheringTypes(
        context: Context,
        tm: Any,
        includeUsb: Boolean,
    ) {
        if (isWifiHotspotActiveInternal(context, tm)) {
            stopTetheringType(tm, TETHERING_WIFI)
            if (includeUsb) stopTetheringType(tm, TETHERING_USB)
            val deadline = System.currentTimeMillis() + 2000L
            while (System.currentTimeMillis() < deadline && isWifiHotspotActiveInternal(context, tm)) {
                runCatching { Thread.sleep(150L) }
            }
        }

        val callbackExecutor = tetheringCallbackExecutor
        val exemptErr = invokeStartTethering(tm, TETHERING_WIFI, callbackExecutor, exemptEntitlement = true)
        if (exemptErr == null) {
            activeTetheringTypes.add(TETHERING_WIFI)
        } else {
            val plainErr = invokeStartTethering(tm, TETHERING_WIFI, callbackExecutor, exemptEntitlement = false)
            if (plainErr == null) {
                activeTetheringTypes.add(TETHERING_WIFI)
            } else {
                val wifiErr = startWifiHotspotFallback(context)
                if (wifiErr != null) {
                    error("Failed to start Wi-Fi hotspot: exempt[$exemptErr]; plain[$plainErr]; wifi[$wifiErr]")
                }
                activeTetheringTypes.add(TETHERING_WIFI)
            }
        }
        if (includeUsb) {
            val usbOk = invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = true) == null ||
                invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = false) == null
            if (usbOk) {
                activeTetheringTypes.add(TETHERING_USB)
            }
            val ethOk = invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = true) == null ||
                invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = false) == null
            if (ethOk) {
                activeTetheringTypes.add(TETHERING_ETHERNET)
            }
        }
    }

    private fun invokeStartTethering(
        tm: Any,
        type: Int,
        executor: Executor,
        exemptEntitlement: Boolean,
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
            latch.await(5000, TimeUnit.MILLISECONDS)
            failureReason
        } catch (error: Throwable) {
            unwrapThrowableMessage(error)
        }
    }

    private fun startWifiHotspotFallback(context: Context): String? {
        val semOk = runCatching {
            val semWifi = context.getSystemService("sem_wifi") ?: return@runCatching false
            val semSet = semWifi.javaClass.methods.firstOrNull {
                it.name == "semSetWifiApEnabled" &&
                    it.parameterTypes.size == 2 &&
                    it.parameterTypes[1] == Boolean::class.javaPrimitiveType
            } ?: return@runCatching false
            semSet.isAccessible = true
            if ((semSet.invoke(semWifi, null, true) as? Boolean) != true) return@runCatching false
            val deadline = System.currentTimeMillis() + 2500L
            while (System.currentTimeMillis() < deadline && !isWifiHotspotActiveInternal(context, null)) {
                runCatching { Thread.sleep(150L) }
            }
            isWifiHotspotActiveInternal(context, null)
        }.getOrDefault(false)
        if (semOk) return null

        val legacyCmOk = runCatching {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) ?: return@runCatching false
            val cbClass = Class.forName("android.net.ConnectivityManager\$OnStartTetheringCallback")
            val startMethod = cm.javaClass.methods.firstOrNull {
                it.name == "startTethering" &&
                    it.parameterTypes.size >= 3 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType &&
                    it.parameterTypes[1] == Boolean::class.javaPrimitiveType &&
                    cbClass.isAssignableFrom(it.parameterTypes[2])
            } ?: return@runCatching false
            val cb = if (cbClass.isInterface) {
                Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { _, _, _ -> null }
            } else {
                null
            }
            startMethod.isAccessible = true
            if (startMethod.parameterTypes.size == 3) {
                startMethod.invoke(cm, TETHERING_WIFI, false, cb)
            } else {
                startMethod.invoke(cm, TETHERING_WIFI, false, cb, Handler(Looper.getMainLooper()))
            }
            val deadline = System.currentTimeMillis() + 2500L
            while (System.currentTimeMillis() < deadline && !isWifiHotspotActiveInternal(context, null)) {
                runCatching { Thread.sleep(150L) }
            }
            isWifiHotspotActiveInternal(context, null)
        }.getOrDefault(false)
        if (legacyCmOk) return null

        val wifiErr = try {
            val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                ?: return startWifiHotspotViaCmd("wifi service unavailable")
            val method = wifiManager.javaClass.methods.firstOrNull {
                it.name == "startTetheredHotspot" && it.parameterTypes.size == 1
            }
            if (method != null) {
                method.isAccessible = true
                if ((method.invoke(wifiManager, null) as? Boolean) == true) return null
                "startTetheredHotspot returned false"
            } else {
                "startTetheredHotspot unavailable"
            }
        } catch (error: Throwable) {
            unwrapThrowableMessage(error)
        }
        return startWifiHotspotViaCmd(wifiErr)
    }

    private fun startWifiHotspotViaCmd(priorError: String): String? {
        val cmdOk = runCatching {
            val proc = ProcessBuilder("cmd", "connectivity", "start-tethering", "wifi")
                .redirectErrorStream(true)
                .start()
            val finished = proc.waitFor(4000L, TimeUnit.MILLISECONDS)
            if (!finished) {
                proc.destroyForcibly()
                false
            } else {
                proc.exitValue() == 0
            }
        }.getOrDefault(false)
        return if (cmdOk) null else priorError
    }

    private fun stopTetheringType(tm: Any, type: Int) {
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

    private fun startExtraTetheringTypes(tm: Any) {
        val callbackExecutor = tetheringCallbackExecutor
        if (TETHERING_USB !in activeTetheringTypes) {
            val usbOk = invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = true) == null ||
                invokeStartTethering(tm, TETHERING_USB, callbackExecutor, exemptEntitlement = false) == null
            if (usbOk) activeTetheringTypes.add(TETHERING_USB)
        }
        if (TETHERING_ETHERNET !in activeTetheringTypes) {
            val ethOk = invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = true) == null ||
                invokeStartTethering(tm, TETHERING_ETHERNET, callbackExecutor, exemptEntitlement = false) == null
            if (ethOk) activeTetheringTypes.add(TETHERING_ETHERNET)
        }
    }

    @Suppress("DEPRECATION")
    private fun acquireShellKeepAwakeLocks(context: Context) {
        runCatching {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (shellWakeLock == null && pm != null) {
                shellWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "com.android.shell:FlClashTether").apply {
                    setReferenceCounted(false)
                }
            }
            if (shellWakeLock?.isHeld == false) {
                shellWakeLock?.acquire()
            }
        }
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (shellWifiLock == null && wm != null) {
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                shellWifiLock = wm.createWifiLock(mode, "com.android.shell:FlClashTetherWifi").apply {
                    setReferenceCounted(false)
                }
            }
            if (shellWifiLock?.isHeld == false) {
                shellWifiLock?.acquire()
            }
        }
    }

    private fun releaseShellKeepAwakeLocks() {
        runCatching {
            if (shellWakeLock?.isHeld == true) {
                shellWakeLock?.release()
            }
        }
        shellWakeLock = null
        runCatching {
            if (shellWifiLock?.isHeld == true) {
                shellWifiLock?.release()
            }
        }
        shellWifiLock = null
    }

    private fun disableSoftApIdleTimeout(context: Context) {
        runCatching {
            val cr = context.contentResolver
            if (savedSoftApTimeoutEnabled == null) {
                val existing = Settings.Global.getInt(cr, SOFT_AP_TIMEOUT_ENABLED_KEY, -1)
                if (existing >= 0) {
                    savedSoftApTimeoutEnabled = existing
                }
            }
            Settings.Global.putInt(cr, SOFT_AP_TIMEOUT_ENABLED_KEY, 0)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            runCatching {
                val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return@runCatching
                val getCfg = wm.javaClass.methods.firstOrNull {
                    it.name == "getSoftApConfiguration" && it.parameterTypes.isEmpty()
                } ?: return@runCatching
                val setCfg = wm.javaClass.methods.firstOrNull {
                    it.name == "setSoftApConfiguration" && it.parameterTypes.size == 1
                } ?: return@runCatching
                val current = getCfg.invoke(wm) ?: return@runCatching
                val isAutoMethod = current.javaClass.methods.firstOrNull {
                    it.name == "isAutoShutdownEnabled" && it.parameterTypes.isEmpty()
                } ?: return@runCatching
                val currentAuto = isAutoMethod.invoke(current) as? Boolean ?: return@runCatching
                if (currentAuto) {
                    if (savedSoftApAutoShutdown == null) {
                        savedSoftApAutoShutdown = true
                    }
                    val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
                    val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                    builderClass.getMethod("setAutoShutdownEnabled", Boolean::class.javaPrimitiveType)
                        .invoke(builder, false)
                    val updated = builderClass.getMethod("build").invoke(builder)
                    setCfg.invoke(wm, updated)
                }
            }
        }
    }

    private fun restoreSoftApIdleTimeout(context: Context?) {
        val prev = savedSoftApTimeoutEnabled
        savedSoftApTimeoutEnabled = null
        if (prev != null && context != null) {
            runCatching {
                Settings.Global.putInt(context.contentResolver, SOFT_AP_TIMEOUT_ENABLED_KEY, prev)
            }
        }
        val prevAutoShutdown = savedSoftApAutoShutdown
        savedSoftApAutoShutdown = null
        if (prevAutoShutdown == true && context != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            runCatching {
                val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return@runCatching
                val getCfg = wm.javaClass.methods.firstOrNull {
                    it.name == "getSoftApConfiguration" && it.parameterTypes.isEmpty()
                } ?: return@runCatching
                val setCfg = wm.javaClass.methods.firstOrNull {
                    it.name == "setSoftApConfiguration" && it.parameterTypes.size == 1
                } ?: return@runCatching
                val current = getCfg.invoke(wm) ?: return@runCatching
                val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                builderClass.getMethod("setAutoShutdownEnabled", Boolean::class.javaPrimitiveType)
                    .invoke(builder, true)
                val updated = builderClass.getMethod("build").invoke(builder)
                setCfg.invoke(wm, updated)
            }
        }
    }

    private fun stopTestNetworkOnlyLocked(keepPreferTest: Boolean, context: Context?) {
        val tm = context?.getSystemService("tethering")
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (!keepPreferTest && tm != null && cm != null) {
            runCatching { setPreferTestNetworks(tm, cm, false) }
        }

        testNetworkCallback?.let { cb ->
            runCatching { cm?.unregisterNetworkCallback(cb) }
        }
        testNetworkCallback = null

        (testTunInterface as? AutoCloseable)?.let { closeable ->
            runCatching { closeable.close() }
        }
        testTunInterface = null

        val ifaceName = testInterfaceName
        val tnm = testNetworkManager
        val net = testNetwork
        val binder = testNetworkBinder
        if (tnm != null) {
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
        testNetwork = null
        testNetworkLost = false
        tetherReadyAtMs = 0L
        liveUpstreamNetwork.set(null)
        liveUpstreamIface.set(null)
        testNetworkBinder = null
        testNetworkManager = null
        testInterfaceName = null

        tunPfd?.let { pfd ->
            runCatching { pfd.close() }
        }
        tunPfd = null
        if (ifaceName != null) {
            runCatching {
                ProcessBuilder("ip", "link", "delete", ifaceName).start().waitFor(500, TimeUnit.MILLISECONDS)
            }
        }
    }

    private fun stopTetherLocked() {
        val context = runCatching { resolveShellContext() }.getOrNull()
        val tm = context?.getSystemService("tethering")
        unregisterSoftApCallback(context)
        unregisterTetheringEventCallback(tm)

        val typesToStop = (activeTetheringTypes + TETHERING_WIFI).distinct()
        if (tm != null) {
            for (type in typesToStop) {
                stopTetheringType(tm, type)
            }
        }
        if (context != null) {
            runCatching {
                val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                wifiManager?.javaClass?.methods?.firstOrNull {
                    it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
                }?.invoke(wifiManager)
            }
            runCatching {
                val semWifi = context.getSystemService("sem_wifi")
                if (semWifi != null) {
                    semWifi.javaClass.methods.firstOrNull {
                        it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
                    }?.invoke(semWifi)
                    semWifi.javaClass.methods.firstOrNull {
                        it.name == "semSetWifiApEnabled" && it.parameterTypes.size == 2 &&
                            it.parameterTypes[1] == Boolean::class.javaPrimitiveType
                    }?.invoke(semWifi, null, false)
                }
            }
        }
        activeTetheringTypes.clear()

        stopTestNetworkOnlyLocked(keepPreferTest = false, context = context)
        if (blockedClientMacs.isNotEmpty()) {
            runCatching { applySoftApBlockedClients(emptySet()) }
            blockedClientMacs = emptySet()
        }
        if (Process.myUid() == 0) {
            runCatching {
                ProcessBuilder("sh", "-c", "iptables -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true")
                    .start()
                    .waitFor(1000L, TimeUnit.MILLISECONDS)
            }
        }
        restoreSoftApIdleTimeout(context)
        releaseShellKeepAwakeLocks()
    }

    internal companion object {
        const val CONTRACT_VERSION = 14

        internal fun resolveCellularResetStrategy(
            requestedAirplane: Boolean,
            uid: Int,
            adbEnabled: Int,
            wifiConnected: Boolean,
        ): Pair<String, Boolean> {
            if (!requestedAirplane) {
                return "cellular_data" to false
            }
            if (uid == 0 || adbEnabled == 1 || !wifiConnected) {
                return "airplane" to false
            }
            // Under Wireless ADB only (adb_enabled == 0 while Wi-Fi is up), turning Airplane Mode on
            // drops Wi-Fi, stops adbd, and kills this helper's cgroup before restoring connectivity.
            return "cellular_data" to true
        }
        const val SHELL_PACKAGE = "com.android.shell"
        private val tetheringCallbackPool: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
            Thread(runnable, "flclash-tether-cb").apply { isDaemon = true }
        }
        internal val tetheringCallbackExecutor: Executor = Executor { command ->
            runCatching { tetheringCallbackPool.execute(command) }
        }
        const val TEST_TUN_IP = "10.129.0.1"
        const val TEST_TUN_DNS_IP = "10.129.0.2"
        const val FALLBACK_PUBLIC_DNS_IP = "1.1.1.1"
        const val TEST_TUN_PREFIX = 24
        const val TRANSPORT_TEST_FALLBACK = 7
        const val TETHERING_WIFI = 0
        const val TETHERING_USB = 1
        const val TETHERING_ETHERNET = 5
        private const val IPTABLES_BLOCK_CHAIN = "FLCLASH_CLIENT_BLOCK"
        private const val PARENT_DEATH_GRACE_MS = 30_000L
        private const val IW_STATS_CACHE_MS = 1_500L
        private const val DUMPSYS_CLIENTS_CACHE_MS = 10_000L
        private const val SOFT_AP_TIMEOUT_ENABLED_KEY = "soft_ap_timeout_enabled"
        private val SAFE_PACKAGE_REGEX = Regex("^[a-zA-Z0-9._]+$")

        @SuppressLint("PrivateApi")
        fun exemptHiddenApis() {
            runCatching {
                val vm = Class.forName("dalvik.system.VMRuntime")
                val rt = vm.getMethod("getRuntime").invoke(null)
                vm.getMethod("setHiddenApiExemptions", Array<String>::class.java)
                    .invoke(rt, arrayOf("L"))
            }
        }

        @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
        fun acquireBaseContextOnMainLooper(): Context? {
            exemptHiddenApis()
            val mainLooper = Looper.getMainLooper()
            if (mainLooper == null) {
                runCatching { Looper.prepareMainLooper() }
                return acquireBaseContextCurrentThread()
            }
            if (Looper.myLooper() === mainLooper) {
                return acquireBaseContextCurrentThread()
            }
            val slot = AtomicReference<Context?>(null)
            val latch = CountDownLatch(1)
            Handler(mainLooper).post {
                try {
                    slot.set(acquireBaseContextCurrentThread())
                } finally {
                    latch.countDown()
                }
            }
            runCatching { latch.await(5000L, TimeUnit.MILLISECONDS) }
            slot.get()?.let { return it }
            if (Looper.myLooper() == null) {
                runCatching { Looper.prepare() }
            }
            return acquireBaseContextCurrentThread()
        }

        @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
        private fun acquireBaseContextCurrentThread(): Context? {
            val atClass = runCatching { Class.forName("android.app.ActivityThread") }.getOrNull()
                ?: return null
            val existing = runCatching {
                atClass.getMethod("currentActivityThread").invoke(null)
            }.getOrNull()
            extractSystemContext(atClass, existing)?.let { return it }

            val sysThread = runCatching {
                atClass.getMethod("systemMain").invoke(null)
            }.getOrNull()
            extractSystemContext(atClass, sysThread)?.let { return it }

            val fallbackThread = runCatching {
                atClass.getMethod("currentActivityThread").invoke(null)
            }.getOrNull() ?: runCatching {
                atClass.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
            }.getOrNull()
            return extractSystemContext(atClass, fallbackThread)
        }

        @SuppressLint("PrivateApi")
        private fun extractSystemContext(atClass: Class<*>, thread: Any?): Context? {
            if (thread == null) return null
            runCatching {
                atClass.getMethod("getSystemContext").invoke(thread) as? Context
            }.getOrNull()?.let { return it }
            return runCatching {
                val ciClass = Class.forName("android.app.ContextImpl")
                val method = ciClass.getDeclaredMethod("createSystemContext", atClass)
                method.isAccessible = true
                method.invoke(null, thread) as? Context
            }.getOrNull()
        }

        fun unwrapThrowableMessage(error: Throwable): String {
            var cur: Throwable = error
            var depth = 0
            while (depth < 6) {
                val next = when {
                    cur is InvocationTargetException && cur.targetException != null -> cur.targetException
                    cur.cause != null && cur.cause !== cur && cur.message.isNullOrBlank() -> cur.cause
                    else -> null
                } ?: break
                cur = next
                depth++
            }
            return cur.message?.takeIf { it.isNotBlank() } ?: cur::class.java.simpleName
        }

        fun isDownstreamHotspotInterfaceName(name: String): Boolean {
            val lower = name.trim().lowercase(Locale.ROOT)
            if (lower.isEmpty() || lower == "lo") return false
            if (lower.startsWith("rmnet") ||
                lower.startsWith("v4-rmnet") ||
                lower.startsWith("ccmni") ||
                lower.startsWith("v4-ccmni") ||
                lower.startsWith("seth_lte") ||
                lower.startsWith("v4-seth") ||
                lower.startsWith("pdp") ||
                lower.startsWith("hisi") ||
                lower.startsWith("clat") ||
                lower.startsWith("wwan") ||
                lower.startsWith("dummy") ||
                lower.startsWith("tun") ||
                lower.startsWith("testtun") ||
                lower.startsWith("tethertun")
            ) {
                return false
            }
            return lower.startsWith("swlan") ||
                lower.startsWith("softap") ||
                lower.startsWith("ap_br") ||
                lower.startsWith("ap-") ||
                lower.startsWith("br_ap") ||
                lower.startsWith("wifi-ap") ||
                lower.startsWith("wifi_ap") ||
                lower.startsWith("wlan_ap") ||
                lower.startsWith("wlan0_ap") ||
                lower.startsWith("tether") ||
                lower.startsWith("sap") ||
                lower.startsWith("uap") ||
                lower.startsWith("wl0.") ||
                lower.startsWith("rndis") ||
                lower.startsWith("ncm") ||
                lower.startsWith("usb") ||
                lower == "eth1" ||
                lower == "eth2" ||
                lower.startsWith("enx") ||
                lower == "wlan1" ||
                lower == "wlan2" ||
                lower == "wlan3" ||
                (lower.startsWith("ap") && lower.length > 2 && lower[2].isDigit())
        }

        internal fun classifyUpstreamState(
            expectedIface: String?,
            observedIface: String?,
            testNetworkLost: Boolean,
        ): String {
            val expected = expectedIface?.trim().orEmpty()
            if (expected.isEmpty()) return "off"
            if (testNetworkLost) return "healing"
            val observed = observedIface?.trim().orEmpty()
            if (observed.isEmpty()) return "pending"
            if (isUpstreamLeaked(expected, observed)) return "leaked"
            return "vpn_locked"
        }

        internal fun isPrivateHotspotIpv4(host: String): Boolean {
            val ip = host.trim()
            if (ip.startsWith("192.168.") || ip.startsWith("10.")) return true
            if (!ip.startsWith("172.")) return false
            val second = ip.substringAfter("172.").substringBefore('.').toIntOrNull() ?: return false
            return second in 16..31
        }

        internal fun isWlan0HotspotIpv4(
            host: String,
            wifiTetheringStarted: Boolean,
            apExplicitlyDisabled: Boolean,
        ): Boolean {
            if (host.startsWith("192.168.43.") ||
                host.startsWith("192.168.42.") ||
                host.startsWith("192.168.49.")
            ) {
                return true
            }
            return wifiTetheringStarted && !apExplicitlyDisabled && isPrivateHotspotIpv4(host)
        }

        internal fun isHotspotActiveFromShellOutputs(
            ipLinkUpOutput: String,
            dumpsysOutput: String,
        ): Boolean {
            for (line in ipLinkUpOutput.lineSequence()) {
                val afterColon = line.substringAfter(':', "").trimStart()
                if (afterColon.isEmpty()) continue
                val rawIface = afterColon.substringBefore(':').substringBefore('@').trim()
                if (isDownstreamHotspotInterfaceName(rawIface)) {
                    return true
                }
            }
            val lowerDump = dumpsysOutput.lowercase(Locale.ROOT)
            if (lowerDump.contains("wifiapstate: enabled") ||
                lowerDump.contains("wifiapstate=enabled") ||
                lowerDump.contains("wifi_ap_state_enabled") ||
                lowerDump.contains("curstate=startedstate") ||
                lowerDump.contains("tetherstate=tethered")
            ) {
                return true
            }
            val tetheredLine = dumpsysOutput.lineSequence().firstOrNull { line ->
                val l = line.trim().lowercase(Locale.ROOT)
                l.startsWith("tethered interface list:") ||
                    l.startsWith("tethered:") ||
                    l.startsWith("tetheredifaces=")
            }
            if (tetheredLine != null) {
                val tail = if (tetheredLine.contains(':')) {
                    tetheredLine.substringAfter(':')
                } else {
                    tetheredLine.substringAfter('=')
                }.trim()
                if (tail.isNotEmpty() &&
                    tail != "[]" &&
                    !tail.equals("none", ignoreCase = true) &&
                    !tail.equals("null", ignoreCase = true)
                ) {
                    val tokens = tail.trim('[', ']').split(',', ' ')
                    if (tokens.any { isDownstreamHotspotInterfaceName(it) }) {
                        return true
                    }
                }
            }
            return false
        }

        private val VALID_NEIGH_STATES = setOf("REACHABLE", "STALE", "DELAY", "PROBE", "PERMANENT")
        private val WHITESPACE_REGEX = Regex("\\s+")

        internal fun parseNeighborClients(
            ipNeighOutput: String,
            procArpOutput: String,
            leasesOutput: String = "",
            includeWlan0: Boolean = false,
        ): List<Triple<String, String, String>> {
            fun isAcceptedIface(iface: String): Boolean {
                if (isDownstreamHotspotInterfaceName(iface)) return true
                return includeWlan0 && iface.equals("wlan0", ignoreCase = true)
            }
            fun isValidClientIp(iface: String, ip: String): Boolean {
                if (!includeWlan0 || !iface.equals("wlan0", ignoreCase = true)) return true
                return isPrivateHotspotIpv4(ip) && !ip.endsWith(".1") && !ip.endsWith(".0")
            }

            val hostnamesByMac = mutableMapOf<String, String>()
            val hostnamesByIp = mutableMapOf<String, String>()
            for (line in leasesOutput.lineSequence()) {
                val parts = line.trim().split(WHITESPACE_REGEX)
                if (parts.size >= 4) {
                    val mac = parts[1].trim().lowercase(Locale.ROOT)
                    val ip = parts[2].trim()
                    val host = parts[3].trim()
                    if (host.isNotEmpty() && host != "*") {
                        if (mac.isNotEmpty()) hostnamesByMac[mac] = host
                        if (ip.isNotEmpty()) hostnamesByIp[ip] = host
                    }
                }
            }
            val parsed = mutableListOf<Triple<String, String, String>>()
            for (line in ipNeighOutput.lineSequence()) {
                val parts = line.trim().split(WHITESPACE_REGEX)
                if (parts.size < 4) continue
                val ip = parts[0].trim()
                val devIdx = parts.indexOf("dev")
                val lladdrIdx = parts.indexOf("lladdr")
                if (devIdx < 0 || devIdx + 1 >= parts.size || lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) {
                    continue
                }
                val iface = parts[devIdx + 1].trim()
                val mac = parts[lladdrIdx + 1].trim().lowercase(Locale.ROOT)
                val state = parts.last().trim().uppercase(Locale.ROOT)
                if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
                if (state !in VALID_NEIGH_STATES) continue
                if (ip.isEmpty() || mac.isEmpty() || mac == "00:00:00:00:00:00") continue
                val host = hostnamesByMac[mac] ?: hostnamesByIp[ip].orEmpty()
                parsed.add(Triple(ip, mac, host))
            }
            for (line in procArpOutput.lineSequence()) {
                val trimmed = line.trim()
                if (trimmed.isEmpty() || trimmed.startsWith("IP ")) continue
                val parts = trimmed.split(WHITESPACE_REGEX)
                if (parts.size < 6) continue
                val ip = parts[0].trim()
                val flags = parts[2].trim().lowercase(Locale.ROOT)
                val mac = parts[3].trim().lowercase(Locale.ROOT)
                val iface = parts[5].trim()
                if (!isAcceptedIface(iface) || !isValidClientIp(iface, ip)) continue
                if (flags == "0x0" || mac == "00:00:00:00:00:00" || mac.isEmpty() || ip.isEmpty()) continue
                val host = hostnamesByMac[mac] ?: hostnamesByIp[ip].orEmpty()
                parsed.add(Triple(ip, mac, host))
            }
            return mergeConnectedClients(parsed, emptyList())
        }

        internal fun parseIpv6NeighborClients(
            ip6NeighOutput: String,
            includeWlan0: Boolean = false,
        ): List<Triple<String, String, String>> {
            val out = mutableListOf<Triple<String, String, String>>()
            for (line in ip6NeighOutput.lineSequence()) {
                val parts = line.trim().split(WHITESPACE_REGEX)
                if (parts.size < 4) continue
                val devIdx = parts.indexOf("dev")
                val lladdrIdx = parts.indexOf("lladdr")
                if (devIdx < 0 || devIdx + 1 >= parts.size || lladdrIdx < 0 || lladdrIdx + 1 >= parts.size) {
                    continue
                }
                val iface = parts[devIdx + 1].trim()
                val mac = normalizeMac(parts[lladdrIdx + 1]) ?: continue
                val state = parts.last().trim().uppercase(Locale.ROOT)
                val accepted = isDownstreamHotspotInterfaceName(iface) ||
                    (includeWlan0 && iface.equals("wlan0", ignoreCase = true))
                if (!accepted || state !in VALID_NEIGH_STATES) continue
                out.add(Triple("", mac, ""))
            }
            return mergeConnectedClients(out, emptyList())
        }

        internal fun parseDumpsysTetheringClients(dumpsysOutput: String): List<Triple<String, String, String>> {
            if (dumpsysOutput.isBlank()) return emptyList()
            val out = mutableListOf<Triple<String, String, String>>()
            for (match in DUMPSYS_CLIENT_REGEX.findAll(dumpsysOutput)) {
                val ip = match.groupValues[1].trim()
                val mac = normalizeMac(match.groupValues[2]) ?: continue
                if (!isPrivateHotspotIpv4(ip) || ip.endsWith(".1") || ip.endsWith(".0")) continue
                out.add(Triple(ip, mac, ""))
            }
            return mergeConnectedClients(out, emptyList())
        }

        internal fun parseSemWifiApStaList(raw: Any?): List<Triple<String, String, String>> {
            val entries = mutableListOf<String>()
            when (raw) {
                is String -> raw.lineSequence().forEach { line ->
                    val t = line.trim()
                    if (t.isNotEmpty()) entries.add(t)
                }
                is Iterable<*> -> raw.forEach { item ->
                    item?.toString()?.trim()?.takeIf { it.isNotEmpty() }?.let(entries::add)
                }
                is Array<*> -> raw.forEach { item ->
                    item?.toString()?.trim()?.takeIf { it.isNotEmpty() }?.let(entries::add)
                }
            }
            val out = mutableListOf<Triple<String, String, String>>()
            for (entry in entries) {
                val macMatches = MAC_FIND_REGEX.findAll(entry).mapNotNull { normalizeMac(it.value) }.toList()
                if (macMatches.isEmpty()) continue
                val ip = if (macMatches.size == 1) {
                    IPV4_FIND_REGEX.find(entry)?.groupValues?.getOrNull(1)?.takeIf { candidate ->
                        isPrivateHotspotIpv4(candidate) && !candidate.endsWith(".1") && !candidate.endsWith(".0")
                    }.orEmpty()
                } else {
                    ""
                }
                for (mac in macMatches) {
                    out.add(Triple(ip, mac, ""))
                }
            }
            return mergeConnectedClients(out, emptyList())
        }

        internal fun enrichClientsWithMetaCache(
            clients: List<Triple<String, String, String>>,
            cache: MutableMap<String, Pair<String, String>>,
        ): List<Triple<String, String, String>> {
            return clients.map { (rawIp, rawMac, rawHost) ->
                val ip = rawIp.trim()
                val mac = rawMac.trim().lowercase(Locale.ROOT)
                val host = rawHost.trim()
                if (mac.isEmpty()) {
                    return@map Triple(ip, mac, host)
                }
                val prev = cache[mac]
                val finalIp = ip.ifEmpty { prev?.first.orEmpty() }
                val finalHost = host.ifEmpty { prev?.second.orEmpty() }
                if (finalIp.isNotEmpty() || finalHost.isNotEmpty()) {
                    cache[mac] = finalIp to finalHost
                }
                Triple(finalIp, mac, finalHost)
            }
        }

        internal fun mergeConnectedClients(
            primary: List<Triple<String, String, String>>,
            secondary: List<Triple<String, String, String>>,
        ): List<Triple<String, String, String>> {
            val byKey = LinkedHashMap<String, Triple<String, String, String>>()
            for (item in primary + secondary) {
                val ip = item.first.trim()
                val mac = item.second.trim().lowercase(Locale.ROOT)
                val host = item.third.trim()
                if (ip.isEmpty() && mac.isEmpty()) continue
                val key = mac.ifEmpty { ip }
                val existing = byKey[key]
                if (existing == null) {
                    byKey[key] = Triple(ip, mac, host)
                } else {
                    val mergedIp = when {
                        existing.first.contains('.') -> existing.first
                        ip.contains('.') -> ip
                        existing.first.isNotEmpty() -> existing.first
                        else -> ip
                    }
                    val mergedMac = existing.second.ifEmpty { mac }
                    val mergedHost = existing.third.ifEmpty { host }
                    byKey[key] = Triple(mergedIp, mergedMac, mergedHost)
                }
            }
            return byKey.values.toList()
        }

        private val MAC_REGEX = Regex("^([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}$")
        private val MAC_FIND_REGEX = Regex("([0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}")
        private val IPV4_FIND_REGEX = Regex("\\b((?:\\d{1,3}\\.){3}\\d{1,3})\\b")
        private val DUMPSYS_CLIENT_REGEX = Regex("client:\\s*/((?:\\d{1,3}\\.){3}\\d{1,3})\\s*\\(([0-9a-fA-F:]{17})\\)", RegexOption.IGNORE_CASE)
        private val DUMPSYS_UPSTREAM_REGEX = Regex("Current upstream interface\\(s\\):\\s*\\[([^\\]]*)\\]", RegexOption.IGNORE_CASE)
        private val STATION_HEADER_REGEX = Regex("Station\\s+([0-9a-fA-F:]{17})")
        private val STATION_RX_BYTES_REGEX = Regex("rx\\s+bytes:\\s*(\\d+)")
        private val STATION_TX_BYTES_REGEX = Regex("tx\\s+bytes:\\s*(\\d+)")

        internal fun parseDumpsysCurrentUpstreams(dumpsysOutput: String): List<String> {
            val match = DUMPSYS_UPSTREAM_REGEX.find(dumpsysOutput) ?: return emptyList()
            val raw = match.groupValues.getOrNull(1)?.trim().orEmpty()
            if (raw.isEmpty() || raw.equals("null", ignoreCase = true) || raw.equals("none", ignoreCase = true)) {
                return emptyList()
            }
            return raw.split(',').mapNotNull { token ->
                token.trim().takeIf { it.isNotEmpty() && !it.equals("null", ignoreCase = true) }
            }
        }

        internal fun isUpstreamLeaked(expectedIface: String?, observedUpstreamIface: String?): Boolean {
            val expected = expectedIface?.trim().orEmpty()
            val observed = observedUpstreamIface?.trim().orEmpty()
            if (expected.isEmpty() || observed.isEmpty()) return false
            return !observed.equals(expected, ignoreCase = true)
        }

        internal fun normalizeMac(raw: String): String? {
            val trimmed = raw.trim()
            if (!MAC_REGEX.matches(trimmed)) return null
            val norm = trimmed.replace('-', ':').lowercase(Locale.ROOT)
            if (norm == "00:00:00:00:00:00" || norm == "ff:ff:ff:ff:ff:ff") return null
            return norm
        }

        internal fun parseProcNetDevBytes(content: String, ifaceName: String): Pair<Long, Long> {
            val target = ifaceName.trim()
            if (target.isEmpty() || content.isBlank()) return 0L to 0L
            for (line in content.lineSequence()) {
                val colonIdx = line.indexOf(':')
                if (colonIdx <= 0) continue
                val name = line.substring(0, colonIdx).trim()
                if (!name.equals(target, ignoreCase = true)) continue
                val stats = line.substring(colonIdx + 1).trim().split(WHITESPACE_REGEX)
                if (stats.size >= 9) {
                    val rx = stats[0].toLongOrNull()?.coerceAtLeast(0L) ?: 0L
                    val tx = stats[8].toLongOrNull()?.coerceAtLeast(0L) ?: 0L
                    return rx to tx
                }
            }
            return 0L to 0L
        }

        internal fun parseIwStationDump(output: String): Map<String, Pair<Long, Long>> {
            if (output.isBlank()) return emptyMap()
            val out = linkedMapOf<String, Pair<Long, Long>>()
            var currentMac: String? = null
            var curUp = 0L
            var curDown = 0L

            fun flushCurrent() {
                val mac = currentMac ?: return
                val prev = out[mac]
                out[mac] = if (prev == null) {
                    curUp to curDown
                } else {
                    (prev.first + curUp) to (prev.second + curDown)
                }
            }

            for (rawLine in output.lineSequence()) {
                val line = rawLine.trim()
                if (line.startsWith("Station ")) {
                    flushCurrent()
                    val match = STATION_HEADER_REGEX.find(line)
                    currentMac = match?.groupValues?.getOrNull(1)?.let { normalizeMac(it) }
                    curUp = 0L
                    curDown = 0L
                    continue
                }
                if (currentMac == null) continue
                STATION_RX_BYTES_REGEX.find(line)?.let { m ->
                    curUp = m.groupValues[1].toLongOrNull()?.coerceAtLeast(0L) ?: curUp
                }
                STATION_TX_BYTES_REGEX.find(line)?.let { m ->
                    curDown = m.groupValues[1].toLongOrNull()?.coerceAtLeast(0L) ?: curDown
                }
            }
            flushCurrent()
            return out
        }

        private fun isWifiApInterfaceName(name: String): Boolean {
            val lower = name.trim().lowercase(Locale.ROOT)
            if (lower.isEmpty() ||
                lower.startsWith("rndis") ||
                lower.startsWith("ncm") ||
                lower.startsWith("usb") ||
                lower == "eth1" ||
                lower == "eth2" ||
                lower.startsWith("enx")
            ) {
                return false
            }
            return isDownstreamHotspotInterfaceName(lower)
        }

        internal fun formatWifiQrPayload(
            ssid: String,
            passphrase: String,
            hidden: Boolean = false,
        ): String {
            fun escapeQrField(input: String): String {
                val sb = StringBuilder(input.length)
                for (ch in input) {
                    if (ch == '\\' || ch == ';' || ch == ',' || ch == ':' || ch == '"') {
                        sb.append('\\')
                    }
                    sb.append(ch)
                }
                return sb.toString()
            }
            val cleanSsid = ssid.trim()
            if (cleanSsid.isEmpty()) return ""
            val escSsid = escapeQrField(cleanSsid)
            val cleanPass = passphrase
            val hiddenPart = if (hidden) "H:true;" else ""
            return if (cleanPass.isEmpty()) {
                "WIFI:T:nopass;S:$escSsid;$hiddenPart;"
            } else {
                "WIFI:T:WPA;S:$escSsid;P:${escapeQrField(cleanPass)};$hiddenPart;"
            }
        }

        private fun escapeJson(value: String): String {
            val sb = StringBuilder(value.length)
            for (ch in value) {
                when (ch) {
                    '\\' -> sb.append("\\\\")
                    '"' -> sb.append("\\\"")
                    '\n' -> sb.append("\\n")
                    '\r' -> sb.append("\\r")
                    '\t' -> sb.append("\\t")
                    else -> if (ch.code >= 0x20) sb.append(ch)
                }
            }
            return sb.toString()
        }

        internal fun encodeClientsJson(clients: List<Triple<String, String, String>>): String {
            val sb = StringBuilder("[")
            clients.forEachIndexed { idx, (ip, mac, host) ->
                if (idx > 0) sb.append(',')
                sb.append("{\"ip\":\"")
                sb.append(escapeJson(ip))
                sb.append("\",\"mac\":\"")
                sb.append(escapeJson(mac))
                sb.append("\",\"hostname\":\"")
                sb.append(escapeJson(host))
                sb.append("\"}")
            }
            sb.append(']')
            return sb.toString()
        }
    }
}
