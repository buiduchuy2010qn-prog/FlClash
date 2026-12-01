package com.follow.clash

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import java.util.Locale

object OemCompatHelper {
    private const val MILLET_NO_RESTRICT_APP = "MILLET_NO_RESTRICT_APP"

    internal fun classifyOem(
        manufacturer: String?,
        brand: String?,
        miuiVer: String? = null,
        oppoVer: String? = null,
        vivoVer: String? = null,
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
        if (combined.contains("huawei") || combined.contains("honor")) {
            return "huawei"
        }
        return "standard"
    }

    fun detectOem(): String {
        return classifyOem(
            manufacturer = Build.MANUFACTURER,
            brand = Build.BRAND,
            miuiVer = readSystemProperty("ro.miui.ui.version.name"),
            oppoVer = readSystemProperty("ro.build.version.opporom"),
            vivoVer = readSystemProperty("ro.vivo.os.version"),
        )
    }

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
        return mapOf(
            "oem" to oem,
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "model" to (Build.MODEL ?: ""),
            "sdkInt" to Build.VERSION.SDK_INT,
            "tetherSupported" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R),
            "batteryUnrestricted" to isBatteryUnrestricted(context),
            "usbDebuggingEnabled" to isUsbDebuggingEnabled(context),
            "needsExtraDeveloperToggle" to (oem in setOf("xiaomi", "oppo", "vivo")),
        )
    }

    @SuppressLint("PrivateApi")
    private fun readSystemProperty(key: String): String {
        return runCatching {
            val sp = Class.forName("android.os.SystemProperties")
            sp.getMethod("get", String::class.java, String::class.java)
                .invoke(null, key, "") as? String ?: ""
        }.getOrDefault("")
    }
}
