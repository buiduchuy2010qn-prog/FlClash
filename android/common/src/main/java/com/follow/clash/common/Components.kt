package com.follow.clash.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.follow.clash"
    const val ACTION_TOGGLE_HOTSPOT_BG = "com.follow.clash.action.TOGGLE_HOTSPOT_BG"
    const val ACTION_BLOCK_HOTSPOT_CLIENT = "com.follow.clash.action.BLOCK_HOTSPOT_CLIENT"
    const val ACTION_RESTORE_BANK_STEALTH = "com.follow.clash.action.RESTORE_BANK_STEALTH"
    const val ACTION_AUTO_RESTORE_BANK_STEALTH = "com.follow.clash.action.AUTO_RESTORE_BANK_STEALTH"
    const val EXTRA_CLIENT_MAC = "mac"
    const val EXTRA_NOTIFICATION_ID = "notification_id"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val hotspotActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.tether.HotspotActionReceiver")
}
