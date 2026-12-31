package com.follow.clash.plugins

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class AppSystemActionsQrSaveTest {

    @Test
    fun sanitizeGalleryPngNameStripsTraversalAndPreservesReadableNames() {
        assertEquals(
            "FlClash_QR_Viettel_VIP.png",
            sanitizeGalleryPngName("FlClash_QR_Viettel_VIP.png"),
        )
        assertEquals(
            "FlClash_QR_Viettel.png",
            sanitizeGalleryPngName("../../etc/FlClash_QR_Viettel"),
        )
        assertEquals(
            "sub_name_1.png",
            sanitizeGalleryPngName("sub:name*1.PNG"),
        )
        assertEquals("FlClash_QR.png", sanitizeGalleryPngName("   ...   "))
        val capped = sanitizeGalleryPngName("A".repeat(120))
        assertTrue(capped.endsWith(".png"))
        assertTrue(capped.length <= 68)
    }
}
