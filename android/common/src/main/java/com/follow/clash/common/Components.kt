package com.follow.clash.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.follow.clash"
    const val ACTION_HIDE_BANK_PRIVACY = "$PACKAGE_NAME.action.HIDE_BANK_PRIVACY"
    const val ACTION_RESTORE_BANK_PRIVACY = "$PACKAGE_NAME.action.RESTORE_BANK_PRIVACY"
    const val ACTION_TOGGLE_BANK_PRIVACY = "$PACKAGE_NAME.action.TOGGLE_BANK_PRIVACY"
    const val ACTION_TOGGLE_HOTSPOT = "$PACKAGE_NAME.action.TOGGLE_HOTSPOT"
    const val ACTION_TOGGLE_HOTSPOT_BG = "$PACKAGE_NAME.action.TOGGLE_HOTSPOT_BG"
    const val ACTION_BLOCK_HOTSPOT_CLIENT = "$PACKAGE_NAME.action.BLOCK_HOTSPOT_CLIENT"
    const val ACTION_SWITCH_FASTEST = "$PACKAGE_NAME.action.SWITCH_FASTEST"
    const val ACTION_OPEN_WIRELESS_DEBUGGING = "$PACKAGE_NAME.action.OPEN_WIRELESS_DEBUGGING"
    const val ACTION_RESTORE_BANK_STEALTH = "$PACKAGE_NAME.action.RESTORE_BANK_STEALTH"
    const val ACTION_AUTO_RESTORE_BANK_STEALTH = "$PACKAGE_NAME.action.AUTO_RESTORE_BANK_STEALTH"
    const val ACTION_HIDE_BANK_STEALTH = "$PACKAGE_NAME.action.HIDE_BANK_STEALTH"
    const val ACTION_HIDE_BANK_AND_REOPEN = "$PACKAGE_NAME.action.HIDE_BANK_AND_REOPEN"
    const val ACTION_LAUNCH_BANK_SAFE = "$PACKAGE_NAME.action.LAUNCH_BANK_SAFE"
    const val ACTION_TOGGLE_BANK_BG = "$PACKAGE_NAME.action.TOGGLE_BANK_BG"
    const val EXTRA_CLIENT_MAC = "mac"
    const val EXTRA_NOTIFICATION_ID = "notification_id"
    const val EXTRA_BANK_PACKAGE = "package_name"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val bankPrivacyActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.BankPrivacyActionReceiver")

    val hotspotActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.tether.HotspotActionReceiver")
}
