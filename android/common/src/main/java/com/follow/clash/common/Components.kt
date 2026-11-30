package com.follow.clash.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.follow.clash"
    const val ACTION_TOGGLE_HOTSPOT_BG = "com.follow.clash.action.TOGGLE_HOTSPOT_BG"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val hotspotActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.tether.HotspotActionReceiver")
}
