package com.follow.clash.tether

import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import com.follow.clash.RootHotspotManager
import com.follow.clash.RunState
import com.follow.clash.VpnStartTetherAction
import com.follow.clash.decideVpnStartTetherAction
import com.follow.clash.plugins.AppPermissionBridge
import com.follow.clash.plugins.AppSystemActions
import com.follow.clash.plugins.AppTetherChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.lang.reflect.Proxy

class Task4V0999HardeningTest {

    @Before
    fun setUp() {
        RootHotspotManager.clearPendingRestartRestore()
    }

    @After
    fun tearDown() {
        RootHotspotManager.clearPendingRestartRestore()
        RootTetherLauncher.checkRootAccessWith(
            hasSu = false,
            probeRoot = { false },
            persistGrantedOnce = {},
        )
    }

    private class InMemoryPrefsStore(var commitResult: Boolean = true) {
        private val buckets = mutableMapOf<String, MutableMap<String, Any?>>()
        var lastCommitCount = 0

        fun prefs(name: String): SharedPreferences {
            val map = buckets.getOrPut(name) { mutableMapOf() }
            return Proxy.newProxyInstance(
                SharedPreferences::class.java.classLoader,
                arrayOf(SharedPreferences::class.java),
            ) { _, method, args ->
                when (method.name) {
                    "getBoolean" -> (map[args?.get(0) as? String] as? Boolean)
                        ?: (args?.get(1) as? Boolean ?: false)
                    "getLong" -> (map[args?.get(0) as? String] as? Long)
                        ?: (args?.get(1) as? Long ?: 0L)
                    "getInt" -> (map[args?.get(0) as? String] as? Int)
                        ?: (args?.get(1) as? Int ?: 0)
                    "getString" -> (map[args?.get(0) as? String] as? String)
                        ?: (args?.get(1) as? String)
                    "contains" -> map.containsKey(args?.get(0) as? String)
                    "getAll" -> map.toMap()
                    "edit" -> editor(map)
                    else -> null
                }
            } as SharedPreferences
        }

        private fun editor(target: MutableMap<String, Any?>): SharedPreferences.Editor {
            val staged = mutableMapOf<String, Any?>()
            var proxyRef: SharedPreferences.Editor? = null
            proxyRef = Proxy.newProxyInstance(
                SharedPreferences.Editor::class.java.classLoader,
                arrayOf(SharedPreferences.Editor::class.java),
            ) { _, method, args ->
                when (method.name) {
                    "putBoolean", "putLong", "putInt", "putString" -> {
                        val key = args?.get(0) as? String
                        if (key != null) staged[key] = args?.get(1)
                        proxyRef
                    }
                    "remove" -> {
                        val key = args?.get(0) as? String
                        if (key != null) staged[key] = REMOVE_SENTINEL
                        proxyRef
                    }
                    "clear" -> {
                        target.clear()
                        proxyRef
                    }
                    "apply" -> {
                        flush(target, staged)
                        null
                    }
                    "commit" -> {
                        if (commitResult) {
                            flush(target, staged)
                        } else {
                            staged.clear()
                        }
                        lastCommitCount++
                        commitResult
                    }
                    else -> proxyRef
                }
            } as SharedPreferences.Editor
            return proxyRef
        }

        private fun flush(target: MutableMap<String, Any?>, staged: MutableMap<String, Any?>) {
            for ((k, v) in staged) {
                if (v === REMOVE_SENTINEL) target.remove(k) else target[k] = v
            }
            staged.clear()
        }

        fun context(): Context = object : ContextWrapper(null) {
            override fun getApplicationContext(): Context = this
            override fun getSharedPreferences(name: String?, mode: Int): SharedPreferences =
                prefs(name ?: "default")
        }

        private companion object {
            val REMOVE_SENTINEL = Any()
        }
    }

    private class CapturingResult : MethodChannel.Result {
        var succeeded = false
        var successValue: Any? = null
        var errorCode: String? = null

        override fun success(result: Any?) {
            succeeded = true
            successValue = result
        }

