package com.follow.clash.service

import android.app.Service
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.follow.clash.service.modules.ServiceModules

class ProxyService : Service(), ManagedService {
    private val modules = ServiceModules(this)
    private val binder = LocalBinder()

    override fun onCreate() {
        super.onCreate()
        currentInstance = this
    }

    override fun onDestroy() {
        try {
            cleanup()
        } finally {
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
        if (!modules.isStarted) {
            ensureForegroundPlaceholder()
            if (!isInternal) {
                stopSelf(startId)
            }
        }
        return START_NOT_STICKY
    }

    override fun start() {
        try {
            modules.start()
        } catch (error: Exception) {
            stop()
            throw error
        }
    }

    override fun stop() {
        try {
            cleanup()
        } finally {
            stopSelf()
        }
    }

    private fun cleanup() {
        try {
            modules.stop()
        } finally {
            clearForegroundPlaceholder()
        }
    }

    companion object {
        @Volatile
        private var currentInstance: ProxyService? = null

        fun stopActive() {
            currentInstance?.stop()
        }
    }
}
