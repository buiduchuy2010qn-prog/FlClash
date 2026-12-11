package com.follow.clash.common

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

object LiveTelemetry {
    private val mutableSpeedText = MutableStateFlow("")
    private val mutableHotspotActive = MutableStateFlow(false)
    private val mutableHotspotClientCount = MutableStateFlow(0)

    val speedText = mutableSpeedText.asStateFlow()
    val hotspotActive = mutableHotspotActive.asStateFlow()
    val hotspotClientCount = mutableHotspotClientCount.asStateFlow()

    fun updateSpeedText(text: String) {
        mutableSpeedText.value = text
    }

    fun resetSpeedText() {
        mutableSpeedText.value = ""
    }

    fun updateHotspot(active: Boolean, clientCount: Int = 0) {
        mutableHotspotActive.value = active
        mutableHotspotClientCount.value = if (active) clientCount.coerceAtLeast(0) else 0
    }
}