        override fun error(code: String, message: String?, details: Any?) {
            errorCode = code
        }

        override fun notImplemented() {
            errorCode = "NOT_IMPLEMENTED"
        }
    }

    @Test
    fun a06_pairedAdbWithDeadDaemonReportsDisconnectedButRemainsPaired() {
        val store = InMemoryPrefsStore()
        val ctx = store.context()
        store.prefs("flclash_adb_helper").edit().putBoolean("adb_paired", true).apply()

        assertTrue(ShizukuTetherStatusAndDiag.isAdbReady(ctx, daemonAliveOverride = false))
        assertFalse(ShizukuTetherStatusAssembler.isAdbConnected(daemonAlive = false, activeTcpPortThisBoot = 0))
        assertTrue(ShizukuTetherStatusAssembler.isAdbConnected(daemonAlive = true, activeTcpPortThisBoot = 0))
        assertTrue(ShizukuTetherStatusAssembler.isAdbConnected(daemonAlive = false, activeTcpPortThisBoot = 5555))
    }

    @Test
    fun a07_localNetworkPermissionRespectsUserInitiatedAndPermanentDenial() {
        // Auto-prompt respects skipLocalNetworkPermissionRequest.
        assertTrue(
            AppPermissionBridge.shouldRequestLocalNetworkPermission(
                userInitiated = false,
                skipPreviouslyRequested = false,
                shouldShowRationale = false,
            ),
        )
        assertFalse(
            AppPermissionBridge.shouldRequestLocalNetworkPermission(
                userInitiated = false,
                skipPreviouslyRequested = true,
                shouldShowRationale = true,
            ),
        )
        // Explicit user tap retries when not skipped or when rationale can be shown.
        assertTrue(
            AppPermissionBridge.shouldRequestLocalNetworkPermission(
                userInitiated = true,
                skipPreviouslyRequested = false,
                shouldShowRationale = false,
            ),
        )
        assertTrue(
            AppPermissionBridge.shouldRequestLocalNetworkPermission(
                userInitiated = true,
                skipPreviouslyRequested = true,
                shouldShowRationale = true,
            ),
        )
        // Permanently denied (skipped && no rationale) returns false so Dart opens App Settings.
        assertFalse(
            AppPermissionBridge.shouldRequestLocalNetworkPermission(
                userInitiated = true,
                skipPreviouslyRequested = true,
                shouldShowRationale = false,
            ),
        )
    }

