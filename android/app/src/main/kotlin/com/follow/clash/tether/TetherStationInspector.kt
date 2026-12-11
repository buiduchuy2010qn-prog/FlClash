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


internal fun TetherUserService.readSemWifiApStaList(context: Context): List<Triple<String, String, String>> {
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

internal fun TetherUserService.readIwStationStatsCached(): Map<String, Pair<Long, Long>> {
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

internal fun TetherUserService.readIwStationClients(): List<Triple<String, String, String>> =
    readIwStationStatsCached().keys.map { mac -> Triple("", mac, "") }

internal fun TetherUserService.isWlan0HostingSoftAp(context: Context?): Boolean {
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

internal fun TetherUserService.getClientTrafficStatsJsonImpl(): String {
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

internal fun TetherUserService.setBlockedClientMacsImpl(macs: Array<String>?): Boolean {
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

internal fun TetherUserService.getBlockedClientMacsJsonImpl(): String {
    val sb = StringBuilder("[")
    blockedClientMacs.forEachIndexed { idx, mac ->
        if (idx > 0) sb.append(',')
        sb.append('"').append(escapeJson(mac)).append('"')
    }
    sb.append(']')
    return sb.toString()
}

internal fun TetherUserService.isClientBlockingSupportedImpl(): Boolean =
    Build.VERSION.SDK_INT >= Build.VERSION_CODES.R || Process.myUid() == 0

internal fun TetherUserService.resolveDownstreamWifiApIfaces(): List<String> {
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
internal fun TetherUserService.resolveSoftApManagers(context: Context): List<Any> = listOfNotNull(
    context.getSystemService(Context.WIFI_SERVICE),
    context.getSystemService("sem_wifi"),
)

@SuppressLint("PrivateApi")
internal fun TetherUserService.readSoftApConfiguration(context: Context): Tuple3<Any, Any, Class<*>>? {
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

internal data class Tuple3<A, B, C>(val first: A, val second: B, val third: C)

@SuppressLint("PrivateApi")
internal fun TetherUserService.getSoftApConfigJsonImpl(): String {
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
internal fun TetherUserService.updateSoftApConfigImpl(ssid: String?, passphrase: String?, hidden: Boolean): Boolean {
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
internal fun TetherUserService.applySoftApBlockedClients(macs: Set<String>): Boolean {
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

internal fun TetherUserService.applyIptablesBlockedClients(macs: Set<String>): Boolean {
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

internal fun TetherUserService.isTunInterfaceUp(ifaceName: String?): Boolean {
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

internal fun TetherUserService.isUsbOrEthInterfaceName(name: String): Boolean {
    val lower = name.trim().lowercase(Locale.ROOT)
    return lower.startsWith("rndis") ||
        lower.startsWith("ncm") ||
        lower.startsWith("usb") ||
        lower == "eth1" ||
        lower == "eth2" ||
        lower.startsWith("enx")
}

internal fun TetherUserService.isWifiHotspotActiveInternal(context: Context, tm: Any?): Boolean {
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
internal fun TetherUserService.registerSoftApCallback(context: Context) {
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

internal fun TetherUserService.unregisterSoftApCallback(context: Context?) {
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

internal fun TetherUserService.registerTetheringEventCallback(tm: Any, cm: ConnectivityManager? = null) {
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

internal fun TetherUserService.extractCallbackClients(raw: Any?): List<Triple<String, String, String>> {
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

internal fun TetherUserService.unregisterTetheringEventCallback(tm: Any?) {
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

internal fun TetherUserService.hasTetheredIfaces(manager: Any?): Boolean {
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

internal fun TetherUserService.readWifiManagerApState(context: Context): Int {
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

internal fun TetherUserService.isWifiManagerApActive(context: Context): Boolean {
    val st = readWifiManagerApState(context)
    return st == 12 || st == 13
}

internal fun TetherUserService.isWifiManagerApExplicitlyDisabled(context: Context): Boolean {
    val st = readWifiManagerApState(context)
    return st == 10 || st == 11
}

internal fun TetherUserService.hasDownstreamNetworkInterface(allowWlan0GenericPrivate: Boolean = true): Boolean {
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
