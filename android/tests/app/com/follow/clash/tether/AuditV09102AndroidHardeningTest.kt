package com.follow.clash.tether

import android.content.ContextWrapper
import com.follow.clash.BankGuardService
import com.follow.clash.BankPrivacyHost
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.RootHotspotManager
import com.follow.clash.VpnStartTetherAction
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPairingService
import com.follow.clash.decideVpnStartTetherAction
import com.follow.clash.plugins.AppBankChannel
import com.follow.clash.plugins.AppNativeExtras
import com.follow.clash.plugins.AppPackageInstaller
import com.follow.clash.plugins.AppPermissionBridge
import com.follow.clash.plugins.AppSystemActions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.io.OutputStream
import java.nio.file.Files
import java.security.KeyPairGenerator
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPrivateKey
import java.util.concurrent.Callable
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

private class AuditFakeBankPrivacyHost(
    override val packageName: String = "com.follow.clash",
    override val sdkInt: Int = 35,
    var permissionGranted: Boolean = true,
    var wifiConnected: Boolean = true,
    var privilegedBackendAvailable: Boolean = false,
) : BankPrivacyHost {
    val globalSettings = mutableMapOf(
        DeveloperPrivacyManager.SETTING_DEV_OPTIONS to 1,
        DeveloperPrivacyManager.SETTING_ADB_USB to 1,
        DeveloperPrivacyManager.SETTING_ADB_WIFI to 0,
        DeveloperPrivacyManager.SETTING_WAIT_DEBUGGER to 0,
    )
    val blockedWriteKeys = mutableSetOf<String>()
    val boolPrefs = mutableMapOf<String, Boolean>()
    val stringPrefs = mutableMapOf<String, String>()
    val intPrefs = mutableMapOf<String, Int>()
    val longPrefs = mutableMapOf<String, Long>()
    val syncGuardCalls = mutableListOf<Boolean>()
    var cancelAutoRestoreCalls = 0
    var cancelStealthNotifCalls = 0
    var cancelGuardNotifCalls = 0
    var resumeHotspotCalls = 0

    override fun hasWriteSecureSettings(): Boolean = permissionGranted
    override fun readGlobalInt(key: String): Int = globalSettings[key] ?: 0
    override fun writeGlobalInt(key: String, value: Int) {
        if (key !in blockedWriteKeys) globalSettings[key] = value
    }

    override fun hasWifiTransport(): Boolean = wifiConnected
    override fun getBooleanPref(key: String, defaultValue: Boolean): Boolean = boolPrefs[key] ?: defaultValue
    override fun putBooleanPref(key: String, value: Boolean) {
        boolPrefs[key] = value
    }

    override fun getStringPref(key: String): String? = stringPrefs[key]
    override fun putStringPref(key: String, value: String) {
        stringPrefs[key] = value
    }

    override fun getIntPref(key: String, defaultValue: Int): Int = intPrefs[key] ?: defaultValue
    override fun putIntPref(key: String, value: Int) {
        intPrefs[key] = value
    }

    override fun getLongPref(key: String, defaultValue: Long): Long = longPrefs[key] ?: defaultValue
    override fun putLongPref(key: String, value: Long) {
        longPrefs[key] = value
    }

    override fun onSyncGuard(active: Boolean) {
        syncGuardCalls += active
    }

    override fun onCancelGuardNotification() {
        cancelGuardNotifCalls++
    }

    override fun onRefreshExternalUi() = Unit
    override fun string(resId: Int, fallback: String): String = fallback
    override fun hasPrivilegedAutoGrantBackend(): Boolean = privilegedBackendAvailable

    override fun onScheduleAutoRestore(minutes: Int): Long {
        val deadline = System.currentTimeMillis() + minutes * 60_000L
        longPrefs[DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS] = deadline
        return deadline
    }

    override fun onCancelAutoRestore() {
        cancelAutoRestoreCalls++
        longPrefs[DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS] = 0L
    }

    override fun onCancelStealthNotification() {
        cancelStealthNotifCalls++
    }

    override fun onResumeHotspotWaitMode() {
        resumeHotspotCalls++
    }
}