    @Test
    fun a08_rootAccessCheckTracksGrantRevocationAndColdStartRefreshPolicy() = runTest {
        var persisted = false
        var probes = 0

        // su present but unconfirmed/denied -> false, persists false.
        val denied = RootTetherLauncher.checkRootAccessWith(
            hasSu = true,
            probeRoot = {
                probes++
                false
            },
            persistGrantedOnce = { persisted = it },
        )
        assertFalse(denied)
        assertFalse(RootTetherLauncher.isRootConfirmed)
        assertFalse(persisted)
        assertEquals(1, probes)

        // Live grant -> true, persists true.
        val granted = RootTetherLauncher.checkRootAccessWith(
            hasSu = true,
            probeRoot = {
                probes++
                true
            },
            persistGrantedOnce = { persisted = it },
        )
        assertTrue(granted)
        assertTrue(RootTetherLauncher.isRootConfirmed)
        assertTrue(persisted)
        assertEquals(2, probes)

        // Timeout (probeRoot returns null) clears in-memory confirmation WITHOUT wiping root_granted_once.
        val reGranted = RootTetherLauncher.checkRootAccessWith(
            hasSu = true,
            probeRoot = { true },
            persistGrantedOnce = { persisted = it },
        )
        assertTrue(reGranted)
        assertTrue(persisted)
        var timeoutPersistCalls = 0
        val timedOut = RootTetherLauncher.checkRootAccessWith(
            hasSu = true,
            probeRoot = { null },
            persistGrantedOnce = {
                timeoutPersistCalls++
                persisted = it
            },
        )
        assertFalse(timedOut)
        assertFalse(RootTetherLauncher.isRootConfirmed)
        assertTrue(persisted)
        assertEquals(0, timeoutPersistCalls)

        // Revocation (explicit false) -> resets both isRootConfirmed and root_granted_once to false.
        val revoked = RootTetherLauncher.checkRootAccessWith(
            hasSu = true,
            probeRoot = {
                probes++
                false
            },
            persistGrantedOnce = { persisted = it },
        )
        assertFalse(revoked)
        assertFalse(RootTetherLauncher.isRootConfirmed)
        assertFalse(persisted)
        assertEquals(3, probes)

        // checkRootAccessIfGrantedBefore returns false without probing when never granted.
        val store = InMemoryPrefsStore()
        assertFalse(RootTetherLauncher.checkRootAccessIfGrantedBefore(store.context()))

        // Absent su binary skips probe completely.
        val noSu = RootTetherLauncher.checkRootAccessWith(
            hasSu = false,
            probeRoot = {
                probes++
                true
            },
            persistGrantedOnce = { persisted = it },
        )
        assertFalse(noSu)
        assertFalse(RootTetherLauncher.isRootConfirmed)
        assertFalse(persisted)
        assertEquals(3, probes)

        // Cold-start refresh only probes when su exists AND user previously granted or chose Root mode.
        assertFalse(
            RootTetherLauncher.shouldRefreshRootOnLaunch(
                hasSu = false,
                wasGrantedOnce = true,
                preferredMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
                waitMode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
            ),
        )
        assertFalse(
            RootTetherLauncher.shouldRefreshRootOnLaunch(
                hasSu = true,
                wasGrantedOnce = false,
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                waitMode = HotspotAutoHookController.MODE_NONE,
            ),
        )
        assertTrue(
            RootTetherLauncher.shouldRefreshRootOnLaunch(
                hasSu = true,
                wasGrantedOnce = true,
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                waitMode = HotspotAutoHookController.MODE_NONE,
            ),
        )
        assertTrue(
            RootTetherLauncher.shouldRefreshRootOnLaunch(
                hasSu = true,
                wasGrantedOnce = false,
                preferredMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
                waitMode = HotspotAutoHookController.MODE_NONE,
            ),
        )
        assertTrue(
            RootTetherLauncher.shouldRefreshRootOnLaunch(
                hasSu = true,
                wasGrantedOnce = false,
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                waitMode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
            ),
        )

        // startWithAutoVpn fails fast without starting VPN when privilege probe returns false.
        val assembler = ShizukuTetherStatusAssembler()
        var vpnStarts = 0
        val res = assembler.startWithAutoVpnWith(
            isAlreadyActive = { false },
            getStatus = { emptyMap() },
            hasPrivilege = { false },
            resolvePrivilegeError = { "not_granted" to "Root permission denied" },
            setLastError = {},
            isStandbyActive = { false },
            resumeFromStandby = { false },
            isVpnRunning = { false },
            isRunRequested = { false },
            isRunning = { false },
            runState = { RunState.STOPPED },
            requestVpnStart = { vpnStarts++ },
            startTether = { mapOf("ok" to true) },
            sleepMs = {},
        )
        assertEquals(false, res["ok"])
        assertEquals(0, vpnStarts)
    }

