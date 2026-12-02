package com.follow.clash.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.follow.clash"
    const val ACTION_TOGGLE_HOTSPOT_BG = "com.follow.clash.action.TOGGLE_HOTSPOT_BG"
    const val ACTION_BLOCK_HOTSPOT_CLIENT = "com.follow.clash.action.BLOCK_HOTSPOT_CLIENT"
    const val ACTION_RESTORE_BANK_STEALTH = "com.follow.clash.action.RESTORE_BANK_STEALTH"
    const val ACTION_AUTO_RESTORE_BANK_STEALTH = "com.follow.clash.action.AUTO_RESTORE_BANK_STEALTH"
    const val ACTION_HIDE_BANK_STEALTH = "com.follow.clash.action.HIDE_BANK_STEALTH"
    const val ACTION_HIDE_BANK_AND_REOPEN = "com.follow.clash.action.HIDE_BANK_AND_REOPEN"
    const val ACTION_LAUNCH_BANK_SAFE = "com.follow.clash.action.LAUNCH_BANK_SAFE"
    const val ACTION_OPEN_WIRELESS_DEBUGGING = "com.follow.clash.action.OPEN_WIRELESS_DEBUGGING"
    const val ACTION_TOGGLE_BANK_BG = "com.follow.clash.action.TOGGLE_BANK_BG"
    const val EXTRA_CLIENT_MAC = "mac"
    const val EXTRA_NOTIFICATION_ID = "notification_id"
    const val EXTRA_BANK_PACKAGE = "package_name"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val hotspotActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.tether.HotspotActionReceiver")
}
