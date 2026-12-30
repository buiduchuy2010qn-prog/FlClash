package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import java.lang.reflect.Proxy

internal object TetherSoftApHelper {
    private const val IPTABLES_BLOCK_CHAIN = "FLCLASH_CLIENT_BLOCK"
    internal const val SOFT_AP_TIMEOUT_ENABLED_KEY = "soft_ap_timeout_enabled"
    private const val TIMEOUT_PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_SAVED_SOFT_AP_TIMEOUT = "saved_soft_ap_timeout_enabled"
    internal const val KEY_SAVED_SOFT_AP_AUTO_SHUTDOWN = "saved_soft_ap_auto_shutdown"
    internal const val BAND_2GHZ = 1
    internal const val BAND_5GHZ = 2
    internal const val BAND_DUAL = 3
    internal const val BAND_6GHZ = 4
    internal const val SECURITY_OPEN = 0
    internal const val SECURITY_WPA2 = 1
    internal const val SECURITY_WPA2_WPA3 = 2
    internal const val SECURITY_WPA3 = 3

    internal interface TimeoutStorage {
        fun readGlobalTimeout(): Int?
        fun writeGlobalTimeout(value: Int): Boolean
        fun readPersistedTimeout(): Int?
        fun writePersistedTimeout(value: Int)
        fun clearPersistedTimeout()
        fun readPersistedAutoShutdown(): Boolean? = null
        fun writePersistedAutoShutdown(value: Boolean) = Unit
        fun clearPersistedAutoShutdown() = Unit
        fun readSoftApAutoShutdown(): Boolean? = null
        fun writeSoftApAutoShutdown(enabled: Boolean): Boolean = false
    }

    private fun androidTimeoutStorage(context: Context): TimeoutStorage = object : TimeoutStorage {
        override fun readGlobalTimeout(): Int? = runCatching {
            val v = Settings.Global.getInt(context.contentResolver, SOFT_AP_TIMEOUT_ENABLED_KEY, -1)
            if (v >= 0) v else null
        }.getOrNull()

        override fun writeGlobalTimeout(value: Int): Boolean = runCatching {
            Settings.Global.putInt(context.contentResolver, SOFT_AP_TIMEOUT_ENABLED_KEY, value)
        }.getOrDefault(false)

        override fun readPersistedTimeout(): Int? = runCatching {
            val prefs = context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.contains(KEY_SAVED_SOFT_AP_TIMEOUT)) {
                prefs.getInt(KEY_SAVED_SOFT_AP_TIMEOUT, -1).takeIf { it >= 0 }
            } else {
                null
            }
        }.getOrNull()

        override fun writePersistedTimeout(value: Int) {
            runCatching {
                context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putInt(KEY_SAVED_SOFT_AP_TIMEOUT, value)
                    .apply()
            }
        }

        override fun clearPersistedTimeout() {
            runCatching {
                context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .remove(KEY_SAVED_SOFT_AP_TIMEOUT)
                    .apply()
            }
        }

