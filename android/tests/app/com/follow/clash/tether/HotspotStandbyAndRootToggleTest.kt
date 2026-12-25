package com.follow.clash.tether

import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import com.follow.clash.RootHotspotManager
import com.follow.clash.RunState
import com.follow.clash.VpnStartTetherAction
import com.follow.clash.decideVpnStartTetherAction
import com.follow.clash.plugins.AppSystemActions
import com.follow.clash.plugins.AppTetherChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.lang.reflect.Proxy

class HotspotStandbyAndRootToggleTest {

    @Before
    fun setUp() {
        RootHotspotManager.clearPendingRestartRestore()
        while (RootHotspotManager.isEnableInProgress) {
            RootHotspotManager.endEnableTransition()
        }
    }

    @After
    fun tearDown() {
        RootHotspotManager.clearPendingRestartRestore()
        while (RootHotspotManager.isEnableInProgress) {
            RootHotspotManager.endEnableTransition()
        }
    }

    private fun fakePrefs(values: Map<String, Any?>): SharedPreferences = Proxy.newProxyInstance(
        SharedPreferences::class.java.classLoader,
        arrayOf(SharedPreferences::class.java),
    ) { _, method, args ->
        when (method.name) {
            "getBoolean" -> (values[args?.get(0) as? String] as? Boolean)
                ?: (args?.get(1) as? Boolean ?: false)
            "contains" -> values.containsKey(args?.get(0) as? String)
            "getAll" -> values
            else -> null
        }
    } as SharedPreferences

    private fun fakeContext(persistedRootHotspotActive: Boolean = false): Context {
        val prefs = fakePrefs(
            mapOf(RootHotspotManager.KEY_ROOT_HOTSPOT_ACTIVE to persistedRootHotspotActive),
        )
        return object : ContextWrapper(null) {
            override fun getApplicationContext(): Context = this
            override fun getSharedPreferences(name: String?, mode: Int): SharedPreferences = prefs
        }
    }

    private class CapturingResult : MethodChannel.Result {
        var successValue: Any? = null
        var succeeded = false
        var errorCode: String? = null
        var notImplementedCalled = false

        override fun success(result: Any?) {
            succeeded = true
            successValue = result
        }

        override fun error(code: String, message: String?, details: Any?) {
            errorCode = code
        }

        override fun notImplemented() {
            notImplementedCalled = true
        }
    }

    private class FakeHotspotOps(
        var shizukuActive: Boolean = false,
        var standbyActive: Boolean = false,
        var resumeClearsStandby: Boolean = true,
        var enableRootResult: Boolean = true,
        var rootActive: Boolean = false,
        var delegatePrepareRootToReal: Boolean = false,
        var delegateEnableTransitionToReal: Boolean = false,
        var onResume: (() -> Unit)? = null,
    ) : AppTetherChannel.HotspotOps {
        val events = mutableListOf<String>()

        override fun prepareShizukuForVpnRestart() {
            events += "prepareShizuku"
        }

        override fun prepareRootForVpnRestart(context: Context) {
            events += "prepareRoot"
            if (delegatePrepareRootToReal) {
                RootHotspotManager.prepareForVpnRestart(context)
            }
        }

        override fun isShizukuActive(): Boolean = shizukuActive

        override fun stopShizuku(context: Context) {
            events += "stopShizuku"
            shizukuActive = false
        }

        override fun isStandbyActive(): Boolean = standbyActive

        override fun notifyManualVpnAction() {
            events += "notifyManualVpnAction"
        }

        override fun beginRootEnableTransition() {
            events += "beginRootEnable"
            if (delegateEnableTransitionToReal) {
                RootHotspotManager.beginEnableTransition()
            }
        }

        override fun endRootEnableTransition() {
            events += "endRootEnable"
            if (delegateEnableTransitionToReal) {
                RootHotspotManager.endEnableTransition()
            }
        }

        override suspend fun resumeFromStandby(): Boolean {
            events += "resumeFromStandby"
            onResume?.invoke()
            if (resumeClearsStandby) {
                standbyActive = false
                return true
            }
            return false
        }

        override fun enableRootHotspot(context: Context): Boolean {
            events += "enableRoot"
            rootActive = enableRootResult
            return enableRootResult
        }

        override fun disableRootHotspot(context: Context): Boolean {
            events += "disableRoot"
            rootActive = false
            return true
        }

        override fun isRootHotspotActive(): Boolean = rootActive
    }

