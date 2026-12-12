package com.follow.clash.plugins

import android.app.Activity
import android.app.PendingIntent
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.IntentCompat
import androidx.core.net.toUri
import com.follow.clash.UpdateInstallStatusReceiver
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.PendingCallback
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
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

    @Volatile
    private var activeApk: File? = null

    @Volatile
    private var awaitingConfirmation = false

    @Volatile
    private var confirmationLaunchedAtMs = 0L

    private var pendingInstallApk: File? = null

    fun register(context: Context) {
        activeInstaller = this
    }

    fun unregister(context: Context) {
        if (activeInstaller === this) {
            activeInstaller = null
        }
        pendingInstallApk = null
        activeApk = null
        awaitingConfirmation = false
        confirmationLaunchedAtMs = 0L
        activeInstallSessionId?.let { id ->
            activeInstallSessionId = null
            runCatching { application.packageManager.packageInstaller.abandonSession(id) }
        }
        installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
    }

    private fun handleInstallStatus(intent: Intent) {
        val sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
        if (sessionId == -1 || sessionId != activeInstallSessionId) {
            return
        }
        val status = intent.getIntExtra(
            PackageInstaller.EXTRA_STATUS,
            PackageInstaller.STATUS_FAILURE,
        )
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            confirmInstall(sessionId, intent)
            return
        }
        activeInstallSessionId = null
        awaitingConfirmation = false
        confirmationLaunchedAtMs = 0L
        activeApk = null
        if (status != PackageInstaller.STATUS_SUCCESS) {
            val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
            GlobalState.log("Package install ended with $status: $message")
        }
        installPackageCallback.resolve(status)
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
        awaitingConfirmation = false
        confirmationLaunchedAtMs = 0L
        activeApk = null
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

    private fun onActivityResumed() {
        if (!awaitingConfirmation) {
            return
        }
        val sid = activeInstallSessionId ?: return
        val launchedAt = confirmationLaunchedAtMs
        if (SystemClock.elapsedRealtime() - launchedAt < 300L) {
            return
        }
        scope().launch(Dispatchers.IO) {
            delay(1500L)
            if (activeInstallSessionId != sid || !awaitingConfirmation) {
                return@launch
            }
            val info = runCatching {
                application.packageManager.packageInstaller.getSessionInfo(sid)
            }.getOrNull()
            if (isConfirmationAbandoned(
                    sessionExists = info != null,
                    isActive = info?.isActive == true,
                    progress = info?.progress ?: 0f,
                )
            ) {
                awaitingConfirmation = false
                confirmationLaunchedAtMs = 0L
                activeApk = null
                if (activeInstallSessionId == sid) {
                    activeInstallSessionId = null
                }
                runCatching { application.packageManager.packageInstaller.abandonSession(sid) }
                installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
            }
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
        activeApk = apk
        awaitingConfirmation = false
        confirmationLaunchedAtMs = 0L
        scope().launch(Dispatchers.IO) {
            try {
                commitInstallSession(apk)
            } catch (error: Exception) {
                GlobalState.log("PackageInstaller session failed, falling back to FileProvider: $error")
                onMainThread {
                    if (activeApk == apk) {
                        launchViaFileProviderOrFail(apk)
                    }
                }
            }
        }
    }

    private fun launchViaFileProviderOrFail(apk: File) {
        activeApk = null
        if (!launchViaFileProvider(apk)) {
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
        }
    }

    private fun launchViaFileProvider(apk: File): Boolean {
        val activity = liveActivity() ?: return false
        try {
            val uri = FileProvider.getUriForFile(
                application,
                "${application.packageName}.update.fileprovider",
                apk,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                clipData = ClipData.newRawUri(null, uri)
                addFlags(INSTALLER_LAUNCH_FLAGS)
                putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                putExtra(Intent.EXTRA_INSTALLER_PACKAGE_NAME, application.packageName)
            }
            @Suppress("DEPRECATION")
            val handlers = application.packageManager.queryIntentActivities(
                intent,
                PackageManager.MATCH_DEFAULT_ONLY,
            )
            for (resolve in handlers) {
                val pkg = resolve.activityInfo?.packageName ?: continue
                runCatching {
                    application.grantUriPermission(
                        pkg,
                        uri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION,
                    )
                }
            }
            activity.startActivity(intent)
            activeApk = null
            installPackageCallback.resolve(STATUS_HANDED_OFF)
            return true
        } catch (error: Exception) {
            GlobalState.log("FileProvider APK launch failed: $error")
            return false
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
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                setInstallReason(PackageManager.INSTALL_REASON_USER)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_REQUIRED)
            }
        }
        val sessionId = installer.createSession(params)
        activeInstallSessionId = sessionId
        try {
            installer.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite("base.apk", 0, apk.length()).use { output ->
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
        val intent = buildInstallStatusIntent(application)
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

    private fun confirmInstall(sessionId: Int, intent: Intent) = onMainThread {
        if (activeInstallSessionId != sessionId) {
            return@onMainThread
        }
        val confirmation = IntentCompat.getParcelableExtra(
            intent,
            Intent.EXTRA_INTENT,
            Intent::class.java,
        )
        if (confirmation == null) {
            runCatching { application.packageManager.packageInstaller.abandonSession(sessionId) }
            activeInstallSessionId = null
            val apk = activeApk
            activeApk = null
            if (apk != null && launchViaFileProvider(apk)) {
                return@onMainThread
            }
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        confirmation.flags = confirmation.flags and URI_GRANT_FLAGS.inv()
        awaitingConfirmation = true
        confirmationLaunchedAtMs = SystemClock.elapsedRealtime()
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
            awaitingConfirmation = false
            confirmationLaunchedAtMs = 0L
            runCatching { application.packageManager.packageInstaller.abandonSession(sessionId) }
            activeInstallSessionId = null
            val apk = activeApk
            activeApk = null
            if (apk != null && liveActivity() != null && launchViaFileProvider(apk)) {
                return@onMainThread
            }
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
        }
    }

    internal companion object {
        @Volatile
        private var activeInstaller: AppPackageInstaller? = null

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

        fun dispatchInstallStatus(intent: Intent) {
            activeInstaller?.handleInstallStatus(intent)
        }

        fun notifyActivityResumed() {
            activeInstaller?.onActivityResumed()
        }

        internal fun buildInstallStatusIntent(context: Context): Intent =
            Intent(context, UpdateInstallStatusReceiver::class.java).apply {
                action = INSTALL_STATUS_ACTION
            }

        internal fun isConfirmationAbandoned(
            sessionExists: Boolean,
            isActive: Boolean,
            progress: Float,
        ): Boolean = !sessionExists || (!isActive && progress <= 0f)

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
