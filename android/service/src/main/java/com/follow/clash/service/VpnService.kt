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
import com.follow.clash.service.models.VpnOptions
import com.follow.clash.service.models.configureTun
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

internal fun shouldAllowMainTunQuic(optimize4gPreset: Boolean): Boolean = !optimize4gPreset

private fun readAllowMainTunQuic(context: Context): Boolean =
    runCatching {
        val prefs = context.applicationContext.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE,
        )
        shouldAllowMainTunQuic(
            optimize4gPreset = prefs.getBoolean("flutter.optimize_4g_preset", true),
        )
    }.getOrDefault(false)

private const val VPN_DNS = "198.18.0.2"
private const val VPN_DNS6 = "fdfe:dcba:9876::2"
private const val VPN_NET_ANY = "0.0.0.0"
private const val VPN_NET_ANY6 = "::"
private const val STANDBY_ADDR = "198.18.0.1"
private const val STANDBY_PREFIX = 30

class VpnService : SystemVpnService(), ManagedService, RunResources {
    private val modules = ServiceModules(this)
    private val runs = ManagedRuns(this)
    private val binder = LocalBinder()

    @Volatile
    private var revoking = false

    @Volatile
    private var restartingInPlace = false

    @Volatile
    private var standbyFd: ParcelFileDescriptor? = null

    val isInStandby: Boolean
        get() = standbyFd != null

    private fun closeStandbyFd() {
        val existing = standbyFd
        standbyFd = null
        runCatching { existing?.close() }
    }

    /**
     * Enters Zero-Route Standby: atomically swaps the active TUN interface for a
     * local-only interface with NO default routes and stops the Core TUN stack so
     * trusted Wi-Fi flows natively without tearing down the VpnService session.
     */
    fun enterStandby(): Boolean {
        if (!runs.isActive) return false
        if (standbyFd != null) return true
        val pfd = runCatching {
            with(Builder()) {
                addAddress(STANDBY_ADDR, STANDBY_PREFIX)
                setMtu(1500)
                setSession("${getString(CommonR.string.app_name)} (Standby)")
                setBlocking(false)
                allowBypass()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    setMetered(false)
                }
                establish()
            }
        }.getOrNull() ?: return false
        standbyFd = pfd
        NetworkObserver.setUnderlyingNetworkListener(null)
        runCatching { setUnderlyingNetworks(null) }
        runCatching { Core.stopTun() }
        GlobalState.log("VpnService entered Zero-Route Standby")
        return true
    }

    override fun onCreate() {
        super.onCreate()
        currentInstance = this
    }

    override fun onDestroy() {
        try {
            closeStandbyFd()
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
            proxyActive = ProxyService.isActive,
        )
        if (plan.promotePlaceholder) {
            ensureForegroundPlaceholder()
        }
        if (plan.notifyStartRequested) {
            notifyVpnStartRequested()
        }
        if (plan.stopSelf) {
            clearForegroundPlaceholder()
            stopSelf(startId)
        }
        return plan.startMode
    }

    override fun onRevoke() {
        revoking = true
        val revoked = try {
            closeStandbyFd()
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
        val builder = Builder()
        val tun = options.configureTun(
            addAddress = { ip, prefix -> builder.addAddress(ip, prefix) },
            addRoute = { ip, prefix -> builder.addRoute(ip, prefix) },
            addDns = { builder.addDnsServer(it) },
            onIpv6Failure = { GlobalState.log("IPv6 VPN address rejected, disabling IPv6: $it") },
            unvalidatedCellular = unvalidatedCellular,
        )
        val fd = with(builder) {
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
                ?.also { closeStandbyFd() }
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
                        address = tun.address,
                        dns = tun.dns,
                        congestionController = options.congestionController,
                        allowQuic = options.allowQuic ?: readAllowMainTunQuic(this@VpnService),
                    ),
                )
                NetworkObserver.setUnderlyingNetworkListener { network ->
                    runCatching {
                        setUnderlyingNetworks(network?.let { arrayOf(it) })
                    }
                }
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
            closeStandbyFd()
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

        val isStandbyActive: Boolean
            get() = currentInstance?.isInStandby == true

        fun enterActiveStandby(): Boolean = currentInstance?.enterStandby() == true

        fun isAlwaysOnLockdown(context: Context): Boolean {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val activeLockdown = runCatching { currentInstance?.isLockdownEnabled == true }
                    .getOrDefault(false)
                if (activeLockdown) return true
            }
            return runCatching {
                android.provider.Settings.Secure.getInt(
                    context.contentResolver,
                    "always_on_vpn_lockdown",
                    0,
                ) == 1
            }.getOrDefault(false)
        }

        internal fun stopIfIdle() {
            val current = currentInstance ?: return
            if (!current.modules.isStarted && !current.runs.isActive) {
                current.stop()
            }
        }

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

        private const val LOCAL_HOST = "127.0.0.1"
    }
}
