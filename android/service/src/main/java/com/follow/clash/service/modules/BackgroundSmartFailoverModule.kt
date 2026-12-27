package com.follow.clash.service.modules

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.SystemClock
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.LiveTelemetry
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.registerReceiverCompat
import com.follow.clash.core.Core
import com.follow.clash.service.VpnService
import com.google.gson.JsonParser
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.runInterruptible
import kotlinx.coroutines.withContext
import java.util.concurrent.atomic.AtomicBoolean

internal enum class BackgroundFailoverAction {
    SKIP,
    DEAD_ONLY,
    FULL,
}

internal fun resolveBackgroundFailoverAction(
    autoFailoverEnabled: Boolean,
    flutterUiVisible: Boolean,
    hotspotActive: Boolean,
    singleDeviceGuardEnabled: Boolean = false,
    standbyActive: Boolean = false,
): BackgroundFailoverAction {
    if (flutterUiVisible || !autoFailoverEnabled || singleDeviceGuardEnabled || standbyActive) {
        return BackgroundFailoverAction.SKIP
    }
    return if (hotspotActive) {
        BackgroundFailoverAction.DEAD_ONLY
    } else {
        BackgroundFailoverAction.FULL
    }
}

/**
 * Runs 24/7 Smart Failover inside the Android Foreground Service so dead/stalled/degraded
 * nodes recover even when the Flutter UI is minimized, killed, or the screen is off.
 */
