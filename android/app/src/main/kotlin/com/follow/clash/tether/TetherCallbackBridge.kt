package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.wifi.WifiManager
import android.os.Build
import java.lang.reflect.Proxy
import java.util.concurrent.Executor
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

/**
 * Registers and unregisters hidden Android 11+ SoftAP and Tethering event callbacks
 * using the shared daemon [TetherNetworkBridge.tetheringCallbackExecutor] (never shut down).
 */
internal object TetherCallbackBridge {
    @SuppressLint("PrivateApi")
    fun registerSoftApCallback(
        context: Context,
        liveWifiApState: AtomicInteger,
        clientCollector: TetherClientCollector,
    ): Any? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return null
            val cbClass = Class.forName("android.net.wifi.WifiManager\$SoftApCallback")
            val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
                when (method.name) {
                    "onStateChanged" -> {
                        val st = args?.firstOrNull() as? Int
                        if (st != null) {
                            liveWifiApState.set(st)
                            if (st == 10 || st == 11) clientCollector.onSoftApDisabled()
                        }
                        null
                    }
                    "onConnectedClientsChanged" -> {
                        clientCollector.onSoftApClientsChanged(args)
                        null
                    }
                    "hashCode" -> System.identityHashCode(self)
                    "equals" -> self === args?.firstOrNull()
                    "toString" -> "SoftApCallback"
                    else -> null
                }
            }
            val reg = wm.javaClass.methods.firstOrNull {
                it.name == "registerSoftApCallback" &&
                    it.parameterTypes.size == 2 &&
                    Executor::class.java.isAssignableFrom(it.parameterTypes[0])
            } ?: return null
            reg.isAccessible = true
            reg.invoke(wm, TetherNetworkBridge.tetheringCallbackExecutor, proxy)
            proxy
        }.getOrNull()
    }

    fun unregisterSoftApCallback(
        context: Context?,
        callback: Any?,
        liveWifiApState: AtomicInteger,
        clientCollector: TetherClientCollector,
    ) {
        liveWifiApState.set(-1)
        clientCollector.clearSoftApState()
        if (callback == null || context == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        runCatching {
            val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return
            val unreg = wm.javaClass.methods.firstOrNull {
                it.name == "unregisterSoftApCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(wm, callback)
        }
    }

    @SuppressLint("PrivateApi")
    fun registerTetheringEventCallback(
        tm: Any,
        cm: ConnectivityManager?,
        liveTetheredIfaces: AtomicReference<Set<String>>,
        liveUpstreamNetwork: AtomicReference<Network?>,
        liveUpstreamIface: AtomicReference<String?>,
        clientCollector: TetherClientCollector,
    ): Any? = runCatching {
        val cbClass = Class.forName("android.net.TetheringManager\$TetheringEventCallback")
        val proxy = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass)) { self, method, args ->
            when (method.name) {
                "onTetheredInterfacesChanged" -> {
                    val raw = args?.firstOrNull()
                    val names = when (raw) {
                        is Collection<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                        is Array<*> -> raw.mapNotNull { (it as? String)?.takeIf { s -> s.isNotBlank() } }.toSet()
                        else -> emptySet()
                    }
                    liveTetheredIfaces.set(names)
                    null
                }
                "onUpstreamChanged" -> {
                    val net = args?.firstOrNull() as? Network
                    liveUpstreamNetwork.set(net)
                    val upstreamIface = net?.let { n ->
                        runCatching { cm?.getLinkProperties(n)?.interfaceName }.getOrNull()
                    }
                    liveUpstreamIface.set(upstreamIface)
                    null
                }
                "onClientsChanged" -> {
                    clientCollector.onTetheringClientsChanged(args?.firstOrNull())
                    null
                }
                "hashCode" -> System.identityHashCode(self)
                "equals" -> self === args?.firstOrNull()
                "toString" -> "TetheringEventCallback"
                else -> null
            }
        }
        val reg = tm.javaClass.methods.firstOrNull {
            it.name == "registerTetheringEventCallback" && it.parameterTypes.size == 2
        } ?: return null
        reg.isAccessible = true
        reg.invoke(tm, TetherNetworkBridge.tetheringCallbackExecutor, proxy)
        proxy
    }.getOrNull()

    fun unregisterTetheringEventCallback(
        tm: Any?,
        callback: Any?,
        liveTetheredIfaces: AtomicReference<Set<String>>,
        liveUpstreamNetwork: AtomicReference<Network?>,
        liveUpstreamIface: AtomicReference<String?>,
        clientCollector: TetherClientCollector,
    ) {
        liveTetheredIfaces.set(emptySet())
        liveUpstreamNetwork.set(null)
        liveUpstreamIface.set(null)
        clientCollector.clearTetheringCallbackClients()
        if (callback == null || tm == null) return
        runCatching {
            val unreg = tm.javaClass.methods.firstOrNull {
                it.name == "unregisterTetheringEventCallback" && it.parameterTypes.size == 1
            } ?: return
            unreg.isAccessible = true
            unreg.invoke(tm, callback)
        }
    }
}
