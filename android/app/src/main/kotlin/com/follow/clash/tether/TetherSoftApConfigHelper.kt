package com.follow.clash.tether

import android.annotation.SuppressLint
import android.content.Context
import android.net.wifi.WifiManager
import android.os.Build

internal object TetherSoftApConfigHelper {
    private const val WIFI_STANDARD_11AX = 6

    @SuppressLint("PrivateApi")
    fun readSoftApConfiguration(context: Context): Any? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        for (mgr in TetherSoftApHelper.resolveSoftApManagers(context)) {
            val getCfg = mgr.javaClass.methods.firstOrNull {
                (it.name == "getSoftApConfiguration" || it.name == "semGetSoftApConfiguration") &&
                    it.parameterTypes.isEmpty()
            } ?: continue
            val current = runCatching { getCfg.invoke(mgr) }.getOrNull() ?: continue
            return current
        }
        return null
    }

    @SuppressLint("PrivateApi")
    fun readSoftApAutoShutdownFlag(context: Context): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return runCatching {
            val current = readSoftApConfiguration(context) ?: return@runCatching null
            val isAutoMethod = current.javaClass.methods.firstOrNull {
                it.name == "isAutoShutdownEnabled" && it.parameterTypes.isEmpty()
            } ?: return@runCatching null
            isAutoMethod.invoke(current) as? Boolean
        }.getOrNull()
    }

    @SuppressLint("PrivateApi")
    fun writeSoftApAutoShutdownFlag(context: Context, enabled: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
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
                val wrote = runCatching {
                    val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                    builderClass.getMethod("setAutoShutdownEnabled", Boolean::class.javaPrimitiveType)
                        .invoke(builder, enabled)
                    val updated = builderClass.getMethod("build").invoke(builder)
                    setCfg.invoke(mgr, updated) as? Boolean ?: true
                }.getOrDefault(false)
                if (wrote) return@runCatching true
            }
            false
        }.getOrDefault(false)
    }

    @SuppressLint("PrivateApi")
    private fun detectSoftApHardwareCaps(context: Context): Map<String, Boolean> {
        val wm = context.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        val supports5Ghz = runCatching { wm?.is5GHzBandSupported == true }.getOrDefault(false)
        val supports6Ghz = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && runCatching {
            val m = wm?.javaClass?.methods?.firstOrNull {
                it.name == "is6GHzBandSupported" && it.parameterTypes.isEmpty()
            }
            (m?.invoke(wm) as? Boolean) == true
        }.getOrDefault(false)
        val supportsDualBand = supports5Ghz && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        val supportsBridgedDualBand = supports5Ghz && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && runCatching {
            val m = wm?.javaClass?.methods?.firstOrNull {
                it.name == "isBridgedApConcurrencySupported" && it.parameterTypes.isEmpty()
            }
            (m?.invoke(wm) as? Boolean) == true
        }.getOrDefault(false)
        val supportsWpa3 = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            runCatching { wm?.isWpa3SaeSupported == true }.getOrDefault(false)
        val supportsWifi6 = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && runCatching {
            val stdOk = wm?.isWifiStandardSupported(WIFI_STANDARD_11AX) == true
            if (!stdOk) return@runCatching false
            val builderCls = Class.forName("android.net.wifi.SoftApConfiguration\$Builder")
            builderCls.methods.any {
                it.name == "setIeee80211axEnabled" &&
                    it.parameterTypes.size == 1 &&
                    it.parameterTypes[0] == Boolean::class.javaPrimitiveType
            }
        }.getOrDefault(false)
        return mapOf(
            "supports5Ghz" to supports5Ghz,
            "supports6Ghz" to supports6Ghz,
            "supportsDualBand" to supportsDualBand,
            "supportsBridgedDualBand" to supportsBridgedDualBand,
            "supportsWpa3" to supportsWpa3,
            "supportsWifi6" to supportsWifi6,
        )
    }

    @SuppressLint("PrivateApi")
    fun getSoftApConfigJson(context: Context): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return "{\"supported\":false}"
        }
        return runCatching {
            val cfg = readSoftApConfiguration(context) ?: return@runCatching "{\"supported\":false}"
            val caps = detectSoftApHardwareCaps(context)
            val wifiSsidStr = runCatching {
                cfg.javaClass.getMethod("getWifiSsid").invoke(cfg)?.toString()
            }.getOrNull()
            @Suppress("DEPRECATION")
            val legacySsid = runCatching {
                cfg.javaClass.getMethod("getSsid").invoke(cfg) as? String
            }.getOrNull()
            val ssid = (wifiSsidStr ?: legacySsid).orEmpty().trim().removeSurrounding("\"")
            val passphrase = runCatching {
                cfg.javaClass.getMethod("getPassphrase").invoke(cfg) as? String
            }.getOrNull().orEmpty()
            val hidden = runCatching {
                cfg.javaClass.getMethod("isHiddenSsid").invoke(cfg) as? Boolean
            }.getOrNull() ?: false
            val securityType = runCatching {
                cfg.javaClass.getMethod("getSecurityType").invoke(cfg) as? Int
            }.getOrNull() ?: if (passphrase.isEmpty()) TetherSoftApHelper.SECURITY_OPEN else TetherSoftApHelper.SECURITY_WPA2
            val rawBands = runCatching {
                cfg.javaClass.getMethod("getBands").invoke(cfg) as? IntArray
            }.getOrNull()
            @Suppress("DEPRECATION")
            val singleBand = runCatching {
                cfg.javaClass.getMethod("getBand").invoke(cfg) as? Int
            }.getOrNull() ?: TetherSoftApHelper.BAND_2GHZ
            val band = TetherSoftApHelper.normalizeSoftApBand(rawBands, singleBand)
            val wifi6Enabled = runCatching {
                cfg.javaClass.getMethod("isIeee80211axEnabled").invoke(cfg) as? Boolean
            }.getOrNull() ?: false
            val qrPayload = TetherClientDiscovery.formatWifiQrPayload(ssid, passphrase, hidden)
            val sb = StringBuilder()
            sb.append("{\"supported\":true")
            sb.append(",\"ssid\":\"").append(TetherClientDiscovery.escapeJson(ssid)).append('"')
            sb.append(",\"passphrase\":\"").append(TetherClientDiscovery.escapeJson(passphrase)).append('"')
            sb.append(",\"hidden\":").append(hidden)
            sb.append(",\"securityType\":").append(securityType)
            sb.append(",\"band\":").append(band)
            sb.append(",\"wifi6Enabled\":").append(wifi6Enabled)
            sb.append(",\"supports5Ghz\":").append(caps["supports5Ghz"] == true)
            sb.append(",\"supports6Ghz\":").append(caps["supports6Ghz"] == true)
            sb.append(",\"supportsDualBand\":").append(caps["supportsDualBand"] == true)
            sb.append(",\"supportsWifi6\":").append(caps["supportsWifi6"] == true)
            sb.append(",\"supportsWpa3\":").append(caps["supportsWpa3"] == true)
            sb.append(",\"qrPayload\":\"").append(TetherClientDiscovery.escapeJson(qrPayload)).append('"')
            sb.append('}')
            sb.toString()
        }.getOrDefault("{\"supported\":false}")
    }

    @SuppressLint("PrivateApi")
    fun updateSoftApConfig(
        context: Context,
        ssid: String?,
        passphrase: String?,
        hidden: Boolean,
        band: Int = -1,
        securityType: Int = -1,
        wifi6Mode: Int = -1,
    ): Pair<Boolean, String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return false to "Requires Android 11+"
        }
        val cleanSsid = ssid?.trim().orEmpty()
        val ssidBytes = cleanSsid.toByteArray(Charsets.UTF_8)
        if (cleanSsid.isEmpty() || ssidBytes.size > 32) {
            return false to "Wi-Fi SSID must be 1 to 32 bytes"
        }
        val cleanPass = passphrase?.trim().orEmpty()
        if (cleanPass.isNotEmpty() && (cleanPass.length < 8 || cleanPass.length > 63)) {
            return false to "Wi-Fi password must be empty or 8 to 63 characters"
        }
        val caps = detectSoftApHardwareCaps(context)
        val targetBand = TetherSoftApHelper.resolveTargetBand(
            requestedBand = band,
            supports5Ghz = caps["supports5Ghz"] == true,
            supportsDualBand = caps["supportsDualBand"] == true,
            supports6Ghz = caps["supports6Ghz"] == true,
        )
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
                val currentSec = runCatching {
                    current.javaClass.getMethod("getSecurityType").invoke(current) as? Int
                }.getOrNull() ?: TetherSoftApHelper.SECURITY_WPA2
                val effectiveRequestedSec = if (securityType >= 0) securityType else currentSec
                val secType = TetherSoftApHelper.resolveTargetSecurityType(
                    passphrase = cleanPass,
                    requestedSecurityType = effectiveRequestedSec,
                    supportsWpa3 = caps["supportsWpa3"] == true,
                )
                val builder = builderClass.getConstructor(current.javaClass).newInstance(current)
                val setWifiSsidOk = runCatching {
                    val wifiSsidClass = Class.forName("android.net.wifi.WifiSsid")
                    val fromBytes = wifiSsidClass.getMethod("fromBytes", ByteArray::class.java)
                    val wifiSsidObj = fromBytes.invoke(null, ssidBytes)
                    builderClass.getMethod("setWifiSsid", wifiSsidClass).invoke(builder, wifiSsidObj)
                    true
                }.getOrDefault(false)
                if (!setWifiSsidOk) {
                    runCatching {
                        builderClass.getMethod("setSsid", String::class.java).invoke(builder, cleanSsid)
                    }
                }
                runCatching {
                    builderClass.getMethod(
                        "setPassphrase",
                        String::class.java,
                        Int::class.javaPrimitiveType,
                    ).invoke(builder, if (cleanPass.isEmpty()) null else cleanPass, secType)
                }
                runCatching {
                    builderClass.getMethod(
                        "setHiddenSsid",
                        Boolean::class.javaPrimitiveType,
                    ).invoke(builder, hidden)
                }
                if (targetBand in TetherSoftApHelper.BAND_2GHZ..TetherSoftApHelper.BAND_6GHZ) {
                    applyTargetBandToBuilder(
                        builderClass = builderClass,
                        builder = builder,
                        targetBand = targetBand,
                        supportsBridgedDualBand = caps["supportsBridgedDualBand"] == true,
                    )
                }
                if (wifi6Mode in 0..1 && caps["supportsWifi6"] == true) {
                    runCatching {
                        builderClass.getMethod(
                            "setIeee80211axEnabled",
                            Boolean::class.javaPrimitiveType,
                        ).invoke(builder, wifi6Mode == 1)
                    }
                }
                val updated = builderClass.getMethod("build").invoke(builder)
                val ok = setCfg.invoke(mgr, updated) as? Boolean ?: true
                if (ok) return@runCatching true to ""
            }
            false to "Failed to update SoftAP configuration"
        }.getOrElse { err ->
            false to TetherClientDiscovery.unwrapThrowableMessage(err)
        }
    }

    private fun applyTargetBandToBuilder(
        builderClass: Class<*>,
        builder: Any,
        targetBand: Int,
        supportsBridgedDualBand: Boolean,
    ) {
        if (targetBand == TetherSoftApHelper.BAND_DUAL &&
            supportsBridgedDualBand &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        ) {
            val bridgedOk = runCatching {
                builderClass.getMethod("setBands", IntArray::class.java)
                    .invoke(builder, intArrayOf(TetherSoftApHelper.BAND_2GHZ, TetherSoftApHelper.BAND_5GHZ))
                true
            }.getOrDefault(false)
            if (bridgedOk) return
        }
        val setBandOk = runCatching {
            builderClass.getMethod("setBand", Int::class.javaPrimitiveType)
                .invoke(builder, targetBand)
            true
        }.getOrDefault(false)
        if (!setBandOk && targetBand == TetherSoftApHelper.BAND_5GHZ) {
            runCatching {
                builderClass.getMethod("setBand", Int::class.javaPrimitiveType)
                    .invoke(builder, TetherSoftApHelper.BAND_DUAL)
            }
        }
    }
}