internal class BackgroundSmartFailoverModule(
    service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    private val appContext: Context = service.applicationContext
    private val running = AtomicBoolean(false)
    private var startupJob: Job? = null
    private var wakeJob: Job? = null
    private var tickJob: Job? = null
    private var autoFailoverListener: ((Boolean) -> Unit)? = null
    private var registeredWakeScheduler: ((Long) -> Unit)? = null
    private var switchFastestRegistered = false

    private val switchFastestReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != Components.ACTION_SWITCH_FASTEST) return
            if (!running.get() || ServiceRuntimeHooks.isFlutterUiVisible() || VpnService.isStandbyActive) return
            scope.launch {
                runCatching { engine.switchFastest() }
            }
        }
    }

    private val engine = SmartFailoverEngine(
        gateway = object : SmartFailoverGateway {
            override suspend fun listProxiesJson(): String? = withContext(Dispatchers.IO) {
                runCatching { Core.listProxiesJson() }.getOrNull()
            }

            override suspend fun testProxyDelay(
                name: String,
                url: String,
                timeoutMs: Int,
                expected: String?,
            ): Int = runInterruptible(Dispatchers.IO) {
                try {
                    Core.testProxyDelay(name, url, timeoutMs, expected)
                } catch (interrupted: InterruptedException) {
                    throw interrupted
                } catch (_: Throwable) {
                    -2
                }
            }

            override suspend fun selectProxy(group: String, name: String): Boolean =
                withContext(Dispatchers.IO) {
                    runCatching { Core.selectProxy(group, name) }.getOrDefault(false)
                }

            override suspend fun listConnectionsJson(): String? = withContext(Dispatchers.IO) {
                runCatching { Core.listConnectionsJson() }.getOrNull()
            }

            override suspend fun closeConnection(id: String): Boolean = withContext(Dispatchers.IO) {
                runCatching { Core.closeConnection(id) }.getOrDefault(false)
            }

            override fun isAutoFailoverEnabled(): Boolean =
                !isSingleDeviceGuardEnabled() &&
                    !VpnService.isStandbyActive &&
                    ServiceRuntimeHooks.isAutoFailoverEnabled()

            override fun isGlobalMode(parsedMode: String?): Boolean =
                readActiveMode(parsedMode).equals("global", ignoreCase = true)

            override fun isDirectMode(parsedMode: String?): Boolean =
                readActiveMode(parsedMode).equals("direct", ignoreCase = true)

            override fun isRunning(): Boolean = running.get()

            override fun monotonicNowMs(): Long = SystemClock.elapsedRealtime()

            override fun wallNowMs(): Long = System.currentTimeMillis()

            override fun log(message: String) = GlobalState.log(message)
        },
    )

    override fun start() {
        if (!running.compareAndSet(false, true)) return
        ServiceRuntimeHooks.readAutoFailoverEnabled(appContext)
        engine.reset()
        val scheduler: (Long) -> Unit = ::scheduleWakeCheckInternal
        registeredWakeScheduler = scheduler
        wakeScheduler = scheduler

        val listener: (Boolean) -> Unit = { enabled ->
            val action = resolveBackgroundFailoverAction(
                autoFailoverEnabled = enabled,
                flutterUiVisible = ServiceRuntimeHooks.isFlutterUiVisible(),
                hotspotActive = isHotspotActive(),
                singleDeviceGuardEnabled = isSingleDeviceGuardEnabled(),
                standbyActive = VpnService.isStandbyActive,
            )
            if (running.get() && action != BackgroundFailoverAction.SKIP) {
                scope.launch {
                    runCatching {
                        engine.runCheck(
                            deadOnly = action == BackgroundFailoverAction.DEAD_ONLY,
                            forceProbe = false,
                        )
                    }
                }
            }
        }
        autoFailoverListener = listener
        ServiceRuntimeHooks.onAutoFailoverChanged = listener

        runCatching {
            appContext.registerReceiverCompat(
                switchFastestReceiver,
                IntentFilter(Components.ACTION_SWITCH_FASTEST),
                exported = false,
            )
            switchFastestRegistered = true
        }

        scheduleStartupCheck(STARTUP_DEAD_NODE_CHECK_DELAY_MS)
        tickJob = scope.launch {
            while (isActive && running.get()) {
                delay(SMART_FAILOVER_TICK_INTERVAL_MS)
                if (!running.get()) continue
                val action = currentFailoverAction()
                if (action == BackgroundFailoverAction.SKIP) continue
                runCatching {
                    engine.runCheck(
                        deadOnly = action == BackgroundFailoverAction.DEAD_ONLY,
                        forceProbe = false,
                    )
                }
            }
        }
    }

    override fun stop() {
        running.set(false)
        if (switchFastestRegistered) {
            switchFastestRegistered = false
            runCatching { appContext.unregisterReceiver(switchFastestReceiver) }
        }
        if (wakeScheduler === registeredWakeScheduler) {
            wakeScheduler = null
        }
        registeredWakeScheduler = null
        if (ServiceRuntimeHooks.onAutoFailoverChanged === autoFailoverListener) {
            ServiceRuntimeHooks.onAutoFailoverChanged = null
        }
        autoFailoverListener = null
        startupJob?.cancel()
        startupJob = null
        wakeJob?.cancel()
        wakeJob = null
        tickJob?.cancel()
        tickJob = null
        engine.reset()
    }

    private fun isHotspotActive(): Boolean =
        LiveTelemetry.hotspotActive.value ||
            runCatching { ServiceRuntimeHooks.tetherListener?.isHotspotActive() == true }.getOrDefault(false)

    private fun isSingleDeviceGuardEnabled(): Boolean = runCatching {
        appContext
            .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getBoolean(ServiceRuntimeHooks.KEY_SINGLE_DEVICE_GUARD, false)
    }.getOrDefault(false)

    private fun currentFailoverAction(): BackgroundFailoverAction =
        resolveBackgroundFailoverAction(
            autoFailoverEnabled = ServiceRuntimeHooks.readAutoFailoverEnabled(appContext),
            flutterUiVisible = ServiceRuntimeHooks.isFlutterUiVisible(),
            hotspotActive = isHotspotActive(),
            singleDeviceGuardEnabled = isSingleDeviceGuardEnabled(),
            standbyActive = VpnService.isStandbyActive,
        )

    private fun scheduleStartupCheck(delayMs: Long) {
        startupJob?.cancel()
        startupJob = scope.launch {
            delay(delayMs.coerceAtLeast(0L))
            if (!running.get()) return@launch
            val action = currentFailoverAction()
            if (action == BackgroundFailoverAction.SKIP) return@launch
            runCatching {
                engine.runCheck(
                    deadOnly = action == BackgroundFailoverAction.DEAD_ONLY,
                    forceProbe = true,
                )
            }
        }
    }

    private fun scheduleWakeCheckInternal(delayMs: Long) {
        if (!running.get()) return
        wakeJob?.cancel()
        wakeJob = scope.launch {
            delay(delayMs.coerceAtLeast(0L))
            if (!running.get()) return@launch
            val action = currentFailoverAction()
            if (action == BackgroundFailoverAction.SKIP) return@launch
            runCatching {
                engine.runCheck(
                    deadOnly = action == BackgroundFailoverAction.DEAD_ONLY,
                    forceProbe = true,
                )
            }
        }
    }

    private fun readActiveMode(parsedMode: String?): String {
        if (!parsedMode.isNullOrBlank()) {
            return parsedMode.trim()
        }
        val liveMode = runCatching { Core.getMode() }.getOrNull()?.trim()
        if (!liveMode.isNullOrEmpty()) {
            return liveMode
        }
        return runCatching {
            val raw = appContext
                .getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                .getString(KEY_FLUTTER_CONFIG, null)
                .orEmpty()
            if (raw.isEmpty()) return@runCatching ""
            val root = JsonParser.parseString(raw).asJsonObject
            val clash = root.getAsJsonObject("patchClashConfig")
            clash?.get("mode")?.takeUnless { it.isJsonNull }?.asString?.trim().orEmpty()
        }.getOrDefault("")
    }

    companion object {
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val KEY_FLUTTER_CONFIG = "flutter.config"

        @Volatile
        private var wakeScheduler: ((Long) -> Unit)? = null

        fun scheduleWakeCheck(delayMs: Long = WAKE_CHECK_DELAY_MS) {
            wakeScheduler?.invoke(delayMs)
        }
    }
}
