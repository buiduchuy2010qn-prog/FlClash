package com.follow.clash.tether

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.SystemClock
import java.net.NetworkInterface
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

internal object TetherDownstreamController {
    private const val STOP_TETHERING_MAX_ATTEMPTS = 3
    private const val STOP_POLLS_PER_ATTEMPT = 10
    private const val STOP_POLL_INTERVAL_MS = 120L
    private const val PERIODIC_UPSTREAM_AUDIT_MS = 15_000L

    fun isWifiHotspotActive(
        context: Context,
        tm: Any?,
        liveWifiApState: Int,
        activeTetheringTypes: Set<Int>,
        liveTetheredIfaces: Set<String>,
        clientCollector: TetherClientCollector,
    ): Boolean {
        val apState = TetherSoftApHelper.readWifiManagerApState(context, liveWifiApState)
        if (apState == 12 || apState == 13) return true
        if (apState == 10 || apState == 11) {
            if (TetherUserService.TETHERING_USB in activeTetheringTypes ||
                TetherUserService.TETHERING_ETHERNET in activeTetheringTypes
            ) {
                if (liveTetheredIfaces.any { TetherClientDiscovery.isUsbOrEthInterfaceName(it) }) return true
                if (TetherNetworkBridge.hasTetheredIfaces(tm)) return true
            }
            return false
        }
        if (liveTetheredIfaces.any { TetherClientDiscovery.isDownstreamHotspotInterfaceName(it) }) return true
        if (TetherNetworkBridge.hasTetheredIfaces(tm)) return true
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE)
        if (TetherNetworkBridge.hasTetheredIfaces(cm)) return true
        val wifiStarted = TetherUserService.TETHERING_WIFI in activeTetheringTypes
        if (clientCollector.hasActiveDownstreamHotspotInterface(context, wifiStarted, apState, liveTetheredIfaces)) {
            return true
        }
        val netIfacesUp = runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching null
            var found = false
            while (ifaces.hasMoreElements()) {
                val ni = ifaces.nextElement()
                val up = runCatching { ni.isUp && !ni.isLoopback }.getOrDefault(false)
                if (up && TetherClientDiscovery.isDownstreamHotspotInterfaceName(ni.name.orEmpty())) {
                    found = true
                    break
                }
            }
            found
        }.getOrNull()
        if (netIfacesUp != null) return netIfacesUp
        val ipLinkUp = TetherClientDiscovery.readCommandOutput(listOf("ip", "-o", "link", "show", "up"))
        return TetherClientDiscovery.isHotspotActiveFromShellOutputs(ipLinkUp, "")
    }

    fun evaluateUpstreamHealth(
        iface: String,
        cm: ConnectivityManager?,
        tm: Any?,
        liveUpstreamNetwork: AtomicReference<Network?>,
        liveUpstreamIface: AtomicReference<String?>,
        lastUpstreamDumpElapsedMs: AtomicLong,
        evaluateTracker: (String?) -> UpstreamHealthDecision,
        stillOwnsSession: () -> Boolean,
        onHealthy: () -> Unit,
    ): Boolean {
        val nowElapsed = SystemClock.elapsedRealtime()
        val initialObserved = liveUpstreamIface.get()?.trim().orEmpty()
        val needsPeriodicAudit = nowElapsed - lastUpstreamDumpElapsedMs.get() >= PERIODIC_UPSTREAM_AUDIT_MS
        if (!needsPeriodicAudit && initialObserved.equals(iface, ignoreCase = true)) {
            evaluateTracker(initialObserved)
            onHealthy()
            return true
        }
        val observed = TetherNetworkBridge.refreshObservedUpstream(
            cm = cm,
            expectedIface = iface,
            liveUpstreamNetwork = liveUpstreamNetwork,
            liveUpstreamIface = liveUpstreamIface,
            lastDumpElapsedMs = lastUpstreamDumpElapsedMs,
            forceDump = needsPeriodicAudit,
        )
        return when (evaluateTracker(observed)) {
            UpstreamHealthDecision.HEALTHY,
            UpstreamHealthDecision.HOLD_COOLDOWN,
            -> {
                onHealthy()
                true
            }
            UpstreamHealthDecision.RELOCK_PREFER_TEST -> {
                if (stillOwnsSession() && tm != null && cm != null) {
                    runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, true) }
                }
                onHealthy()
                true
            }
            UpstreamHealthDecision.HEAL_REQUIRED -> {
                val confirmedList = TetherUpstreamInspector.queryObservedUpstreams()
                val confirmed = TetherUpstreamInspector.selectPrimaryObservedUpstream(iface, confirmedList)
                lastUpstreamDumpElapsedMs.set(SystemClock.elapsedRealtime())
                liveUpstreamIface.set(confirmed)
                if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(iface, confirmedList)) {
                    evaluateTracker(confirmed)
                    onHealthy()
                    true
                } else {
                    false
                }
            }
        }
    }

    fun stopConflictingDownstreams(
        tm: Any,
        includeUsb: Boolean,
        restartAllNonWifi: Boolean,
        activeTetheringTypes: MutableSet<Int>,
        liveTetheredIfaces: Set<String>,
        isAnyUsbUp: () -> Boolean,
    ) {
        val typesToStop = TetherUpstreamInspector.resolveConflictingDownstreamTypesToStop(
            includeUsb = includeUsb,
            activeTetheredIfaces = liveTetheredIfaces,
            hasUsbOrEthUp = isAnyUsbUp(),
            restartAllNonWifiDownstreams = restartAllNonWifi,
        )
        for (type in typesToStop) {
            TetherNetworkBridge.stopTetheringType(tm, type)
            activeTetheringTypes.remove(type)
        }
        if (typesToStop.isNotEmpty()) {
            val deadline = System.currentTimeMillis() + 1500L
            while (System.currentTimeMillis() < deadline && isAnyUsbUp()) {
                runCatching { Thread.sleep(120L) }
            }
        }
    }

    private fun startWifiTetheringAttempt(
        context: Context,
        tm: Any,
        isWifiApActive: (Context, Any?) -> Boolean,
    ): String? {
        val executor = TetherNetworkBridge.tetheringCallbackExecutor
        val exemptErr = TetherNetworkBridge.invokeStartTethering(
            tm,
            TetherUserService.TETHERING_WIFI,
            executor,
            exemptEntitlement = true,
        )
        if (exemptErr == null || (exemptErr == "timed out" && isWifiApActive(context, tm))) return null
        val plainErr = TetherNetworkBridge.invokeStartTethering(
            tm,
            TetherUserService.TETHERING_WIFI,
            executor,
            exemptEntitlement = false,
        )
        if (plainErr == null || (plainErr == "timed out" && isWifiApActive(context, tm))) return null
        val wifiErr = TetherSoftApHelper.startWifiHotspotFallback(context) {
            isWifiApActive(context, null)
        }
        if (wifiErr == null) return null
        return "exempt[$exemptErr]; plain[$plainErr]; wifi[$wifiErr]"
    }

    fun startStandaloneWifiHotspot(
        context: Context,
        tm: Any,
        isWifiApActive: (Context, Any?) -> Boolean,
        onBandFallbackSaved: (Any) -> Unit,
    ): Boolean {
        if (isWifiApActive(context, tm)) return true
        val firstErr = startWifiTetheringAttempt(context, tm, isWifiApActive)
        if (firstErr == null) return true
        val prevCfg = TetherSoftApBandFallback.tryDowngradeSavedBandTo2Ghz(context)
            ?: error("Failed to start Wi-Fi hotspot: $firstErr")
        val retryErr = startWifiTetheringAttempt(context, tm, isWifiApActive)
        if (retryErr != null) {
            TetherSoftApBandFallback.restoreSoftApConfiguration(context, prevCfg)
            error("Failed to start Wi-Fi hotspot: $firstErr; 2.4GHz-fallback[$retryErr]")
        }
        onBandFallbackSaved(prevCfg)
        return true
    }

    fun stopStandaloneWifiHotspot(
        context: Context,
        isWifiApActive: (Context, Any?) -> Boolean,
    ): Boolean {
        val tm = context.getSystemService("tethering")
        repeat(STOP_TETHERING_MAX_ATTEMPTS) {
            if (tm != null) {
                TetherNetworkBridge.stopTetheringType(tm, TetherUserService.TETHERING_WIFI)
            }
            TetherSoftApHelper.stopSoftApManagers(context)
            repeat(STOP_POLLS_PER_ATTEMPT) {
                if (!isWifiApActive(context, tm)) return true
                runCatching { Thread.sleep(STOP_POLL_INTERVAL_MS) }
            }
        }
        return !isWifiApActive(context, tm)
    }

    fun startTetheringTypes(
        context: Context,
        tm: Any,
        includeUsb: Boolean,
        activeTetheringTypes: MutableSet<Int>,
        liveTetheredIfaces: Set<String>,
        isWifiApActive: (Context, Any?) -> Boolean,
        isAnyUsbUp: () -> Boolean,
        onBandFallbackSaved: (Any) -> Unit,
    ) {
        val apWasActive = isWifiApActive(context, tm)
        if (apWasActive) {
            TetherNetworkBridge.stopTetheringType(tm, TetherUserService.TETHERING_WIFI)
            TetherSoftApHelper.stopSoftApManagers(context)
        }
        stopConflictingDownstreams(
            tm = tm,
            includeUsb = includeUsb,
            restartAllNonWifi = true,
            activeTetheringTypes = activeTetheringTypes,
            liveTetheredIfaces = liveTetheredIfaces,
            isAnyUsbUp = isAnyUsbUp,
        )
        if (apWasActive) {
            val deadline = System.currentTimeMillis() + 2500L
            while (System.currentTimeMillis() < deadline && isWifiApActive(context, tm)) {
                runCatching { Thread.sleep(120L) }
            }
        }
        val firstErr = startWifiTetheringAttempt(context, tm, isWifiApActive)
        if (firstErr == null) {
            activeTetheringTypes.add(TetherUserService.TETHERING_WIFI)
        } else {
            val prevCfg = TetherSoftApBandFallback.tryDowngradeSavedBandTo2Ghz(context)
                ?: error("Failed to start Wi-Fi hotspot: $firstErr")
            val retryErr = startWifiTetheringAttempt(context, tm, isWifiApActive)
            if (retryErr != null) {
                TetherSoftApBandFallback.restoreSoftApConfiguration(context, prevCfg)
                error("Failed to start Wi-Fi hotspot: $firstErr; 2.4GHz-fallback[$retryErr]")
            }
            onBandFallbackSaved(prevCfg)
            activeTetheringTypes.add(TetherUserService.TETHERING_WIFI)
        }
        if (includeUsb) startExtraTetheringTypes(tm, activeTetheringTypes)
    }

    internal fun startExtraTetheringType(
        invokeStart: (exemptEntitlement: Boolean, timeoutMs: Long) -> String?,
        timeoutMs: Long = TetherNetworkBridge.EXTRA_TETHERING_CALLBACK_TIMEOUT_MS,
    ): Boolean {
        val exemptErr = invokeStart(true, timeoutMs)
        if (exemptErr == null) return true
        if (exemptErr == "timed out") return false
        return invokeStart(false, timeoutMs) == null
    }

    fun startExtraTetheringTypes(tm: Any, activeTetheringTypes: MutableSet<Int>) {
        val executor = TetherNetworkBridge.tetheringCallbackExecutor
        if (TetherUserService.TETHERING_USB !in activeTetheringTypes) {
            val usbOk = startExtraTetheringType(
                invokeStart = { exempt, timeout ->
                    TetherNetworkBridge.invokeStartTethering(
                        tm,
                        TetherUserService.TETHERING_USB,
                        executor,
                        exempt,
                        timeoutMs = timeout,
                    )
                },
            )
            if (usbOk) activeTetheringTypes.add(TetherUserService.TETHERING_USB)
        }
        if (TetherUserService.TETHERING_ETHERNET !in activeTetheringTypes) {
            val ethOk = startExtraTetheringType(
                invokeStart = { exempt, timeout ->
                    TetherNetworkBridge.invokeStartTethering(
                        tm,
                        TetherUserService.TETHERING_ETHERNET,
                        executor,
                        exempt,
                        timeoutMs = timeout,
                    )
                },
            )
            if (ethOk) activeTetheringTypes.add(TetherUserService.TETHERING_ETHERNET)
        }
    }

    fun attachToExistingHotspotWithVerification(
        apAlreadyActive: Boolean,
        stopConflicting: () -> Unit,
        markWifiActiveAndStartExtras: () -> Unit,
        verifyUpstream: (timeoutMs: Long) -> Boolean,
        queryObservedUpstreams: () -> List<String>,
        expectedIface: String,
        onObservedPrimary: (String?) -> Unit,
        reuseVerifyTimeoutMs: Long = 3_000L,
        isApStillActive: () -> Boolean = { true },
        rebindActiveHotspotOnce: (() -> Unit)? = null,
        rebindVerifyTimeoutMs: Long = 5_000L,
    ) {
        if (!apAlreadyActive) {
            error("System Wi-Fi hotspot is not active (attach-only mode)")
        }
        stopConflicting()
        if (verifyUpstream(reuseVerifyTimeoutMs)) {
            markWifiActiveAndStartExtras()
            return
        }
        val observedList = queryObservedUpstreams()
        val primary = TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, observedList)
        onObservedPrimary(primary)
        if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(expectedIface, observedList)) {
            markWifiActiveAndStartExtras()
            return
        }
        if (rebindActiveHotspotOnce != null && isApStillActive()) {
            rebindActiveHotspotOnce()
            if (verifyUpstream(rebindVerifyTimeoutMs)) {
                markWifiActiveAndStartExtras()
                return
            }
            val afterRebind = queryObservedUpstreams()
            val afterPrimary = TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, afterRebind)
            onObservedPrimary(afterPrimary)
            if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(expectedIface, afterRebind)) {
                markWifiActiveAndStartExtras()
                return
            }
            error("Hotspot upstream stayed on ${afterPrimary ?: "none"} after rebind (expected $expectedIface)")
        }
        error("Hotspot upstream did not switch to $expectedIface without restarting Hotspot (observed=${primary ?: "none"})")
    }

    fun activateHotspotWithVerification(
        reusedActiveSession: Boolean,
        apAlreadyActive: Boolean,
        stopConflicting: () -> Unit,
        startSoftApAndDownstreams: () -> Unit,
        markWifiActiveAndStartExtras: () -> Unit,
        verifyUpstream: (timeoutMs: Long) -> Boolean,
        queryObservedUpstreams: () -> List<String>,
        expectedIface: String,
        onObservedPrimary: (String?) -> Unit,
        verifyTimeoutMs: Long = 6_000L,
        reuseVerifyTimeoutMs: Long = 4_500L,
    ) {
        fun verifyOrThrow(timeoutMs: Long) {
            if (verifyUpstream(timeoutMs)) return
            val observedList = queryObservedUpstreams()
            val primary = TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, observedList)
            onObservedPrimary(primary)
            if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(expectedIface, observedList)) return
            error("Upstream failed to lock onto $expectedIface (observed=${primary ?: "none"})")
        }

        if (reusedActiveSession) {
            stopConflicting()
            if (!apAlreadyActive) {
                startSoftApAndDownstreams()
                verifyOrThrow(verifyTimeoutMs)
            } else {
                markWifiActiveAndStartExtras()
                if (!verifyUpstream(3_000L)) {
                    startSoftApAndDownstreams()
                    verifyOrThrow(verifyTimeoutMs)
                }
            }
            return
        }

        if (!apAlreadyActive) {
            startSoftApAndDownstreams()
            verifyOrThrow(verifyTimeoutMs)
            return
        }

        stopConflicting()
        if (verifyUpstream(reuseVerifyTimeoutMs)) {
            markWifiActiveAndStartExtras()
            return
        }
        val observedList = queryObservedUpstreams()
        val primary = TetherUpstreamInspector.selectPrimaryObservedUpstream(expectedIface, observedList)
        onObservedPrimary(primary)
        if (TetherUpstreamInspector.areAllUpstreamsLockedToExpected(expectedIface, observedList)) {
            markWifiActiveAndStartExtras()
            return
        }
        startSoftApAndDownstreams()
        verifyOrThrow(verifyTimeoutMs)
    }

    fun stopAllDownstreamsAndWait(
        context: Context,
        tm: Any?,
        cm: ConnectivityManager?,
        expectedIface: String?,
        typesToStop: List<Int>,
        liveUpstreamIface: AtomicReference<String?>,
        isWifiApActive: (Context, Any?) -> Boolean,
        isAnyUsbUp: () -> Boolean,
    ): Boolean = TetherUpstreamInspector.stopDownstreamsAndWaitForRelease(
        maxAttempts = STOP_TETHERING_MAX_ATTEMPTS,
        pollsPerAttempt = STOP_POLLS_PER_ATTEMPT,
        pollIntervalMs = STOP_POLL_INTERVAL_MS,
        issueStop = {
            if (tm != null) {
                for (type in typesToStop) TetherNetworkBridge.stopTetheringType(tm, type)
            }
            TetherSoftApHelper.stopSoftApManagers(context)
        },
        isDownstreamActive = {
            isWifiApActive(context, tm) ||
                ((TetherUserService.TETHERING_USB in typesToStop ||
                    TetherUserService.TETHERING_ETHERNET in typesToStop) && isAnyUsbUp())
        },
        onDownstreamStopped = {
            if (tm != null && cm != null) {
                runCatching { TetherNetworkBridge.setPreferTestNetworks(tm, cm, false) }
            }
        },
        isUpstreamStillOnTestTun = {
            if (expectedIface.isNullOrBlank()) {
                false
            } else {
                val probe = TetherUpstreamInspector.queryObservedUpstreamsProbe()
                when {
                    probe.upstreams.isNotEmpty() -> probe.upstreams.any { it.equals(expectedIface, ignoreCase = true) }
                    probe.explicitEmptyReported -> {
                        liveUpstreamIface.set(null)
                        false
                    }
                    else -> liveUpstreamIface.get().equals(expectedIface, ignoreCase = true)
                }
            }
        },
    )
}
