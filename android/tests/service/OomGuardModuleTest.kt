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
}
