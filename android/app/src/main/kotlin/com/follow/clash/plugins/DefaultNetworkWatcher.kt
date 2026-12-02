package com.follow.clash.plugins

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import com.follow.clash.common.GlobalState

internal data class NetworkReportKey(
    val network: Any?,
    val wifi: Boolean,
    val vpn: Boolean,
)

internal class DefaultNetworkDeduplicator {
    private var last: NetworkReportKey? = null

    fun shouldEmit(next: NetworkReportKey): Boolean {
        if (last == next) return false
        last = next
        return true
    }

    fun reset() {
        last = null
    }
}

// `activeNetwork` can name the previous default for seconds after the callbacks moved on.
class DefaultNetworkWatcher(
    private val connectivity: ConnectivityManager,
    private val onChanged: (Map<String, Boolean>) -> Unit,
) {
    private val handler = Handler(Looper.getMainLooper())
    private val deduplicator = DefaultNetworkDeduplicator()
    private val report = Runnable { emitIfChanged() }
    private var registered = false

    @Volatile
    private var current: Pair<Network, NetworkCapabilities>? = null

    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = schedule()

        override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
            current = network to capabilities
            schedule()
        }

        override fun onLost(network: Network) {
            if (current?.first == network) current = null
            schedule()
        }
    }

    fun start() {
        if (registered) return
        current = connectivity.activeNetwork?.let { network ->
            connectivity.getNetworkCapabilities(network)?.let { network to it }
        }
        runCatching { connectivity.registerDefaultNetworkCallback(callback) }
            .onSuccess { registered = true }
            .onFailure { error -> GlobalState.log("Unable to watch the default network: $error") }
        handler.post(report)
    }

    fun stop() {
        handler.removeCallbacks(report)
        deduplicator.reset()
        current = null
        if (!registered) return
        runCatching { connectivity.unregisterNetworkCallback(callback) }
        registered = false
    }

    private fun schedule() {
        handler.removeCallbacks(report)
        handler.postDelayed(report, SETTLE_MILLIS)
    }

    private fun emitIfChanged() {
        val snapshot = current ?: return
        val nextState = state(snapshot.second)
        val key = NetworkReportKey(
            network = snapshot.first,
            wifi = nextState["wifi"] == true,
            vpn = nextState["vpn"] == true,
        )
        if (deduplicator.shouldEmit(key)) {
            onChanged(nextState)
        }
    }

    @Suppress("DEPRECATION")
    private fun hasPhysicalWifiActive(): Boolean = runCatching {
        connectivity.allNetworks.any { net ->
            val caps = connectivity.getNetworkCapabilities(net) ?: return@any false
            !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI_AWARE)) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        }
    }.getOrDefault(false)

    private fun state(capabilities: NetworkCapabilities? = current?.second): Map<String, Boolean> {
        fun has(transport: Int) = capabilities?.hasTransport(transport) == true
        val isVpn = has(NetworkCapabilities.TRANSPORT_VPN)
        val hasDirectWifi = has(NetworkCapabilities.TRANSPORT_WIFI) ||
            has(NetworkCapabilities.TRANSPORT_WIFI_AWARE)
        val wifi = hasDirectWifi || (isVpn && hasPhysicalWifiActive())
        return mapOf(
            "wifi" to wifi,
            "vpn" to isVpn,
        )
    }
}

private const val SETTLE_MILLIS = 500L