    private fun createChannel(
        context: Context,
        ops: FakeHotspotOps,
    ): AppTetherChannel = AppTetherChannel(
        application = context,
        systemActions = AppSystemActions(context) { null },
        reply = { result, block ->
            val value = runBlocking { block() }
            result.success(value)
        },
        onMainThread = { it() },
        hotspotOps = ops,
    )

    @Test
    fun appTetherChannelRootHotspotWakesStandbyBeforeEnableAndAbortsIfStillInStandby() {
        val ctx = fakeContext()

        // 1. Standby wakes cleanly -> marks Root enable transition (preventing onVpnStarted
        //    Shizuku auto-share race), stops Shizuku, notifies manual action, resumes standby,
        //    then enables Root Hotspot and clears transition flag.
        var inProgressDuringResume = false
        val wakingOps = FakeHotspotOps(
            shizukuActive = true,
            standbyActive = true,
            resumeClearsStandby = true,
            enableRootResult = true,
            delegateEnableTransitionToReal = true,
            onResume = {
                inProgressDuringResume = RootHotspotManager.isEnableInProgress
            },
        )
        val wakingChannel = createChannel(ctx, wakingOps)
        val wakeResult = CapturingResult()
        assertTrue(
            wakingChannel.handle(
                MethodCall("setRootHotspotShare", mapOf("enabled" to true)),
                wakeResult,
            ),
        )
        assertTrue(wakeResult.succeeded)
        assertEquals(true, wakeResult.successValue)
        assertTrue(inProgressDuringResume)
        assertFalse(RootHotspotManager.isEnableInProgress)
        assertEquals(
            listOf(
                "beginRootEnable",
                "stopShizuku",
                "notifyManualVpnAction",
                "resumeFromStandby",
                "enableRoot",
                "endRootEnable",
            ),
            wakingOps.events,
        )

        // 2. Standby refuses to wake -> aborts, returns false without enabling Root Hotspot,
        //    and still releases the enable transition flag in finally.
        val stuckOps = FakeHotspotOps(
            standbyActive = true,
            resumeClearsStandby = false,
            enableRootResult = true,
            delegateEnableTransitionToReal = true,
        )
        val stuckChannel = createChannel(ctx, stuckOps)
        val stuckResult = CapturingResult()
        assertTrue(
            stuckChannel.handle(
                MethodCall("setRootHotspotShare", mapOf("enabled" to true)),
                stuckResult,
            ),
        )
        assertTrue(stuckResult.succeeded)
        assertEquals(false, stuckResult.successValue)
        assertFalse(RootHotspotManager.isEnableInProgress)
        assertEquals(
            listOf("beginRootEnable", "notifyManualVpnAction", "resumeFromStandby", "endRootEnable"),
            stuckOps.events,
        )
        assertFalse(stuckOps.rootActive)

        // 3. Disabling Root Hotspot invokes disableRootHotspot and returns false.
        val disableResult = CapturingResult()
        assertTrue(
            wakingChannel.handle(
                MethodCall("setRootHotspotShare", mapOf("enabled" to false)),
                disableResult,
            ),
        )
        assertTrue(disableResult.succeeded)
        assertEquals(false, disableResult.successValue)
        assertEquals("disableRoot", wakingOps.events.last())
    }

    @Test
    fun appTetherChannelPrepareHotspotForVpnRestartArmsRootHotspotManager() {
        val activeCtx = fakeContext(persistedRootHotspotActive = true)
        val ops = FakeHotspotOps(delegatePrepareRootToReal = true)
        val channel = createChannel(activeCtx, ops)

        assertFalse(RootHotspotManager.isPendingRestartRestore)
        val res = CapturingResult()
        assertTrue(channel.handle(MethodCall("prepareHotspotForVpnRestart", null), res))
        assertTrue(res.succeeded)
        assertEquals(true, res.successValue)
        assertEquals(listOf("prepareShizuku", "prepareRoot"), ops.events)
        assertTrue(RootHotspotManager.isPendingRestartRestore)

        // Inactive + not persisted should NOT arm pending restart restore.
        RootHotspotManager.clearPendingRestartRestore()
        val inactiveCtx = fakeContext(persistedRootHotspotActive = false)
        val inactiveChannel = createChannel(inactiveCtx, ops)
        assertTrue(inactiveChannel.handle(MethodCall("prepareHotspotForVpnRestart", null), CapturingResult()))
        assertFalse(RootHotspotManager.isPendingRestartRestore)
    }

