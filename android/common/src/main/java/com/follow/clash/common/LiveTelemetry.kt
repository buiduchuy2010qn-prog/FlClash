package com.follow.clash.common

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

object LiveTelemetry {
    private val mutableSpeedText = MutableStateFlow("")
    val speedText = mutableSpeedText.asStateFlow()

    private val mutableHotspotActive = MutableStateFlow(false)
    val hotspotActive = mutableHotspotActive.asStateFlow()

    private val mutableHotspotClientCount = MutableStateFlow(0)
    val hotspotClientCount = mutableHotspotClientCount.asStateFlow()

    fun updateSpeed(text: String) {
        if (mutableSpeedText.value != text) {
            mutableSpeedText.value = text
        }
    }

    fun updateHotspot(active: Boolean, clientCount: Int) {
        if (mutableHotspotActive.value != active) {
            mutableHotspotActive.value = active
        }
        val normalized = if (active) clientCount.coerceAtLeast(0) else 0
        if (mutableHotspotClientCount.value != normalized) {
            mutableHotspotClientCount.value = normalized
        }
    }

    fun clear() {
        mutableSpeedText.value = ""
    }
}
