package com.follow.clash.service

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.ProxyInfo
import android.os.Binder
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import androidx.core.content.getSystemService
import com.follow.clash.common.AccessControlMode
import com.follow.clash.common.GlobalState
import com.follow.clash.common.RunId
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.R as CommonR
import com.follow.clash.core.Core
import com.follow.clash.core.TunOptions
import com.follow.clash.service.models.CIDR
import com.follow.clash.service.models.VpnOptions
import com.follow.clash.service.models.getIpv4RouteAddress
import com.follow.clash.service.models.getIpv6RouteAddress
import com.follow.clash.service.models.toCIDR
import com.follow.clash.service.models.tunMtu
import com.follow.clash.service.modules.ServiceModules
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.ConcurrentHashMap
import android.net.VpnService as SystemVpnService

internal fun resolveTunDns(
    dnsHijacking: Boolean,
    ipv6: Boolean,
    unvalidatedCellular: Boolean,
): List<String> {
    if (dnsHijacking || !ipv6 || unvalidatedCellular) {
        return buildList {
            add(VPN_NET_ANY)
            if (ipv6) add(VPN_NET_ANY6)
        }
    }
    return buildList {
        add(VPN_DNS)
        if (ipv6) add(VPN_DNS6)
    }
}

internal fun shouldAllowBypass(
    allowBypass: Boolean,
    ipv6: Boolean,
    unvalidatedCellular: Boolean,
): Boolean = allowBypass && ipv6 && !unvalidatedCellular

internal fun shouldAllowMainTunQuic(
    optimize4gPreset: Boolean,
    speedBoostPreset: Boolean,
): Boolean = speedBoostPreset && !optimize4gPreset

private fun readAllowMainTunQuic(context: Context): Boolean =
    runCatching {
        val prefs = context.applicationContext.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE,
        )
        shouldAllowMainTunQuic(
            optimize4gPreset = prefs.getBoolean("flutter.optimize_4g_preset", false),
            speedBoostPreset = prefs.getBoolean("flutter.speed_boost_preset_v1", false),
        )
    }.getOrDefault(false)

private const val VPN_DNS = "198.18.0.2"
private const val VPN_DNS6 = "fdfe:dcba:9876::2"
private const val VPN_NET_ANY = "0.0.0.0"
private const val VPN_NET_ANY6 = "::"

class VpnService : SystemVpnService(), ManagedService, RunResources {
    private val modules = ServiceModules(this)
    private val runs = ManagedRuns(this)
    private val binder = LocalBinder()

    @Volatile
    private var revoking = false

    @Volatile
    private var restartingInPlace = false

    override fun onCreate() {
        super.onCreate()
        currentInstance = this
    }

    override fun onDestroy() {
        try {
            runs.end()
        } finally {
            clearForegroundPlaceholder()
            if (currentInstance === this) {
                currentInstance = null
            }
            if (activeInstance === this) {
                activeInstance = null
            }
            super.onDestroy()
        }
    }

    private val connectivity by lazy {
        getSystemService<ConnectivityManager>()
    }
    private val uidPackageNameMap = ConcurrentHashMap<Int, String>()

