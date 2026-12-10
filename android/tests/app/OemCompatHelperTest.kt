package com.follow.clash

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class OemCompatHelperTest {

    @Test
    fun classifyOemRecognizesMajorAndroidManufacturersAndRoms() {
        assertEquals("xiaomi", OemCompatHelper.classifyOem("Xiaomi", "Redmi"))
        assertEquals("xiaomi", OemCompatHelper.classifyOem("POCO", "POCO", miuiVer = "V816"))
        assertEquals("xiaomi", OemCompatHelper.classifyOem("Generic", "Generic", miuiVer = "V14"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OPPO", "realme"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OnePlus", "OnePlus"))
        assertEquals("oppo", OemCompatHelper.classifyOem("Generic", "Generic", oppoVer = "V13.1"))
        assertEquals("vivo", OemCompatHelper.classifyOem("vivo", "iQOO"))
        assertEquals("vivo", OemCompatHelper.classifyOem("Generic", "Generic", vivoVer = "Funtouch_14"))
        assertEquals("samsung", OemCompatHelper.classifyOem("samsung", "samsung"))
        assertEquals("huawei", OemCompatHelper.classifyOem("HUAWEI", "HONOR"))
        assertEquals("huawei", OemCompatHelper.classifyOem("Generic", "Generic", emuiVer = "EmotionUI_12"))
        assertEquals("huawei", OemCompatHelper.classifyOem("Generic", "Generic", magicVer = "MagicOS_8"))
        assertEquals("transsion", OemCompatHelper.classifyOem("TECNO", "Infinix"))
        assertEquals("transsion", OemCompatHelper.classifyOem("Generic", "Generic", transsionVer = "HiOS_13"))
        assertEquals("asus", OemCompatHelper.classifyOem("asus", "ROG"))
        assertEquals("motorola", OemCompatHelper.classifyOem("motorola", "lenovo"))
        assertEquals("standard", OemCompatHelper.classifyOem("Google", "google"))
        assertEquals("standard", OemCompatHelper.classifyOem(null, null))
    }

    @Test
    fun needsExtraDeveloperToggleFlagsRestrictiveOemsOnly() {
        assertTrue(OemCompatHelper.needsExtraDeveloperToggle("xiaomi"))
        assertTrue(OemCompatHelper.needsExtraDeveloperToggle("OPPO"))
        assertTrue(OemCompatHelper.needsExtraDeveloperToggle("vivo"))
        assertTrue(OemCompatHelper.needsExtraDeveloperToggle("huawei"))
        assertFalse(OemCompatHelper.needsExtraDeveloperToggle("samsung"))
        assertFalse(OemCompatHelper.needsExtraDeveloperToggle("standard"))
        assertFalse(OemCompatHelper.needsExtraDeveloperToggle("asus"))
    }
}
