package com.follow.clash

import android.Manifest
import android.app.Application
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
import android.os.SystemClock
import androidx.core.content.ContextCompat
import androidx.core.content.edit
import com.follow.clash.common.GlobalState
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postAlertNotification
import com.google.gson.JsonArray
import com.google.gson.JsonParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

internal enum class AutoVpnAction {
    NONE,
    START,
    STOP,
    STANDBY,
}

private const val UNKNOWN_SSID_SENTINEL = "<unknown ssid>"

internal fun isUsableValidatedWifi(
    validated: Boolean,
    captivePortal: Boolean,
    notSuspended: Boolean,
): Boolean = validated && !captivePortal && notSuspended

internal fun normalizeSsidName(raw: String?): String? {
    val clean = raw?.trim()?.removeSurrounding("\"")?.trim().orEmpty()
    if (clean.isEmpty() || clean == UNKNOWN_SSID_SENTINEL || clean == "0x") {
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

internal fun resolveAutoVpnBool(
    nativeLookup: (String) -> Boolean?,
    flutterLookup: (String) -> Boolean?,
    key: String,
): Boolean {
    nativeLookup(key)?.let { return it }
    flutterLookup("flutter.${key}_v1")?.let { return it }
    flutterLookup("flutter.$key")?.let { return it }
    return false
}

internal fun shouldPostAutoVpnBlockedAlert(
    lastAlertElapsedMs: Long,
    nowElapsedMs: Long,
    cooldownMs: Long = 60_000L,
): Boolean = lastAlertElapsedMs <= 0L || nowElapsedMs - lastAlertElapsedMs >= cooldownMs

internal fun remainingManualCooldownMs(
    lastManualElapsedMs: Long,
    nowElapsedMs: Long,
    cooldownMs: Long = 45_000L,
): Long {
    if (lastManualElapsedMs <= 0L) return 0L
    val elapsed = nowElapsedMs - lastManualElapsedMs
    return if (elapsed < cooldownMs) cooldownMs - elapsed else 0L
}

internal fun isVpnConsentRequired(vpnEnabled: Boolean, vpnPrepareNeeded: Boolean): Boolean =
    vpnEnabled && vpnPrepareNeeded

internal fun registerAutoVpnCallbacksSafely(
    registerWifi: () -> Unit,
    registerCellular: () -> Unit,
    unregisterWifi: () -> Unit,
    onFailure: (Throwable) -> Unit = {},
): Boolean {
    var wifiRegistered = false
    return try {
        registerWifi()
        wifiRegistered = true
        registerCellular()
        true
    } catch (error: Throwable) {
        if (wifiRegistered) {
            runCatching { unregisterWifi() }
        }
        onFailure(error)
        false
    }
}

internal fun encodeTrustedSsids(ssids: List<String>): String {
    val array = JsonArray()
    val seen = linkedSetOf<String>()
    for (item in ssids) {
        val clean = normalizeSsidName(item) ?: continue
        if (seen.add(clean)) {
            array.add(clean)
        }
    }
    return array.toString()
}

internal fun parseTrustedSsids(raw: String?): Set<String> {
    val trimmed = raw?.trim().orEmpty()
    if (trimmed.isEmpty()) return emptySet()
    return runCatching {
        val element = JsonParser.parseString(trimmed)
        if (!element.isJsonArray) return emptySet()
        val set = linkedSetOf<String>()
        for (item in element.asJsonArray) {
            if (!item.isJsonPrimitive) continue
            normalizeSsidName(item.asString)?.let(set::add)
        }
        set
    }.getOrDefault(emptySet())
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
    isStandbyActive: Boolean = false,
    preferZeroRouteStandby: Boolean = false,
): AutoVpnAction {
    fun pauseOrStopAction(): AutoVpnAction {
        if (!isRunRequested) return AutoVpnAction.NONE
        if (hotspotActive) {
            return if (isStandbyActive) AutoVpnAction.START else AutoVpnAction.NONE
        }
        if (preferZeroRouteStandby) {
            return if (isStandbyActive) AutoVpnAction.NONE else AutoVpnAction.STANDBY
        }
        return AutoVpnAction.STOP
    }

    fun startOrResumeAction(): AutoVpnAction =
        if (!isRunRequested || isStandbyActive) AutoVpnAction.START else AutoVpnAction.NONE

    if (hasValidatedWifi) {
        val knownSsid = normalizeSsidName(currentWifiSsid) != null
        val trusted = isSsidTrusted(currentWifiSsid, trustedSsids)
        if (trustedWifiOnly && trustedSsids.isNotEmpty()) {
            if (trusted) {
                return if (offWifi) {
                    pauseOrStopAction()
                } else if (isStandbyActive) {
                    AutoVpnAction.START
                } else {
                    AutoVpnAction.NONE
                }
            }
            if ((knownSsid && (onUntrustedWifi || isStandbyActive)) ||
                (isStandbyActive && (!offWifi || hotspotActive))
            ) {
                return startOrResumeAction()
            }
            return AutoVpnAction.NONE
        }
        if (onUntrustedWifi && knownSsid && !trusted) {
            return startOrResumeAction()
        }
        if (offWifi) {
            return pauseOrStopAction()
        }
        if (isStandbyActive) {
            return startOrResumeAction()
        }
        return AutoVpnAction.NONE
    }
    if ((onCellular || (isStandbyActive && isRunRequested)) && hasCellular) {
        return startOrResumeAction()
    }
    return AutoVpnAction.NONE
}

object AutoVpnController {
    private const val NATIVE_PREFS = "flclash_auto_vpn"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    internal const val KEY_ON_CELLULAR = "auto_vpn_on_cellular"
    internal const val KEY_OFF_WIFI = "auto_vpn_off_wifi"
    internal const val KEY_START_ON_BOOT = "auto_start_on_boot"
    internal const val KEY_TRUSTED_WIFI_ONLY = "auto_vpn_trusted_wifi_only"
    internal const val KEY_ON_UNTRUSTED_WIFI = "auto_vpn_on_untrusted_wifi"
    internal const val KEY_STANDBY_ON_WIFI = "auto_vpn_standby_on_wifi"
    private const val KEY_TRUSTED_SSIDS = "auto_vpn_trusted_ssids"
    private const val DEBOUNCE_MS = 1_000L
    private const val MANUAL_COOLDOWN_MS = 45_000L
    private const val AUTO_VPN_BLOCKED_ALERT_ID = 9325
    private const val BLOCKED_ALERT_COOLDOWN_MS = 60_000L

    private val lock = Any()
    private val wifiValidStates = mutableMapOf<Network, Boolean>()
    private val wifiSsids = mutableMapOf<Network, String>()
    private val cellularNetworks = mutableSetOf<Network>()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val evaluateRunnable = Runnable {
        GlobalState.launch(Dispatchers.IO) {
            runCatching { evaluateTransition() }
        }
    }

    @Volatile
    private var appContext: Context? = null

    @Volatile
    private var started = false

    @Volatile
    private var starting = false

    @Volatile
    private var lastManualActionElapsedMs = 0L

    @Volatile
    private var pendingNetworkTransition = false

    @Volatile
    private var lastBlockedAlertElapsedMs = 0L

    fun launch() {
        start(GlobalState.application)
    }

    fun start(context: Context) {
        val ctx = context.applicationContext
        appContext = ctx
        synchronized(lock) {
            if (started || starting) return
            starting = true
        }
        val cm = ctx.getSystemService(ConnectivityManager::class.java)
        if (cm == null) {
            synchronized(lock) { starting = false }
            return
        }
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

        var wifiCb: ConnectivityManager.NetworkCallback? = null
        val cellCb = networkCallback(isWifi = false)
        val registered = registerAutoVpnCallbacksSafely(
            registerWifi = {
                val cb = createWifiCallback()
                cm.registerNetworkCallback(wifiRequest, cb)
                wifiCb = cb
            },
            registerCellular = { cm.registerNetworkCallback(cellularRequest, cellCb) },
            unregisterWifi = { wifiCb?.let { cb -> runCatching { cm.unregisterNetworkCallback(cb) } } },
            onFailure = { error -> GlobalState.log("AutoVpnController register failed: $error") },
        )

        synchronized(lock) {
            starting = false
            started = registered
        }
        if (registered &&
            seedInitialNetworks(cm) &&
            (readBool(ctx, KEY_ON_CELLULAR) ||
                readBool(ctx, KEY_OFF_WIFI) ||
                readBool(ctx, KEY_ON_UNTRUSTED_WIFI))
        ) {
            scheduleEvaluate()
        }
    }

    @Suppress("DEPRECATION")
    private fun seedInitialNetworks(cm: ConnectivityManager): Boolean {
        val networks = runCatching { cm.allNetworks }.getOrNull() ?: return false
        var sawAny = false
        for (network in networks) {
            val caps = runCatching { cm.getNetworkCapabilities(network) }.getOrNull() ?: continue
            if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) ||
                !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) ||
                !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
            ) {
                continue
            }
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
                val valid = isValidatedWifiCapabilities(caps)
                val ssid = extractSsidFromCapabilities(caps)
                synchronized(lock) {
                    wifiValidStates[network] = valid
                    if (ssid != null) {
                        wifiSsids[network] = ssid
                    }
                }
                sawAny = true
            } else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
                synchronized(lock) {
                    cellularNetworks.add(network)
                }
                sawAny = true
            }
        }
        return sawAny
    }

    private fun createWifiCallback(): ConnectivityManager.NetworkCallback {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return object : ConnectivityManager.NetworkCallback(FLAG_INCLUDE_LOCATION_INFO) {
                override fun onAvailable(network: Network) = handleWifiAvailable(network)

                override fun onCapabilitiesChanged(
                    network: Network,
                    networkCapabilities: NetworkCapabilities,
                ) = handleWifiCapsChanged(network, networkCapabilities)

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
        standbyOnWifi: Boolean? = null,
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
                putString(KEY_TRUSTED_SSIDS, encodeTrustedSsids(trustedSsids))
            }
            if (standbyOnWifi != null) {
                putBoolean(KEY_STANDBY_ON_WIFI, standbyOnWifi)
            }
        }
        if (started) {
            scheduleEvaluate()
        }
    }

    fun notifyManualAction() {
        lastManualActionElapsedMs = SystemClock.elapsedRealtime()
        pendingNetworkTransition = false
        mainHandler.removeCallbacks(evaluateRunnable)
    }

    fun shouldStartOnBoot(context: Context): Boolean =
        readBool(context.applicationContext, KEY_START_ON_BOOT)

    fun isVpnModeEnabled(context: Context): Boolean {
        val app = context.applicationContext as? Application
        val fromShared = app?.sharedState?.vpnOptions?.enable
        if (fromShared != null) return fromShared
        return runCatching {
            val raw = context.applicationContext
                .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                .getString("flutter.config", null)
                ?: return@runCatching true
            val root = JsonParser.parseString(raw).asJsonObject
            root.getAsJsonObject("vpnProps")
                ?.get("enable")
                ?.takeUnless { it.isJsonNull }
                ?.asBoolean
                ?: true
        }.getOrDefault(true)
    }

    private fun readBool(context: Context, key: String): Boolean {
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        return resolveAutoVpnBool(
            nativeLookup = { k -> if (nativePrefs.contains(k)) nativePrefs.getBoolean(k, false) else null },
            flutterLookup = { k -> if (flutterPrefs.contains(k)) flutterPrefs.getBoolean(k, false) else null },
            key = key,
        )
    }

    private fun readTrustedSsids(context: Context): Set<String> {
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        return parseTrustedSsids(nativePrefs.getString(KEY_TRUSTED_SSIDS, null))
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
        if (!started) return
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
        pendingNetworkTransition = true
        scheduleEvaluate()
    }

    private fun handleWifiCapsChanged(network: Network, networkCapabilities: NetworkCapabilities) {
        if (!started) return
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
            pendingNetworkTransition = true
            scheduleEvaluate()
        }
    }

    private fun handleWifiLost(network: Network) {
        if (!started) return
        synchronized(lock) {
            wifiValidStates.remove(network)
            wifiSsids.remove(network)
        }
        pendingNetworkTransition = true
        scheduleEvaluate()
    }

    private fun networkCallback(isWifi: Boolean) = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            if (!started) return
            if (isWifi) {
                handleWifiAvailable(network)
                return
            }
            synchronized(lock) {
                cellularNetworks.add(network)
            }
            pendingNetworkTransition = true
            scheduleEvaluate()
        }

        override fun onCapabilitiesChanged(
            network: Network,
            networkCapabilities: NetworkCapabilities,
        ) {
            if (!started) return
            if (isWifi) {
                handleWifiCapsChanged(network, networkCapabilities)
            }
        }

        override fun onLost(network: Network) {
            if (!started) return
            if (isWifi) {
                handleWifiLost(network)
                return
            }
            synchronized(lock) {
                cellularNetworks.remove(network)
            }
            pendingNetworkTransition = true
            scheduleEvaluate()
        }
    }

    private fun scheduleEvaluate(delayMs: Long = DEBOUNCE_MS) {
        mainHandler.removeCallbacks(evaluateRunnable)
        mainHandler.postDelayed(evaluateRunnable, delayMs.coerceAtLeast(DEBOUNCE_MS))
    }

    private fun evaluateTransition() {
        if (!started) return
        val ctx = appContext ?: return
        val onCellular = readBool(ctx, KEY_ON_CELLULAR)
        val offWifi = readBool(ctx, KEY_OFF_WIFI)
        val trustedWifiOnly = readBool(ctx, KEY_TRUSTED_WIFI_ONLY)
        val onUntrustedWifi = readBool(ctx, KEY_ON_UNTRUSTED_WIFI)
        val isStandbyActive = com.follow.clash.service.VpnService.isStandbyActive
        if (!onCellular && !offWifi && !onUntrustedWifi && !isStandbyActive) {
            pendingNetworkTransition = false
            return
        }

        val remainingCooldown = remainingManualCooldownMs(
            lastManualElapsedMs = lastManualActionElapsedMs,
            nowElapsedMs = SystemClock.elapsedRealtime(),
            cooldownMs = MANUAL_COOLDOWN_MS,
        )
        if (remainingCooldown > 0L) {
            if (pendingNetworkTransition) {
                scheduleEvaluate(delayMs = remainingCooldown)
            }
            return
        }
        pendingNetworkTransition = false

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
        val standbyOnWifi = readBool(ctx, KEY_STANDBY_ON_WIFI)
        val isLockdown = com.follow.clash.service.VpnService.isAlwaysOnLockdown(ctx)

        when (
            decideAutoVpnAction(
                onCellular = onCellular,
                offWifi = offWifi,
                hasValidatedWifi = hasValidatedWifi,
                hasCellular = hasCellular,
                isRunRequested = ServiceState.isRunRequested,
                hotspotActive = com.follow.clash.tether.ShizukuTetherManager.isActive() ||
                    RootHotspotManager.isActive ||
                    RootHotspotManager.isEnableInProgress,
                trustedWifiOnly = trustedWifiOnly,
                trustedSsids = trustedSsids,
                currentWifiSsid = currentSsid,
                onUntrustedWifi = onUntrustedWifi,
                isStandbyActive = isStandbyActive,
                preferZeroRouteStandby = isLockdown || standbyOnWifi,
            )
        ) {
            AutoVpnAction.START -> {
                if (isStandbyActive) {
                    GlobalState.launch(Dispatchers.IO) {
                        val resumed = runCatching { ServiceState.resumeFromStandby() }
                            .onFailure { err ->
                                GlobalState.log("AutoVpn standby resume failed: $err")
                            }
                            .getOrDefault(false)
                        if (!resumed) {
                            notifyBlockedBackgroundStart(ctx)
                        }
                    }
                } else if (!isVpnConsentRequired(
                        vpnEnabled = isVpnModeEnabled(ctx),
                        vpnPrepareNeeded = VpnService.prepare(ctx) != null,
                    )
                ) {
                    GlobalState.launch {
                        val started = runCatching { ServiceState.handleStartActionWithResult() }
                            .onFailure { err ->
                                GlobalState.log("AutoVpn start failed: $err")
                            }
                            .getOrDefault(false)
                        if (!started) {
                            notifyBlockedBackgroundStart(ctx)
                        }
                    }
                } else {
                    notifyBlockedBackgroundStart(ctx)
                }
            }
            AutoVpnAction.STANDBY -> {
                GlobalState.launch(Dispatchers.IO) {
                    val entered = runCatching {
                        com.follow.clash.service.VpnService.enterActiveStandby()
                    }.onFailure { err ->
                        GlobalState.log("AutoVpn standby failed: $err")
                    }.getOrDefault(false)
                    if (!entered && !isLockdown) {
                        runCatching { ServiceState.handleStopAction() }
                            .onFailure { GlobalState.log("AutoVpn stop fallback failed: $it") }
                    }
                }
            }
            AutoVpnAction.STOP -> {
                GlobalState.launch {
                    runCatching { ServiceState.handleStopAction() }
                        .onFailure { GlobalState.log("AutoVpn stop failed: $it") }
                }
            }
            AutoVpnAction.NONE -> Unit
        }
    }

    private fun notifyBlockedBackgroundStart(ctx: Context) {
        val now = SystemClock.elapsedRealtime()
        if (!shouldPostAutoVpnBlockedAlert(lastBlockedAlertElapsedMs, now, BLOCKED_ALERT_COOLDOWN_MS)) {
            return
        }
        lastBlockedAlertElapsedMs = now
        ctx.postAlertNotification(
            id = AUTO_VPN_BLOCKED_ALERT_ID,
            title = ctx.localizedString(
                CommonR.string.auto_vpn_blocked_title,
                "Background VPN start blocked",
            ),
            body = ctx.localizedString(
                CommonR.string.auto_vpn_blocked_body,
                "Android blocked automatic background start. Tap to open FlClash and connect.",
            ),
        )
    }
}
