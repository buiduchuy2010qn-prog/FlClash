package com.follow.clash

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.VpnService
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import android.os.SystemClock
import androidx.core.content.edit
import com.follow.clash.common.GlobalState
import kotlinx.coroutines.launch
import org.json.JSONArray
import java.util.Locale

internal enum class AutoVpnAction {
    NONE,
    START,
    STOP,
}

internal fun isUsableValidatedWifi(
    validated: Boolean,
    captivePortal: Boolean,
    notSuspended: Boolean,
): Boolean = validated && !captivePortal && notSuspended

internal fun normalizeSsidName(raw: String?): String? {
    val clean = raw?.trim()?.removeSurrounding("\"")?.trim().orEmpty()
    if (clean.isEmpty() || clean == WifiManager.UNKNOWN_SSID || clean == "0x") {
        return null
    }
    return clean
}

internal fun isSsidTrusted(currentSsid: String?, trustedSsids: Set<String>): Boolean {
    val current = normalizeSsidName(currentSsid) ?: return false
    return trustedSsids.any { item ->
        val candidate = normalizeSsidName(item) ?: return@any false
        candidate.equals(current, ignoreCase = true)
    }
}

internal fun decideAutoVpnAction(
    onCellular: Boolean,
    offWifi: Boolean,
    hasValidatedWifi: Boolean,
    hasCellular: Boolean,
    isRunRequested: Boolean,
    hotspotActive: Boolean = false,
    trustedWifiOnly: Boolean = false,
    trustedSsids: Set<String> = emptySet(),
    currentWifiSsid: String? = null,
    onUntrustedWifi: Boolean = false,
): AutoVpnAction {
    if (hasValidatedWifi) {
        val knownSsid = normalizeSsidName(currentWifiSsid) != null
        val trusted = isSsidTrusted(currentWifiSsid, trustedSsids)
        if (trustedWifiOnly && trustedSsids.isNotEmpty()) {
            if (trusted) {
                if (offWifi && isRunRequested && !hotspotActive) {
                    return AutoVpnAction.STOP
                }
                return AutoVpnAction.NONE
            }
            if (onUntrustedWifi && knownSsid && !isRunRequested) {
                return AutoVpnAction.START
            }
            return AutoVpnAction.NONE
        }
        if (offWifi) {
            return if (isRunRequested && !hotspotActive) AutoVpnAction.STOP else AutoVpnAction.NONE
        }
        if (onUntrustedWifi && knownSsid && !trusted && !isRunRequested) {
            return AutoVpnAction.START
        }
        return AutoVpnAction.NONE
    }
    if (onCellular && hasCellular) {
        return if (!isRunRequested) AutoVpnAction.START else AutoVpnAction.NONE
    }
    return AutoVpnAction.NONE
}

object AutoVpnController {
    private const val NATIVE_PREFS = "flclash_auto_vpn"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KEY_ON_CELLULAR = "auto_vpn_on_cellular"
    private const val KEY_OFF_WIFI = "auto_vpn_off_wifi"
    private const val KEY_START_ON_BOOT = "auto_start_on_boot"
    private const val KEY_TRUSTED_WIFI_ONLY = "auto_vpn_trusted_wifi_only"
    private const val KEY_ON_UNTRUSTED_WIFI = "auto_vpn_on_untrusted_wifi"
    private const val KEY_TRUSTED_SSIDS = "auto_vpn_trusted_ssids"
    private const val DEBOUNCE_MS = 1_000L
    private const val MANUAL_COOLDOWN_MS = 45_000L

    private val lock = Any()
    private val wifiValidStates = mutableMapOf<Network, Boolean>()
    private val wifiSsids = mutableMapOf<Network, String>()
    private val cellularNetworks = mutableSetOf<Network>()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val evaluateRunnable = Runnable {
        GlobalState.launch(kotlinx.coroutines.Dispatchers.IO) {
            runCatching { evaluateTransition() }
        }
    }

    @Volatile
    private var appContext: Context? = null

    @Volatile
    private var started = false

    @Volatile
    private var lastManualActionElapsedMs = 0L

