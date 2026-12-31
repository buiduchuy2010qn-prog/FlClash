package com.follow.clash.plugins

import android.app.Activity
import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.security.KeyChain
import androidx.annotation.RequiresApi
import androidx.core.content.ContextCompat.getSystemService
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import androidx.core.net.toUri
import com.follow.clash.R
import com.follow.clash.common.QuickAction
import com.follow.clash.common.QuickActionAuth
import com.follow.clash.common.quickIntent
import com.follow.clash.common.shortcutId
import io.flutter.embedding.engine.plugins.FlutterPlugin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.io.IOException
import java.net.Inet4Address
import java.net.NetworkInterface

internal fun parseShortcutLabels(arguments: Any?): Map<QuickAction, String>? {
    val map = arguments as? Map<*, *> ?: return null
    return QuickAction.entries.associateWith { action ->
        map[action.shortcutId] as? String ?: return null
    }
}

internal fun sanitizeGalleryPngName(raw: String): String {
    val base = raw
        .substringAfterLast('/')
        .substringAfterLast('\\')
        .replace(Regex("[\\x00-\\x1F<>:\"|?*]"), "_")
        .trim()
        .trim('.')
    val stem = if (base.endsWith(".png", ignoreCase = true)) {
        base.dropLast(4).trim().trim('.')
    } else {
        base
    }
    val safeStem = stem.ifEmpty { "FlClash_QR" }.take(64)
    return "$safeStem.png"
}

