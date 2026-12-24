package com.follow.clash.service

import android.app.Service
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.follow.clash.common.RunId
import com.follow.clash.service.models.VpnOptions
import com.follow.clash.service.modules.ServiceModules

class ProxyService : Service(), ManagedService, RunResources {
    private val modules = ServiceModules(this)
    private val runs = ManagedRuns(this)
    private val binder = LocalBinder()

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
            super.onDestroy()
        }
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
        val service: ProxyService
            get() = this@ProxyService
    }

    override fun onBind(intent: Intent): IBinder = binder

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val isInternal = intent?.action == ManagedService.ACTION_INTERNAL_START
        if (!modules.isStarted && !runs.isActive) {
            ensureForegroundPlaceholder()
            if (!isInternal) {
                stopSelf(startId)
            }
        }
        return START_NOT_STICKY
    }

    override fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean) {
        VpnService.stopIfIdle()
        runs.start(run, options, admitted)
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

    override fun openTunnel(options: VpnOptions): Tunnel? = null

    companion object {
        @Volatile
        private var currentInstance: ProxyService? = null

        internal val isActive: Boolean
            get() = currentInstance?.let { it.modules.isStarted || it.runs.isActive } == true

        fun stopActive() {
            currentInstance?.stop()
        }
    }
}
