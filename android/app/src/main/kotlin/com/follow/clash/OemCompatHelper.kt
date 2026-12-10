package com.follow.clash

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import java.util.Locale

object OemCompatHelper {
    private const val MILLET_NO_RESTRICT_APP = "MILLET_NO_RESTRICT_APP"
    private val EXTRA_DEV_TOGGLE_OEMS = setOf("xiaomi", "oppo", "vivo", "huawei")

    internal fun classifyOem(
        manufacturer: String?,
        brand: String?,
        miuiVer: String? = null,
        oppoVer: String? = null,
        vivoVer: String? = null,
        emuiVer: String? = null,
        magicVer: String? = null,
        transsionVer: String? = null,
    ): String {
        val m = manufacturer.orEmpty().trim().lowercase(Locale.ROOT)
        val b = brand.orEmpty().trim().lowercase(Locale.ROOT)
        val combined = "$m $b"
        if (!miuiVer.isNullOrBlank() ||
            combined.contains("xiaomi") ||
            combined.contains("redmi") ||
            combined.contains("poco") ||
            combined.contains("blackshark")
        ) {
            return "xiaomi"
        }
        if (!oppoVer.isNullOrBlank() ||
            combined.contains("oppo") ||
            combined.contains("realme") ||
            combined.contains("oneplus")
        ) {
            return "oppo"
        }
        if (!vivoVer.isNullOrBlank() ||
            combined.contains("vivo") ||
            combined.contains("iqoo")
        ) {
            return "vivo"
        }
        if (combined.contains("samsung")) {
            return "samsung"
        }
        if (!emuiVer.isNullOrBlank() ||
            !magicVer.isNullOrBlank() ||
            combined.contains("huawei") ||
            combined.contains("honor")
        ) {
            return "huawei"
        }
        if (!transsionVer.isNullOrBlank() ||
            combined.contains("tecno") ||
            combined.contains("infinix") ||
            combined.contains("itel") ||
            combined.contains("transsion")
        ) {
            return "transsion"
        }
        if (combined.contains("asus") || combined.contains("rog")) {
            return "asus"
        }
        if (combined.contains("motorola") || combined.contains("lenovo")) {
            return "motorola"
        }
        return "standard"
    }

    internal fun needsExtraDeveloperToggle(oem: String): Boolean =
        oem.trim().lowercase(Locale.ROOT) in EXTRA_DEV_TOGGLE_OEMS

    private val systemPropertiesGetMethod by lazy {
        runCatching {
            Class.forName("android.os.SystemProperties")
                .getMethod("get", String::class.java, String::class.java)
        }.getOrNull()
    }

    private val cachedOem: String by lazy {
        val transsionVer = readSystemProperty("ro.os_product.version")
            .ifBlank { readSystemProperty("ro.tranos.version") }
        classifyOem(
            manufacturer = Build.MANUFACTURER,
            brand = Build.BRAND,
            miuiVer = readSystemProperty("ro.miui.ui.version.name"),
            oppoVer = readSystemProperty("ro.build.version.opporom"),
            vivoVer = readSystemProperty("ro.vivo.os.version"),
            emuiVer = readSystemProperty("ro.build.version.emui"),
            magicVer = readSystemProperty("ro.build.version.magic"),
            transsionVer = transsionVer,
        )
    }

    fun detectOem(): String = cachedOem

    fun isBatteryUnrestricted(context: Context): Boolean {
        val app = context.applicationContext
        if (detectOem() == "xiaomi") {
            val raw = runCatching {
                Settings.System.getString(app.contentResolver, MILLET_NO_RESTRICT_APP)
            }.getOrNull()
            if (raw != null) {
                return app.packageName in raw.split(',').map { it.trim() }
            }
        }
        return runCatching {
            app.getSystemService(PowerManager::class.java)
                ?.isIgnoringBatteryOptimizations(app.packageName) ?: false
        }.getOrDefault(false)
    }

    fun isUsbDebuggingEnabled(context: Context): Boolean {
        return runCatching {
            Settings.Global.getInt(
                context.applicationContext.contentResolver,
                Settings.Global.ADB_ENABLED,
                0,
            ) == 1
        }.getOrDefault(false)
    }