internal class AppSystemActions(
    private val application: Context,
    private val currentActivity: () -> Activity?,
) {
    // From Android 11 an app can no longer hand a CA certificate to the
    // installer; the user picks the saved file under Settings instead.
    suspend fun installCaCertificate(der: ByteArray, name: String, fileName: String): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            val intent = KeyChain.createInstallIntent().apply {
                putExtra(KeyChain.EXTRA_CERTIFICATE, der)
                putExtra(KeyChain.EXTRA_NAME, name)
            }
            return if (withContext(Dispatchers.Main) { startSettings(intent) }) "prompted" else "unavailable"
        }
        saveToDownloads(der, fileName)
        return "saved"
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun saveToDownloads(data: ByteArray, fileName: String) {
        val resolver = application.contentResolver
        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val existing = resolver.query(
            collection,
            arrayOf(MediaStore.MediaColumns._ID),
            "${MediaStore.MediaColumns.DISPLAY_NAME} = ?",
            arrayOf(fileName),
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) ContentUris.withAppendedId(collection, cursor.getLong(0)) else null
        }
        val uri = existing ?: resolver.insert(
            collection,
            ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/x-x509-ca-cert")
            },
        ) ?: throw IOException("Unable to create $fileName in Downloads")
        resolver.openOutputStream(uri, "wt")?.use { it.write(data) }
            ?: throw IOException("Unable to write $fileName in Downloads")
    }

    fun saveImageToGallery(pngBytes: ByteArray, fileName: String): Map<String, Any?> {
        if (pngBytes.isEmpty()) {
            return mapOf("saved" to false, "reason" to "empty_bytes")
        }
        val safeName = sanitizeGalleryPngName(fileName)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return mapOf("saved" to false, "reason" to "unsupported_sdk")
        }
        val resolver = application.contentResolver
        val relativeDir = "${Environment.DIRECTORY_PICTURES}/FlClash"
        val collection = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val nowMs = System.currentTimeMillis()
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH, relativeDir)
            put(MediaStore.Images.Media.DATE_TAKEN, nowMs)
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = resolver.insert(collection, values)
            ?: throw IOException("Unable to create $safeName in Pictures/FlClash")
        try {
            resolver.openOutputStream(uri, "w")?.use { it.write(pngBytes) }
                ?: throw IOException("Unable to write $safeName in Pictures/FlClash")
            val ready = ContentValues().apply {
                put(MediaStore.Images.Media.IS_PENDING, 0)
            }
            resolver.update(uri, ready, null, null)
            val resolvedName = runCatching {
                resolver.query(
                    uri,
                    arrayOf(MediaStore.Images.Media.DISPLAY_NAME),
                    null,
                    null,
                    null,
                )?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                }
            }.getOrNull()?.takeIf { it.isNotBlank() } ?: safeName
            return mapOf(
                "saved" to true,
                "location" to "$relativeDir/$resolvedName",
                "uri" to uri.toString(),
            )
        } catch (error: Throwable) {
            runCatching { resolver.delete(uri, null, null) }
            throw error
        }
    }

    // The list of user certificates is a Settings screen without a public
    // action on every ROM, so the security screen stands in for it.
    fun openCertificateSettings(userCredentials: Boolean): Boolean {
        val intents = buildList {
            if (userCredentials) {
                add(Intent("com.android.settings.TRUSTED_CREDENTIALS_USER"))
            }
            add(Intent(Settings.ACTION_SECURITY_SETTINGS))
            add(Intent(Settings.ACTION_SETTINGS))
        }
        return intents.any(::startSettings)
    }

    fun openAppSettings(): Boolean {
        val activity = currentActivity() ?: return false
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = "package:${application.packageName}".toUri()
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun openDeveloperOptions(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS),
            Intent("com.android.settings.APPLICATION_DEVELOPMENT_SETTINGS"),
            Intent(Settings.ACTION_SETTINGS),
        )
        return intents.any(::startSettings)
    }

    fun openVpnSettings(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_VPN_SETTINGS),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        return intents.any(::startSettings)
    }

    fun openTetheringSettings(): Boolean {
        val intents = listOf(
            Intent("android.settings.TETHER_SETTINGS"),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        return intents.any(::startSettings)
    }

    fun openApnSettings(): Boolean =
        startSettings(Intent(Settings.ACTION_APN_SETTINGS)) ||
            startSettings(Intent(Settings.ACTION_DATA_ROAMING_SETTINGS))

    fun openDateSettings(): Boolean = startSettings(Intent(Settings.ACTION_DATE_SETTINGS))

    fun getHotspotLanGatewayIp(): String {
        val candidates = mutableListOf<Pair<Int, String>>()
        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val iface = ifaces.nextElement()
                val up = runCatching { iface.isUp && !iface.isLoopback }.getOrDefault(false)
                if (!up) continue
                val name = iface.name.orEmpty().lowercase()
                if (name.startsWith("tun") ||
                    name.startsWith("rmnet") ||
                    name.startsWith("ccmni") ||
                    name.startsWith("dummy")
                ) {
                    continue
                }
                val priority = when {
                    name.startsWith("swlan") || name.startsWith("softap") || name.startsWith("ap") -> 4
                    name == "wlan1" || name == "wlan2" || name.startsWith("rndis") || name.startsWith("usb") -> 3
                    name.startsWith("wlan") || name.startsWith("eth") -> 1
                    else -> 0
                }
                if (priority == 0) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress && addr.isSiteLocalAddress) {
                        val ip = addr.hostAddress?.trim().orEmpty()
                        if (ip.isNotEmpty()) {
                            candidates.add(priority to ip)
                        }
                    }
                }
            }
        }
        return candidates.maxByOrNull { it.first }?.second.orEmpty()
    }

    fun canRequestPackageInstalls(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            application.packageManager.canRequestPackageInstalls()

    fun openInstallPermissionSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val activity = currentActivity() ?: return false
        return try {
            val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                data = "package:${application.packageName}".toUri()
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun extractAsset(flutterAssets: FlutterPlugin.FlutterAssets, asset: String, path: String) {
        val partial = File("$path.part")
        val key = flutterAssets.getAssetFilePathByName(asset)
        application.assets.open(key).use { input ->
            partial.outputStream().use { output -> input.copyTo(output, 1 shl 16) }
        }
        if (!partial.renameTo(File(path))) {
            throw IOException("Unable to move $asset to $path")
        }
    }

    fun initShortcuts(labels: Map<QuickAction, String>) {
        val shortcuts = SHORTCUT_ORDER.mapIndexed { rank, action ->
            with(ShortcutInfoCompat.Builder(application, action.shortcutId)) {
                setShortLabel(labels.getValue(action))
                setIcon(IconCompat.createWithResource(application, action.shortcutIcon))
                setIntent(QuickActionAuth.attach(application, action.quickIntent))
                setRank(rank)
                build()
            }
        }
        ShortcutManagerCompat.setDynamicShortcuts(application, shortcuts)
    }

    @Suppress("DEPRECATION")
    fun updateExcludeFromRecents(value: Boolean?) {
        val taskId = currentActivity()?.taskId ?: return
        val am = getSystemService(application, ActivityManager::class.java)
        val task = am?.appTasks?.firstOrNull {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                it.taskInfo?.taskId == taskId
            } else {
                it.taskInfo?.id == taskId
            }
        }
        task?.setExcludeFromRecents(value ?: false)
    }

    private fun startSettings(intent: Intent): Boolean {
        val context: Context = currentActivity() ?: application.also {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            context.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    // Plain circles, not adaptive icons: an adaptive shortcut icon takes the
    // launcher's own mask, which is a square on many devices.
    private val QuickAction.shortcutIcon: Int
        get() = when (this) {
            QuickAction.START -> R.drawable.ic_shortcut_start
            QuickAction.STOP -> R.drawable.ic_shortcut_stop
            QuickAction.TOGGLE -> R.drawable.ic_shortcut_toggle
        }

    private companion object {
        val SHORTCUT_ORDER = listOf(QuickAction.START, QuickAction.STOP, QuickAction.TOGGLE)
    }
}
