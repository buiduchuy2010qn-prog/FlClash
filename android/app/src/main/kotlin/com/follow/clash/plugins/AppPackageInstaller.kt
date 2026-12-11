package com.follow.clash.plugins

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.IntentCompat
import androidx.core.net.toUri
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.PendingCallback
import com.follow.clash.common.registerReceiverCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.io.File

internal class AppPackageInstaller(
    private val application: Context,
    private val scope: () -> CoroutineScope,
    private val currentActivity: () -> Activity?,
    private val onMainThread: (() -> Unit) -> Unit,
) {
    private val installPackageCallback = PendingCallback<Int>()

    @Volatile
    private var activeInstallSessionId: Int? = null

    private var pendingInstallApk: File? = null

    private val installStatusReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent == null) {
                return
            }
            val sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
            if (sessionId == -1 || sessionId != activeInstallSessionId) {
                return
            }
            val status = intent.getIntExtra(
                PackageInstaller.EXTRA_STATUS,
                PackageInstaller.STATUS_FAILURE,
            )
            if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                confirmInstall(intent)
                return
            }
            activeInstallSessionId = null
            if (status != PackageInstaller.STATUS_SUCCESS) {
                val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                GlobalState.log("Package install ended with $status: $message")
            }
            installPackageCallback.resolve(status)
        }
    }

    fun register(context: Context) {
        context.registerReceiverCompat(
            installStatusReceiver,
            IntentFilter(INSTALL_STATUS_ACTION),
        )
    }

    fun unregister(context: Context) {
        pendingInstallApk = null
        activeInstallSessionId?.let { id ->
            activeInstallSessionId = null
            runCatching { application.packageManager.packageInstaller.abandonSession(id) }
        }
        runCatching { context.unregisterReceiver(installStatusReceiver) }
        installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
    }

    fun install(apk: File, callback: (Int) -> Unit) = onMainThread {
        if (!isValidApkFile(apk)) {
            GlobalState.log("Package install rejected invalid APK: ${apk.path}")
            callback(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        installPackageCallback.replace(
            callback,
            supersededValue = PackageInstaller.STATUS_FAILURE_ABORTED,
        )
        activeInstallSessionId?.let { id ->
            activeInstallSessionId = null
            runCatching { application.packageManager.packageInstaller.abandonSession(id) }
        }
        val activity = liveActivity()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !application.packageManager.canRequestPackageInstalls()
        ) {
            if (activity == null) {
                installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
                return@onMainThread
            }
            pendingInstallApk = apk
            val settingsIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                "package:${application.packageName}".toUri(),
            )
            try {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(
                    settingsIntent,
                    INSTALL_PACKAGES_PERMISSION_REQUEST_CODE,
                )
                return@onMainThread
            } catch (error: Exception) {
                GlobalState.log("Open unknown app sources settings failed: $error")
                pendingInstallApk = null
            }
        }
        launchApkInstaller(apk)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        return when (requestCode) {
            INSTALL_PACKAGES_PERMISSION_REQUEST_CODE -> {
                val apk = pendingInstallApk
                pendingInstallApk = null
                val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    application.packageManager.canRequestPackageInstalls()
                if (granted && apk != null && isValidApkFile(apk)) {
                    launchApkInstaller(apk)
                } else {
                    installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
                }
                true
            }

            INSTALL_APK_REQUEST_CODE -> {
                installPackageCallback.resolve(mapActivityResultToInstallStatus(resultCode))
                true
            }

            else -> false
        }
    }

    private fun liveActivity(): Activity? {
        val activity = currentActivity() ?: return null
        if (activity.isFinishing || activity.isDestroyed) {
            return null
        }
        return activity
    }

    private fun launchApkInstaller(apk: File) {
        val activity = liveActivity()
        if (activity != null) {
            try {
                val uri = FileProvider.getUriForFile(
                    application,
                    "${application.packageName}.update.fileprovider",
                    apk,
                )
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(INSTALLER_LAUNCH_FLAGS)
                    putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                    putExtra(Intent.EXTRA_INSTALLER_PACKAGE_NAME, application.packageName)
                }
                activity.startActivity(intent)
                installPackageCallback.resolve(STATUS_HANDED_OFF)
                return
            } catch (error: Exception) {
                GlobalState.log(
                    "FileProvider APK launch failed, falling back to PackageInstaller: $error",
                )
            }
        }
        scope().launch(Dispatchers.IO) {
            try {
                commitInstallSession(apk)
            } catch (error: Exception) {
                GlobalState.log("Package install failed: $error")
                installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
            }
        }
    }

    private fun abandonStaleSessions(installer: PackageInstaller) {
        runCatching {
            for (session in installer.mySessions) {
                if (!session.isActive && session.sessionId != activeInstallSessionId) {
                    runCatching { installer.abandonSession(session.sessionId) }
                }
            }
        }
    }

    private fun commitInstallSession(apk: File) {
        val installer = application.packageManager.packageInstaller
        abandonStaleSessions(installer)
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        ).apply {
            setAppPackageName(application.packageName)
            setSize(apk.length())
        }
        val sessionId = installer.createSession(params)
        activeInstallSessionId = sessionId
        try {
            installer.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite(apk.name, 0, apk.length()).use { output ->
                        input.copyTo(output, 1 shl 16)
                        session.fsync(output)
                    }
                }
                session.commit(installStatusIntent(sessionId).intentSender)
            }
        } catch (error: Exception) {
            if (activeInstallSessionId == sessionId) {
                activeInstallSessionId = null
            }
            runCatching { installer.abandonSession(sessionId) }
            throw error
        }
    }

    private fun installStatusIntent(sessionId: Int): PendingIntent {
        val intent = Intent(INSTALL_STATUS_ACTION).setPackage(application.packageName)
        val mutable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_MUTABLE
        } else {
            0
        }
        return PendingIntent.getBroadcast(
            application,
            sessionId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or mutable,
        )
    }

    private fun confirmInstall(intent: Intent) = onMainThread {
        val confirmation = IntentCompat.getParcelableExtra(
            intent,
            Intent.EXTRA_INTENT,
            Intent::class.java,
        )
        if (confirmation == null) {
            activeInstallSessionId = null
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        confirmation.flags = confirmation.flags and URI_GRANT_FLAGS.inv()
        try {
            val activity = liveActivity()
            if (activity != null) {
                activity.startActivity(confirmation)
            } else {
                application.startActivity(
                    confirmation.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            }
        } catch (error: Exception) {
            GlobalState.log("Package install confirmation launch failed: $error")
            activeInstallSessionId = null
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
        }
    }

    internal companion object {
        const val STATUS_HANDED_OFF = 100
        const val INSTALL_STATUS_ACTION = "${Components.PACKAGE_NAME}.action.INSTALL_STATUS"
        const val INSTALL_PACKAGES_PERMISSION_REQUEST_CODE = 1007
        const val INSTALL_APK_REQUEST_CODE = 1008
        const val INSTALLER_LAUNCH_FLAGS =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK
        const val URI_GRANT_FLAGS =
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                Intent.FLAG_GRANT_PREFIX_URI_PERMISSION

        fun isValidApkFile(file: File): Boolean {
            if (!file.exists() || !file.isFile || file.length() < 4L) {
                return false
            }
            return runCatching {
                val header = ByteArray(4)
                val read = file.inputStream().use { it.read(header) }
                read == 4 &&
                    header[0] == 0x50.toByte() &&
                    header[1] == 0x4B.toByte() &&
                    header[2] == 0x03.toByte() &&
                    header[3] == 0x04.toByte()
            }.getOrDefault(false)
        }

        fun mapActivityResultToInstallStatus(resultCode: Int): Int = when (resultCode) {
            Activity.RESULT_OK -> PackageInstaller.STATUS_SUCCESS
            Activity.RESULT_CANCELED -> PackageInstaller.STATUS_FAILURE_ABORTED
            else -> PackageInstaller.STATUS_FAILURE
        }
    }
}
