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
    const val KEY_SINGLE_DEVICE_GUARD = "flutter.single_device_guard_v1"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"

    @Volatile
    var tetherListener: TetherLifecycleListener? = null

    @Volatile
    var onAutoFailoverChanged: ((Boolean) -> Unit)? = null

    @Volatile
    var onStandbyChanged: ((Boolean) -> Unit)? = null

    @Volatile
    var isBankPrivacyActiveProvider: (() -> Boolean)? = null

    @Volatile
    var hasSuBinaryProvider: (() -> Boolean)? = null

    private val cachedAutoFailover = AtomicBoolean(false)
    private val flutterUiVisible = AtomicBoolean(false)

    fun isFlutterUiVisible(): Boolean = flutterUiVisible.get()

    fun setFlutterUiVisible(visible: Boolean) {
        flutterUiVisible.set(visible)
    }

    fun resolveDefaultAutoFailover(
        hasSavedKey: Boolean,
        savedValue: Boolean,
        singleDeviceGuardEnabled: Boolean,
    ): Boolean {
        if (singleDeviceGuardEnabled) return false
        return if (hasSavedKey) savedValue else true
    }

    fun readAutoFailoverEnabled(context: Context): Boolean {
        val enabled = runCatching {
            val prefs = context.applicationContext.getSharedPreferences(
                FLUTTER_PREFS,
                Context.MODE_PRIVATE,
            )
            val singleDeviceGuard = prefs.getBoolean(KEY_SINGLE_DEVICE_GUARD, false)
            val hasSavedKey = prefs.contains(KEY_AUTO_FAILOVER)
            val savedValue = if (hasSavedKey) prefs.getBoolean(KEY_AUTO_FAILOVER, true) else true
            resolveDefaultAutoFailover(
                hasSavedKey = hasSavedKey,
                savedValue = savedValue,
                singleDeviceGuardEnabled = singleDeviceGuard,
            )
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

    fun notifyStandbyChanged(active: Boolean) {
        runCatching { onStandbyChanged?.invoke(active) }
    }

    fun isBankPrivacyActive(): Boolean =
        runCatching { isBankPrivacyActiveProvider?.invoke() == true }.getOrDefault(false)

    fun hasSuBinary(): Boolean? =
        runCatching { hasSuBinaryProvider?.invoke() }.getOrNull()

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
