package com.follow.clash.plugins

import android.app.Activity
import android.app.PendingIntent
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.IntentCompat
import androidx.core.net.toUri
import com.follow.clash.UpdateInstallStatusReceiver
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.PendingCallback
import com.follow.clash.common.ServiceRuntimeHooks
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

    private val mainHandler = Handler(Looper.getMainLooper())

    private val sessionLock = Any()

    private var registered = false

    private var installGeneration = 0L

    @Volatile
    private var activeInstallSessionId: Int? = null

    @Volatile
    private var activeSessionCommitted = false

    @Volatile
    private var activeApk: File? = null

    @Volatile
    private var awaitingConfirmation = false

    @Volatile
    private var confirmationLaunchedAtMs = 0L

    @Volatile
    private var pendingConfirmationSessionId: Int? = null

    @Volatile
    private var pendingConfirmationIntent: Intent? = null

    private var pendingInstallApk: File? = null

    private val sessionCallback = object : PackageInstaller.SessionCallback() {
        override fun onCreated(sessionId: Int) {}

        override fun onBadgingChanged(sessionId: Int) {}

        override fun onActiveChanged(sessionId: Int, active: Boolean) {}

        override fun onProgressChanged(sessionId: Int, progress: Float) {}

        override fun onFinished(sessionId: Int, success: Boolean) {
            if (sessionId != activeInstallSessionId) {
                return
            }
            scope().launch(Dispatchers.IO) {
                delay(400L)
                onMainThread {
                    if (activeInstallSessionId == sessionId) {
                        clearActiveSessionState()
                        installPackageCallback.resolve(
                            if (success) {
                                PackageInstaller.STATUS_SUCCESS
                            } else {
                                PackageInstaller.STATUS_FAILURE_ABORTED
                            },
                        )
                    }
                }
            }
        }
    }

    fun register(context: Context) {
        synchronized(sessionLock) {
            registered = true
        }
        activeInstaller = this
        runCatching {
            application.packageManager.packageInstaller.registerSessionCallback(
                sessionCallback,
                mainHandler,
            )
        }
    }

    fun unregister(context: Context) {
        if (activeInstaller === this) {
            activeInstaller = null
        }
        runCatching {
            application.packageManager.packageInstaller.unregisterSessionCallback(sessionCallback)
        }
        pendingInstallApk = null
        val sid: Int?
        val shouldAbandon: Boolean
        synchronized(sessionLock) {
            registered = false
            installGeneration++
            sid = activeInstallSessionId
            shouldAbandon = shouldAbandonSessionOnUnregister(
                sessionId = sid,
                committed = activeSessionCommitted,
                awaitingConfirmation = awaitingConfirmation,
            )
            clearActiveSessionStateLocked()
        }
        if (shouldAbandon && sid != null) {
            runCatching { application.packageManager.packageInstaller.abandonSession(sid) }
        }
        resolveCallback(PackageInstaller.STATUS_FAILURE_ABORTED)
    }

    private fun resolveCallback(status: Int) = onMainThread {
        installPackageCallback.resolve(status)
    }

    private fun clearActiveSessionState() {
        synchronized(sessionLock) {
            clearActiveSessionStateLocked()
        }
    }

    private fun clearActiveSessionStateLocked() {
        activeInstallSessionId = null
        activeSessionCommitted = false
        activeApk = null
        awaitingConfirmation = false
        confirmationLaunchedAtMs = 0L
        pendingConfirmationSessionId = null
        pendingConfirmationIntent = null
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
        clearActiveSessionState()
        if (status != PackageInstaller.STATUS_SUCCESS) {
            val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
            GlobalState.log("Package install ended with $status: $message")
        }
        resolveCallback(status)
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
        val previousSid: Int?
        synchronized(sessionLock) {
            installGeneration++
            previousSid = activeInstallSessionId
            clearActiveSessionStateLocked()
        }
        if (previousSid != null) {
            runCatching { application.packageManager.packageInstaller.abandonSession(previousSid) }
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
                    resolveCallback(PackageInstaller.STATUS_FAILURE_ABORTED)
                }
                true
            }

            INSTALL_APK_REQUEST_CODE -> {
                resolveCallback(mapActivityResultToInstallStatus(resultCode))
                true
            }

            else -> false
        }
    }

    private fun launchPendingConfirmationIfReady(): Boolean {
        val pendingIntent = pendingConfirmationIntent ?: return false
        val sid = pendingConfirmationSessionId
        val activity = liveActivity()
        if (sid == null || sid != activeInstallSessionId ||
            !canLaunchConfirmationImmediately(
                hasLiveActivity = activity != null,
                isUiVisible = ServiceRuntimeHooks.isFlutterUiVisible(),
            )
        ) {
            return false
        }
        pendingConfirmationIntent = null
        pendingConfirmationSessionId = null
        launchConfirmationOnActivity(activity!!, sid, pendingIntent)
        return true
    }

    private fun onActivityResumed() {
        if (launchPendingConfirmationIfReady()) {
            return
        }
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
            resolveAbandonedOnResume(
                sessionExists = info != null,
                onMainThread = onMainThread,
                isStillMatching = { activeInstallSessionId == sid && awaitingConfirmation },
                onClearState = ::clearActiveSessionState,
                onResolve = { installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED) },
            )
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
        val generation = synchronized(sessionLock) {
            if (!registered) {
                null
            } else {
                val nextGen = ++installGeneration
                activeApk = apk
                awaitingConfirmation = false
                confirmationLaunchedAtMs = 0L
                pendingConfirmationSessionId = null
                pendingConfirmationIntent = null
                nextGen
            }
        } ?: run {
            resolveCallback(PackageInstaller.STATUS_FAILURE_ABORTED)
            return
        }
        scope().launch(Dispatchers.IO) {
            try {
                commitInstallSession(apk, generation)
            } catch (error: Exception) {
                GlobalState.log("PackageInstaller session failed, falling back to FileProvider: $error")
                onMainThread {
                    val stillCurrent = synchronized(sessionLock) {
                        shouldAdoptInstallSession(generation, installGeneration, registered) && activeApk == apk
                    }
                    if (stillCurrent) {
                        launchViaFileProviderOrFail(apk)
                    }
                }
            }
        }
    }

    private fun launchViaFileProviderOrFail(apk: File) {
        activeApk = null
        if (!launchViaFileProvider(apk)) {
            resolveCallback(PackageInstaller.STATUS_FAILURE)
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
            resolveCallback(STATUS_HANDED_OFF)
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

    private fun commitInstallSession(apk: File, generation: Long) {
        val canStart = synchronized(sessionLock) {
            shouldAdoptInstallSession(generation, installGeneration, registered)
        }
        if (!canStart) return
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
        val adopted = synchronized(sessionLock) {
            if (shouldAdoptInstallSession(generation, installGeneration, registered)) {
                activeInstallSessionId = sessionId
                activeSessionCommitted = false
                true
            } else {
                false
            }
        }
        if (!adopted) {
            runCatching { installer.abandonSession(sessionId) }
            return
        }
        try {
            installer.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite("base.apk", 0, apk.length()).use { output ->
                        input.copyTo(output, 1 shl 16)
                        session.fsync(output)
                    }
                }
                val stillCurrent = synchronized(sessionLock) {
                    shouldAdoptInstallSession(generation, installGeneration, registered) &&
                        activeInstallSessionId == sessionId
                }
                if (!stillCurrent) {
                    runCatching { installer.abandonSession(sessionId) }
                    return
                }
                session.commit(installStatusIntent(sessionId).intentSender)
                val committedOwned = synchronized(sessionLock) {
                    if (shouldAdoptInstallSession(generation, installGeneration, registered) &&
                        activeInstallSessionId == sessionId
                    ) {
                        activeSessionCommitted = true
                        true
                    } else {
                        false
                    }
                }
                if (!committedOwned) {
                    runCatching { installer.abandonSession(sessionId) }
                }
            }
        } catch (error: Exception) {
            val stillCurrent = synchronized(sessionLock) {
                if (activeInstallSessionId == sessionId) {
                    activeInstallSessionId = null
                    activeSessionCommitted = false
                }
                shouldAdoptInstallSession(generation, installGeneration, registered)
            }
            runCatching { installer.abandonSession(sessionId) }
            if (stillCurrent) throw error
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
            val apk = activeApk
            clearActiveSessionState()
            runCatching { application.packageManager.packageInstaller.abandonSession(sessionId) }
            if (apk != null && launchViaFileProvider(apk)) {
                return@onMainThread
            }
            resolveCallback(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        confirmation.flags = confirmation.flags and URI_GRANT_FLAGS.inv()
        val activity = liveActivity()
        if (canLaunchConfirmationImmediately(
                hasLiveActivity = activity != null,
                isUiVisible = ServiceRuntimeHooks.isFlutterUiVisible(),
            )
        ) {
            launchConfirmationOnActivity(activity!!, sessionId, confirmation)
        } else {
            pendingConfirmationSessionId = sessionId
            pendingConfirmationIntent = confirmation
        }
    }

    private fun launchConfirmationOnActivity(
        activity: Activity,
        sessionId: Int,
        confirmation: Intent,
    ) {
        awaitingConfirmation = true
        confirmationLaunchedAtMs = SystemClock.elapsedRealtime()
        try {
            activity.startActivity(confirmation)
        } catch (error: Exception) {
            GlobalState.log("Package install confirmation launch failed: $error")
            val apk = activeApk
            clearActiveSessionState()
            runCatching { application.packageManager.packageInstaller.abandonSession(sessionId) }
            if (apk != null && launchViaFileProvider(apk)) {
                return
            }
            resolveCallback(PackageInstaller.STATUS_FAILURE_ABORTED)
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

        internal fun shouldAdoptInstallSession(
            expectedGeneration: Long,
            currentGeneration: Long,
            isRegistered: Boolean,
        ): Boolean = isRegistered && expectedGeneration == currentGeneration

        internal fun shouldAbandonSessionOnUnregister(
            sessionId: Int?,
            committed: Boolean,
            awaitingConfirmation: Boolean,
        ): Boolean = sessionId != null && !committed && !awaitingConfirmation

        internal fun shouldResolveAsAbandonedOnResume(sessionExists: Boolean): Boolean =
            !sessionExists

        internal fun resolveAbandonedOnResume(
            sessionExists: Boolean,
            onMainThread: (() -> Unit) -> Unit,
            isStillMatching: () -> Boolean,
            onClearState: () -> Unit,
            onResolve: () -> Unit,
        ) {
            if (!shouldResolveAsAbandonedOnResume(sessionExists)) {
                return
            }
            onMainThread {
                if (isStillMatching()) {
                    onClearState()
                    onResolve()
                }
            }
        }

        internal fun canLaunchConfirmationImmediately(
            hasLiveActivity: Boolean,
            isUiVisible: Boolean,
        ): Boolean = hasLiveActivity && isUiVisible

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
