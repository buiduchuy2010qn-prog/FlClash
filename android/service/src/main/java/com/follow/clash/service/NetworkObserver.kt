package com.follow.clash.service

import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkCapabilities.TRANSPORT_SATELLITE
import android.net.NetworkCapabilities.TRANSPORT_USB
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.PowerManager
import android.os.SystemClock
import android.system.OsConstants
import androidx.core.content.getSystemService
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.core.Core
import com.follow.clash.core.SESSION_REOPEN_DELAY_MILLIS
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArraySet

internal fun computeNetworkPriorityPenalty(
    isCellular: Boolean,
    validated: Boolean,
    captivePortal: Boolean,
    notSuspended: Boolean,
    blocked: Boolean,
    losing: Boolean,
): Int {
    var penalty = 0
    if (!validated) {
        // 0-balance cellular SIMs fail Android's direct gstatic validation
        // probe even though tunneled proxy traffic works. Keep a small
        // tie-breaker so a validated SIM beats an unvalidated one while
        // unvalidated/losing Wi-Fi (+50 / +25) yields to 4G immediately.
        penalty += if (isCellular) 12 else 50
    }
    if (captivePortal && !isCellular) penalty += 20
    if (!notSuspended || blocked) penalty += 30
    if (losing) penalty += 25
    return penalty
}

internal fun sortDnsAddressesIpv4First(addresses: List<InetAddress>): List<InetAddress> =
    addresses.sortedBy { if (it is Inet4Address) 0 else 1 }

private data class NetworkInfo(
    @Volatile var losingUntilMillis: Long = 0,
    @Volatile var validated: Boolean = false,
    @Volatile var captivePortal: Boolean = false,
    @Volatile var notSuspended: Boolean = true,
    @Volatile var blocked: Boolean = false,
    @Volatile var dnsList: List<InetAddress> = emptyList(),
    @Volatile var interfaceName: String = "",
    @Volatile var addresses: Set<String> = emptySet(),
    @Volatile var linkSignature: String = "",
) {
    fun priorityPenalty(isCellular: Boolean, nowMillis: Long = System.currentTimeMillis()): Int =
        computeNetworkPriorityPenalty(
            isCellular = isCellular,
            validated = validated,
            captivePortal = captivePortal,
            notSuspended = notSuspended,
            blocked = blocked,
            losing = losingUntilMillis > nowMillis,
        )
}

data class PhysicalNetwork(val network: Network, val addresses: Set<String>)

data class AssignedAddress(val address: InetAddress, val prefix: Int, val temporary: Boolean)

fun dialableAddresses(linkProperties: LinkProperties): Set<String> = dialableAddresses(
    linkProperties.linkAddresses.map {
        val temporary = it.flags and OsConstants.IFA_F_TEMPORARY != 0
        AssignedAddress(it.address, it.prefixLength, temporary)
    },
)

// A temporary privacy address rotates inside a prefix that stays, so only that
// kind of IPv6 address counts by its prefix.
fun dialableAddresses(addresses: List<AssignedAddress>): Set<String> = addresses
    .filterNot { it.address.isLoopbackAddress || it.address.isLinkLocalAddress }
    .mapTo(mutableSetOf()) { (address, prefix, temporary) ->
        val bytes = address.address
        if (temporary && address is Inet6Address) {
            for (bit in prefix until bytes.size * 8) {
                bytes[bit / 8] = (bytes[bit / 8].toInt() and (0x80 shr bit % 8).inv()).toByte()
            }
        }
        "${InetAddress.getByAddress(bytes).hostAddress}/$prefix"
    }

internal fun buildStableLinkSignature(
    interfaceName: String?,
    dialable: Set<String>,
): String {
    val iface = interfaceName.orEmpty().trim()
    val stableAddrs = dialable.sorted().joinToString(",")
    if (iface.isEmpty() && stableAddrs.isEmpty()) return ""
    return "$iface#$stableAddrs"
}

internal fun buildStableLinkSignature(
    interfaceName: String?,
    addresses: List<AssignedAddress>,
): String = buildStableLinkSignature(interfaceName, dialableAddresses(addresses))