        override fun readPersistedAutoShutdown(): Boolean? = runCatching {
            val prefs = context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.contains(KEY_SAVED_SOFT_AP_AUTO_SHUTDOWN)) {
                prefs.getBoolean(KEY_SAVED_SOFT_AP_AUTO_SHUTDOWN, false)
            } else {
                null
            }
        }.getOrNull()

        override fun writePersistedAutoShutdown(value: Boolean) {
            runCatching {
                context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putBoolean(KEY_SAVED_SOFT_AP_AUTO_SHUTDOWN, value)
                    .apply()
            }
        }

        override fun clearPersistedAutoShutdown() {
            runCatching {
                context.getSharedPreferences(TIMEOUT_PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .remove(KEY_SAVED_SOFT_AP_AUTO_SHUTDOWN)
                    .apply()
            }
        }

        override fun readSoftApAutoShutdown(): Boolean? =
            TetherSoftApConfigHelper.readSoftApAutoShutdownFlag(context)

        override fun writeSoftApAutoShutdown(enabled: Boolean): Boolean =
            TetherSoftApConfigHelper.writeSoftApAutoShutdownFlag(context, enabled)
    }

    fun recordAppSideTimeoutSnapshot(context: Context?) {
        if (context == null) return
        val storage = androidTimeoutStorage(context.applicationContext)
        if (storage.readPersistedTimeout() != null) return
        val current = storage.readGlobalTimeout() ?: return
        storage.writePersistedTimeout(current)
    }

    fun restoreOrphanedTimeoutIfNeeded(context: Context?): Boolean {
        if (context == null) return false
        return restoreOrphanedTimeoutIfNeeded(androidTimeoutStorage(context))
    }

    internal fun restoreOrphanedTimeoutIfNeeded(storage: TimeoutStorage): Boolean {
        var restoredAny = false
        val orphaned = storage.readPersistedTimeout()
        if (orphaned != null) {
            if (storage.readGlobalTimeout() == orphaned) {
                storage.clearPersistedTimeout()
                restoredAny = true
            } else if (storage.writeGlobalTimeout(orphaned)) {
                storage.clearPersistedTimeout()
                restoredAny = true
            }
        }
        val orphanedAutoShutdown = storage.readPersistedAutoShutdown()
        if (orphanedAutoShutdown != null) {
            if (storage.readSoftApAutoShutdown() == orphanedAutoShutdown) {
                storage.clearPersistedAutoShutdown()
                restoredAny = true
            } else if (storage.writeSoftApAutoShutdown(orphanedAutoShutdown)) {
                storage.clearPersistedAutoShutdown()
                restoredAny = true
            }
        }
        return restoredAny
    }

    @SuppressLint("PrivateApi")
    fun resolveSoftApManagers(context: Context): List<Any> = listOfNotNull(
        context.getSystemService(Context.WIFI_SERVICE),
        context.getSystemService("sem_wifi"),
    )

    fun readSemWifiApStaList(context: Context): List<Triple<String, String, String>> {
        return runCatching {
            val managers = listOfNotNull(
                context.getSystemService("sem_wifi"),
                context.getSystemService(Context.WIFI_SERVICE),
            )
            for (mgr in managers) {
                for (name in listOf(
                    "semGetWifiApStaList",
                    "getWifiApStaList",
                    "getWifiApStaListDetail",
                    "getSoftApConnectedClients",
                    "getWifiApClientList",
                    "semGetWifiApClientList",
                )) {
                    val m = mgr.javaClass.methods.firstOrNull {
                        it.name == name && it.parameterTypes.isEmpty()
                    } ?: continue
                    val raw = runCatching { m.invoke(mgr) }.getOrNull() ?: continue
                    val parsed = TetherClientDiscovery.parseSemWifiApStaList(raw)
                    if (parsed.isNotEmpty()) return@runCatching parsed
                }
            }
            emptyList()
        }.getOrDefault(emptyList())
    }

    fun readWifiManagerApState(context: Context, liveCbState: Int): Int {
        return runCatching {
            val managers = listOfNotNull(
                context.getSystemService("sem_wifi"),
                context.getSystemService(Context.WIFI_SERVICE),
            )
            var disabledState = -1
            for (mgr in managers) {
                for (methodName in listOf("semGetWifiApState", "getWifiApState")) {
                    val stateMethod = mgr.javaClass.methods.firstOrNull {
                        it.name == methodName && it.parameterTypes.isEmpty()
                    }
                    if (stateMethod != null) {
                        val state = runCatching { stateMethod.invoke(mgr) as? Int }.getOrNull()
                        if (state == 12 || state == 13) return@runCatching state
                        if ((state == 10 || state == 11) && disabledState == -1) {
                            disabledState = state
                        }
                    }
                }
                val enabledMethod = mgr.javaClass.methods.firstOrNull {
                    it.name == "isWifiApEnabled" && it.parameterTypes.isEmpty()
                }
                if ((enabledMethod?.invoke(mgr) as? Boolean) == true) return@runCatching 13
            }
            if (disabledState >= 10) return@runCatching disabledState
            if (liveCbState >= 10) liveCbState else -1
        }.getOrDefault(-1)
    }

    internal fun normalizeSoftApBand(bands: IntArray?, singleBand: Int): Int {
        if (bands != null && bands.isNotEmpty()) {
            val has2 = bands.any { (it and BAND_2GHZ) != 0 }
            val has5 = bands.any { (it and BAND_5GHZ) != 0 }
            val has6 = bands.any { (it and BAND_6GHZ) != 0 }
            if (bands.size >= 2 || (has2 && has5)) return BAND_DUAL
            if (has6) return BAND_6GHZ
            if (has5) return BAND_5GHZ
            return BAND_2GHZ
        }
        val has2 = (singleBand and BAND_2GHZ) != 0
        val has5 = (singleBand and BAND_5GHZ) != 0
        val has6 = (singleBand and BAND_6GHZ) != 0
        return when {
            has2 && has5 -> BAND_DUAL
            has6 -> BAND_6GHZ
            has5 -> BAND_5GHZ
            else -> BAND_2GHZ
        }
    }

    internal fun resolveTargetBand(
        requestedBand: Int,
        supports5Ghz: Boolean,
        supportsDualBand: Boolean,
        supports6Ghz: Boolean = false,
    ): Int {
        if (requestedBand !in BAND_2GHZ..BAND_6GHZ) return -1
        if (requestedBand == BAND_6GHZ) return if (supports6Ghz) BAND_6GHZ else if (supports5Ghz) BAND_5GHZ else BAND_2GHZ
        if (!supports5Ghz) return BAND_2GHZ
        if (requestedBand == BAND_DUAL && !supportsDualBand) return BAND_5GHZ
        return requestedBand
    }

    internal fun resolveTargetSecurityType(
        passphrase: String,
        requestedSecurityType: Int,
        supportsWpa3: Boolean,
    ): Int {
        if (passphrase.isEmpty()) return SECURITY_OPEN
        if (!supportsWpa3) return SECURITY_WPA2
        return when (requestedSecurityType) {
            SECURITY_WPA2_WPA3 -> SECURITY_WPA2_WPA3
            SECURITY_WPA3 -> SECURITY_WPA3
            else -> SECURITY_WPA2
        }
    }

    fun getSoftApConfigJson(context: Context): String =
        TetherSoftApConfigHelper.getSoftApConfigJson(context)

    fun updateSoftApConfig(
        context: Context,
        ssid: String?,
        passphrase: String?,
        hidden: Boolean,
        band: Int = -1,
        securityType: Int = -1,
        wifi6Mode: Int = -1,
    ): Pair<Boolean, String> = TetherSoftApConfigHelper.updateSoftApConfig(
        context, ssid, passphrase, hidden, band, securityType, wifi6Mode,
    )

    internal fun shouldApplySoftApBlockedMacs(
        currentBlockedMacs: Set<String>?,
        desiredBlockedMacs: Set<String>,
    ): Boolean = currentBlockedMacs == null || currentBlockedMacs != desiredBlockedMacs

    /**
     * Updates SoftAP MAC blocklist WITHOUT ever calling setClientControlByUserEnabled(true),
     * which on Android 11+ AOSP enables whitelist-only mode and disconnects all clients.
     */
    @SuppressLint("PrivateApi")
    fun applySoftApBlockedClients(context: Context, macs: Set<String>): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val desiredMacs = macs.mapNotNull(TetherClientDiscovery::normalizeMac).toSet()
        val macClass = Class.forName("android.net.MacAddress")
        val fromString = macClass.getMethod("fromString", String::class.java)
        val macObjects = desiredMacs.mapNotNull { mac ->
            runCatching { fromString.invoke(null, mac) }.getOrNull()
        }
        val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
        for (mgr in resolveSoftApManagers(context)) {
            val getCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                    it.parameterTypes.isEmpty()
            } ?: continue
            val setCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "setSoftApConfiguration" || it.name == "semSetSoftApConfiguration") &&
                    it.parameterTypes.size == 1
            } ?: continue
            val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
            val currentBlocked: Set<String>? = runCatching {
                val rawList = current.javaClass.getMethod("getBlockedClientList").invoke(current) as? Iterable<*>
                    ?: return@runCatching null
                rawList.mapNotNull { entry ->
                    entry?.toString()?.let(TetherClientDiscovery::normalizeMac)
                }.toSet()
            }.getOrNull()
            if (!shouldApplySoftApBlockedMacs(currentBlocked, desiredMacs)) {
                return true
            }
            val applied = runCatching {
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                builderClass.getMethod("setBlockedClientList", List::class.java)
                    .invoke(builder, macObjects)
                val updated = builderClass.getMethod("build").invoke(builder)
                setCfg.invoke(mgr, updated) as? Boolean ?: true
            }.getOrDefault(false)
            if (applied) return true
        }
        return false
    }

    internal fun buildApplyIptablesBlockCmd(macs: Set<String>): String {
        val safeMacs = macs.mapNotNull(TetherClientDiscovery::normalizeMac).distinct().sorted()
        val sb = StringBuilder()
        sb.append("(iptables -w 2 -N $IPTABLES_BLOCK_CHAIN 2>/dev/null || true) && ")
        sb.append("iptables -w 2 -F $IPTABLES_BLOCK_CHAIN && ")
        sb.append("(iptables -w 2 -C FORWARD -j $IPTABLES_BLOCK_CHAIN 2>/dev/null || iptables -w 2 -I FORWARD 1 -j $IPTABLES_BLOCK_CHAIN)")
        for (mac in safeMacs) {
            sb.append(" && iptables -w 2 -A $IPTABLES_BLOCK_CHAIN -m mac --mac-source '$mac' -j DROP")
        }
        sb.append("; rc=\$?; ")
        sb.append("ip6tables -w 2 -N $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; ")
        sb.append("ip6tables -w 2 -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; ")
        sb.append("(ip6tables -w 2 -C FORWARD -j $IPTABLES_BLOCK_CHAIN 2>/dev/null || ip6tables -w 2 -I FORWARD 1 -j $IPTABLES_BLOCK_CHAIN 2>/dev/null) || true; ")
        for (mac in safeMacs) {
            sb.append("ip6tables -w 2 -A $IPTABLES_BLOCK_CHAIN -m mac --mac-source '$mac' -j DROP 2>/dev/null || true; ")
        }
        sb.append("exit \$rc")
        return sb.toString()
    }

    internal fun buildClearIptablesBlockCmd(): String =
        "while iptables -w 2 -D FORWARD -j $IPTABLES_BLOCK_CHAIN 2>/dev/null; do :; done; " +
            "iptables -w 2 -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; " +
            "iptables -w 2 -X $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; " +
            "while ip6tables -w 2 -D FORWARD -j $IPTABLES_BLOCK_CHAIN 2>/dev/null; do :; done; " +
            "ip6tables -w 2 -F $IPTABLES_BLOCK_CHAIN 2>/dev/null || true; " +
            "ip6tables -w 2 -X $IPTABLES_BLOCK_CHAIN 2>/dev/null || true"

    fun applyIptablesBlockedClients(macs: Set<String>): Boolean =
        TetherClientDiscovery.runShellExit(buildApplyIptablesBlockCmd(macs), timeoutMs = 4000L) == 0

    fun clearIptablesBlockedClients() {
        runCatching {
            TetherClientDiscovery.runShellExit(buildClearIptablesBlockCmd(), timeoutMs = 2500L)
        }
    }

    fun stopSoftApManagers(context: Context?) {
        if (context == null) return
        runCatching {
            val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            wifiManager?.javaClass?.methods?.firstOrNull {
                it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
            }?.invoke(wifiManager)
        }
        runCatching {
            val semWifi = context.getSystemService("sem_wifi")
            if (semWifi != null) {
                semWifi.javaClass.methods.firstOrNull {
                    it.name == "stopSoftAp" && it.parameterTypes.isEmpty()
                }?.invoke(semWifi)
                semWifi.javaClass.methods.firstOrNull {
                    it.name == "semSetWifiApEnabled" && it.parameterTypes.size == 2 &&
                        it.parameterTypes[1] == Boolean::class.javaPrimitiveType
                }?.invoke(semWifi, null, false)
            }
        }
    }

    fun startWifiHotspotFallback(
        context: Context,
        isApActive: () -> Boolean,
    ): String? {
        val semOk = runCatching {
            val semWifi = context.getSystemService("sem_wifi") ?: return@runCatching false
            val semSet = semWifi.javaClass.methods.firstOrNull {
                it.name == "semSetWifiApEnabled" &&
                    it.parameterTypes.size == 2 &&
                    it.parameterTypes[1] == Boolean::class.javaPrimitiveType
            } ?: return@runCatching false
            semSet.isAccessible = true
            if ((semSet.invoke(semWifi, null, true) as? Boolean) != true) return@runCatching false
            val deadline = System.currentTimeMillis() + 2500L
            while (System.currentTimeMillis() < deadline && !isApActive()) {
                runCatching { Thread.sleep(150L) }
            }
            isApActive()
        }.getOrDefault(false)
        if (semOk) return null

        val legacyCmOk = runCatching {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) ?: return@runCatching false
            val cbClass = Class.forName("android.net.ConnectivityManager\$OnStartTetheringCallback")
            val startMethod = cm.javaClass.methods.firstOrNull {
                it.name == "startTethering" &&
                    it.parameterTypes.size >= 3 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType &&
                    it.parameterTypes[1] == Boolean::class.javaPrimitiveType &&
                    cbClass.isAssignableFrom(it.parameterTypes[2])
            } ?: return@runCatching false
            val cb = if (cbClass.isInterface) {
                Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { _, _, _ -> null }
            } else {
                null
            }
            startMethod.isAccessible = true
            if (startMethod.parameterTypes.size == 3) {
                startMethod.invoke(cm, TetherUserService.TETHERING_WIFI, false, cb)
            } else {
                startMethod.invoke(cm, TetherUserService.TETHERING_WIFI, false, cb, Handler(Looper.getMainLooper()))
            }
            val deadline = System.currentTimeMillis() + 2500L
            while (System.currentTimeMillis() < deadline && !isApActive()) {
                runCatching { Thread.sleep(150L) }
            }
            isApActive()
        }.getOrDefault(false)
        if (legacyCmOk) return null

        return try {
            val wifiManager = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                ?: return "wifi service unavailable"
            val method = wifiManager.javaClass.methods.firstOrNull {
                it.name == "startTetheredHotspot" && it.parameterTypes.size == 1
            }
            if (method != null) {
                method.isAccessible = true
                if ((method.invoke(wifiManager, null) as? Boolean) == true) return null
                "startTetheredHotspot returned false"
            } else {
                "startTetheredHotspot unavailable"
            }
        } catch (error: Throwable) {
            TetherClientDiscovery.unwrapThrowableMessage(error)
        }
    }

    internal class KeepAwakeAndTimeoutController {
        private val lockGuard = Any()
        private var shellWakeLock: PowerManager.WakeLock? = null
        private var shellWifiLock: WifiManager.WifiLock? = null
        private var savedSoftApTimeoutEnabled: Int? = null
        private var savedSoftApAutoShutdown: Boolean? = null
        @Volatile
        private var lastWakeLockAcquireMonoMs: Long = 0L

        @Suppress("DEPRECATION")
        fun acquireLocks(context: Context) = synchronized(lockGuard) {
            runCatching {
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                if (shellWakeLock == null && pm != null) {
                    shellWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "com.android.shell:FlClashTether").apply {
                        setReferenceCounted(false)
                    }
                }
                shellWakeLock?.acquire(WAKE_LOCK_TIMEOUT_MS)
                lastWakeLockAcquireMonoMs = SystemClock.elapsedRealtime()
            }
            runCatching {
                val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                if (shellWifiLock == null && wm != null) {
                    val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                    } else {
                        WifiManager.WIFI_MODE_FULL_HIGH_PERF
                    }
                    shellWifiLock = wm.createWifiLock(mode, "com.android.shell:FlClashTetherWifi").apply {
                        setReferenceCounted(false)
                    }
                }
                if (shellWifiLock?.isHeld == false) {
                    shellWifiLock?.acquire()
                }
            }
        }

        fun refreshWakeLockIfNeeded(nowMonoMs: Long = SystemClock.elapsedRealtime()) = synchronized(lockGuard) {
            val lock = shellWakeLock ?: return@synchronized
            if (!lock.isHeld ||
                nowMonoMs < lastWakeLockAcquireMonoMs ||
                nowMonoMs - lastWakeLockAcquireMonoMs >= WAKE_LOCK_REFRESH_INTERVAL_MS
            ) {
                runCatching {
                    lock.acquire(WAKE_LOCK_TIMEOUT_MS)
                    lastWakeLockAcquireMonoMs = nowMonoMs
                }
            }
        }

        fun releaseLocks() = synchronized(lockGuard) {
            runCatching {
                if (shellWakeLock?.isHeld == true) shellWakeLock?.release()
            }
            shellWakeLock = null
            lastWakeLockAcquireMonoMs = 0L
            runCatching {
                if (shellWifiLock?.isHeld == true) shellWifiLock?.release()
            }
            shellWifiLock = null
        }

        companion object {
            const val WAKE_LOCK_TIMEOUT_MS = 10 * 60_000L
            const val WAKE_LOCK_REFRESH_INTERVAL_MS = 4 * 60_000L
        }

        fun disableIdleTimeout(context: Context, allowSoftApConfigWrite: Boolean = true) {
            disableIdleTimeoutWithStorage(androidTimeoutStorage(context), allowSoftApConfigWrite)
        }

        internal fun disableIdleTimeoutWithStorage(
            storage: TimeoutStorage,
            allowSoftApConfigWrite: Boolean = true,
        ) {
            val persisted = storage.readPersistedTimeout()
            if (savedSoftApTimeoutEnabled == null) {
                if (persisted != null) {
                    savedSoftApTimeoutEnabled = persisted
                } else {
                    val existing = storage.readGlobalTimeout()
                    if (existing != null && existing >= 0) {
                        savedSoftApTimeoutEnabled = existing
                        storage.writePersistedTimeout(existing)
                    }
                }
            } else if (persisted == null) {
                storage.writePersistedTimeout(savedSoftApTimeoutEnabled!!)
            }
            storage.writeGlobalTimeout(0)

            if (allowSoftApConfigWrite) {
                val persistedAuto = storage.readPersistedAutoShutdown()
                if (savedSoftApAutoShutdown == null) {
                    if (persistedAuto != null) {
                        savedSoftApAutoShutdown = persistedAuto
                    } else if (storage.readSoftApAutoShutdown() == true) {
                        savedSoftApAutoShutdown = true
                        storage.writePersistedAutoShutdown(true)
                    }
                } else if (persistedAuto == null && savedSoftApAutoShutdown == true) {
                    storage.writePersistedAutoShutdown(true)
                }
                if (savedSoftApAutoShutdown == true) {
                    storage.writeSoftApAutoShutdown(false)
                }
            }
        }

        fun restoreIdleTimeout(context: Context?) {
            if (context != null) {
                restoreIdleTimeoutWithStorage(androidTimeoutStorage(context))
            } else {
                savedSoftApTimeoutEnabled = null
                savedSoftApAutoShutdown = null
            }
        }

        internal fun restoreIdleTimeoutWithStorage(storage: TimeoutStorage) {
            val prev = savedSoftApTimeoutEnabled ?: storage.readPersistedTimeout()
            savedSoftApTimeoutEnabled = null
            if (prev != null) {
                if (storage.writeGlobalTimeout(prev)) {
                    storage.clearPersistedTimeout()
                }
            } else {
                storage.clearPersistedTimeout()
            }
            val prevAuto = savedSoftApAutoShutdown ?: storage.readPersistedAutoShutdown()
            savedSoftApAutoShutdown = null
            if (prevAuto == true) {
                if (storage.readSoftApAutoShutdown() == true || storage.writeSoftApAutoShutdown(true)) {
                    storage.clearPersistedAutoShutdown()
                }
            } else if (prevAuto != null) {
                storage.clearPersistedAutoShutdown()
            }
        }
    }
}
