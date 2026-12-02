package com.follow.clash.service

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
import androidx.core.content.getSystemService
import com.follow.clash.common.GlobalState
import com.follow.clash.core.Core
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.util.concurrent.ConcurrentHashMap

private data class NetworkInfo(
    @Volatile var losingUntilMillis: Long = 0,
    @Volatile var validated: Boolean = false,
    @Volatile var captivePortal: Boolean = false,
    @Volatile var notSuspended: Boolean = true,
    @Volatile var blocked: Boolean = false,
    @Volatile var dnsList: List<InetAddress> = emptyList(),
    @Volatile var linkSignature: String = "",
) {
    fun priorityPenalty(isCellular: Boolean): Int {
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
        if (losingUntilMillis > System.currentTimeMillis()) penalty += 25
        return penalty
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
    private var currentLinkSignature = ""
    private var started = false

    @Volatile
    private var underlyingListener: ((Network?) -> Unit)? = null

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
            val info = networkInfos.computeIfAbsent(network) { NetworkInfo() }
            val prevSig = info.linkSignature
            val nextSig = buildLinkSignature(linkProperties)
            info.dnsList = linkProperties.dnsServers
            info.linkSignature = nextSig
            scheduleUpdateDns(
                urgent = network == currentNetwork &&
                    prevSig.isNotEmpty() &&
                    nextSig != prevSig,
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

    private fun scheduleUpdateDns(urgent: Boolean = false) {
        handler.removeCallbacks(updateDnsTask)
        val delay = if (urgent) FAST_SWITCH_DELAY_MILLIS else DNS_UPDATE_DELAY_MILLIS
        handler.postDelayed(updateDnsTask, delay)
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
        val preferred = networkInfos.entries.minByOrNull(::networkPriority)
        val dnsList = preferred
            ?.value
            ?.dnsList
            .orEmpty()
            .sortedBy { if (it is Inet4Address) 0 else 1 }
            .map { address -> address.asSocketAddressText(DNS_PORT) }
            .distinct()
        if (dnsList != currentDnsList) {
            currentDnsList = dnsList
            Core.updateDNS(dnsList.joinToString(","))
        }
        val network = preferred?.key
        if (network == null) {
            if (currentNetwork != null) {
                currentNetwork = null
                currentLinkSignature = ""
                underlyingListener?.invoke(null)
            }
            return
        }
        val previous = currentNetwork
        val nextSig = preferred.value.linkSignature
        val networkChanged = previous != network
        val linkChanged = !networkChanged &&
            nextSig.isNotEmpty() &&
            currentLinkSignature.isNotEmpty() &&
            nextSig != currentLinkSignature
        val needsReset = (hasEverHadNetwork && networkChanged) || linkChanged
        currentNetwork = network
        if (nextSig.isNotEmpty()) {
            currentLinkSignature = nextSig
        } else if (networkChanged) {
            currentLinkSignature = ""
        }
        hasEverHadNetwork = true
        if (networkChanged) {
            underlyingListener?.invoke(network)
        }
        if (needsReset) {
            runWithTimedWakeLock(
                context = GlobalState.application,
                tag = "FlClash:NetworkHandoff",
                timeoutMs = HANDOFF_WAKELOCK_MS,
            ) {
                Core.resetNetwork()
            }
        }
    }

    private fun buildLinkSignature(linkProperties: LinkProperties): String {
        val addrs = linkProperties.linkAddresses
            .mapNotNull { la ->
                val host = la.address?.hostAddress?.takeIf { it.isNotBlank() } ?: return@mapNotNull null
                "$host/${la.prefixLength}"
            }
            .sorted()
            .joinToString(",")
        val iface = linkProperties.interfaceName.orEmpty()
        val mtu = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) linkProperties.mtu else 0
        return "$iface#$mtu#$addrs"
    }

    private fun runWithTimedWakeLock(
        context: android.content.Context,
        tag: String,
        timeoutMs: Long,
        block: () -> Unit,
    ) {
        val pm = context.getSystemService<PowerManager>()
        val wl = runCatching {
            pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, tag)?.apply {
                setReferenceCounted(false)
                acquire(timeoutMs)
            }
        }.getOrNull()
        try {
            block()
        } finally {
            if (wl?.isHeld == true) {
                runCatching { wl.release() }
            }
        }
    }
}

private const val DNS_PORT = 53
private const val FAST_SWITCH_DELAY_MILLIS = 25L
private const val DNS_UPDATE_DELAY_MILLIS = 120L
private const val HANDOFF_WAKELOCK_MS = 5_000L

private fun InetAddress.asSocketAddressText(port: Int): String = when (this) {
    is Inet6Address -> "[$hostAddress]:$port"
    is Inet4Address -> "$hostAddress:$port"
    else -> error("Unsupported address type: ${javaClass.name}")
}