internal enum class SameNetworkLinkChange {
    NONE,
    SOFT_REFRESH,
    HARD_RESET,
}

internal fun classifySameNetworkLinkChange(
    previousInterface: String,
    previousAddresses: Set<String>,
    nextInterface: String,
    nextAddresses: Set<String>,
): SameNetworkLinkChange {
    val prevIface = previousInterface.trim()
    val nextIface = nextInterface.trim()
    if (prevIface.isEmpty() && previousAddresses.isEmpty()) return SameNetworkLinkChange.NONE
    if (nextIface.isEmpty() && nextAddresses.isEmpty()) return SameNetworkLinkChange.NONE
    if (prevIface.isNotEmpty() && nextIface.isNotEmpty() && prevIface != nextIface) {
        return SameNetworkLinkChange.HARD_RESET
    }
    if (previousAddresses == nextAddresses) {
        return SameNetworkLinkChange.NONE
    }
    if (previousAddresses.isEmpty() || nextAddresses.containsAll(previousAddresses)) {
        return SameNetworkLinkChange.SOFT_REFRESH
    }
    return SameNetworkLinkChange.HARD_RESET
}

internal fun isIgnoredTestTransport(hasTestTransport: Boolean): Boolean = hasTestTransport

internal fun isNetworkHealthyForHotspotHold(
    isCellular: Boolean,
    validated: Boolean,
    captivePortal: Boolean,
    notSuspended: Boolean,
    blocked: Boolean,
    losing: Boolean,
): Boolean {
    if (blocked || !notSuspended || losing) return false
    if (!isCellular && (!validated || captivePortal)) return false
    return true
}

internal class HotspotSwitchHysteresis<T>(
    private val settleWindowMs: Long = HOTSPOT_SWITCH_HYSTERESIS_MS,
) {
    private var pendingCandidate: T? = null
    private var pendingSinceElapsedMs: Long = 0L

    fun reset() {
        pendingCandidate = null
        pendingSinceElapsedMs = 0L
    }

    fun evaluateDelayMs(
        hotspotActive: Boolean,
        current: T?,
        currentHealthy: Boolean,
        candidate: T?,
        nowElapsedMs: Long,
    ): Long {
        if (!hotspotActive || current == null || !currentHealthy || candidate == null || candidate == current) {
            reset()
            return 0L
        }
        if (pendingCandidate != candidate) {
            pendingCandidate = candidate
            pendingSinceElapsedMs = nowElapsedMs
            return settleWindowMs
        }
        val elapsed = (nowElapsedMs - pendingSinceElapsedMs).coerceAtLeast(0L)
        if (elapsed >= settleWindowMs) {
            reset()
            return 0L
        }
        return settleWindowMs - elapsed
    }
}

// Outlives every service run: the Core also tests delays and updates providers
// while stopped, and a `system` nameserver has no upstream until DNS arrives here.
object NetworkObserver {

    private val networkInfos = ConcurrentHashMap<Network, NetworkInfo>()
    private val connectivity by lazy {
        GlobalState.application.getSystemService<ConnectivityManager>()
    }
    private val handler by lazy {
        Handler(HandlerThread("NetworkObserve").apply { start() }.looper)
    }
    private var currentDnsList = listOf<String>()

    @Volatile
    private var currentNetwork: Network? = null
    private var hasEverHadNetwork = false
    private var currentInterfaceName = ""
    private var currentStableAddresses = emptySet<String>()
    private var currentLinkSignature = ""
    private var started = false
    private val listeners = CopyOnWriteArraySet<() -> Unit>()
    private val wakeLockMonitor = Any()
    private var handoffWakeLock: PowerManager.WakeLock? = null
    private val hotspotSwitchHysteresis = HotspotSwitchHysteresis<Network>()

    @Volatile
    private var underlyingListener: ((Network?) -> Unit)? = null

    @Volatile
    var physical: PhysicalNetwork? = null
        private set

    fun addListener(listener: () -> Unit) = listeners.add(listener)

