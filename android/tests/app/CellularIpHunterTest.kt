package com.follow.clash.tether

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.nio.file.Files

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
}
