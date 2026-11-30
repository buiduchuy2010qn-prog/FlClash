package com.follow.clash.carrier

import com.follow.clash.OemCompatHelper
import org.junit.Assert.assertEquals
import org.junit.Test

class CarrierPlanProbeTest {

    @Test
    fun identifyCarrierMapsVietnamOperatorCodesAndNames() {
        assertEquals("Viettel", CarrierPlanProbe.identifyCarrier("45204", ""))
        assertEquals("Viettel", CarrierPlanProbe.identifyCarrier("", "VIETTEL 4G"))
        assertEquals("VinaPhone", CarrierPlanProbe.identifyCarrier("45202", ""))
        assertEquals("VinaPhone", CarrierPlanProbe.identifyCarrier("", "VNPT-VinaPhone"))
        assertEquals("MobiFone", CarrierPlanProbe.identifyCarrier("45201", ""))
        assertEquals("Vietnamobile", CarrierPlanProbe.identifyCarrier("45205", ""))
        assertEquals("Wintel", CarrierPlanProbe.identifyCarrier("45209", ""))
        assertEquals("4G/5G", CarrierPlanProbe.identifyCarrier("", ""))
    }

    @Test
    fun classifyOemRecognizesMajorAndroidBrands() {
        assertEquals("xiaomi", OemCompatHelper.classifyOem("Xiaomi", "Redmi"))
        assertEquals("xiaomi", OemCompatHelper.classifyOem("POCO", "POCO", miuiVer = "V816"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OPPO", "realme"))
        assertEquals("oppo", OemCompatHelper.classifyOem("OnePlus", "OnePlus"))
        assertEquals("vivo", OemCompatHelper.classifyOem("vivo", "iQOO"))
        assertEquals("samsung", OemCompatHelper.classifyOem("samsung", "samsung"))
        assertEquals("huawei", OemCompatHelper.classifyOem("HUAWEI", "HONOR"))
        assertEquals("standard", OemCompatHelper.classifyOem("Google", "google"))
    }
}
