package com.follow.clash

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.content.ContextCompat
import com.follow.clash.common.GlobalState
import com.follow.clash.common.intent
import com.follow.clash.core.Core
import com.follow.clash.service.ManagedService
import com.follow.clash.service.NetworkObserver
import com.follow.clash.service.ProxyService
import com.follow.clash.service.ServiceConfig
import com.follow.clash.service.VpnService
import com.follow.clash.service.models.VpnOptions
import com.follow.clash.tether.ShizukuTetherManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

object ServiceController {
    private val lock = Mutex()
    private var binding: ManagedServiceBinding? = null

    @Volatile
    internal var runtime: ServiceRuntime? = null
        private set

    private fun clearBinding() {
        binding?.unbind()
        binding = null
    }

    // The Core listens exactly while a run exists, so every path that ends one closes it.
    private fun release() {
        clearBinding()
        runtime = null
        Core.stopListener()
    }

    fun invokeMethod(data: String, callback: (ByteArray) -> Unit): Result<Unit> = runCatching {
        Core.invokeMethod(data) { result ->
            callback(result ?: ByteArray(0))
        }
    }

    suspend fun quickSetup(
        initParams: String,
        setupParams: String,
    ): Result<String> = runCatching {
        NetworkObserver.start()
        val prefs = GlobalState.application
            .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val savedAutoFailover = prefs.getBoolean("flutter.smart_auto_failover_v2", false)
        val savedMemoryMode = prefs.getString("flutter.core_memory_mode_v1", "balanced") ?: "balanced"
        runCatching { Core.setAutoFailover(savedAutoFailover) }
        runCatching { Core.setMemoryMode(savedMemoryMode) }
        suspendCancellableCoroutine { continuation ->
            Core.quickSetup(initParams, setupParams) { result ->
                continuation.resume(result.orEmpty())
            }
        }
    }

    fun setEventListener(callback: ((ByteArray) -> Unit)?): Result<Unit> = runCatching {
        Core.updateEventListener(callback)
    }

    fun setTelemetryPaused(paused: Boolean): Result<Unit> = runCatching {
        Core.setTelemetryPaused(paused)
    }

    fun setAutoFailover(enabled: Boolean): Result<Unit> = runCatching {
        Core.setAutoFailover(enabled)
    }

    fun setMemoryMode(mode: String): Result<Unit> = runCatching {
        Core.setMemoryMode(mode)
    }

    suspend fun start(options: VpnOptions): Boolean = lock.withLock {
        ServiceConfig.updateVpnOptions(options)
        val nextIntent = if (options.enable) {
            VpnService::class.intent
        } else {
            ProxyService::class.intent
        }

        if (binding?.component != nextIntent.component) {
            if (binding != null) {
                tearDownServices()
            }
            lateinit var nextBinding: ManagedServiceBinding
            nextBinding = ManagedServiceBinding(nextIntent) { message ->
                handleServiceDisconnected(nextBinding, message)
            }
            binding = nextBinding
            nextBinding.bind().onFailure { error ->
                GlobalState.log("Unable to bind background service: $error")
                release()
                return@withLock false
            }
        }

        val currentBinding = binding ?: return@withLock false
        if (runtime == null) {
            runCatching {
                val startIntent = Intent(nextIntent).setAction(ManagedService.ACTION_INTERNAL_START)
                ContextCompat.startForegroundService(GlobalState.application, startIntent)
            }.onFailure { error ->
                GlobalState.log("Unable to promote foreground service: $error")
            }
        }
        val result = currentBinding.useService { service -> service.start() }
        if (result.isFailure) {
            GlobalState.log("Unable to start background service: ${result.exceptionOrNull()}")
            val stoppedViaBinding = currentBinding.stopIfConnected()
                .onFailure { error ->
                    GlobalState.log("Unable to clean up failed background service start: $error")
                }
                .getOrDefault(false)
            if (!stoppedViaBinding) {
                VpnService.stopActive()
                ProxyService.stopActive()
            }
            release()
            stopServices()
            return@withLock false
        }

        Core.startListener()
        runtime = ServiceRuntime(
            vpn = options.enable,
            startedAtMillis = runtime?.startedAtMillis ?: System.currentTimeMillis(),
        )
        if (!options.enable) {
            withTimeoutOrNull(2500L) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.stopForVpnLoss(GlobalState.application)
                }
            }
            RootHotspotManager.disableIfActive()
        } else if (ShizukuTetherManager.isSessionActiveFlag(GlobalState.application)) {
            GlobalState.launch(Dispatchers.IO) {
                ShizukuTetherManager.resumeOrHealAfterVpnStart(GlobalState.application)
            }
        } else if (
            (ShizukuTetherManager.isAutoShareOnVpn(GlobalState.application) ||
                ShizukuTetherManager.shouldRestoreSession(GlobalState.application)) &&
            !ShizukuTetherManager.isActive()
        ) {
            GlobalState.launch(Dispatchers.IO) {
                ShizukuTetherManager.start(GlobalState.application, vpnRunning = true)
            }
        }
        true
    }

    suspend fun stop() = lock.withLock {
        if (ShizukuTetherManager.isInVpnRestartGrace()) {
            ShizukuTetherManager.stopForVpnRestart(GlobalState.application)
        } else {
            val stoppedInTime = withTimeoutOrNull(2500L) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.stopIfActive(GlobalState.application)
                }
                true
            }
            if (stoppedInTime == null) {
                GlobalState.log("ShizukuTetherManager.stopIfActive timed out; continuing VPN teardown")
                GlobalState.launch(Dispatchers.IO) {
                    runCatching { ShizukuTetherManager.stopIfActive(GlobalState.application) }
                }
            }
        }
        RootHotspotManager.disableIfActive()
        tearDownServices()
        release()
    }

    private suspend fun tearDownServices() {
        val stoppedViaBinding = binding?.useService { service -> service.stop() }
            ?.onFailure { error ->
                GlobalState.log("Unable to stop background service: $error")
            }
            ?.isSuccess == true
        if (!stoppedViaBinding) {
            VpnService.stopActive()
            ProxyService.stopActive()
        }
        clearBinding()
        stopServices()
    }

    // A service the system started itself — always-on VPN, or the sticky restart
    // after the process was killed — outlives every binding this process holds, so
    // unbinding alone leaves the tunnel up while the app reports it stopped.
    private fun stopServices() {
        listOf(VpnService::class.intent, ProxyService::class.intent).forEach { intent ->
            runCatching { GlobalState.application.stopService(intent) }
                .onFailure { error ->
                    GlobalState.log("Unable to stop ${intent.component?.className}: $error")
                }
        }
    }

    private fun handleServiceDisconnected(
        disconnectedBinding: ManagedServiceBinding,
        message: String,
    ) {
        val token = ServiceState.captureRequestToken()
        GlobalState.launch {
            val wasCurrent = lock.withLock {
                if (binding !== disconnectedBinding) {
                    return@withLock false
                }
                GlobalState.log("Background service disconnected: $message")
                VpnService.stopActive()
                ProxyService.stopActive()
                release()
                stopServices()
                true
            }
            if (wasCurrent) {
                ShizukuTetherManager.onVpnDisconnected(GlobalState.application)
                RootHotspotManager.disableIfActive()
                ServiceState.handleServiceLost(token)
            }
        }
    }
}