    @Test
    fun startWithAutoVpnWakesStandbyAndPassesVpnReadyFalseIfStillInStandby() = runTest {
        val assembler = ShizukuTetherStatusAssembler()

        // Case 1: VPN is in standby and resume succeeds -> vpnReady == true, no redundant handleStartAction.
        var standby = true
        var resumeCalls = 0
        var startVpnCalls = 0
        var capturedVpnReady: Boolean? = null
        val okRes = assembler.startWithAutoVpnWith(
            isAlreadyActive = { false },
            getStatus = { emptyMap() },
            hasPrivilege = { true },
            resolvePrivilegeError = { "none" to "" },
            setLastError = {},
            isStandbyActive = { standby },
            resumeFromStandby = {
                resumeCalls++
                standby = false
                true
            },
            isVpnRunning = { true },
            isRunRequested = { true },
            isRunning = { true },
            runState = { RunState.STARTED },
            requestVpnStart = { startVpnCalls++ },
            startTether = { vpnReady ->
                capturedVpnReady = vpnReady
                mapOf("ok" to vpnReady)
            },
            sleepMs = {},
        )
        assertEquals(true, okRes["ok"])
        assertEquals(1, resumeCalls)
        assertEquals(0, startVpnCalls)
        assertEquals(true, capturedVpnReady)

        // Case 2: VPN stays in standby after resumeFromStandby() -> vpnReady MUST be false.
        standby = true
        resumeCalls = 0
        startVpnCalls = 0
        capturedVpnReady = null
        val stuckRes = assembler.startWithAutoVpnWith(
            isAlreadyActive = { false },
            getStatus = { emptyMap() },
            hasPrivilege = { true },
            resolvePrivilegeError = { "none" to "" },
            setLastError = {},
            isStandbyActive = { standby },
            resumeFromStandby = {
                resumeCalls++
                false
            },
            isVpnRunning = { true },
            isRunRequested = { true },
            isRunning = { true },
            runState = { RunState.STARTED },
            requestVpnStart = { startVpnCalls++ },
            startTether = { vpnReady ->
                capturedVpnReady = vpnReady
                mapOf("ok" to false, "error" to "vpn_not_running")
            },
            sleepMs = {},
        )
        assertEquals(false, stuckRes["ok"])
        assertEquals(1, resumeCalls)
        assertEquals(0, startVpnCalls)
        assertEquals(false, capturedVpnReady)
    }

    @Test
    fun toggleFromTileStopsActiveRootHotspotWithoutStartingOrFlashingError() = runTest {
        val assembler = ShizukuTetherStatusAssembler()

        // 1. Root Hotspot active (Shizuku inactive) -> disables Root, never calls startWithAutoVpn or alerts.
        var shizukuStopped = 0
        var rootDisabled = 0
        var startCalls = 0
        var alerts = 0
        val rootStopOutcome = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { true },
            stopShizuku = { shizukuStopped++ },
            disableRoot = { rootDisabled++ },
            startWithAutoVpn = {
                startCalls++
                mapOf("ok" to false, "message" to "should not start")
            },
            postFailureAlert = { alerts++ },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STOPPED, rootStopOutcome)
        assertEquals(0, shizukuStopped)
        assertEquals(1, rootDisabled)
        assertEquals(0, startCalls)
        assertEquals(0, alerts)

        // HotspotActionReceiver must NOT request VPN consent or flash stale errors when stopping Root Hotspot.
        assertFalse(
            HotspotActionReceiver.shouldLaunchVpnConsentForToggle(
                wasHotspotActive = true,
                vpnConsentRequired = true,
            ),
        )
        assertFalse(
            HotspotActionReceiver.shouldShowStartErrorToast(
                outcome = rootStopOutcome,
                lastError = "Stale Shizuku error from earlier attempt",
            ),
        )

