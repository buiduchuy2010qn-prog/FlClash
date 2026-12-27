package com.follow.clash.service.modules

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class OomGuardModuleTest {
    @Test
    fun parseOomScoreAdjHandlesWhitespaceAndInvalidInput() {
        assertEquals(-1000, parseOomScoreAdj("-1000\n"))
        assertEquals(0, parseOomScoreAdj("  0  "))
        assertEquals(200, parseOomScoreAdj("200"))
        assertNull(parseOomScoreAdj(""))
        assertNull(parseOomScoreAdj(null))
        assertNull(parseOomScoreAdj("invalid"))
    }

    @Test
    fun shouldWriteOomScoreAdjSkipsWhenDisabledScreenOffOrAlreadyProtected() {
        assertFalse(
            shouldWriteOomScoreAdj(
                enabled = false,
                screenInteractive = true,
                currentScoreAdj = 0,
            ),
        )
        assertFalse(
            shouldWriteOomScoreAdj(
                enabled = true,
                screenInteractive = false,
                currentScoreAdj = 0,
            ),
        )
        assertFalse(
            shouldWriteOomScoreAdj(
                enabled = true,
                screenInteractive = true,
                currentScoreAdj = TARGET_OOM_SCORE_ADJ,
            ),
        )
        assertTrue(
            shouldWriteOomScoreAdj(
                enabled = true,
                screenInteractive = true,
                currentScoreAdj = 0,
            ),
        )
        assertTrue(
            shouldWriteOomScoreAdj(
                enabled = true,
                screenInteractive = true,
                currentScoreAdj = null,
            ),
        )
    }

    @Test
    fun buildOomScoreWriteCommandTargetsPidProcEntry() {
        assertEquals(
            "echo -1000 > /proc/4242/oom_score_adj",
            buildOomScoreWriteCommand(4242),
        )
    }

    @Test
    fun resolveOomGuardStepRespectsBankPrivacyMissingSuAndRepeatedDenial() {
        assertEquals(
            OomGuardStep.SKIP,
            resolveOomGuardStep(
                enabled = true,
                screenInteractive = true,
                bankPrivacyActive = true,
                hasSuBinary = true,
                consecutiveFailures = 0,
                currentScoreAdj = 0,
            ),
        )
        assertEquals(
            OomGuardStep.STOP,
            resolveOomGuardStep(
                enabled = true,
                screenInteractive = true,
                bankPrivacyActive = false,
                hasSuBinary = false,
                consecutiveFailures = 0,
                currentScoreAdj = 0,
            ),
        )
        assertEquals(
            OomGuardStep.STOP,
            resolveOomGuardStep(
                enabled = true,
                screenInteractive = true,
                bankPrivacyActive = false,
                hasSuBinary = true,
                consecutiveFailures = MAX_CONSECUTIVE_SU_FAILURES,
                currentScoreAdj = 0,
            ),
        )
        assertEquals(
            OomGuardStep.WRITE,
            resolveOomGuardStep(
                enabled = true,
                screenInteractive = true,
                bankPrivacyActive = false,
                hasSuBinary = true,
                consecutiveFailures = MAX_CONSECUTIVE_SU_FAILURES - 1,
                currentScoreAdj = 0,
            ),
        )
        assertEquals(60_000L, computeOomFailureBackoffMs(1))
        assertEquals(120_000L, computeOomFailureBackoffMs(2))
        assertEquals(OOM_GUARD_STOP_POLLING_MS, computeOomFailureBackoffMs(MAX_CONSECUTIVE_SU_FAILURES))
    }
}