    private fun resolveUid(
        protocol: Int,
        source: InetSocketAddress,
        target: InetSocketAddress,
    ): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return -1
        }
        return connectivity?.getConnectionOwnerUid(protocol, source, target) ?: -1
    }

    private fun resolvePackage(uid: Int): String {
        val cached = uidPackageNameMap[uid]
        if (cached != null) return cached
        val packageName = packageManager
            .getPackagesForUid(uid)
            ?.firstOrNull()
            ?.takeIf { it.isNotEmpty() }
            .orEmpty()
        return uidPackageNameMap.putIfAbsent(uid, packageName) ?: packageName
    }

    private val VpnOptions.tunAddress
        get(): List<String> = buildList {
            add(IPV4_ADDRESS)
            if (ipv6) add(IPV6_ADDRESS)
        }

    private val VpnOptions.tunDns
        get(): List<String> = resolveTunDns(
            dnsHijacking = dnsHijacking,
            ipv6 = ipv6,
            unvalidatedCellular = NetworkObserver.isActiveNetworkUnvalidatedCellular(),
        )

    override fun onLowMemory() {
        lowCoreMemory()
        super.onLowMemory()
    }

    override fun onTrimMemory(level: Int) {
        trimCoreMemory(level)
        super.onTrimMemory(level)
    }

    inner class LocalBinder : Binder() {
        val service: VpnService
            get() = this@VpnService
    }

    override fun onBind(intent: Intent): IBinder? =
        if (intent.action == SystemVpnService.SERVICE_INTERFACE) {
            super.onBind(intent)
        } else {
            binder
        }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Android starts always-on VPN or sticky restarts through this callback instead of
        // FlClash's bound-service path. Satisfy Android 12-16 FGS timing immediately.
        val isActive = modules.isStarted || runs.isActive
        val plan = resolveVpnStartCommand(
            hasIntent = intent != null,
            action = intent?.action,
            isActive = isActive,
        )
        if (plan.promotePlaceholder) {
            ensureForegroundPlaceholder()
        }
        if (plan.notifyStartRequested) {
            notifyVpnStartRequested()
        }
        if (plan.stopSelf) {
            stopSelf(startId)
        }
        return plan.startMode
    }

    override fun onRevoke() {
        revoking = true
        val revoked = try {
            runs.end()
        } finally {
            clearForegroundPlaceholder()
            revoking = false
            stopSelf()
        }
        ServiceRuntimeHooks.notifyVpnRevoked(this)
        revoked?.let(::notifyVpnRevoked)
    }

    override fun openTunnel(options: VpnOptions): Tunnel {
        val unvalidatedCellular = NetworkObserver.isActiveNetworkUnvalidatedCellular()
        val fd = with(Builder()) {
            addAddressAndRoutes(options)
            addDnsServers(options)
            setMtu(options.tunMtu)
            configureAccessControl(options)
            setSession(getString(CommonR.string.app_name))
            setBlocking(false)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                setMetered(false)
            }
            if (shouldAllowBypass(options.allowBypass, options.ipv6, unvalidatedCellular)) {
                allowBypass()
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && options.systemProxy) {
                GlobalState.log("Enable VPN HTTP proxy")
                setHttpProxy(
                    ProxyInfo.buildDirectProxy(
                        LOCAL_HOST,
                        options.port,
                        options.bypassDomain,
                    ),
                )
            }
            activeInstance = this@VpnService
            establish()?.detachFd()
                ?: run {
                    if (activeInstance === this@VpnService) {
                        activeInstance = null
                    }
                    error("VPN establishment was rejected by the system")
                }
        }
        return object : Tunnel {
            override fun attach() {
                Core.startTun(
                    fd = fd,
                    protect = this@VpnService::protect,
                    resolveUid = this@VpnService::resolveUid,
                    resolvePackage = this@VpnService::resolvePackage,
                    options = TunOptions(
                        mtu = options.tunMtu,
                        address = options.tunAddress,
                        dns = options.tunDns,
                        congestionController = options.congestionController,
                        allowQuic = readAllowMainTunQuic(this@VpnService),
                    ),
                )
                NetworkObserver.setUnderlyingNetworkListener { network ->
                    runCatching {
                        setUnderlyingNetworks(network?.let { arrayOf(it) })
                    }
                }
                ServiceRuntimeHooks.notifyVpnStarted(this@VpnService)
            }

            override fun discard() {
                if (activeInstance === this@VpnService) {
                    activeInstance = null
                }
                ParcelFileDescriptor.adoptFd(fd).close()
            }

            override fun detach() {
                if (activeInstance === this@VpnService) {
                    activeInstance = null
                }
                NetworkObserver.setUnderlyingNetworkListener(null)
                runCatching { setUnderlyingNetworks(null) }
                try {
                    Core.stopTun()
                } finally {
                    if (!revoking && !restartingInPlace) {
                        ServiceRuntimeHooks.notifyVpnStopped(this@VpnService)
                    }
                }
            }
        }
    }

    private fun Builder.addAddressAndRoutes(options: VpnOptions) {
        val ipv4Address = IPV4_ADDRESS.toCIDR()
        addAddress(ipv4Address.address, ipv4Address.prefixLength)
        addRoutes(
            routes = options::getIpv4RouteAddress,
            fallbackAddress = VPN_NET_ANY,
            routeAll = options.routeAddress.isEmpty(),
        )

        if (options.ipv6) {
            try {
                val ipv6Address = IPV6_ADDRESS.toCIDR()
                addAddress(ipv6Address.address, ipv6Address.prefixLength)
            } catch (_: Exception) {
                GlobalState.log("IPv6 VPN address is not supported")
            }
            addRoutes(
                routes = options::getIpv6RouteAddress,
                fallbackAddress = VPN_NET_ANY6,
                routeAll = options.routeAddress.isEmpty(),
            )
        }
    }

    // Flutter lists every family it routes, so a family missing from a
    // non-empty list is one whose routes were all excluded.
    private fun Builder.addRoutes(
        routes: () -> List<CIDR>,
        fallbackAddress: String,
        routeAll: Boolean,
    ) {
        val routeList = runCatching(routes).getOrNull()
        if (routeAll || routeList == null) {
            addRoute(fallbackAddress, 0)
            return
        }
        try {
            routeList.forEach { route ->
                addRoute(route.address, route.prefixLength)
            }
        } catch (_: Exception) {
            addRoute(fallbackAddress, 0)
        }
    }

    private fun Builder.addDnsServers(options: VpnOptions) {
        addDnsServer(VPN_DNS)
        if (options.ipv6) {
            addDnsServer(VPN_DNS6)
        }
    }

    private fun Builder.configureAccessControl(options: VpnOptions) {
        val accessControl = options.accessControlProps
        if (!accessControl.enable) return
        when (accessControl.mode) {
            AccessControlMode.ACCEPT_SELECTED -> {
                (accessControl.acceptList + packageName).forEach { name ->
                    addApplication(name, ::addAllowedApplication)
                }
            }

            AccessControlMode.REJECT_SELECTED -> {
                (accessControl.rejectList - packageName).forEach { name ->
                    addApplication(name, ::addDisallowedApplication)
                }
            }
        }
    }

    // A selected package that was uninstalled since must not veto the whole tunnel.
    private fun addApplication(name: String, add: (String) -> Builder) {
        try {
            add(name)
        } catch (_: PackageManager.NameNotFoundException) {
            GlobalState.log("Access control skipped an uninstalled package: $name")
        }
    }

    override fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean) {
        val replacingActive = runs.isActive
        if (replacingActive) {
            restartingInPlace = true
            ServiceRuntimeHooks.notifyVpnRestarting(this)
        }
        try {
            runs.start(run, options, admitted)
        } finally {
            restartingInPlace = false
        }
    }

    override fun holds(run: RunId): Boolean = runs.holds(run)

    override fun stop() {
        try {
            runs.end()
        } finally {
            clearForegroundPlaceholder()
            stopSelf()
        }
    }

    override fun startModules() = modules.start()

    override fun stopModules() = modules.stop()

    companion object {
        @Volatile
        private var currentInstance: VpnService? = null

        @Volatile
        private var activeInstance: VpnService? = null

        fun stopActive() {
            val current = currentInstance
            val active = activeInstance
            current?.stop()
            if (active != null && active !== current) {
                active.stop()
            }
        }

        fun protectSocket(socket: Socket): Boolean {
            val svc = activeInstance ?: return false
            return runCatching { svc.protect(socket) }.getOrDefault(false)
        }

        // mihomo's own TUN default: 198.18.0.0/15 is benchmarking space no LAN
        // uses, and its fake-ip pool starts at .4, past this /30.
        private const val IPV4_ADDRESS = "198.18.0.1/30"
        private const val IPV6_ADDRESS = "fdfe:dcba:9876::1/126"
        private const val LOCAL_HOST = "127.0.0.1"
    }
}