private class ManagedServiceBinding(
    private val intent: Intent,
    private val onDisconnected: (String) -> Unit,
) : ServiceConnection {
    val component: ComponentName?
        get() = intent.component

    private val serviceState = MutableStateFlow<Result<ManagedService>?>(null)

    @Volatile
    private var isBound = false

    suspend fun bind(): Result<Unit> = runCatching {
        withContext(Dispatchers.Main.immediate) {
            serviceState.value = null
            isBound = GlobalState.application.bindService(
                intent,
                this@ManagedServiceBinding,
                Context.BIND_AUTO_CREATE,
            )
            check(isBound) { "bindService() failed" }
        }
    }

    suspend fun <R> useService(
        connectionTimeoutMillis: Long = 5_000,
        block: suspend (ManagedService) -> R,
    ): Result<R> = runCatching {
        val service = withTimeout(connectionTimeoutMillis) {
            serviceState.filterNotNull().first().getOrThrow()
        }
        withContext(Dispatchers.Default) {
            block(service)
        }
    }

    suspend fun stopIfConnected(): Result<Boolean> = runCatching {
        val service = serviceState.value?.getOrNull() ?: return@runCatching false
        withContext(Dispatchers.Default) {
            service.stop()
        }
        true
    }

    fun unbind() {
        serviceState.value = null
        if (!isBound) return
        isBound = false
        Handler(Looper.getMainLooper()).post {
            runCatching {
                GlobalState.application.unbindService(this)
            }.onFailure { error ->
                GlobalState.log("Unable to unbind background service: $error")
            }
        }
    }

    override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
        runCatching {
            when (binder) {
                is VpnService.LocalBinder -> binder.service
                is ProxyService.LocalBinder -> binder.service
                null -> error("Binder is empty")
                else -> error("Unsupported service binder: ${binder.javaClass.name}")
            }
        }.onSuccess { service ->
            serviceState.value = Result.success(service)
        }.onFailure { error ->
            disconnect(error.message.orEmpty())
        }
    }

    override fun onServiceDisconnected(name: ComponentName?) {
        disconnect("Service disconnected")
    }

    override fun onBindingDied(name: ComponentName?) {
        disconnect("Service binding died")
    }

    override fun onNullBinding(name: ComponentName?) {
        disconnect("Service returned an empty binder")
    }

    private fun disconnect(message: String) {
        serviceState.value = Result.failure(IllegalStateException(message))
        onDisconnected(message)
    }
}