    fun start(context: Context) {
        val ctx = context.applicationContext
        appContext = ctx
        synchronized(lock) {
            if (started) return
            started = true
        }
        val cm = ctx.getSystemService(ConnectivityManager::class.java) ?: return
        val wifiRequest = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
            .build()
        val cellularRequest = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
            .build()

        runCatching {
            val wifiCb = createWifiCallback()
            cm.registerNetworkCallback(wifiRequest, wifiCb)
            cm.registerNetworkCallback(cellularRequest, networkCallback(isWifi = false))
        }.onFailure { error ->
            GlobalState.log("AutoVpnController register failed: $error")
        }
    }

    private fun createWifiCallback(): ConnectivityManager.NetworkCallback {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return object : ConnectivityManager.NetworkCallback(FLAG_INCLUDE_LOCATION_INFO) {
                override fun onAvailable(network: Network) = handleWifiAvailable(network)
                override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) =
                    handleWifiCapsChanged(network, networkCapabilities)
                override fun onLost(network: Network) = handleWifiLost(network)
            }
        }
        return networkCallback(isWifi = true)
    }

    fun updateSettings(
        context: Context,
        onCellular: Boolean,
        offWifi: Boolean,
        startOnBoot: Boolean,
        trustedWifiOnly: Boolean? = null,
        onUntrustedWifi: Boolean? = null,
        trustedSsids: List<String>? = null,
    ) {
        val ctx = context.applicationContext
        ctx.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE).edit {
            putBoolean(KEY_ON_CELLULAR, onCellular)
            putBoolean(KEY_OFF_WIFI, offWifi)
            putBoolean(KEY_START_ON_BOOT, startOnBoot)
            if (trustedWifiOnly != null) {
                putBoolean(KEY_TRUSTED_WIFI_ONLY, trustedWifiOnly)
            }
            if (onUntrustedWifi != null) {
                putBoolean(KEY_ON_UNTRUSTED_WIFI, onUntrustedWifi)
            }
            if (trustedSsids != null) {
                val arr = JSONArray()
                for (item in trustedSsids) {
                    val clean = normalizeSsidName(item)
                    if (clean != null) arr.put(clean)
                }
                putString(KEY_TRUSTED_SSIDS, arr.toString())
            }
        }
        if (started) {
            scheduleEvaluate()
        }
    }

    fun notifyManualAction() {
        lastManualActionElapsedMs = SystemClock.elapsedRealtime()
    }

    fun shouldStartOnBoot(context: Context): Boolean =
        readBool(context.applicationContext, KEY_START_ON_BOOT)

    private fun readBool(context: Context, key: String): Boolean {
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        if (nativePrefs.contains(key)) {
            return nativePrefs.getBoolean(key, false)
        }
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val versionedKey = "flutter.${key}_v1"
        if (flutterPrefs.contains(versionedKey)) {
            return flutterPrefs.getBoolean(versionedKey, false)
        }
        return flutterPrefs.getBoolean("flutter.$key", false)
    }

    private fun readTrustedSsids(context: Context): Set<String> {
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val raw = nativePrefs.getString(KEY_TRUSTED_SSIDS, null).orEmpty()
        if (raw.isEmpty()) return emptySet()
        return runCatching {
            val arr = JSONArray(raw)
            val set = linkedSetOf<String>()
            for (i in 0 until arr.length()) {
                normalizeSsidName(arr.optString(i))?.let { set.add(it) }
            }
            set
        }.getOrDefault(emptySet())
    }

    private fun isValidatedWifiCapabilities(caps: NetworkCapabilities?): Boolean {
        if (caps == null) return false
        val validated = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        val captivePortal = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL)
        val notSuspended = Build.VERSION.SDK_INT < Build.VERSION_CODES.P ||
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED)
        return isUsableValidatedWifi(
            validated = validated,
            captivePortal = captivePortal,
            notSuspended = notSuspended,
        )
    }

    private fun extractSsidFromCapabilities(caps: NetworkCapabilities?): String? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val info = caps?.transportInfo as? WifiInfo
            val parsed = normalizeSsidName(info?.ssid)
            if (parsed != null) return parsed
        }
        return null
    }

    @Suppress("DEPRECATION")
    private fun resolveFallbackSsid(context: Context): String? {
        val granted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) return null
        val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return null
        return normalizeSsidName(wm.connectionInfo?.ssid)
    }

    private fun handleWifiAvailable(network: Network) {
        val cm = appContext?.getSystemService(ConnectivityManager::class.java)
        val caps = cm?.getNetworkCapabilities(network)
        val valid = isValidatedWifiCapabilities(caps)
        val ssid = extractSsidFromCapabilities(caps)
        synchronized(lock) {
            wifiValidStates[network] = valid
            if (ssid != null) {
                wifiSsids[network] = ssid
            }
        }
        appContext?.let { com.follow.clash.tether.AdbTetherLauncher.ensureDaemonWarmAsync(it) }
        scheduleEvaluate()
    }

    private fun handleWifiCapsChanged(network: Network, networkCapabilities: NetworkCapabilities) {
        val valid = isValidatedWifiCapabilities(networkCapabilities)
        val ssid = extractSsidFromCapabilities(networkCapabilities)
        val changed = synchronized(lock) {
            val previousValid = wifiValidStates[network]
            val previousSsid = wifiSsids[network]
            wifiValidStates[network] = valid
            if (ssid != null) {
                wifiSsids[network] = ssid
            }
            previousValid != valid || (ssid != null && ssid != previousSsid)
        }
        if (changed) {
            scheduleEvaluate()
        }
    }

    private fun handleWifiLost(network: Network) {
        synchronized(lock) {
            wifiValidStates.remove(network)
            wifiSsids.remove(network)
        }
        scheduleEvaluate()
    }

    private fun networkCallback(isWifi: Boolean) = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            if (isWifi) {
                handleWifiAvailable(network)
                return
            }
            synchronized(lock) {
                cellularNetworks.add(network)
            }
            scheduleEvaluate()
        }

        override fun onCapabilitiesChanged(
            network: Network,
            networkCapabilities: NetworkCapabilities,
        ) {
            if (isWifi) {
                handleWifiCapsChanged(network, networkCapabilities)
            }
        }

        override fun onLost(network: Network) {
            if (isWifi) {
                handleWifiLost(network)
                return
            }
            synchronized(lock) {
                cellularNetworks.remove(network)
            }
            scheduleEvaluate()
        }
    }

    private fun scheduleEvaluate() {
        mainHandler.removeCallbacks(evaluateRunnable)
        mainHandler.postDelayed(evaluateRunnable, DEBOUNCE_MS)
    }

    private fun evaluateTransition() {
        val ctx = appContext ?: return
        val onCellular = readBool(ctx, KEY_ON_CELLULAR)
        val offWifi = readBool(ctx, KEY_OFF_WIFI)
        val trustedWifiOnly = readBool(ctx, KEY_TRUSTED_WIFI_ONLY)
        val onUntrustedWifi = readBool(ctx, KEY_ON_UNTRUSTED_WIFI)
        if (!onCellular && !offWifi && !onUntrustedWifi) return

        val lastManual = lastManualActionElapsedMs
        if (lastManual > 0L && SystemClock.elapsedRealtime() - lastManual < MANUAL_COOLDOWN_MS) {
            return
        }

        val hasValidatedWifi: Boolean
        val hasCellular: Boolean
        val trackedSsid: String?
        synchronized(lock) {
            hasValidatedWifi = wifiValidStates.values.any { it }
            hasCellular = cellularNetworks.isNotEmpty()
            trackedSsid = wifiSsids.entries
                .firstOrNull { wifiValidStates[it.key] == true }
                ?.value
                ?: wifiSsids.values.firstOrNull()
        }
        val currentSsid = trackedSsid ?: if (hasValidatedWifi) resolveFallbackSsid(ctx) else null
        val trustedSsids = readTrustedSsids(ctx)

        when (
            decideAutoVpnAction(
                onCellular = onCellular,
                offWifi = offWifi,
                hasValidatedWifi = hasValidatedWifi,
                hasCellular = hasCellular,
                isRunRequested = ServiceState.isRunRequested,
                hotspotActive = com.follow.clash.tether.ShizukuTetherManager.isActive() ||
                    RootHotspotManager.isActive,
                trustedWifiOnly = trustedWifiOnly,
                trustedSsids = trustedSsids,
                currentWifiSsid = currentSsid,
                onUntrustedWifi = onUntrustedWifi,
            )
        ) {
            AutoVpnAction.START -> {
                if (VpnService.prepare(ctx) == null) {
                    GlobalState.launch {
                        runCatching { ServiceState.handleStartAction() }
                            .onFailure { GlobalState.log("AutoVpn start failed: $it") }
                    }
                }
            }
            AutoVpnAction.STOP -> {
                GlobalState.launch {
                    ServiceState.handleStopAction()
                }
            }
            AutoVpnAction.NONE -> Unit
        }
    }
}