        // 2. Neither active and start fails -> posts failure alert and returns START_FAILED.
        val alertMessages = mutableListOf<String>()
        val failOutcome = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { false },
            stopShizuku = { shizukuStopped++ },
            disableRoot = { rootDisabled++ },
            startWithAutoVpn = {
                startCalls++
                mapOf("ok" to false, "message" to "VPN must be connected")
            },
            postFailureAlert = { alertMessages += it },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.START_FAILED, failOutcome)
        assertEquals(1, startCalls)
        assertEquals(listOf("VPN must be connected"), alertMessages)
        assertTrue(
            HotspotActionReceiver.shouldLaunchVpnConsentForToggle(
                wasHotspotActive = false,
                vpnConsentRequired = true,
            ),
        )
        assertTrue(
            HotspotActionReceiver.shouldShowStartErrorToast(
                outcome = failOutcome,
                lastError = "VPN must be connected",
            ),
        )
        assertFalse(
            HotspotActionReceiver.shouldShowStartErrorToast(
                outcome = ShizukuTetherManager.TileToggleResult.STARTED,
                lastError = "Stale error",
            ),
        )

        // 3. Both Shizuku and Root active -> stops both and returns STOPPED without starting.
        shizukuStopped = 0
        rootDisabled = 0
        startCalls = 0
        alerts = 0
        val bothStopOutcome = assembler.toggleFromTileWith(
            isShizukuActive = { true },
            isRootActive = { true },
            stopShizuku = { shizukuStopped++ },
            disableRoot = { rootDisabled++ },
            startWithAutoVpn = {
                startCalls++
                mapOf("ok" to true)
            },
            postFailureAlert = { alerts++ },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STOPPED, bothStopOutcome)
        assertEquals(1, shizukuStopped)
        assertEquals(1, rootDisabled)
        assertEquals(0, startCalls)
        assertEquals(0, alerts)
    }

    @Test
    fun rootAndShizukuRestartRestoreNeverReEnableOntoStandbyVpn() {
        // Pure decision table for RootHotspotManager.shouldRestoreAfterVpnRestart.
        assertFalse(
            RootHotspotManager.shouldRestoreAfterVpnRestart(
                restorePending = false,
                inMemoryActive = false,
                isVpnRunning = true,
                isStandbyActive = false,
            ),
        )
        assertFalse(
            RootHotspotManager.shouldRestoreAfterVpnRestart(
                restorePending = true,
                inMemoryActive = true,
                isVpnRunning = true,
                isStandbyActive = true,
            ),
        )
        assertTrue(
            RootHotspotManager.shouldRestoreAfterVpnRestart(
                restorePending = false,
                inMemoryActive = true,
                isVpnRunning = true,
                isStandbyActive = false,
            ),
        )

        // 1. RootHotspotManager armed for restart restore refuses to enable while VPN is in standby,
        //    preserves pending flag, and restores once VPN exits standby.
        val ctx = fakeContext(persistedRootHotspotActive = true)
        RootHotspotManager.prepareForVpnRestart(ctx)
        assertTrue(RootHotspotManager.isPendingRestartRestore)

        var rootEnableCalls = 0
        assertFalse(
            RootHotspotManager.restoreAfterVpnRestartIfNeededWith(
                isVpnRunning = { true },
                isStandbyActive = { true },
                enableAction = {
                    rootEnableCalls++
                    true
                },
            ),
        )
        assertEquals(0, rootEnableCalls)
        assertTrue("Pending restart restore should stay armed while VPN is in standby", RootHotspotManager.isPendingRestartRestore)

        assertFalse(
            RootHotspotManager.restoreAfterVpnRestartIfNeededWith(
                isVpnRunning = { false },
                isStandbyActive = { false },
                enableAction = {
                    rootEnableCalls++
                    true
                },
            ),
        )
        assertEquals(0, rootEnableCalls)

        assertTrue(
            RootHotspotManager.restoreAfterVpnRestartIfNeededWith(
                isVpnRunning = { true },
                isStandbyActive = { false },
                enableAction = {
                    rootEnableCalls++
                    true
                },
            ),
        )
        assertEquals(1, rootEnableCalls)
        assertFalse(RootHotspotManager.isPendingRestartRestore)

        // 2. ShizukuTetherManager / ShizukuTetherStatusAssembler restart restore never heals or starts onto standby VPN.
        assertFalse(ShizukuTetherManager.isVpnReadyForTether(vpnRunning = true, standbyActive = true))
        assertFalse(ShizukuTetherManager.isVpnReadyForTether(vpnRunning = false, standbyActive = false))
        assertTrue(ShizukuTetherManager.isVpnReadyForTether(vpnRunning = true, standbyActive = false))

        val assembler = ShizukuTetherStatusAssembler()
        var healCalls = 0
        var startCalls = 0

        assertFalse(
            assembler.resumeOrHealAfterVpnStart(
                vpnRunning = true,
                standbyActive = true,
                sessionActive = true,
                coreTetherTunRunning = { false },
                shouldRestoreSession = { true },
                tryHeal = { healCalls++ },
                startHotspot = { startCalls++ },
            ),
        )
        assertFalse(
            assembler.resumeOrHealAfterVpnStart(
                vpnRunning = true,
                standbyActive = true,
                sessionActive = false,
                coreTetherTunRunning = { false },
                shouldRestoreSession = { true },
                tryHeal = { healCalls++ },
                startHotspot = { startCalls++ },
            ),
        )
        assertEquals(0, healCalls)
        assertEquals(0, startCalls)

        // Once VPN is active and NOT in standby, heal and restore proceed normally.
        assertTrue(
            assembler.resumeOrHealAfterVpnStart(
                vpnRunning = true,
                standbyActive = false,
                sessionActive = true,
                coreTetherTunRunning = { false },
                shouldRestoreSession = { false },
                tryHeal = { healCalls++ },
                startHotspot = { startCalls++ },
            ),
        )
        assertEquals(1, healCalls)
        assertEquals(0, startCalls)

        assertTrue(
            assembler.resumeOrHealAfterVpnStart(
                vpnRunning = true,
                standbyActive = false,
                sessionActive = false,
                coreTetherTunRunning = { false },
                shouldRestoreSession = { true },
                tryHeal = { healCalls++ },
                startHotspot = { startCalls++ },
            ),
        )
        assertEquals(1, healCalls)
        assertEquals(1, startCalls)
    }

    @Test
    fun rootEnableGuardsStandbyAndVpnStartDispatchAvoidsShizukuVsRootRace() {
        // Direct RootHotspotManager enable guard refuses standby TUN even when su is present.
        assertFalse(RootHotspotManager.shouldEnableHotspot(hasSuBinary = true, isStandbyActive = true))
        assertFalse(RootHotspotManager.shouldEnableHotspot(hasSuBinary = false, isStandbyActive = false))
        assertTrue(RootHotspotManager.shouldEnableHotspot(hasSuBinary = true, isStandbyActive = false))

        // Nested enable transitions balance cleanly and floor at zero.
        assertFalse(RootHotspotManager.isEnableInProgress)
        RootHotspotManager.beginEnableTransition()
        RootHotspotManager.beginEnableTransition()
        assertTrue(RootHotspotManager.isEnableInProgress)
        RootHotspotManager.endEnableTransition()
        assertTrue(RootHotspotManager.isEnableInProgress)
        RootHotspotManager.endEnableTransition()
        assertFalse(RootHotspotManager.isEnableInProgress)
        RootHotspotManager.endEnableTransition()
        assertFalse(RootHotspotManager.isEnableInProgress)

        // FlClashApplication onVpnStarted decision table:
        // 1. Standby VPN never triggers Shizuku or Root restore.
        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = true,
                rootEnableInProgress = false,
                shizukuSessionActive = true,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = true,
            ),
        )
        // 2. While AppTetherChannel is waking VPN from standby to enable Root Hotspot,
        //    onVpnStarted MUST NOT auto-start Shizuku even if autoShareOnVpn is enabled.
        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = true,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = false,
            ),
        )
        // 3. Armed Root restart restore runs instead of Shizuku auto-share.
        assertEquals(
            VpnStartTetherAction.RESTORE_ROOT,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = true,
            ),
        )
        // 4. Active Shizuku session restores Shizuku without double-restoring Root on top.
        assertEquals(
            VpnStartTetherAction.RESUME_OR_HEAL_SHIZUKU,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = true,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = true,
            ),
        )
        // 5. Auto-share starts Shizuku when neither Root nor Shizuku is active/pending.
        assertEquals(
            VpnStartTetherAction.AUTO_START_SHIZUKU,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = false,
            ),
        )
    }
}
