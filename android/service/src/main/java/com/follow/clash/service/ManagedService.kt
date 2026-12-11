package com.follow.clash.service

import android.app.Notification.FOREGROUND_SERVICE_IMMEDIATE
import android.app.Service
import android.content.ComponentCallbacks2
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import com.follow.clash.common.BroadcastAction
import com.follow.clash.common.GlobalState
import com.follow.clash.common.RunId
import com.follow.clash.common.ensureNotificationChannel
import com.follow.clash.common.putRunId
import com.follow.clash.common.sendBroadcast
import com.follow.clash.common.startForeground
import com.follow.clash.core.Core
import com.follow.clash.service.models.VpnOptions
import java.util.concurrent.Executor
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong

interface ManagedService {
    fun start(
        run: RunId,
        options: VpnOptions,
        admitted: () -> Boolean,
    )

    fun holds(run: RunId): Boolean

    fun stop()

    companion object {
        const val ACTION_INTERNAL_START = "com.follow.clash.service.INTERNAL_START"
    }
}

internal fun Service.ensureForegroundPlaceholder() {
    runCatching {
        ensureNotificationChannel()
        val notification = NotificationCompat.Builder(this, GlobalState.NOTIFICATION_CHANNEL)
            .setSmallIcon(R.drawable.ic_service)
            .setContentTitle("FlClash")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    foregroundServiceBehavior = FOREGROUND_SERVICE_IMMEDIATE
                }
            }
            .build()
        startForeground(notification)
    }
}

@Suppress("DEPRECATION")
internal fun Service.clearForegroundPlaceholder() {
    runCatching {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(Service.STOP_FOREGROUND_REMOVE)
        } else {
            stopForeground(true)
        }
    }
}

internal data class VpnStartCommandPlan(
    val promotePlaceholder: Boolean,
    val notifyStartRequested: Boolean,
    val stopSelf: Boolean,
    val startMode: Int,
)

internal fun resolveVpnStartCommand(
    hasIntent: Boolean,
    action: String?,
    isActive: Boolean,
): VpnStartCommandPlan {
    if (!hasIntent) {
        return VpnStartCommandPlan(
            promotePlaceholder = !isActive,
            notifyStartRequested = false,
            stopSelf = !isActive,
            startMode = Service.START_NOT_STICKY,
        )
    }
    if (action == ManagedService.ACTION_INTERNAL_START) {
        return VpnStartCommandPlan(
            promotePlaceholder = !isActive,
            notifyStartRequested = false,
            stopSelf = false,
            startMode = Service.START_NOT_STICKY,
        )
    }
    return VpnStartCommandPlan(
        promotePlaceholder = !isActive,
        notifyStartRequested = true,
        stopSelf = false,
        startMode = Service.START_NOT_STICKY,
    )
}

internal fun Service.notifyVpnStartRequested() {
    GlobalState.log("VPN start requested")
    BroadcastAction.VPN_START_REQUESTED.sendBroadcast()
}

internal fun Service.notifyVpnRevoked(run: RunId) {
    GlobalState.log("VPN permission revoked")
    BroadcastAction.VPN_REVOKED.sendBroadcast {
        putRunId(run)
    }
}

private const val TRIM_GC_COOLDOWN_MS = 10_000L
private val lastTrimGcElapsedMs = AtomicLong(0L)

private val coreMemoryCalls =
    Executors.newSingleThreadExecutor { task -> Thread(task, "core-memory").apply { isDaemon = true } }

@Suppress("DEPRECATION")
internal fun shouldForceGcForTrimLevel(level: Int): Boolean = when (level) {
    ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW,
    ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL,
    ComponentCallbacks2.TRIM_MEMORY_BACKGROUND,
    ComponentCallbacks2.TRIM_MEMORY_MODERATE,
    ComponentCallbacks2.TRIM_MEMORY_COMPLETE,
    -> true

    else -> false
}

// UI_HIDDEN reaches the services too, since they share the activity's process,
// and Android 14 stopped delivering the running levels this answers to.
@Suppress("DEPRECATION")
internal fun trimCoreMemory(
    level: Int,
    calls: Executor = coreMemoryCalls,
) = calls.execute {
    MitmPressure.onTrimMemory(level)
    if (shouldForceGcForTrimLevel(level)) {
        val now = runCatching { SystemClock.elapsedRealtime() }.getOrDefault(0L)
        val prev = lastTrimGcElapsedMs.get()
        if (prev == 0L || now - prev >= TRIM_GC_COOLDOWN_MS) {
            if (lastTrimGcElapsedMs.compareAndSet(prev, now)) {
                Core.forceGC()
            }
        }
    }
}

internal fun lowCoreMemory(calls: Executor = coreMemoryCalls) = calls.execute {
    MitmPressure.onLowMemory()
    runCatching { lastTrimGcElapsedMs.set(SystemClock.elapsedRealtime()) }
    Core.forceGC()
}
