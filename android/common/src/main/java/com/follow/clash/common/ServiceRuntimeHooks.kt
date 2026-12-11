package com.follow.clash.common

import android.content.Context
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Decoupled hooks bridging `:service` lifecycle events with `:app` features
 * (hotspot/tether auto-start, restart handoff, kill-switch on VPN loss, and
 * background smart-failover settings) without creating a reverse module dependency.
 */
interface TetherLifecycleListener {
    fun onVpnStarted(context: Context)
    fun onVpnRestarting(context: Context)
    fun onVpnStopped(context: Context)
    fun onVpnRevoked(context: Context)
    fun isHotspotActive(): Boolean
}

object ServiceRuntimeHooks {
    const val KEY_AUTO_FAILOVER = "flutter.smart_auto_failover_v2"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"

    @Volatile
    var tetherListener: TetherLifecycleListener? = null

    @Volatile
    var onAutoFailoverChanged: ((Boolean) -> Unit)? = null

    private val cachedAutoFailover = AtomicBoolean(false)
    private val flutterUiVisible = AtomicBoolean(false)

    fun isFlutterUiVisible(): Boolean = flutterUiVisible.get()

    fun setFlutterUiVisible(visible: Boolean) {
        flutterUiVisible.set(visible)
    }

    fun readAutoFailoverEnabled(context: Context): Boolean {
        val enabled = runCatching {
            val prefs = context.applicationContext.getSharedPreferences(
                FLUTTER_PREFS,
                Context.MODE_PRIVATE,
            )
            if (prefs.contains(KEY_AUTO_FAILOVER)) {
                prefs.getBoolean(KEY_AUTO_FAILOVER, false)
            } else {
                false
            }
        }.getOrDefault(false)
        cachedAutoFailover.set(enabled)
        return enabled
    }

    fun isAutoFailoverEnabled(): Boolean = cachedAutoFailover.get()

    fun setAutoFailoverEnabled(context: Context?, enabled: Boolean) {
        cachedAutoFailover.set(enabled)
        if (context != null) {
            runCatching {
                context.applicationContext.getSharedPreferences(
                    FLUTTER_PREFS,
                    Context.MODE_PRIVATE,
                ).edit().putBoolean(KEY_AUTO_FAILOVER, enabled).apply()
            }
        }
        onAutoFailoverChanged?.invoke(enabled)
    }

    fun notifyVpnStarted(context: Context) {
        runCatching { tetherListener?.onVpnStarted(context) }
    }

    fun notifyVpnRestarting(context: Context) {
        runCatching { tetherListener?.onVpnRestarting(context) }
    }

    fun notifyVpnStopped(context: Context) {
        runCatching { tetherListener?.onVpnStopped(context) }
    }

    fun notifyVpnRevoked(context: Context) {
        runCatching { tetherListener?.onVpnRevoked(context) }
    }
}
