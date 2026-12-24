package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.os.Build

internal object TetherSoftApBandFallback {
    fun shouldFallbackBandTo2Ghz(currentBand: Int): Boolean =
        currentBand == TetherSoftApHelper.BAND_5GHZ ||
            currentBand == TetherSoftApHelper.BAND_DUAL ||
            currentBand == TetherSoftApHelper.BAND_6GHZ

    @SuppressLint("PrivateApi")
    fun tryDowngradeSavedBandTo2Ghz(context: Context): Any? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return runCatching {
            val builderClass = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
            for (mgr in TetherSoftApHelper.resolveSoftApManagers(context)) {
                val getCfg = mgr.javaClass.methods.firstOrNull {
                    (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                        it.parameterTypes.isEmpty()
                } ?: continue
                val setCfg = mgr.javaClass.methods.firstOrNull {
                    (it.name == "setSoftApConfiguration" || it.name == "semSetSoftApConfiguration") &&
                        it.parameterTypes.size == 1
                } ?: continue
                val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
                val rawBands = runCatching {
                    current.javaClass.getMethod("getBands").invoke(current) as? IntArray
                }.getOrNull()
                @Suppress("DEPRECATION")
                val singleBand = runCatching {
                    current.javaClass.getMethod("getBand").invoke(current) as? Int
                }.getOrNull() ?: TetherSoftApHelper.BAND_2GHZ
                val normalized = TetherSoftApHelper.normalizeSoftApBand(rawBands, singleBand)
                if (!shouldFallbackBandTo2Ghz(normalized)) return@runCatching null

                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                val bandApplied = runCatching {
                    builderClass.getMethod("setBand", Int::class.javaPrimitiveType)
                        .invoke(builder, TetherSoftApHelper.BAND_2GHZ)
                    true
                }.getOrDefault(false)
                if (!bandApplied && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    runCatching {
                        builderClass.getMethod("setBands", IntArray::class.java)
                            .invoke(builder, intArrayOf(TetherSoftApHelper.BAND_2GHZ))
                    }
                }
                val downgraded = builderClass.getMethod("build").invoke(builder)
                val ok = setCfg.invoke(mgr, downgraded) as? Boolean ?: true
                if (ok) return@runCatching current
            }
            null
        }.getOrNull()
    }

    @SuppressLint("PrivateApi")
    fun restoreSoftApConfiguration(context: Context?, savedConfig: Any?): Boolean {
        if (context == null || savedConfig == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return false
        }
        return runCatching {
            for (mgr in TetherSoftApHelper.resolveSoftApManagers(context)) {
                val setCfg = mgr.javaClass.methods.firstOrNull {
                    (it.name == "setSoftApConfiguration" || it.name == "semSetSoftApConfiguration") &&
                        it.parameterTypes.size == 1
                } ?: continue
                val ok = runCatching { setCfg.invoke(mgr, savedConfig) as? Boolean ?: true }.getOrDefault(false)
                if (ok) return@runCatching true
            }
            false
        }.getOrDefault(false)
    }
}
