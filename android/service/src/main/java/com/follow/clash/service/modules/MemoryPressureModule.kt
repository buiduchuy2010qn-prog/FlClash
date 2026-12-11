package com.follow.clash.service.modules

import android.app.ActivityManager
import android.app.Service
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.content.getSystemService
import com.follow.clash.core.Core
import com.follow.clash.service.MitmPressure
import com.follow.clash.service.ServiceConfig
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

internal const val MEMORY_POLL_INTERVAL_MS = 15_000L
internal const val CORE_MEMORY_POLL_INTERVAL_MS = 30_000L
internal const val CORE_MEMORY_GC_COOLDOWN_MS = 60_000L

// Stands in for the running trim levels Android 14 stopped delivering.
internal class MemoryPressureModule(
    private val service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    override fun start() {
        val activityManager = service.getSystemService<ActivityManager>() ?: return
        val powerManager = service.getSystemService<PowerManager>()
        val info = ActivityManager.MemoryInfo()
        val coreInfo = ActivityManager.MemoryInfo()
        var lastCoreGcElapsedMs = 0L
        scope.launch {
            pollWhile(ServiceConfig.mitm) {
                if (powerManager?.isInteractive != false) {
                    activityManager.getMemoryInfo(info)
                    MitmPressure.onMemoryInfo(info)
                }
            }
        }
        scope.launch {
            while (isActive) {
                delay(CORE_MEMORY_POLL_INTERVAL_MS)
                runCatching {
                    activityManager.getMemoryInfo(coreInfo)
                    if (shouldReleaseCoreMemory(coreInfo.lowMemory, coreInfo.availMem, coreInfo.threshold)) {
                        val now = SystemClock.elapsedRealtime()
                        if (lastCoreGcElapsedMs == 0L || now - lastCoreGcElapsedMs >= CORE_MEMORY_GC_COOLDOWN_MS) {
                            lastCoreGcElapsedMs = now
                            Core.forceGC()
                        }
                    }
                }
            }
        }
    }

    override fun stop() = Unit
}

internal fun shouldReleaseCoreMemory(lowMemory: Boolean, availMem: Long, threshold: Long): Boolean =
    lowMemory || (threshold > 0L && availMem > 0L && availMem < (threshold * 3L) / 2L)

internal suspend fun pollWhile(enabled: Flow<Boolean>, poll: () -> Unit) =
    enabled.collectLatest { on ->
        while (on) {
            poll()
            delay(MEMORY_POLL_INTERVAL_MS)
        }
    }