    @Test
    fun a10_stopActiveSessionAlwaysStopsEvenWhenModeChangedOrPrivilegeRevoked() = runTest {
        val assembler = ShizukuTetherStatusAssembler()

        var shizukuStopped = 0
        var disarmed = 0
        var starts = 0
        val stopShizuku = assembler.toggleFromTileWith(
            isShizukuActive = { true },
            isRootActive = { false },
            stopShizuku = { shizukuStopped++ },
            disableRoot = {},
            startWithAutoVpn = {
                starts++
                mapOf("ok" to true)
            },
            postFailureAlert = {},
            disarm = { disarmed++ },
            preferredMode = ShizukuTetherPrefs.MODE_PROXY_LAN,
            hasAdbOrShizukuPrivilege = { false },
            canUseRoot = { false },
            isBankPrivacyActive = { true },
            vpnReady = { false },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STOPPED, stopShizuku)
        assertEquals(1, shizukuStopped)
        assertEquals(1, disarmed)
        assertEquals(0, starts)

        var rootDisabled = 0
        disarmed = 0
        val stopRoot = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { true },
            stopShizuku = {},
            disableRoot = { rootDisabled++ },
            startWithAutoVpn = {
                starts++
                mapOf("ok" to true)
            },
            postFailureAlert = {},
            stopOnly = true,
            disarm = { disarmed++ },
            preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
            hasAdbOrShizukuPrivilege = { false },
            canUseRoot = { false },
            vpnReady = { false },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STOPPED, stopRoot)
        assertEquals(1, rootDisabled)
        assertEquals(1, disarmed)
        assertEquals(0, starts)
    }

    @Test
    fun standbyAllowanceAndWaitModeTileDispatchWorkCleanly() = runTest {
        assertTrue(
            HotspotAutoHookController.isVpnReadyForWaitMode(
                vpnRunning = true,
                standbyActive = true,
                allowStandby = true,
            ),
        )
        assertFalse(
            HotspotAutoHookController.isVpnReadyForWaitMode(
                vpnRunning = true,
                standbyActive = true,
                allowStandby = false,
            ),
        )
        assertFalse(
            HotspotAutoHookController.isVpnReadyForWaitMode(
                vpnRunning = false,
                standbyActive = false,
                allowStandby = true,
            ),
        )

        val assembler = ShizukuTetherStatusAssembler()
        var waitStarts = 0
        var directStarts = 0
        var rootStarts = 0
        val okRes = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { false },
            stopShizuku = {},
            disableRoot = {},
            startWithAutoVpn = {
                directStarts++
                mapOf("ok" to true)
            },
            postFailureAlert = {},
            isWaitModeArmed = { true },
            isSystemHotspotActive = { false },
            startWaitModeHotspotNow = {
                waitStarts++
                mapOf("ok" to true)
            },
            enableRootWithAutoVpn = {
                rootStarts++
                mapOf("ok" to true)
            },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STARTED, okRes)
        assertEquals(1, waitStarts)
        assertEquals(0, directStarts)
        assertEquals(0, rootStarts)

        var guidedMsg = ""
        val failRes = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { false },
            stopShizuku = {},
            disableRoot = {},
            startWithAutoVpn = {
                directStarts++
                mapOf("ok" to true)
            },
            postFailureAlert = {},
            onOpenGuide = { guidedMsg = it },
            isWaitModeArmed = { true },
            isSystemHotspotActive = { false },
            startWaitModeHotspotNow = {
                mapOf("ok" to false, "lastError" to "No helper")
            },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.OPEN_GUIDE, failRes)
        assertEquals("No helper", guidedMsg)
        assertEquals(0, directStarts)

        // Wait Mode tile toggle routes through startWaitModeHotspotNow even when system hotspot is already ON.
        var waitActiveStarts = 0
        val activeApRes = assembler.toggleFromTileWith(
            isShizukuActive = { false },
            isRootActive = { false },
            stopShizuku = {},
            disableRoot = {},
            startWithAutoVpn = {
                directStarts++
                mapOf("ok" to true)
            },
            postFailureAlert = {},
            isWaitModeArmed = { true },
            isSystemHotspotActive = { true },
            startWaitModeHotspotNow = {
                waitActiveStarts++
                mapOf("ok" to true)
            },
        )
        assertEquals(ShizukuTetherManager.TileToggleResult.STARTED, activeApRes)
        assertEquals(1, waitActiveStarts)
        assertEquals(0, directStarts)
    }

    @Test
    fun rootWaitModeIsExemptFromBankPrivacyAcrossLifecycle() {
        val paused = HotspotAutoHookController.computeBankPrivacyTransition(
            hidingForBank = true,
            keepHotspotMode = false,
            currentlyArmed = true,
            currentlyPausedByBank = false,
            mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
        )
        assertTrue(paused.nextArmed)
        assertFalse(paused.nextPausedByBank)
        assertFalse(paused.shouldStopActiveSession)
        assertTrue(paused.shouldRegisterReceiver)

        assertEquals(
            HotspotAutoHookController.ApEventAction.ATTACH,
            HotspotAutoHookController.decideApEventAction(
                apState = 13,
                armed = true,
                pausedByBank = true,
                bankPrivacyActive = true,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
                mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.NONE,
            HotspotAutoHookController.decideApEventAction(
                apState = 13,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = true,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
            ),
        )
        assertTrue(
            HotspotAutoHookController.shouldKeepAttachedAfterAsync(
                entryGeneration = 2L,
                currentGeneration = 2L,
                armed = true,
                pausedByBank = true,
                bankPrivacyActive = true,
                expectedMode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
                currentMode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
            ),
        )
        assertEquals(
            HotspotAutoHookController.STATE_WAITING,
            HotspotAutoHookController.resolveUiState(
                armed = true,
                pausedByBank = true,
                mode = HotspotAutoHookController.MODE_ROOT_IPTABLES,
                shizukuActive = false,
                rootActive = false,
                hasAdbOrShizuku = false,
                hasRoot = true,
            ),
        )
        assertEquals(
            VpnStartTetherAction.RESTORE_ROOT,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = false,
                shizukuActive = false,
                autoShareOnVpn = false,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = true,
                waitPausedByBank = true,
                bankPrivacyActive = true,
                preferredShareMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
            ),
        )
        assertEquals(
            VpnStartTetherAction.NONE,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = true,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = true,
                rootActive = false,
                rootPendingRestartRestore = false,
                waitPausedByBank = false,
                bankPrivacyActive = true,
                preferredShareMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
            ),
        )
    }

    @Test
    fun adbWarmUpGatedToAutoTesttunAndAttachOnlySessionPersists() {
        assertTrue(
            AdbTetherLauncher.shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                sdkInt = 34,
                paired = true,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.MODE_ROOT_IPTABLES,
                sdkInt = 34,
                paired = true,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.MODE_PROXY_LAN,
                sdkInt = 34,
                paired = true,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                sdkInt = 29,
                paired = true,
                bankPrivacyActive = false,
            ),
        )
        assertFalse(
            AdbTetherLauncher.shouldWarmAdbDaemon(
                preferredMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                sdkInt = 34,
                paired = true,
                bankPrivacyActive = true,
            ),
        )

        val store = InMemoryPrefsStore()
        val ctx = store.context()
        ShizukuTetherPrefs.markSessionActive(ctx, running = true, startedAtMs = 1234L, attachOnly = true)
        assertTrue(ShizukuTetherPrefs.isAttachOnlySession(ctx))

        // Reconcile mark (attachOnly = null) preserves persisted attach-only flag.
        ShizukuTetherPrefs.markSessionActive(ctx, running = true, startedAtMs = 1234L)
        assertTrue(ShizukuTetherPrefs.isAttachOnlySession(ctx))

        ShizukuTetherPrefs.markSessionActive(ctx, running = false, startedAtMs = 0L)
        assertFalse(ShizukuTetherPrefs.isAttachOnlySession(ctx))

        ShizukuTetherPrefs.markSessionActive(ctx, running = true, startedAtMs = 5678L, attachOnly = true)
        assertTrue(ShizukuTetherPrefs.isAttachOnlySession(ctx))
        ShizukuTetherPrefs.clearSessionRestore(ctx)
        assertFalse(ShizukuTetherPrefs.isAttachOnlySession(ctx))
    }

    @Test
    fun setPreferredShareModeCommitsSynchronouslyAndRootKeepPendingRestorePreservesFlag() {
        val store = InMemoryPrefsStore()
        val ctx = store.context()
        val channel = AppTetherChannel(
            application = ctx,
            systemActions = AppSystemActions(ctx) { null },
            reply = { result, block ->
                val value = runBlocking { block() }
                result.success(value)
            },
            onMainThread = { it() },
        )
        val result = CapturingResult()
        assertTrue(channel.handle(MethodCall("setPreferredShareMode", mapOf("mode" to "root_iptables")), result))
        assertTrue(result.succeeded)
        assertEquals(true, result.successValue)
        assertEquals(1, store.lastCommitCount)
        assertEquals(ShizukuTetherPrefs.MODE_ROOT_IPTABLES, ShizukuTetherPrefs.readPreferredShareMode(ctx))
        assertNotNull(ShizukuTetherPrefs.readExplicitPreferredShareMode(ctx))

        store.prefs("flclash_shizuku_tether").edit()
            .putBoolean(RootHotspotManager.KEY_ROOT_HOTSPOT_ACTIVE, true)
            .apply()
        RootHotspotManager.prepareForVpnRestart(ctx)
        assertTrue(RootHotspotManager.isPendingRestartRestore)
        var disableCalls = 0
        assertTrue(
            RootHotspotManager.disableKeepPendingRestoreWith(
                context = ctx,
                hasSu = true,
                runDisable = {
                    disableCalls++
                    true
                },
            ),
        )
        assertEquals(1, disableCalls)
        assertTrue(RootHotspotManager.isPendingRestartRestore)
        assertFalse(
            store.prefs("flclash_shizuku_tether")
                .getBoolean(RootHotspotManager.KEY_ROOT_HOTSPOT_ACTIVE, true),
        )
        assertFalse(
            RootHotspotManager.shouldClearHotspotOwnerOnDisable(
                stopSystemHotspot = false,
                preserveHotspotOwner = true,
            ),
        )
        assertTrue(
            RootHotspotManager.shouldClearHotspotOwnerOnDisable(
                stopSystemHotspot = false,
                preserveHotspotOwner = false,
            ),
        )
        assertTrue(
            RootHotspotManager.shouldClearHotspotOwnerOnDisable(
                stopSystemHotspot = true,
                preserveHotspotOwner = true,
            ),
        )
    }

    @Test
    fun rootHotspotScriptsKeepParityAfterExtraction() {
        val enable = RootHotspotManager.buildEnableScript(blockedMacs = listOf("AA:BB:CC:DD:EE:01"))
        assertTrue(enable.contains("FLCLASH_ROOT_GRANTED"))
        assertTrue(enable.contains("pref 17900"))
        assertTrue(enable.contains("aa:bb:cc:dd:ee:01"))
        assertTrue(RootHotspotManager.buildDisableScript().contains("FLCLASH_HOTSPOT_OK"))
        assertTrue(RootHotspotManager.buildReadClientsScript().contains("===NEIGH==="))
        assertNull(RootHotspotManager.parseTunRouteTable("default via 10.0.0.1 dev wlan0", "tun0"))
    }

    @Test
    fun setPreferredShareModePropagatesCommitFailureAndClearsOnEmpty() {
        val store = InMemoryPrefsStore(commitResult = true)
        val ctx = store.context()
        val channel = AppTetherChannel(
            application = ctx,
            systemActions = AppSystemActions(ctx) { null },
            reply = { result, block ->
                val value = runBlocking { block() }
                result.success(value)
            },
            onMainThread = { it() },
        )

        val saveOk = CapturingResult()
        assertTrue(channel.handle(MethodCall("setPreferredShareMode", mapOf("mode" to "proxyLan")), saveOk))
        assertEquals(true, saveOk.successValue)
        assertEquals(ShizukuTetherPrefs.MODE_PROXY_LAN, ShizukuTetherPrefs.readExplicitPreferredShareMode(ctx))

        val clearOk = CapturingResult()
        assertTrue(channel.handle(MethodCall("setPreferredShareMode", mapOf("mode" to "")), clearOk))
        assertEquals(true, clearOk.successValue)
        assertNull(ShizukuTetherPrefs.readExplicitPreferredShareMode(ctx))

        store.commitResult = false
        val saveFail = CapturingResult()
        assertTrue(channel.handle(MethodCall("setPreferredShareMode", mapOf("mode" to "proxyLan")), saveFail))
        assertEquals(false, saveFail.successValue)
        assertNull(ShizukuTetherPrefs.readExplicitPreferredShareMode(ctx))
    }
}