private class FakeTrackedProcess(
    private val finishWithinTimeout: Boolean,
) : Process() {
    val stdoutClosed = AtomicBoolean(false)
    val stderrClosed = AtomicBoolean(false)
    val destroyedForcibly = AtomicBoolean(false)
    private val outBuf = ByteArrayOutputStream()
    private val inStream = object : ByteArrayInputStream(ByteArray(0)) {
        override fun close() {
            stdoutClosed.set(true)
            super.close()
        }
    }
    private val errStream = object : ByteArrayInputStream(ByteArray(0)) {
        override fun close() {
            stderrClosed.set(true)
            super.close()
        }
    }

    override fun getOutputStream(): OutputStream = outBuf
    override fun getInputStream(): InputStream = inStream
    override fun getErrorStream(): InputStream = errStream
    override fun waitFor(): Int = 0
    override fun waitFor(timeout: Long, unit: TimeUnit): Boolean = finishWithinTimeout
    override fun exitValue(): Int = 0
    override fun destroy() = Unit
    override fun destroyForcibly(): Process {
        destroyedForcibly.set(true)
        return this
    }
}

class AuditV09102AndroidHardeningTest {

    @Test
    fun audit11_keepHotspotDoesNotBlockHotspotAndRootedAutoTesttunBypassesBankBlock() {
        val host = AuditFakeBankPrivacyHost()
        val keepRes = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_KEEP_HOTSPOT,
        )
        assertEquals(true, keepRes["ok"])
        assertTrue(DeveloperPrivacyManager.isBankPrivacyActive(host))
        assertFalse(DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(host))

