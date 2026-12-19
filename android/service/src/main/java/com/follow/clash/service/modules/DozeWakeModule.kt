package com.follow.clash.service.modules

import android.app.Service
import android.content.Intent
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.content.getSystemService
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.receiveBroadcastFlow
import com.follow.clash.core.Core
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

internal const val LONG_SCREEN_OFF_MS = 180_000L
internal const val WAKE_COOLDOWN_MS = 120_000L

internal class DozeWakeTracker(
    private val longScreenOffMs: Long = LONG_SCREEN_OFF_MS,
    private val wakeCooldownMs: Long = WAKE_COOLDOWN_MS,
) {
    private var wasDeviceIdle = false
    private var screenOffAtMs: Long? = null
    private var lastWakeAtMs: Long? = null

    fun syncInitialState(
        isDeviceIdle: Boolean,
        isScreenOn: Boolean,
        nowMs: Long,
    ) {
        wasDeviceIdle = isDeviceIdle
        screenOffAtMs = if (isScreenOn) null else nowMs
    }

    fun onDeviceIdleChanged(isDeviceIdle: Boolean, nowMs: Long): Boolean {
        val exitedIdle = wasDeviceIdle && !isDeviceIdle
        wasDeviceIdle = isDeviceIdle
        if (!exitedIdle) return false
        return consumeTrigger(nowMs)
    }

    fun onScreenOff(nowMs: Long) {
        if (screenOffAtMs == null) {
            screenOffAtMs = nowMs
        }
    }

    fun onScreenWake(nowMs: Long): Boolean {
        val offSince = screenOffAtMs ?: return false
        screenOffAtMs = null
        if (nowMs - offSince < longScreenOffMs) return false
        return consumeTrigger(nowMs)
    }

    private fun consumeTrigger(nowMs: Long): Boolean {
        val prev = lastWakeAtMs
        if (prev != null && nowMs - prev < wakeCooldownMs) return false
        lastWakeAtMs = nowMs
        return true
    }
}

internal fun dispatchDozeWake(
    hotspotActive: Boolean,
    softRefresh: () -> Unit,
    fullWakeReset: () -> Unit,
    scheduleFailoverCheck: () -> Unit,
) {
    if (hotspotActive) {
        softRefresh()
        return
    }
    fullWakeReset()
    scheduleFailoverCheck()
}

internal class DozeWakeModule(
    private val service: Service,
    private val scope: CoroutineScope,
    private val onWake: () -> Unit = {
        dispatchDozeWake(
            hotspotActive = runCatching {
                ServiceRuntimeHooks.tetherListener?.isHotspotActive() == true
            }.getOrDefault(false),
            softRefresh = { runCatching { Core.refreshNetwork() } },
            fullWakeReset = { runCatching { Core.wakeFromSleep() } },
            scheduleFailoverCheck = { BackgroundSmartFailoverModule.scheduleWakeCheck(WAKE_CHECK_DELAY_MS) },
        )
    },
) : ServiceModule {
    private val powerManager by lazy {
        service.getSystemService<PowerManager>()
    }

    override fun start() {
        val tracker = DozeWakeTracker()
        tracker.syncInitialState(
            isDeviceIdle = isDeviceIdle(),
            isScreenOn = isScreenOn(),
            nowMs = SystemClock.elapsedRealtime(),
        )
        scope.launch {
            service.receiveBroadcastFlow(exported = true) {
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_USER_PRESENT)
                addAction(PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED)
            }.collect { intent ->
                val nowMs = SystemClock.elapsedRealtime()
                when (intent.action) {
                    PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED -> {
                        if (tracker.onDeviceIdleChanged(isDeviceIdle(), nowMs)) {
                            onWake()
                        }
                    }

                    Intent.ACTION_SCREEN_OFF -> {
                        tracker.onScreenOff(nowMs)
                    }

                    Intent.ACTION_SCREEN_ON,
                    Intent.ACTION_USER_PRESENT,
                    -> {
                        if (tracker.onScreenWake(nowMs)) {
                            onWake()
                        }
                    }
                }
            }
        }
    }

    override fun stop() = Unit

    private fun isDeviceIdle(): Boolean = powerManager?.isDeviceIdleMode == true

    private fun isScreenOn(): Boolean = powerManager?.isInteractive ?: true
}
