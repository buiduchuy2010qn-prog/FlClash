package com.follow.clash.tether

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import java.net.NetworkInterface
import java.util.Locale

internal object TetherCellularReset {
    private val CELLULAR_IFACE_PREFIXES = listOf(
        "rmnet",
        "v4-rmnet",
        "ccmni",
        "v4-ccmni",
        "seth_lte",
        "v4-seth",
        "pdp",
        "hisi",
        "wwan",
    )

    private data class MobileDataCycleOutcome(
        val toggledOk: Boolean,
        val restoredOk: Boolean,
        val ipDropped: Boolean,
        val error: String,
    )

    fun readCellularIp(
        context: Context?,
        preferIpv6: Boolean? = null,
    ): String {
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (cm != null) {
            @Suppress("DEPRECATION")
            val cmResult = runCatching {
                cm.allNetworks.flatMap { net ->
                    val caps = cm.getNetworkCapabilities(net) ?: return@flatMap emptyList()
                    if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ||
                        caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) ||
                        !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) ||
                        !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) ||
                        !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
                    ) {
                        return@flatMap emptyList()
                    }
                    // Intentionally do not require NET_CAPABILITY_VALIDATED so 0-balance
                    // cellular plans remain selectable for IP rotation tracking.
                    cm.getLinkProperties(net)?.linkAddresses
                        ?.mapNotNull { it.address?.hostAddress }
                        ?: emptyList()
                }
            }
            if (cmResult.isSuccess) {
                return TetherClientDiscovery.selectPrimaryCellularIp(
                    cmResult.getOrDefault(emptyList()),
                    preferIpv6,
                )
            }
        }

        val ifaceAddresses = runCatching {
            val result = mutableListOf<String>()
            val enumIfaces = NetworkInterface.getNetworkInterfaces()
            while (enumIfaces != null && enumIfaces.hasMoreElements()) {
                val iface = enumIfaces.nextElement()
                val isUp = runCatching { iface.isUp && !iface.isLoopback }.getOrDefault(false)
                if (!isUp) continue
                val lower = iface.name.orEmpty().lowercase(Locale.ROOT)
                if (CELLULAR_IFACE_PREFIXES.none { lower.startsWith(it) }) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    addrs.nextElement().hostAddress?.let(result::add)
                }
            }
            result
        }.getOrDefault(emptyList())
        return TetherClientDiscovery.selectPrimaryCellularIp(ifaceAddresses, preferIpv6)
    }

    private fun pollUntil(
        maxWaitMs: Long,
        intervalMs: Long = 100L,
        condition: () -> Boolean,
    ): Boolean {
        if (condition()) return true
        val deadline = SystemClock.elapsedRealtime() + maxWaitMs
        while (SystemClock.elapsedRealtime() < deadline) {
            runCatching { Thread.sleep(intervalMs) }
            if (condition()) return true
        }
        return condition()
    }

    private fun readGlobalInt(context: Context?, key: String): Int? {
        val cr = context?.contentResolver
        if (cr != null) {
            val readDirect = runCatching { Settings.Global.getString(cr, key) }
            if (readDirect.isSuccess) {
                return readDirect.getOrNull()?.trim()?.toIntOrNull()
            }
        }
        val res = TetherClientDiscovery.runShellCapture("settings get global $key", timeoutMs = 2000L)
        if (res.exitCode != 0) return null
        return res.output.trim().toIntOrNull()
    }

    private fun writeGlobalInt(context: Context?, key: String, value: Int): Boolean {
        val cr = context?.contentResolver
        val wroteDirect = cr != null && runCatching {
            Settings.Global.putInt(cr, key, value)
        }.getOrDefault(false)
        if (wroteDirect) return true
        val res = TetherClientDiscovery.runShellCapture(
            "settings put global $key $value",
            timeoutMs = 2500L,
        )
        return TetherClientDiscovery.isShellToggleOutputSuccessful(res.exitCode, res.output)
    }

    private fun readAirplaneModeOn(context: Context?): Int? =
        readGlobalInt(context, Settings.Global.AIRPLANE_MODE_ON)?.takeIf { it == 0 || it == 1 }

    private fun isCmdAirplaneModeEnabled(): Boolean? {
        val res = TetherClientDiscovery.runShellCapture(
            "cmd connectivity airplane-mode",
            timeoutMs = 2000L,
        )
        if (res.exitCode != 0) return null
        return when (res.output.trim().lowercase(Locale.ROOT)) {
            "enabled" -> true
            "disabled" -> false
            else -> null
        }
    }

    private fun isAirplaneModeActive(context: Context?): Boolean? =
        isCmdAirplaneModeEnabled() ?: when (readAirplaneModeOn(context)) {
            1 -> true
            0 -> false
            else -> null
        }

    private fun tryConnectivitySetAirplaneMode(context: Context?, enable: Boolean): Boolean {
        val cm = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        return runCatching {
            val method = cm.javaClass.getMethod("setAirplaneMode", Boolean::class.javaPrimitiveType)
            method.invoke(cm, enable)
            true
        }.getOrDefault(false)
    }

    private fun attemptSetAirplaneModeOnce(
        context: Context?,
        enable: Boolean,
        forceCommand: Boolean = false,
    ): Boolean {
        if (!forceCommand && isAirplaneModeActive(context) == enable) return true
        var anySucceeded = false

        val cmdVerb = if (enable) "enable" else "disable"
        val r1 = TetherClientDiscovery.runShellCapture(
            "cmd connectivity airplane-mode $cmdVerb",
            timeoutMs = 3500L,
        )
        if (TetherClientDiscovery.isShellToggleOutputSuccessful(r1.exitCode, r1.output)) {
            anySucceeded = true
        }
        if (pollUntil(600L) { isAirplaneModeActive(context) == enable }) return true

        if (tryConnectivitySetAirplaneMode(context, enable)) {
            anySucceeded = true
            if (pollUntil(400L) { isAirplaneModeActive(context) == enable }) return true
        }

        // Only root (uid 0) may broadcast AIRPLANE_MODE; writing AIRPLANE_MODE_ON under uid 2000
        // without the protected broadcast desynchronizes Quick Settings from radio state.
        if (Process.myUid() != 0) {
            return false
        }

        val wroteSetting = writeGlobalInt(
            context,
            Settings.Global.AIRPLANE_MODE_ON,
            if (enable) 1 else 0,
        )
        val r3 = TetherClientDiscovery.runShellCapture(
            "am broadcast -a android.intent.action.AIRPLANE_MODE --ez state $enable",
            timeoutMs = 3500L,
        )
        val broadcastOk = TetherClientDiscovery.isShellToggleOutputSuccessful(r3.exitCode, r3.output)
        if (enable && !broadcastOk) {
            if (wroteSetting) {
                writeGlobalInt(context, Settings.Global.AIRPLANE_MODE_ON, 0)
            }
            return false
        }
        if (broadcastOk || (!enable && wroteSetting)) {
            anySucceeded = true
        }
        if (pollUntil(500L) { isAirplaneModeActive(context) == enable }) return true

        val observed = isAirplaneModeActive(context)
        return if (observed != null) observed == enable else anySucceeded
    }

    private fun trySetAirplaneMode(
        context: Context?,
        enable: Boolean,
        forceCommand: Boolean = false,
    ): Boolean {
        if (attemptSetAirplaneModeOnce(context, enable, forceCommand)) return true
        if (!enable) {
            runCatching { Thread.sleep(350L) }
            return attemptSetAirplaneModeOnce(context, enable = false, forceCommand = true)
        }
        return false
    }

    fun readDefaultDataSubId(): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return -1
        return runCatching {
            val subId = SubscriptionManager.getDefaultDataSubscriptionId()
            if (subId >= 0) subId else -1
        }.getOrDefault(-1)
    }

    private fun resolveTelephonyForSub(context: Context?, subId: Int): TelephonyManager? {
        val tm = context?.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null
        if (subId > 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            return runCatching { tm.createForSubscriptionId(subId) }.getOrDefault(tm)
        }
        return tm
    }

    private fun readTelephonyDataEnabled(context: Context?, subId: Int): Boolean? {
        val tm = resolveTelephonyForSub(context, subId) ?: return null
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        return runCatching { tm.isDataEnabled }.getOrNull()
    }

    fun readMobileDataEnabled(context: Context?, subId: Int = readDefaultDataSubId()): Boolean? {
        readTelephonyDataEnabled(context, subId)?.let { return it }
        val keys = listOfNotNull(if (subId > 0) "mobile_data$subId" else null, "mobile_data").distinct()
        for (key in keys) {
            val raw = readGlobalInt(context, key)
            if (raw == 1) return true
            if (raw == 0) return false
        }
        return null
    }

    private fun tryTelephonySetDataEnabled(
        context: Context?,
        subId: Int,
        enabled: Boolean,
    ): Boolean {
        val tm = resolveTelephonyForSub(context, subId) ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val byReason = runCatching {
                val method = tm.javaClass.getMethod(
                    "setDataEnabledForReason",
                    Int::class.javaPrimitiveType,
                    Boolean::class.javaPrimitiveType,
                )
                method.invoke(tm, 0, enabled)
                true
            }.getOrDefault(false)
            if (byReason) return true
        }
        return runCatching {
            val method = tm.javaClass.getMethod("setDataEnabled", Boolean::class.javaPrimitiveType)
            method.invoke(tm, enabled)
            true
        }.getOrDefault(false)
    }

    private fun restoreMobileData(
        context: Context?,
        subId: Int,
        wroteSettingsKeys: List<String>,
    ): Boolean {
        fun applyRestore(): Boolean {
            var anyCmdOk = tryTelephonySetDataEnabled(context, subId, true)
            val svcRes = TetherClientDiscovery.runShellCapture("svc data enable", timeoutMs = 3500L)
            if (TetherClientDiscovery.isShellToggleOutputSuccessful(svcRes.exitCode, svcRes.output)) {
                anyCmdOk = true
            }
            for (key in wroteSettingsKeys) {
                if (writeGlobalInt(context, key, 1)) anyCmdOk = true
            }
            return anyCmdOk
        }

        fun isDataRestoredNow(): Boolean {
            readTelephonyDataEnabled(context, subId)?.let { return it }
            return readCellularIp(context).isNotEmpty()
        }

        var anyRestoreCmdOk = applyRestore()
        if (!pollUntil(800L) { isDataRestoredNow() }) {
            runCatching { Thread.sleep(350L) }
            if (applyRestore()) anyRestoreCmdOk = true
            pollUntil(600L) { isDataRestoredNow() }
        }
        if (!anyRestoreCmdOk) return false
        readTelephonyDataEnabled(context, subId)?.let { return it }
        return readMobileDataEnabled(context, subId) ?: true
    }

    fun holdWithDropSampling(
        context: Context?,
        delayMs: Long,
        beforeIp: String,
    ): Boolean {
        var observedDrop = false
        val preDropWait = (delayMs / 2L).coerceAtMost(1500L)
        runCatching { Thread.sleep(preDropWait) }
        if (beforeIp.isNotEmpty() && readCellularIp(context).isEmpty()) {
            observedDrop = true
        }
        val rem = (delayMs - preDropWait).coerceAtLeast(0L)
        if (rem > 0L) {
            runCatching { Thread.sleep(rem) }
        }
        if (!observedDrop && beforeIp.isNotEmpty() && readCellularIp(context).isEmpty()) {
            observedDrop = true
        }
        return observedDrop
    }

    private fun tryMobileDataCycle(
        context: Context?,
        delayMs: Long,
        beforeIp: String,
        subId: Int,
    ): MobileDataCycleOutcome {
        val snapshottedKeys = listOfNotNull(
            if (subId > 0) "mobile_data$subId" else null,
            "mobile_data",
        ).distinct().filter { readGlobalInt(context, it) == 1 }

        fun isHardwareDataOffNow(): Boolean =
            readTelephonyDataEnabled(context, subId) == false ||
                (beforeIp.isNotEmpty() && readCellularIp(context).isEmpty())

        var anyDirectToggleSucceeded = false
        val wroteSettingsKeys = mutableListOf<String>()
        var observedDrop = false
        var offConfirmed = false
        var restoredOk = true
        var attemptedDisable = false

        try {
            attemptedDisable = true
            if (tryTelephonySetDataEnabled(context, subId, false)) {
                anyDirectToggleSucceeded = true
                pollUntil(400L) { isHardwareDataOffNow() }
            }
            if (!isHardwareDataOffNow()) {
                val res = TetherClientDiscovery.runShellCapture("svc data disable", timeoutMs = 3500L)
                if (TetherClientDiscovery.isShellToggleOutputSuccessful(res.exitCode, res.output)) {
                    anyDirectToggleSucceeded = true
                }
                pollUntil(500L) { isHardwareDataOffNow() }
            }
            if (!isHardwareDataOffNow() && snapshottedKeys.isNotEmpty()) {
                for (key in snapshottedKeys) {
                    if (writeGlobalInt(context, key, 0)) {
                        wroteSettingsKeys.add(key)
                    }
                }
                pollUntil(400L) { isHardwareDataOffNow() }
            }

            val telephonyOffNow = readTelephonyDataEnabled(context, subId) == false
            val ipDroppedNow = beforeIp.isNotEmpty() && readCellularIp(context).isEmpty()
            if (ipDroppedNow) observedDrop = true
            offConfirmed = telephonyOffNow ||
                ipDroppedNow ||
                (anyDirectToggleSucceeded && readTelephonyDataEnabled(context, subId) != true)

            if (offConfirmed && holdWithDropSampling(context, delayMs, beforeIp)) {
                observedDrop = true
            }
        } finally {
            if (attemptedDisable) {
                restoredOk = restoreMobileData(context, subId, wroteSettingsKeys)
            }
        }

        val err = when {
            !offConfirmed -> "svc_data_toggle_failed"
            !restoredOk -> "svc_data_restore_failed"
            else -> ""
        }
        return MobileDataCycleOutcome(
            toggledOk = offConfirmed,
            restoredOk = restoredOk,
            ipDropped = observedDrop,
            error = err,
        )
    }

    fun resetCellularNetwork(
        shellContext: Context?,
        airplaneMode: Boolean,
        holdMs: Int,
        hotspotActive: Boolean = false,
    ): String {
        val uid = Process.myUid()
        if (uid != 2000 && uid != 0) {
            return "{\"ok\":false,\"mode\":\"none\",\"downgraded\":false,\"beforeIp\":\"\",\"afterIp\":\"\",\"ipChanged\":false,\"onWifi\":false,\"error\":\"privileged_uid_required\"}"
        }
        val delayMs = holdMs.coerceIn(1500, 6000).toLong()
        val adbEnabled = readGlobalInt(shellContext, Settings.Global.ADB_ENABLED) ?: 0
        val adbWifiEnabled = readGlobalInt(shellContext, "adb_wifi_enabled") ?: 0
        val wifiConnected = runCatching {
            val cm = shellContext?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return@runCatching adbEnabled == 0
            @Suppress("DEPRECATION")
            cm.allNetworks.any { network ->
                val caps = cm.getNetworkCapabilities(network) ?: return@any false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            }
        }.getOrDefault(adbEnabled == 0)

        val subId = readDefaultDataSubId()
        val wasDataEnabled = readMobileDataEnabled(shellContext, subId)
        val alreadyAirplane = isAirplaneModeActive(shellContext) == true
        if (wasDataEnabled == false && !alreadyAirplane) {
            return "{\"ok\":false,\"mode\":\"none\",\"downgraded\":false,\"beforeIp\":\"\",\"afterIp\":\"\",\"ipChanged\":false,\"onWifi\":$wifiConnected,\"error\":\"mobile_data_disabled\"}"
        }

        val beforeIp = readCellularIp(shellContext)
        val (initialStrategy, initialDowngraded) = TetherClientDiscovery.resolveCellularResetStrategy(
            requestedAirplane = airplaneMode,
            uid = uid,
            adbEnabled = adbEnabled,
            wifiConnected = wifiConnected,
            hotspotActive = hotspotActive,
            adbWifiEnabled = adbWifiEnabled,
        )
        if (alreadyAirplane && initialStrategy == "cellular_data") {
            return "{\"ok\":false,\"mode\":\"cellular_data\",\"downgraded\":$initialDowngraded,\"beforeIp\":\"\",\"afterIp\":\"\",\"ipChanged\":false,\"onWifi\":$wifiConnected,\"error\":\"airplane_mode_active\"}"
        }

        var finalStrategy = initialStrategy
        var finalDowngraded = initialDowngraded
        var ok = false
        var lastCmdError = ""
        var ipDroppedDuringCycle = false

        if (initialStrategy == "airplane") {
            if (alreadyAirplane) {
                runCatching { Thread.sleep(500L) }
                val restored = trySetAirplaneMode(shellContext, false, forceCommand = true)
                ok = restored
                if (!restored) lastCmdError = "airplane_restore_failed"
            } else {
                val enabledOk = trySetAirplaneMode(shellContext, true)
                if (enabledOk) {
                    try {
                        if (holdWithDropSampling(shellContext, delayMs, beforeIp)) {
                            ipDroppedDuringCycle = true
                        }
                    } finally {
                        val restored = trySetAirplaneMode(shellContext, false, forceCommand = true)
                        ok = restored
                        if (!restored) lastCmdError = "airplane_restore_failed"
                    }
                } else {
                    val rollbackOk = trySetAirplaneMode(shellContext, false, forceCommand = true)
                    if (!rollbackOk) {
                        lastCmdError = "airplane_restore_failed"
                    } else {
                        finalStrategy = "cellular_data"
                        finalDowngraded = true
                    }
                }
            }
        }

        if (finalStrategy == "cellular_data" && lastCmdError.isEmpty() && !ok) {
            val outcome = tryMobileDataCycle(shellContext, delayMs, beforeIp, subId)
            ok = outcome.toggledOk && outcome.restoredOk
            if (outcome.ipDropped) ipDroppedDuringCycle = true
            if (!ok) {
                lastCmdError = outcome.error.ifEmpty { "svc_data_toggle_failed" }
            }
        }

        val afterIp = if (ok) {
            waitForCellularIpAfterReset(
                context = shellContext,
                beforeIp = beforeIp,
                ipDroppedDuringCycle = ipDroppedDuringCycle,
                wifiConnected = wifiConnected,
            )
        } else {
            ""
        }

        val ipChanged = beforeIp.isNotEmpty() && afterIp.isNotEmpty() && beforeIp != afterIp
        return "{\"ok\":$ok," +
            "\"mode\":\"${TetherClientDiscovery.escapeJson(finalStrategy)}\"," +
            "\"downgraded\":$finalDowngraded," +
            "\"beforeIp\":\"${TetherClientDiscovery.escapeJson(beforeIp)}\"," +
            "\"afterIp\":\"${TetherClientDiscovery.escapeJson(afterIp)}\"," +
            "\"ipChanged\":$ipChanged," +
            "\"onWifi\":$wifiConnected," +
            "\"error\":\"${TetherClientDiscovery.escapeJson(lastCmdError)}\"}"
    }

    fun waitForCellularIpAfterReset(
        context: Context?,
        beforeIp: String,
        ipDroppedDuringCycle: Boolean,
        wifiConnected: Boolean,
    ): String {
        val preferIpv6: Boolean? = if (beforeIp.isEmpty()) null else beforeIp.contains(':')
        if (beforeIp.isEmpty() && wifiConnected) {
            runCatching { Thread.sleep(800L) }
            return readCellularIp(context, preferIpv6)
        }
        val startMs = SystemClock.elapsedRealtime()
        val deadline = startMs + 9000L
        var sameIpRetries = 0
        var lastMismatchFamily = ""
        while (SystemClock.elapsedRealtime() < deadline) {
            val candidate = readCellularIp(context, preferIpv6)
            if (candidate.isNotEmpty()) {
                val elapsed = SystemClock.elapsedRealtime() - startMs
                if (preferIpv6 != null && candidate.contains(':') != preferIpv6 && elapsed < 2500L) {
                    lastMismatchFamily = candidate
                    runCatching { Thread.sleep(400L) }
                    continue
                }
                if (beforeIp.isNotEmpty() &&
                    candidate == beforeIp &&
                    !ipDroppedDuringCycle &&
                    elapsed < 1600L &&
                    sameIpRetries < 3
                ) {
                    sameIpRetries++
                    runCatching { Thread.sleep(400L) }
                    continue
                }
                return candidate
            }
            runCatching { Thread.sleep(400L) }
        }
        return lastMismatchFamily
    }

    internal data class RootCellularOutcome(
        val ok: Boolean,
        val mode: String,
        val downgraded: Boolean,
        val beforeIp: String,
        val afterIp: String,
        val ipChanged: Boolean,
        val onWifi: Boolean,
        val error: String,
    )

    private fun runSuCaptured(cmd: String, timeoutMs: Long = 5000L): TetherClientDiscovery.ShellCommandResult =
        TetherClientDiscovery.executeCommand(listOf("su", "-c", cmd), timeoutMs)

    fun emergencyRestoreViaSu() {
        runCatching {
            runSuCaptured(
                "(cmd connectivity airplane-mode disable 2>&1 || true); " +
                    "(settings put global airplane_mode_on 0 2>&1 || true); " +
                    "(am broadcast -a android.intent.action.AIRPLANE_MODE --ez state false 2>&1 || true); " +
                    "(svc data enable 2>&1 || true)",
                timeoutMs = 5000L,
            )
        }
    }

    fun runRootCellularReset(
        context: Context,
        airplaneMode: Boolean,
        holdMs: Int,
        hotspotActive: Boolean,
        wifiConnected: Boolean,
    ): RootCellularOutcome {
        val delayMs = holdMs.coerceIn(1500, 6000).toLong()
        val subId = readDefaultDataSubId()
        val wasDataEnabled = readMobileDataEnabled(context, subId)
        val alreadyAirplane = readGlobalInt(context, Settings.Global.AIRPLANE_MODE_ON) == 1 ||
            runSuCaptured("cmd connectivity airplane-mode", 2000L).output.trim().lowercase(Locale.ROOT) == "enabled"

        if (wasDataEnabled == false && !alreadyAirplane) {
            return RootCellularOutcome(
                ok = false,
                mode = "none",
                downgraded = false,
                beforeIp = "",
                afterIp = "",
                ipChanged = false,
                onWifi = wifiConnected,
                error = "mobile_data_disabled",
            )
        }

        val beforeIp = readCellularIp(context)
        val (strategy, downgraded) = TetherClientDiscovery.resolveCellularResetStrategy(
            requestedAirplane = airplaneMode,
            uid = 0,
            adbEnabled = 1,
            wifiConnected = wifiConnected,
            hotspotActive = hotspotActive,
        )
        if (alreadyAirplane && strategy == "cellular_data") {
            return RootCellularOutcome(
                ok = false,
                mode = "cellular_data",
                downgraded = downgraded,
                beforeIp = "",
                afterIp = "",
                ipChanged = false,
                onWifi = wifiConnected,
                error = "airplane_mode_active",
            )
        }

        var ok = false
        var ipDropped = false
        var err = ""

        if (strategy == "airplane") {
            val enable1 = if (alreadyAirplane) {
                true
            } else {
                val r1 = runSuCaptured("cmd connectivity airplane-mode enable", 4000L)
                TetherClientDiscovery.isShellToggleOutputSuccessful(r1.exitCode, r1.output) || run {
                    val r2 = runSuCaptured(
                        "settings put global airplane_mode_on 1 && am broadcast -a android.intent.action.AIRPLANE_MODE --ez state true",
                        4000L,
                    )
                    TetherClientDiscovery.isShellToggleOutputSuccessful(r2.exitCode, r2.output)
                }
            }
            if (enable1) {
                try {
                    ipDropped = if (alreadyAirplane) false else holdWithDropSampling(context, delayMs, beforeIp)
                } finally {
                    val off1 = runSuCaptured("cmd connectivity airplane-mode disable", 4000L)
                    var restored = TetherClientDiscovery.isShellToggleOutputSuccessful(off1.exitCode, off1.output)
                    if (!restored) {
                        runCatching { Thread.sleep(350L) }
                        val off2 = runSuCaptured(
                            "cmd connectivity airplane-mode disable 2>&1 || true; settings put global airplane_mode_on 0 && am broadcast -a android.intent.action.AIRPLANE_MODE --ez state false",
                            4500L,
                        )
                        restored = TetherClientDiscovery.isShellToggleOutputSuccessful(off2.exitCode, off2.output) ||
                            readAirplaneModeOn(context) == 0
                    }
                    ok = restored
                    if (!ok) err = "airplane_restore_failed"
                }
            } else {
                emergencyRestoreViaSu()
                err = "airplane_toggle_failed"
            }
        } else {
            val dataKeys = listOfNotNull(
                if (subId > 0) "mobile_data$subId" else null,
                "mobile_data",
            ).distinct().filter { readGlobalInt(context, it) == 1 }
            val disableRes = runSuCaptured("svc data disable", 4000L)
            var directOffOk = TetherClientDiscovery.isShellToggleOutputSuccessful(disableRes.exitCode, disableRes.output)
            var wroteFallback = false
            if (!directOffOk && dataKeys.isNotEmpty()) {
                val putOff = dataKeys.joinToString(" && ") { "settings put global $it 0" }
                val rPut = runSuCaptured(putOff, 3000L)
                wroteFallback = TetherClientDiscovery.isShellToggleOutputSuccessful(rPut.exitCode, rPut.output)
            }
            val offConfirmed = directOffOk ||
                readTelephonyDataEnabled(context, subId) == false ||
                (wroteFallback && beforeIp.isNotEmpty() && pollUntil(500L) { readCellularIp(context).isEmpty() })
            try {
                if (offConfirmed) {
                    ipDropped = holdWithDropSampling(context, delayMs, beforeIp)
                }
            } finally {
                val on1 = runSuCaptured("svc data enable", 4000L)
                var onOk = TetherClientDiscovery.isShellToggleOutputSuccessful(on1.exitCode, on1.output)
                if (wroteFallback && dataKeys.isNotEmpty()) {
                    val putOn = dataKeys.joinToString(" && ") { "settings put global $it 1" }
                    val rOn = runSuCaptured(putOn, 3000L)
                    if (TetherClientDiscovery.isShellToggleOutputSuccessful(rOn.exitCode, rOn.output)) onOk = true
                }
                if (!onOk) {
                    runCatching { Thread.sleep(350L) }
                    val on2 = runSuCaptured("svc data enable", 4000L)
                    onOk = TetherClientDiscovery.isShellToggleOutputSuccessful(on2.exitCode, on2.output)
                }
                if (onOk) {
                    pollUntil(800L) { readTelephonyDataEnabled(context, subId) == true }
                }
                val restored = onOk && (readTelephonyDataEnabled(context, subId) != false)
                ok = offConfirmed && restored
                if (!offConfirmed) {
                    err = "svc_data_toggle_failed"
                } else if (!restored) {
                    err = "svc_data_restore_failed"
                }
            }
        }

        val afterIp = if (ok) {
            waitForCellularIpAfterReset(
                context = context,
                beforeIp = beforeIp,
                ipDroppedDuringCycle = ipDropped,
                wifiConnected = wifiConnected,
            )
        } else {
            ""
        }
        val ipChanged = beforeIp.isNotEmpty() && afterIp.isNotEmpty() && beforeIp != afterIp
        return RootCellularOutcome(
            ok = ok,
            mode = strategy,
            downgraded = downgraded,
            beforeIp = beforeIp,
            afterIp = afterIp,
            ipChanged = ipChanged,
            onWifi = wifiConnected,
            error = err,
        )
    }
}
