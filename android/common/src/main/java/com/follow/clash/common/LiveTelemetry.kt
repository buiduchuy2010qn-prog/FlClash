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
        if (mutableSpeedText.value != text) {
            mutableSpeedText.value = text
        }
    }

    fun updateSpeed(text: String) = updateSpeedText(text)

    fun updateHotspot(active: Boolean, clientCount: Int) {
        if (mutableHotspotActive.value != active) {
            mutableHotspotActive.value = active
        }
        val normalized = if (active) clientCount.coerceAtLeast(0) else 0
        if (mutableHotspotClientCount.value != normalized) {
            mutableHotspotClientCount.value = normalized
        }
    }

    fun resetSpeedText() {
        mutableSpeedText.value = ""
    }

    fun clear() = resetSpeedText()
}
