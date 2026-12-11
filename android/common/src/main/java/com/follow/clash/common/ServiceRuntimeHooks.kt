package com.follow.clash.common

import android.content.Context

object ServiceRuntimeHooks {
    @Volatile
    var onVpnStateChanged: ((Context, Boolean) -> Unit)? = null

    @Volatile
    var switchFastestHandler: ((Context) -> Boolean)? = null

    @Volatile
    var notifyTrafficTick: ((Context, Long) -> Unit)? = null
}
