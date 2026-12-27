package com.follow.clash.tether

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class CellularIpHunterTest {

    @Test
    fun parsePrefixesSplitsSemicolonCommaWhitespaceAndDeduplicates() {
        val parsed = CellularIpHunter.parsePrefixes(" 10.; 100.64. , 171.224.\n10. ")
        assertEquals(listOf("10.", "100.64.", "171.224."), parsed)
        assertTrue(CellularIpHunter.parsePrefixes(" ; , ").isEmpty())
    }

    @Test
    fun matchesPrefixFindsFirstMatchingPrefixOrNull() {
        val prefixes = listOf("10.", "100.64.", "171.224.")
        assertEquals("10.", CellularIpHunter.matchesPrefix("10.128.45.2", prefixes))
        assertEquals("100.64.", CellularIpHunter.matchesPrefix("100.64.12.9", prefixes))
        assertEquals("171.224.", CellularIpHunter.matchesPrefix("171.224.88.1", prefixes))
        assertNull(CellularIpHunter.matchesPrefix("116.107.109.133", prefixes))
        assertNull(CellularIpHunter.matchesPrefix("", prefixes))
    }

    @Test
    fun backoffDelayScalesExponentiallyAndCapsAt300Seconds() {
        assertEquals(3_000L, CellularIpHunter.backoffDelayMs(0))
        assertEquals(3_000L, CellularIpHunter.backoffDelayMs(1))
        assertEquals(6_000L, CellularIpHunter.backoffDelayMs(2))
        assertEquals(12_000L, CellularIpHunter.backoffDelayMs(3))
        assertEquals(24_000L, CellularIpHunter.backoffDelayMs(4))
        assertEquals(48_000L, CellularIpHunter.backoffDelayMs(5))
        assertEquals(96_000L, CellularIpHunter.backoffDelayMs(6))
        assertEquals(192_000L, CellularIpHunter.backoffDelayMs(7))
        assertEquals(300_000L, CellularIpHunter.backoffDelayMs(8))
        assertEquals(300_000L, CellularIpHunter.backoffDelayMs(10))
        assertEquals(300_000L, CellularIpHunter.backoffDelayMs(25))
    }

    @Test
    fun findPhoneProcessPidsMatchesOnlyExactUid1001AndExactCmdline() {
        val fakeProc = Files.createTempDirectory("fake_proc").toFile()
        try {
            fun addProc(pid: String, uidLine: String, cmdline: String) {
                val dir = File(fakeProc, pid).apply { mkdirs() }
                File(dir, "status").writeText("Name:\tphone\n$uidLine\nGid:\t1001\n")
                File(dir, "cmdline").writeBytes((cmdline + "\u0000").toByteArray(Charsets.UTF_8))
            }

            // Valid exact radio process
            addProc("4321", "Uid:\t1001\t1001\t1001\t1001", "com.android.phone")
            // Wrong UID (root 0) even with same name -> MUST NOT match
            addProc("4322", "Uid:\t0\t0\t0\t0", "com.android.phone")
            // Wrong UID (system 1000) -> MUST NOT match
            addProc("4323", "Uid:\t1000\t1000\t1000\t1000", "com.android.phone")
            // UID 1001 but suffix mismatch -> MUST NOT match
            addProc("4324", "Uid:\t1001\t1001\t1001\t1001", "com.android.phone.extra")
            // UID 10010 prefix trap -> MUST NOT match
            addProc("4325", "Uid:\t10010\t10010\t10010\t10010", "com.android.phone")
            // Non-numeric entry ignored
            File(fakeProc, "self").mkdirs()

            assertEquals(listOf(4321), CellularIpHunter.findPhoneProcessPids(fakeProc))
        } finally {
            fakeProc.deleteRecursively()
        }
    }

    @Test
    fun stopMarksSnapshotCancelled() {
        val result = CellularIpHunter.stop(null)
        assertEquals(true, result["cancelled"])
        assertFalse(result["running"] == true)
    }

    @Test
    fun buildRootKillPhoneCommandUsesExplicitPidsOrExitsNonZeroWhenHidepidFindsNone() {
        assertEquals("kill -9 1234 5678", CellularIpHunter.buildRootKillPhoneCommand(listOf(1234, 5678)))

        val hidepidCmd = CellularIpHunter.buildRootKillPhoneCommand(emptyList())
        assertTrue(hidepidCmd.startsWith("killed=0; "))
        assertTrue(hidepidCmd.contains("com.android.phone"))
        assertTrue(hidepidCmd.contains("killed=1"))
        assertTrue(hidepidCmd.endsWith("[ \"\$killed\" -eq 1 ]"))
    }

    @Test
    fun nonRetryableErrorsAbortHuntEarlyWhileTransientErrorsStayRetryable() {
        for (permanent in listOf(
            "mobile_data_disabled",
            "airplane_mode_active",
            "airplane_restore_failed",
            "svc_data_restore_failed",
        )) {
            assertTrue("Expected $permanent to be non-retryable", CellularIpHunter.isNonRetryableError(permanent))
        }
        for (retryable in listOf("", "radio_restart_failed", "svc_data_toggle_failed", "reset_failed")) {
            assertFalse("Expected $retryable to be retryable", CellularIpHunter.isNonRetryableError(retryable))
        }
    }

    @Test
    fun cachedRootAvailableAvoidsRePromptingAfterDenialAndPrefersConfirmedRoot() {
        assertTrue(
            CellularIpHunter.cachedRootAvailable(
                rootConfirmed = true,
                lastCheck = false,
                suBinaryPresent = false,
            ),
        )
        assertFalse(
            CellularIpHunter.cachedRootAvailable(
                rootConfirmed = false,
                lastCheck = false,
                suBinaryPresent = true,
            ),
        )
        assertTrue(
            CellularIpHunter.cachedRootAvailable(
                rootConfirmed = false,
                lastCheck = null,
                suBinaryPresent = true,
            ),
        )
        assertFalse(
            CellularIpHunter.cachedRootAvailable(
                rootConfirmed = false,
                lastCheck = null,
                suBinaryPresent = false,
            ),
        )
    }

    @Test
    fun stopInterruptsSleepingHuntAndAllowsImmediateRestart() {
        val roundStarted = CountDownLatch(1)
        val firstFinished = CountDownLatch(1)
        val firstRunCalls = AtomicInteger(0)
        val started = CellularIpHunter.startWithIpReader(
            readIp = { "116.107.109.10" },
            prefixesRaw = "10.;100.64.",
            maxRounds = 5,
            rootReadyOverride = false,
            clockMs = System::currentTimeMillis,
            onFinished = { firstFinished.countDown() },
            fallbackReset = { _, _ ->
                firstRunCalls.incrementAndGet()
                roundStarted.countDown()
                mapOf("afterIp" to "116.107.109.11")
            },
        )
        assertEquals(true, started["running"])
        assertTrue(roundStarted.await(2, TimeUnit.SECONDS))
        // Wait until worker enters sleepInterruptible(backoffDelayMs(1) = 3000ms).
        val sleepDeadline = System.currentTimeMillis() + 1_000L
        while (System.currentTimeMillis() < sleepDeadline) {
            val snap = CellularIpHunter.currentSnapshot()
            if (snap["running"] == true && (snap["nextWaitSec"] as? Int ?: 0) > 0) {
                break
            }
            Thread.sleep(10L)
        }
        val sleepingSnap = CellularIpHunter.currentSnapshot()
        assertEquals(true, sleepingSnap["running"])
        assertTrue((sleepingSnap["nextWaitSec"] as Int) > 0)

        val stopped = CellularIpHunter.stop(null)
        assertTrue(firstFinished.await(2, TimeUnit.SECONDS))
        assertEquals(true, stopped["cancelled"])
        assertFalse(stopped["running"] == true)
        assertEquals(1, firstRunCalls.get())

        val restarted = CellularIpHunter.startWithIpReader(
            readIp = { "10.22.33.44" },
            prefixesRaw = "10.",
            maxRounds = 5,
            rootReadyOverride = false,
            clockMs = System::currentTimeMillis,
            fallbackReset = { _, _ -> mapOf("afterIp" to "10.22.33.44") },
        )
        assertEquals(true, restarted["matched"])
        assertEquals("10.", restarted["matchedPrefix"])
        assertFalse(restarted["running"] == true)
    }

    @Test
    fun stopDuringInFlightRoundPreventsMatchedOverwrite() {
        val enteredReset = CountDownLatch(1)
        val releaseReset = CountDownLatch(1)
        val finished = CountDownLatch(1)
        val started = CellularIpHunter.startWithIpReader(
            readIp = { "116.107.109.10" },
            prefixesRaw = "10.",
            maxRounds = 3,
            rootReadyOverride = false,
            clockMs = System::currentTimeMillis,
            onFinished = { finished.countDown() },
            fallbackReset = { _, _ ->
                enteredReset.countDown()
                try {
                    releaseReset.await(2, TimeUnit.SECONDS)
                } catch (_: InterruptedException) {
                    // Simulate a non-interruptible reset that still returns a matching IP.
                }
                mapOf("afterIp" to "10.99.88.77")
            },
        )
        assertEquals(true, started["running"])
        assertTrue(enteredReset.await(2, TimeUnit.SECONDS))

        val midStop = CellularIpHunter.stop(null)
        assertEquals(true, midStop["cancelled"])
        releaseReset.countDown()
        assertTrue(finished.await(2, TimeUnit.SECONDS))

        val afterStop = CellularIpHunter.currentSnapshot()
        assertFalse(afterStop["running"] == true)
        assertFalse(afterStop["matched"] == true)
        assertEquals(true, afterStop["cancelled"])
    }
}
