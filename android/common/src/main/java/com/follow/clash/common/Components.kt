package com.follow.clash.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.follow.clash"
    const val ACTION_HIDE_BANK_PRIVACY = "$PACKAGE_NAME.action.HIDE_BANK_PRIVACY"
    const val ACTION_RESTORE_BANK_PRIVACY = "$PACKAGE_NAME.action.RESTORE_BANK_PRIVACY"
    const val ACTION_TOGGLE_BANK_PRIVACY = "$PACKAGE_NAME.action.TOGGLE_BANK_PRIVACY"
    const val ACTION_TOGGLE_HOTSPOT = "$PACKAGE_NAME.action.TOGGLE_HOTSPOT"
    const val ACTION_OPEN_WIRELESS_DEBUGGING = "$PACKAGE_NAME.action.OPEN_WIRELESS_DEBUGGING"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val bankPrivacyActionReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.BankPrivacyActionReceiver")
}
