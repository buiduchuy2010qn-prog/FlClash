package com.follow.clash.common

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

object LiveTelemetry {
    private val mutableSpeedText = MutableStateFlow("")

    val speedText = mutableSpeedText.asStateFlow()

    fun updateSpeedText(text: String) {
        mutableSpeedText.value = text
    }

    fun resetSpeedText() {
        mutableSpeedText.value = ""
    }
}