    fun removeListener(listener: () -> Unit) = listeners.remove(listener)

    private val request = NetworkRequest.Builder().apply {
        addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
        addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            addCapability(NetworkCapabilities.NET_CAPABILITY_FOREGROUND)
        }
        addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
    }.build()

    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            val capabilities = connectivity?.getNetworkCapabilities(network)
            if (isTestNetwork(capabilities)) {
                dropIgnoredTestNetwork(network)
                return
            }
            networkInfos[network] = NetworkInfo(
                validated = capabilities?.hasCapability(
                    NetworkCapabilities.NET_CAPABILITY_VALIDATED,
                ) == true,
                captivePortal = capabilities?.hasCapability(
                    NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL,
                ) == true,
                notSuspended = Build.VERSION.SDK_INT < Build.VERSION_CODES.P ||
                    capabilities?.hasCapability(
                        NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED,
                    ) != false,
            )
            scheduleUpdateDns()
        }

        override fun onCapabilitiesChanged(
            network: Network,
            networkCapabilities: NetworkCapabilities,
        ) {
            if (isTestNetwork(networkCapabilities)) {
                dropIgnoredTestNetwork(network)
                return
            }
            val info = networkInfos.computeIfAbsent(network) { NetworkInfo() }
            val wasValidated = info.validated
            val nowValidated = networkCapabilities.hasCapability(
                NetworkCapabilities.NET_CAPABILITY_VALIDATED,
            )
            val isCaptivePortal = networkCapabilities.hasCapability(
                NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL,
            )
            info.validated = nowValidated
            info.captivePortal = isCaptivePortal
            info.notSuspended = Build.VERSION.SDK_INT < Build.VERSION_CODES.P ||
                networkCapabilities.hasCapability(
                    NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED,
                )
            val urgent = network == currentNetwork &&
                ((wasValidated && !nowValidated) || isCaptivePortal || !info.notSuspended)
            scheduleUpdateDns(urgent = urgent)
        }

        override fun onBlockedStatusChanged(network: Network, blocked: Boolean) {
            val info = networkInfos[network] ?: return
            info.blocked = blocked
            scheduleUpdateDns(urgent = blocked && network == currentNetwork)
        }

        override fun onLosing(network: Network, maxMsToLive: Int) {
            val info = networkInfos[network] ?: return
            info.losingUntilMillis = System.currentTimeMillis() + maxMsToLive
            scheduleUpdateDns(urgent = network == currentNetwork)
            if (maxMsToLive > 0) {
                handler.postDelayed({
                    if (networkInfos.containsKey(network)) {
                        updateDns()
                    }
                }, maxMsToLive.toLong() + 50)
            }
        }

        override fun onLost(network: Network) {
            networkInfos.remove(network)
            scheduleUpdateDns(urgent = network == currentNetwork)
        }

        override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
            if (isTestNetwork(connectivity?.getNetworkCapabilities(network))) {
                dropIgnoredTestNetwork(network)
                return
            }
            val info = networkInfos.computeIfAbsent(network) { NetworkInfo() }
            val nextIface = linkProperties.interfaceName.orEmpty().trim()
            val stableAddresses = dialableAddresses(linkProperties)
            val linkChange = classifySameNetworkLinkChange(
                previousInterface = info.interfaceName,
                previousAddresses = info.addresses,
                nextInterface = nextIface,
                nextAddresses = stableAddresses,
            )
            info.dnsList = linkProperties.dnsServers
            info.interfaceName = nextIface
            info.addresses = stableAddresses
            info.linkSignature = buildStableLinkSignature(nextIface, stableAddresses)
            scheduleUpdateDns(
                urgent = network == currentNetwork && linkChange == SameNetworkLinkChange.HARD_RESET,
            )
        }
    }

    private val updateDnsTask = Runnable(::updateDns)

    fun isActiveNetworkUnvalidatedCellular(): Boolean {
        val network = currentNetwork ?: return false
        val info = networkInfos[network] ?: return false
        val capabilities = connectivity?.getNetworkCapabilities(network) ?: return false
        return capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) && !info.validated
    }

    fun setUnderlyingNetworkListener(listener: ((Network?) -> Unit)?) {
        underlyingListener = listener
        listener?.invoke(currentNetwork)
    }

    // A switch arrives as a burst, and a network that just came up has no DNS
    // until its link properties follow; urgent handoffs cut delay to 25ms.
    private fun scheduleUpdateDns(urgent: Boolean = false) {
        handler.removeCallbacks(updateDnsTask)
        val delay = if (urgent) FAST_SWITCH_DELAY_MILLIS else DNS_UPDATE_DELAY_MILLIS
        handler.postDelayed(updateDnsTask, delay)
    }

    private fun scheduleRetry() {
        handler.removeCallbacks(updateDnsTask)
        handler.postDelayed(updateDnsTask, SESSION_REOPEN_DELAY_MILLIS)
    }

    @Synchronized
    fun start() {
        if (started) return
        runCatching { requireNotNull(connectivity).registerNetworkCallback(request, callback) }
            .onSuccess { started = true }
            .onFailure { error -> GlobalState.log("Unable to observe networks: $error") }
    }

    private fun networkPriority(entry: Map.Entry<Network, NetworkInfo>): Int {
        val capabilities = connectivity?.getNetworkCapabilities(entry.key)
        if (isTestNetwork(capabilities)) return 100
        val isCellular = capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true
        val base = when {
            capabilities == null -> 100
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> 90
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> 0
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> 1
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                capabilities.hasTransport(TRANSPORT_USB) -> 2

            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH) -> 3
            isCellular -> 4
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM &&
                capabilities.hasTransport(TRANSPORT_SATELLITE) -> 5

            else -> 20
        }
        return base + entry.value.priorityPenalty(isCellular = isCellular)
    }

    @Synchronized
    private fun updateDns() {
        val rawPreferred = networkInfos.entries.minByOrNull(::networkPriority)
        val existingCurrent = currentNetwork
        val existingEntry = existingCurrent?.let { net ->
            networkInfos[net]?.let { info -> java.util.AbstractMap.SimpleEntry(net, info) }
        }
        val hotspotActive = runCatching {
            ServiceRuntimeHooks.tetherListener?.isHotspotActive() == true
        }.getOrDefault(false)
        val currentHealthy = existingEntry != null && isCurrentEntryHealthy(existingEntry)
        val deferMs = hotspotSwitchHysteresis.evaluateDelayMs(
            hotspotActive = hotspotActive,
            current = existingCurrent,
            currentHealthy = currentHealthy,
            candidate = rawPreferred?.key,
            nowElapsedMs = SystemClock.elapsedRealtime(),
        )
        val preferred = if (deferMs > 0L && existingEntry != null) {
            handler.removeCallbacks(updateDnsTask)
            handler.postDelayed(updateDnsTask, deferMs)
            existingEntry
        } else {
            rawPreferred
        }
        val dnsList = sortDnsAddressesIpv4First(preferred?.value?.dnsList.orEmpty())
            .map { address -> address.asSocketAddressText(DNS_PORT) }
            .distinct()
        val next = preferred?.let { PhysicalNetwork(it.key, it.value.addresses) }
        if (next != physical) {
            physical = next
            listeners.forEach { it() }
        }
        val network = preferred?.key
        if (network == null) {
            if (dnsList != currentDnsList) {
                if (!Core.updateNetwork(dnsList, interfaceChanged = false)) {
                    scheduleRetry()
                    return
                }
                currentDnsList = dnsList
            }
            if (currentNetwork != null) {
                currentNetwork = null
                currentInterfaceName = ""
                currentStableAddresses = emptySet()
                currentLinkSignature = ""
                underlyingListener?.invoke(null)
            }
            return
        }
        val previous = currentNetwork
        val nextIface = preferred.value.interfaceName
        val nextAddresses = preferred.value.addresses
        val nextSig = preferred.value.linkSignature
        val networkChanged = previous != network
        val sameLinkChange = if (networkChanged) {
            SameNetworkLinkChange.NONE
        } else {
            classifySameNetworkLinkChange(
                previousInterface = currentInterfaceName,
                previousAddresses = currentStableAddresses,
                nextInterface = nextIface,
                nextAddresses = nextAddresses,
            )
        }
        val dnsChanged = dnsList != currentDnsList
        val needsReset = (hasEverHadNetwork && networkChanged) ||
            sameLinkChange == SameNetworkLinkChange.HARD_RESET
        val needsSoftRefresh = !needsReset && sameLinkChange == SameNetworkLinkChange.SOFT_REFRESH
        // Sockets protected onto the network we left stay bound to it; closing
        // them makes apps reconnect now instead of after a TCP timeout.
        if (dnsChanged || needsReset) {
            if (needsReset) {
                acquireHandoffWakeLock(
                    context = GlobalState.application,
                    timeoutMs = HANDOFF_WAKELOCK_MS,
                )
            }
            if (!Core.updateNetwork(dnsList.takeIf { dnsChanged }, interfaceChanged = needsReset)) {
                scheduleRetry()
                return
            }
            currentDnsList = dnsList
        } else if (needsSoftRefresh) {
            if (!Core.refreshNetwork()) {
                scheduleRetry()
                return
            }
        }
        currentNetwork = network
        if (networkChanged) {
            currentInterfaceName = nextIface
            currentStableAddresses = nextAddresses
            currentLinkSignature = nextSig
        } else if (nextSig.isNotEmpty()) {
            currentInterfaceName = nextIface
            currentStableAddresses = nextAddresses
            currentLinkSignature = nextSig
        }
        hasEverHadNetwork = true
        if (networkChanged) {
            underlyingListener?.invoke(network)
        }
    }

    private fun dropIgnoredTestNetwork(network: Network) {
        val removed = networkInfos.remove(network) != null
        if (removed || network == currentNetwork) {
            scheduleUpdateDns(urgent = network == currentNetwork)
        }
    }

    private fun isCurrentEntryHealthy(entry: Map.Entry<Network, NetworkInfo>): Boolean {
        val capabilities = connectivity?.getNetworkCapabilities(entry.key) ?: return false
        if (isTestNetwork(capabilities)) return false
        val isCellular = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
        val info = entry.value
        return isNetworkHealthyForHotspotHold(
            isCellular = isCellular,
            validated = info.validated,
            captivePortal = info.captivePortal,
            notSuspended = info.notSuspended,
            blocked = info.blocked,
            losing = info.losingUntilMillis > System.currentTimeMillis(),
        )
    }

    @android.annotation.SuppressLint("WrongConstant")
    private fun isTestNetwork(capabilities: NetworkCapabilities?): Boolean =
        isIgnoredTestTransport(capabilities?.hasTransport(TRANSPORT_TEST_VALUE) == true)

    private fun acquireHandoffWakeLock(
        context: Context,
        timeoutMs: Long,
    ) {
        synchronized(wakeLockMonitor) {
            runCatching {
                val wl = handoffWakeLock ?: context.getSystemService<PowerManager>()
                    ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, HANDOFF_WAKELOCK_TAG)
                    ?.apply { setReferenceCounted(false) }
                    ?.also { handoffWakeLock = it }
                wl?.acquire(timeoutMs)
            }
        }
    }
}

private const val DNS_PORT = 53
private const val TRANSPORT_TEST_VALUE = 7
private const val FAST_SWITCH_DELAY_MILLIS = 25L
private const val DNS_UPDATE_DELAY_MILLIS = 120L
private const val HOTSPOT_SWITCH_HYSTERESIS_MS = 1_500L
private const val HANDOFF_WAKELOCK_MS = 5_000L
private const val HANDOFF_WAKELOCK_TAG = "FlClash:NetworkHandoff"

private fun InetAddress.asSocketAddressText(port: Int): String = when (this) {
    is Inet6Address -> "[$hostAddress]:$port"
    is Inet4Address -> "$hostAddress:$port"
    else -> error("Unsupported address type: ${javaClass.name}")
}
