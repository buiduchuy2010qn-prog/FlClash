package com.follow.clash.tether

import android.content.Context
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.common.postAlertNotification

internal object ShizukuTetherPrefs {
    private const val PREFS_NAME = "flclash_shizuku_tether"
    private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY_FLUTTER_PREFERRED_SHARE_MODE = "flutter.tether_preferred_share_mode_v1"
    private const val KEY_AUTO_SHARE_ON_VPN = "auto_share_on_vpn"
    private const val KEY_INCLUDE_USB = "tether_include_usb"
    private const val KEY_SESSION_ACTIVE = "tether_session_active"
    private const val KEY_ATTACH_ONLY_SESSION = "tether_attach_only_session"
    private const val KEY_SESSION_STARTED_AT_MS = "tether_session_started_at_ms"
    private const val KEY_STRICT_KILL_SWITCH = "tether_strict_kill_switch"
    private const val KEY_MANAGED_SOFTAP_BLOCKS = "tether_managed_softap_blocks"

    const val MODE_AUTO_TESTTUN = "autoTesttun"
    const val MODE_ROOT_IPTABLES = "rootIptables"
    const val MODE_PROXY_LAN = "proxyLan"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    internal fun normalizePreferredShareMode(raw: String?): String = when (raw?.trim()) {
        MODE_PROXY_LAN, "proxy_lan" -> MODE_PROXY_LAN
        MODE_ROOT_IPTABLES, "root_iptables" -> MODE_ROOT_IPTABLES
        MODE_AUTO_TESTTUN, "auto_testtun" -> MODE_AUTO_TESTTUN
        else -> MODE_AUTO_TESTTUN
    }

    fun readExplicitPreferredShareMode(context: Context): String? {
        val flutterRaw = runCatching {
            context.applicationContext
                .getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_FLUTTER_PREFERRED_SHARE_MODE, null)
        }.getOrNull()?.trim()
        if (flutterRaw.isNullOrEmpty()) return null
        return normalizePreferredShareMode(flutterRaw)
    }

    fun readPreferredShareMode(context: Context): String =
        readExplicitPreferredShareMode(context) ?: MODE_AUTO_TESTTUN

    fun writePreferredShareModeSync(context: Context, rawMode: String): Boolean {
        val trimmed = rawMode.trim()
        return runCatching {
            val editor = context.applicationContext
                .getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
            if (trimmed.isEmpty()) {
                editor.remove(KEY_FLUTTER_PREFERRED_SHARE_MODE)
            } else {
                editor.putString(
                    KEY_FLUTTER_PREFERRED_SHARE_MODE,
                    normalizePreferredShareMode(trimmed),
                )
            }
            editor.commit()
        }.getOrDefault(false)
    }

    fun isAutoShareOnVpn(context: Context): Boolean =
        prefs(context).getBoolean(KEY_AUTO_SHARE_ON_VPN, false)

    fun setAutoShareOnVpn(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_AUTO_SHARE_ON_VPN, enabled).apply()
    }

    fun isIncludeUsb(context: Context): Boolean =
        prefs(context).getBoolean(KEY_INCLUDE_USB, false)

    fun setIncludeUsb(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_INCLUDE_USB, enabled).apply()
    }

    fun isStrictKillSwitch(context: Context): Boolean =
        prefs(context).getBoolean(KEY_STRICT_KILL_SWITCH, false)

    fun setStrictKillSwitch(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_STRICT_KILL_SWITCH, enabled).apply()
    }

    fun shouldRestoreSession(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SESSION_ACTIVE, false)

    fun isAttachOnlySession(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ATTACH_ONLY_SESSION, false)

    fun clearSessionRestore(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_SESSION_ACTIVE, false)
            .putBoolean(KEY_ATTACH_ONLY_SESSION, false)
            .apply()
    }

    fun readSessionStartedAtMs(context: Context): Long =
        prefs(context).getLong(KEY_SESSION_STARTED_AT_MS, 0L)

    fun markSessionActive(
        context: Context,
        running: Boolean,
        startedAtMs: Long,
        attachOnly: Boolean? = null,
    ) {
        val editor = prefs(context).edit().putBoolean(KEY_SESSION_ACTIVE, running)
        if (running && startedAtMs > 0L) {
            editor.putLong(KEY_SESSION_STARTED_AT_MS, startedAtMs)
        } else if (!running) {
            editor.putLong(KEY_SESSION_STARTED_AT_MS, 0L)
            editor.putBoolean(KEY_ATTACH_ONLY_SESSION, false)
        }
        if (running && attachOnly != null) {
            editor.putBoolean(KEY_ATTACH_ONLY_SESSION, attachOnly)
        }
        editor.apply()
    }

    fun hasManagedSoftApBlocks(context: Context): Boolean =
        prefs(context).getBoolean(KEY_MANAGED_SOFTAP_BLOCKS, false)

    fun setManagedSoftApBlocks(context: Context, hasBlocks: Boolean) {
        prefs(context).edit().putBoolean(KEY_MANAGED_SOFTAP_BLOCKS, hasBlocks).apply()
    }

    internal data class ReconciledHelper(
        val service: ITetherService,
        val isAdbBound: Boolean,
        val newlyBoundShizuku: Boolean = false,
    )

    fun resolveHealthyHelperForReconcile(
        appContext: Context,
        binder: ShizukuTetherBinder,
        candidateHelper: ITetherService?,
    ): ReconciledHelper? {
        candidateHelper?.takeIf(binder::isServiceHealthy)?.let { healthy ->
            val fromAdb = (healthy === AdbHelperRegistry.live()) ||
                (binder.service === healthy && binder.isAdbBound)
            return ReconciledHelper(healthy, isAdbBound = fromAdb)
        }
        if ((shouldRestoreSession(appContext) || AdbPairClient.isPaired(appContext)) &&
            AdbHelperRegistry.isDaemonWakePortAlive(appContext)
        ) {
            AdbHelperRegistry.wakeExistingDaemon(appContext, 1200L)
                ?.takeIf(binder::isServiceHealthy)
                ?.let { return ReconciledHelper(it, isAdbBound = true) }
        }
        if (shouldRestoreSession(appContext) && ShizukuTetherStatusAndDiag.isShizukuUsable()) {
            binder.bindShizukuExistingIfUsable(appContext)
                ?.takeIf(binder::isServiceHealthy)
                ?.let { return ReconciledHelper(it, isAdbBound = false, newlyBoundShizuku = true) }
        }
        return null
    }

    fun postKillswitchAlert(context: Context, alertId: Int) {
        context.postAlertNotification(
            id = alertId,
            title = context.localizedString(
                CommonR.string.tether_killswitch_title,
                "Hotspot Stopped — IP Protected",
            ),
            body = context.localizedString(
                CommonR.string.tether_killswitch_body,
                "Wi-Fi hotspot was stopped automatically because the VPN tunnel closed.",
            ),
        )
    }

    fun resolveVpnLostErrorMessage(
        context: Context,
        vpnRunning: Boolean,
        lastHealError: String = "",
    ): String = when {
        vpnRunning && lastHealError.isNotBlank() -> lastHealError
        vpnRunning -> context.localizedString(
            CommonR.string.tether_err_tunnel_lost,
            "Hotspot tunnel lost connection to VPN core.",
        )
        else -> context.localizedString(
            CommonR.string.tether_err_watchdog_stopped,
            "Hotspot was stopped automatically to prevent cellular IP leak.",
        )
    }
}