    fun openDeveloperOptions(context: Context): Boolean {
        val candidates = listOf(
            Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS),
            Intent("com.android.settings.APPLICATION_DEVELOPMENT_SETTINGS"),
            Intent(Settings.ACTION_SETTINGS),
        )
        return launchFirstAvailable(context, candidates)
    }

    fun openAccessibilitySettings(context: Context): Boolean {
        return launchFirstAvailable(
            context,
            listOf(
                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS),
                Intent(Settings.ACTION_SETTINGS),
            ),
        )
    }

    fun openUsageAccessSettings(context: Context): Boolean {
        val app = context.applicationContext
        val pkgUri = Uri.fromParts("package", app.packageName, null)
        return launchFirstAvailable(
            app,
            listOf(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, pkgUri),
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS),
                Intent(Settings.ACTION_SETTINGS),
            ),
        )
    }

    @SuppressLint("BatteryLife")
    fun openOemBackgroundSettings(context: Context): Boolean {
        val app = context.applicationContext
        val pkg = app.packageName
        val label = runCatching {
            app.applicationInfo.loadLabel(app.packageManager).toString()
        }.getOrDefault(pkg)
        val pkgUri = Uri.fromParts("package", pkg, null)
        val oem = detectOem()
        val candidates = mutableListOf<Intent>()
        when (oem) {
            "xiaomi" -> {
                candidates.add(
                    Intent()
                        .setComponent(
                            ComponentName(
                                "com.miui.powerkeeper",
                                "com.miui.powerkeeper.ui.HiddenAppsConfigActivity",
                            ),
                        )
                        .putExtra("package_name", pkg)
                        .putExtra("package_label", label),
                )
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.miui.securitycenter",
                            "com.miui.permcenter.autostart.AutoStartManagementActivity",
                        ),
                    ),
                )
            }
            "oppo" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.coloros.safecenter",
                            "com.coloros.safecenter.permission.startup.StartupAppListActivity",
                        ),
                    ),
                )
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.oplus.battery",
                            "com.oplus.powermanager.fuelgaue.PowerUsageModelActivity",
                        ),
                    ),
                )
            }
            "vivo" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.iqoo.powersaving",
                            "com.iqoo.powersaving.PowerSavingManagerActivity",
                        ),
                    ),
                )
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.vivo.permissionmanager",
                            "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
                        ),
                    ),
                )
            }
            "samsung" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.samsung.android.lool",
                            "com.samsung.android.sm.battery.ui.BatteryActivity",
                        ),
                    ),
                )
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.samsung.android.sm",
                            "com.samsung.android.sm.battery.ui.BatteryActivity",
                        ),
                    ),
                )
            }
            "huawei" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.huawei.systemmanager",
                            "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                        ),
                    ),
                )
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.huawei.systemmanager",
                            "com.huawei.systemmanager.optimize.process.ProtectActivity",
                        ),
                    ),
                )
            }
            "transsion" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.transsion.phonemaster",
                            "com.cyin.himgr.autostart.AutoStartActivity",
                        ),
                    ),
                )
            }
            "asus" -> {
                candidates.add(
                    Intent().setComponent(
                        ComponentName(
                            "com.asus.mobilemanager",
                            "com.asus.mobilemanager.powersaver.PowerSaverSettings",
                        ),
                    ),
                )
            }
        }
        candidates.add(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkgUri))
        candidates.add(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        candidates.add(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri))
        return launchFirstAvailable(app, candidates)
    }

    private fun launchFirstAvailable(context: Context, candidates: List<Intent>): Boolean {
        for (intent in candidates) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            val launched = runCatching {
                context.startActivity(intent)
                true
            }.getOrDefault(false)
            if (launched) return true
        }
        return false
    }

    fun getDeviceCompatStatus(context: Context): Map<String, Any?> {
        val oem = detectOem()
        val apiRPlus = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        return mapOf(
            "oem" to oem,
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "model" to (Build.MODEL ?: ""),
            "sdkInt" to Build.VERSION.SDK_INT,
            "tetherSupported" to apiRPlus,
            "wirelessAdbSupported" to apiRPlus,
            "batteryUnrestricted" to isBatteryUnrestricted(context),
            "usbDebuggingEnabled" to isUsbDebuggingEnabled(context),
            "needsExtraDeveloperToggle" to needsExtraDeveloperToggle(oem),
        )
    }

    @SuppressLint("PrivateApi")
    private fun readSystemProperty(key: String): String {
        return runCatching {
            systemPropertiesGetMethod?.invoke(null, key, "") as? String ?: ""
        }.getOrDefault("")
    }
}