        val overrideDebug = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
            persistMode = false,
        )
        assertEquals(true, overrideDebug["ok"])
        assertTrue(DeveloperPrivacyManager.isBankPrivacyActive(host))
        assertTrue(DeveloperPrivacyManager.isBankPrivacyBlockingHotspot(host))

        assertTrue(
            HotspotAutoHookController.isBankBlockedForMode(
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                pausedByBank = false,
                bankPrivacyActive = true,
                hasRoot = false,
            ),
        )
        assertFalse(
            HotspotAutoHookController.isBankBlockedForMode(
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                pausedByBank = false,
                bankPrivacyActive = true,
                hasRoot = true,
            ),
        )
        assertEquals(
            HotspotAutoHookController.ApEventAction.ATTACH,
            HotspotAutoHookController.decideApEventAction(
                apState = 13,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = true,
                attachingNow = false,
                elapsedSinceAttachMs = Long.MAX_VALUE,
                mode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                hasRoot = true,
            ),
        )
        assertTrue(
            HotspotAutoHookController.shouldKeepAttachedAfterAsync(
                entryGeneration = 1L,
                currentGeneration = 1L,
                armed = true,
                pausedByBank = false,
                bankPrivacyActive = true,
                expectedMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                currentMode = HotspotAutoHookController.MODE_AUTO_TESTTUN,
                hasRoot = true,
            ),
        )
        assertEquals(
            VpnStartTetherAction.RESUME_OR_HEAL_SHIZUKU,
            decideVpnStartTetherAction(
                vpnRunning = true,
                standbyActive = false,
                rootEnableInProgress = false,
                shizukuSessionActive = true,
                shizukuActive = false,
                autoShareOnVpn = true,
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = false,
                waitPausedByBank = false,
                bankPrivacyActive = true,
                preferredShareMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                hasRoot = true,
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
                shouldRestoreShizuku = false,
                rootActive = false,
                rootPendingRestartRestore = false,
                waitPausedByBank = false,
                bankPrivacyActive = true,
                preferredShareMode = ShizukuTetherPrefs.MODE_AUTO_TESTTUN,
                hasRoot = false,
            ),
        )
    }

    @Test
    fun audit12_failedOrUnpermittedDisablePreservesStealthStateAlarmAndGuard() {
        val host = AuditFakeBankPrivacyHost(permissionGranted = true)
        host.putIntPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_MINUTES, 10)
        val enabled = DeveloperPrivacyManager.enableBankPrivacy(
            host,
            modeOverride = DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
        )
        assertEquals(true, enabled["ok"])
        val deadline = host.getLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L)
        assertTrue(deadline > 0L)
        host.syncGuardCalls.clear()

        host.permissionGranted = false
        val noPermDisable = DeveloperPrivacyManager.disableBankPrivacy(host)
        assertEquals(false, noPermDisable["ok"])
        assertEquals(true, noPermDisable["permissionRequired"])
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false))
        assertEquals(
            DeveloperPrivacyManager.STEALTH_MODE_DEBUG_ONLY,
            host.getStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE),
        )
        assertEquals(deadline, host.getLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L))
        assertEquals(0, host.cancelAutoRestoreCalls)
        assertEquals(0, host.cancelStealthNotifCalls)
        assertEquals(0, host.cancelGuardNotifCalls)
        assertTrue(host.syncGuardCalls.isEmpty())

        val noPermToggle = DeveloperPrivacyManager.toggleBankPrivacy(host)
        assertEquals(false, noPermToggle["ok"])
        assertEquals(true, noPermToggle["permissionRequired"])
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false))
        assertEquals(0, host.cancelAutoRestoreCalls)
        assertTrue(host.syncGuardCalls.isEmpty())

        host.permissionGranted = true
        host.blockedWriteKeys += DeveloperPrivacyManager.SETTING_ADB_USB
        val blockedDisable = DeveloperPrivacyManager.disableBankPrivacy(host)
        assertEquals(false, blockedDisable["ok"])
        assertEquals(false, blockedDisable["permissionRequired"])
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, false))
        assertTrue(host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, false))
        assertEquals(deadline, host.getLongPref(DeveloperPrivacyManager.KEY_AUTO_RESTORE_DEADLINE_MS, 0L))
        assertEquals(0, host.cancelAutoRestoreCalls)
        assertEquals(0, host.cancelStealthNotifCalls)
        assertEquals(0, host.resumeHotspotCalls)

        host.blockedWriteKeys.clear()
        val okDisable = DeveloperPrivacyManager.disableBankPrivacy(host)
        assertEquals(true, okDisable["ok"])
        assertFalse(host.getBooleanPref(DeveloperPrivacyManager.KEY_STEALTH_ACTIVE, true))
        assertEquals("", host.getStringPref(DeveloperPrivacyManager.KEY_ACTIVE_STEALTH_MODE))
        assertFalse(host.getBooleanPref(DeveloperPrivacyManager.KEY_SNAPSHOT_SAVED, true))
        assertEquals(1, host.cancelAutoRestoreCalls)
        assertEquals(1, host.cancelStealthNotifCalls)
        assertEquals(1, host.resumeHotspotCalls)
    }

    @Test
    fun auditM05_notificationPermissionRespectsUserInitiatedRationaleAndGrantedResult() {
        assertTrue(
            AppPermissionBridge.shouldRequestNotificationPermission(
                userInitiated = false,
                skipPreviouslyRequested = false,
                shouldShowRationale = false,
            ),
        )
        assertFalse(
            AppPermissionBridge.shouldRequestNotificationPermission(
                userInitiated = false,
                skipPreviouslyRequested = true,
                shouldShowRationale = true,
            ),
        )
        assertTrue(
            AppPermissionBridge.shouldRequestNotificationPermission(
                userInitiated = true,
                skipPreviouslyRequested = true,
                shouldShowRationale = true,
            ),
        )
        assertFalse(
            AppPermissionBridge.shouldRequestNotificationPermission(
                userInitiated = true,
                skipPreviouslyRequested = true,
                shouldShowRationale = false,
            ),
        )

        assertTrue(AppPermissionBridge.resolveNotificationPermissionOutcome(userInitiated = false, granted = false))
        assertTrue(AppPermissionBridge.resolveNotificationPermissionOutcome(userInitiated = false, granted = true))
        assertFalse(AppPermissionBridge.resolveNotificationPermissionOutcome(userInitiated = true, granted = false))
        assertTrue(AppPermissionBridge.resolveNotificationPermissionOutcome(userInitiated = true, granted = true))

        val ctx = ContextWrapper(null)
        val capturedUserInitiated = mutableListOf<Boolean>()
        val requester: (Boolean, (Boolean) -> Unit) -> Unit = { userInitiated, cb ->
            capturedUserInitiated += userInitiated
            cb(true)
        }
        AppBankChannel(ctx, requester, { _, _ -> }, { it() })
        AppNativeExtras(ctx, AppSystemActions(ctx) { null }, requester, { _, _ -> }, { it() })
        assertTrue(capturedUserInitiated.isEmpty())
    }

    @Test
    fun auditM07_concurrentIdentityCreationIsSerializedAtomicAndRecoversMismatchedPair() {
        val dir = Files.createTempDirectory("adbpair_m07").toFile()
        try {
            val regenerations = AtomicInteger(0)
            val workers = 6
            val ready = CountDownLatch(workers)
            val go = CountDownLatch(1)
            val pool = Executors.newFixedThreadPool(workers)
            try {
                val futures = (0 until workers).map {
                    pool.submit(
                        Callable<Pair<PrivateKey, X509Certificate>?> {
                            ready.countDown()
                            go.await(5, TimeUnit.SECONDS)
                            AdbPairClient.loadOrCreateIdentityInDir(dir) {
                                regenerations.incrementAndGet()
                            }
                        },
                    )
                }
                assertTrue(ready.await(5, TimeUnit.SECONDS))
                go.countDown()
                val identities = futures.map { it.get(15, TimeUnit.SECONDS) }
                assertTrue(identities.all { it != null })
                val firstModulus = (identities.first()!!.first as RSAPrivateKey).modulus
                for (id in identities) {
                    val pair = id!!
                    assertTrue(AdbPairClient.isMatchingRsaIdentity(pair.first, pair.second))
                    assertEquals(firstModulus, (pair.first as RSAPrivateKey).modulus)
                }
                assertEquals(1, regenerations.get())
                assertTrue(dir.listFiles().orEmpty().none { it.name.endsWith(".tmp") })
            } finally {
                pool.shutdownNow()
            }

            val kpg = KeyPairGenerator.getInstance("RSA").apply { initialize(2048) }
            val kpA = kpg.generateKeyPair()
            val kpB = kpg.generateKeyPair()
            File(dir, "adbkey_pkcs8.der").writeBytes(kpA.private.encoded)
            File(dir, "adbcert.der").writeBytes(AdbPairClient.buildSelfSignedX509Der(kpB))

            val recovered = AdbPairClient.loadOrCreateIdentityInDir(dir) {
                regenerations.incrementAndGet()
            }
            assertNotNull(recovered)
            assertTrue(AdbPairClient.isMatchingRsaIdentity(recovered!!.first, recovered.second))
            assertEquals(2, regenerations.get())
        } finally {
            dir.deleteRecursively()
        }
    }

    @Test
    fun auditM10AndM11_respawnSpawnsBeforeTeardownAndInstallerGuardsGeneration() {
        val failedEvents = mutableListOf<String>()
        val failOk = TetherMain.executeRespawn(
            spawn = { error("spawn failed") },
            closeWakeServer = { failedEvents += "closeWake" },
            onSpawned = { failedEvents += "cleanup" },
            scheduleExit = { failedEvents += "exit" },
        )
        assertFalse(failOk)
        assertTrue(failedEvents.isEmpty())

        val okEvents = mutableListOf<String>()
        val ok = TetherMain.executeRespawn(
            spawn = { okEvents += "spawn" },
            closeWakeServer = { okEvents += "closeWake" },
            onSpawned = { okEvents += "cleanup" },
            scheduleExit = { okEvents += "exit" },
        )
        assertTrue(ok)
        assertEquals(listOf("spawn", "closeWake", "cleanup", "exit"), okEvents)

        assertTrue(AppPackageInstaller.shouldAdoptInstallSession(2L, 2L, isRegistered = true))
        assertFalse(AppPackageInstaller.shouldAdoptInstallSession(1L, 2L, isRegistered = true))
        assertFalse(AppPackageInstaller.shouldAdoptInstallSession(2L, 2L, isRegistered = false))
    }

    @Test
    fun auditM14_reconnectGapWarningClearAndBackwardClockPersistGuards() {
        val tracker = HotspotClientTracker()
        val macA = "aa:bb:cc:dd:ee:51"
        val macB = "aa:bb:cc:dd:ee:52"
        val day1 = "2026-12-28"
        val day2 = "2026-12-29"
        val clientA = mapOf("mac" to macA, "ip" to "192.168.43.10", "hostname" to "PhoneA")
        val clientB = mapOf("mac" to macB, "ip" to "192.168.43.11", "hostname" to "PhoneB")

        tracker.onPoll(1_000L, day1, listOf(clientA, clientB), ClientTrafficSnapshot())
        tracker.onPoll(6_000L, day1, listOf(clientB), ClientTrafficSnapshot())
        tracker.onPoll(56_000L, day1, listOf(clientA, clientB), ClientTrafficSnapshot())

        val status = tracker.buildStatusPayload(listOf(clientA, clientB), day1)
        @Suppress("UNCHECKED_CAST")
        val connected = status["connectedClients"] as List<Map<String, Any?>>
        assertEquals(0L, connected.first { it["mac"] == macA }["onlineSeconds"])
        assertEquals(55L, connected.first { it["mac"] == macB }["onlineSeconds"])

        tracker.setAutomationConfig(HotspotAutomationConfig(warnAt80Percent = true))
        tracker.setClientLimit(macA, timeLimitMinutes = 0, dataLimitMb = 10, nickname = null, dayKey = day1)
        val mb9 = 9L * 1024L * 1024L
        val warn1 = tracker.onPoll(61_000L, day1, listOf(clientA), ClientTrafficSnapshot(0L, mb9))
        assertEquals(1, warn1.quotaWarnings.size)

        tracker.setClientBlocked(macA, blocked = false, resetTodayQuota = true, dayKey = day1)
        val warnAfterReset = tracker.onPoll(66_000L, day1, listOf(clientA), ClientTrafficSnapshot(0L, mb9 * 2))
        assertEquals(1, warnAfterReset.quotaWarnings.size)

        tracker.clearHistory(day1)
        val warnAfterClear = tracker.onPoll(71_000L, day1, listOf(clientA), ClientTrafficSnapshot(0L, mb9 * 3))
        assertEquals(1, warnAfterClear.quotaWarnings.size)

        val warnAfterRollover = tracker.onPoll(76_000L, day2, listOf(clientA), ClientTrafficSnapshot(0L, mb9 * 4))
        assertEquals(1, warnAfterRollover.quotaWarnings.size)

        tracker.setClientLimit(macA, timeLimitMinutes = 0, dataLimitMb = 20, nickname = null, dayKey = day2)
        val warnAfterRaise = tracker.onPoll(81_000L, day2, listOf(clientA), ClientTrafficSnapshot(0L, mb9 * 5))
        assertEquals(1, warnAfterRaise.quotaWarnings.size)

        assertTrue(HotspotClientStore.shouldPersistPoll(hasNewlyBlocked = false, lastPersistMs = 0L, nowMs = 1_000L))
        assertFalse(HotspotClientStore.shouldPersistPoll(hasNewlyBlocked = false, lastPersistMs = 10_000L, nowMs = 20_000L))
        assertTrue(HotspotClientStore.shouldPersistPoll(hasNewlyBlocked = false, lastPersistMs = 10_000L, nowMs = 25_000L))
        assertTrue(HotspotClientStore.shouldPersistPoll(hasNewlyBlocked = false, lastPersistMs = 100_000L, nowMs = 50_000L))
    }

    @Test
    fun lowFixes_pairingCasRootLaunchSoftApAutoShutdownRootPreferredAndBankGuardClock() {
        val verifying = AtomicBoolean(false)
        assertTrue(AdbPairingService.tryBeginVerification(verifying))
        assertFalse(AdbPairingService.tryBeginVerification(verifying))
        verifying.set(false)
        assertTrue(AdbPairingService.tryBeginVerification(verifying))

        val timedOutProc = FakeTrackedProcess(finishWithinTimeout = false)
        assertFalse(RootTetherLauncher.finishLaunchProcess(timedOutProc, "exit 0", timeoutMs = 10L))
        assertTrue(timedOutProc.destroyedForcibly.get())
        assertTrue(timedOutProc.stdoutClosed.get())
        assertTrue(timedOutProc.stderrClosed.get())

        val okProc = FakeTrackedProcess(finishWithinTimeout = true)
        assertTrue(RootTetherLauncher.finishLaunchProcess(okProc, "exit 0", timeoutMs = 10L))
        assertFalse(okProc.destroyedForcibly.get())
        assertTrue(okProc.stdoutClosed.get())
        assertTrue(okProc.stderrClosed.get())

        var globalTimeout: Int? = 1
        var persistedTimeout: Int? = null
        var softApAutoShutdown: Boolean? = true
        var persistedAutoShutdown: Boolean? = null
        val storage = object : TetherSoftApHelper.TimeoutStorage {
            override fun readGlobalTimeout(): Int? = globalTimeout
            override fun writeGlobalTimeout(value: Int): Boolean {
                globalTimeout = value
                return true
            }
            override fun readPersistedTimeout(): Int? = persistedTimeout
            override fun writePersistedTimeout(value: Int) {
                persistedTimeout = value
            }
            override fun clearPersistedTimeout() {
                persistedTimeout = null
            }
            override fun readPersistedAutoShutdown(): Boolean? = persistedAutoShutdown
            override fun writePersistedAutoShutdown(value: Boolean) {
                persistedAutoShutdown = value
            }
            override fun clearPersistedAutoShutdown() {
                persistedAutoShutdown = null
            }
            override fun readSoftApAutoShutdown(): Boolean? = softApAutoShutdown
            override fun writeSoftApAutoShutdown(enabled: Boolean): Boolean {
                softApAutoShutdown = enabled
                return true
            }
        }
        val ctrl1 = TetherSoftApHelper.KeepAwakeAndTimeoutController()
        ctrl1.disableIdleTimeoutWithStorage(storage, allowSoftApConfigWrite = true)
        assertEquals(false, softApAutoShutdown)
        assertEquals(true, persistedAutoShutdown)

        val ctrl2 = TetherSoftApHelper.KeepAwakeAndTimeoutController()
        ctrl2.disableIdleTimeoutWithStorage(storage, allowSoftApConfigWrite = true)
        assertEquals(true, persistedAutoShutdown)

        assertTrue(TetherSoftApHelper.restoreOrphanedTimeoutIfNeeded(storage))
        assertEquals(true, softApAutoShutdown)
        assertNull(persistedAutoShutdown)

        assertFalse(RootHotspotManager.shouldEnforcePreferredModeOnEnable(isAutomaticRestore = false))
        assertTrue(RootHotspotManager.shouldEnforcePreferredModeOnEnable(isAutomaticRestore = true))

        assertEquals(9_500L, BankGuardService.computeUsageQueryStartMs(lastQueryMs = 10_000L, nowMs = 12_000L))
        assertEquals(47_000L, BankGuardService.computeUsageQueryStartMs(lastQueryMs = 100_000L, nowMs = 50_000L))
        assertEquals(0L, BankGuardService.computeUsageQueryStartMs(lastQueryMs = 0L, nowMs = 2_000L))
        assertFalse(
            BankGuardService.shouldRecheckExposureForPoll(
                lastSyncMonoMs = 10_000L,
                nowMonoMs = 15_000L,
                hasActiveAlert = false,
            ),
        )
        assertTrue(
            BankGuardService.shouldRecheckExposureForPoll(
                lastSyncMonoMs = 10_000L,
                nowMonoMs = 15_000L,
                hasActiveAlert = true,
            ),
        )
    }
}
