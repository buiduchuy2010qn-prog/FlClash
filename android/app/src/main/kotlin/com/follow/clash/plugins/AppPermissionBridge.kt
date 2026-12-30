package com.follow.clash.plugins

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.follow.clash.VpnConsentRequest
import com.follow.clash.common.PendingCallback
import com.follow.clash.packages.PackageResolver

internal class AppPermissionBridge(
    private val application: Context,
    private val packageResolver: () -> PackageResolver,
    private val currentActivity: () -> Activity?,
    private val onMainThread: (() -> Unit) -> Unit,
) {
    private val vpnConsent = VpnConsent(onMainThread, ::showVpnConsent)

    private val requestNotificationCallback = PendingCallback<Boolean>()

    private val requestInstalledAppsCallback = PendingCallback<Boolean>()

    private val requestLocalNetworkCallback = PendingCallback<Boolean>()

    private var isRequestingNotificationPermission = false

    private var notificationRequestUserInitiated = false

    private var isRequestingLocalNetworkPermission = false

    private var skipNotificationPermissionRequest = false

    private var skipLocalNetworkPermissionRequest = false

    fun requestNotificationPermission(
        userInitiated: Boolean = false,
        callback: (Boolean) -> Unit,
    ) = onMainThread {
        requestNotificationCallback.replace(callback, supersededValue = false)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            resolveNotification(true)
            return@onMainThread
        }
        val permission = ContextCompat.checkSelfPermission(
            application,
            Manifest.permission.POST_NOTIFICATIONS,
        )
        if (permission == PackageManager.PERMISSION_GRANTED) {
            resolveNotification(true)
            return@onMainThread
        }
        if (!userInitiated && skipNotificationPermissionRequest) {
            resolveNotification(true)
            return@onMainThread
        }
        if (isRequestingNotificationPermission) {
            notificationRequestUserInitiated = userInitiated
            return@onMainThread
        }
        val activity = currentActivity()
        if (activity == null) {
            resolveNotification(!userInitiated)
            return@onMainThread
        }
        val shouldRequest = shouldRequestNotificationPermission(
            userInitiated = userInitiated,
            skipPreviouslyRequested = skipNotificationPermissionRequest,
            shouldShowRationale = if (userInitiated) {
                ActivityCompat.shouldShowRequestPermissionRationale(
                    activity,
                    Manifest.permission.POST_NOTIFICATIONS,
                )
            } else {
                false
            },
        )
        if (!shouldRequest) {
            resolveNotification(resolveNotificationPermissionOutcome(userInitiated, granted = false))
            return@onMainThread
        }
        isRequestingNotificationPermission = true
        notificationRequestUserInitiated = userInitiated
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST_CODE,
        )
    }

    fun requestLocalNetworkPermission(
        userInitiated: Boolean = false,
        callback: (Boolean) -> Unit,
    ) = onMainThread {
        requestLocalNetworkCallback.replace(callback, supersededValue = false)
        if (hasLocalNetworkPermission()) {
            resolveLocalNetwork(true)
            return@onMainThread
        }
        if (!userInitiated && skipLocalNetworkPermissionRequest) {
            resolveLocalNetwork(false)
            return@onMainThread
        }
        if (isRequestingLocalNetworkPermission) {
            return@onMainThread
        }
        val activity = currentActivity()
        if (activity == null) {
            resolveLocalNetwork(false)
            return@onMainThread
        }
        val shouldRequest = shouldRequestLocalNetworkPermission(
            userInitiated = userInitiated,
            skipPreviouslyRequested = skipLocalNetworkPermissionRequest,
            shouldShowRationale = if (userInitiated) {
                ActivityCompat.shouldShowRequestPermissionRationale(
                    activity,
                    Manifest.permission.ACCESS_LOCAL_NETWORK,
                )
            } else {
                false
            },
        )
        if (!shouldRequest) {
            resolveLocalNetwork(false)
            return@onMainThread
        }
        isRequestingLocalNetworkPermission = true
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.ACCESS_LOCAL_NETWORK),
            LOCAL_NETWORK_PERMISSION_REQUEST_CODE,
        )
    }

    fun requestInstalledAppsPermission(callback: (Boolean) -> Unit) = onMainThread {
        requestInstalledAppsCallback.replace(callback, supersededValue = false)
        val activity = currentActivity()
        if (packageResolver().hasInstalledAppsPermission()) {
            resolveInstalledApps(true)
            return@onMainThread
        }
        if (activity == null) {
            resolveInstalledApps(false)
            return@onMainThread
        }
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(PackageResolver.GET_INSTALLED_APPS),
            INSTALLED_APPS_PERMISSION_REQUEST_CODE,
        )
    }

    fun prepareVpn(request: VpnConsentRequest) = onMainThread {
        vpnConsent.request(request)
    }

    private fun showVpnConsent(requestCode: Int): VpnPreparation {
        val intent = VpnService.prepare(application) ?: return VpnPreparation.Granted
        val activity = currentActivity() ?: return VpnPreparation.Unavailable
        @Suppress("DEPRECATION")
        activity.startActivityForResult(intent, requestCode)
        return VpnPreparation.Shown { activity.finishActivity(requestCode) }
    }

    fun cancelAll() {
        vpnConsent.close()
        resolveNotification(false)
        resolveLocalNetwork(false)
        resolveInstalledApps(false)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean =
        vpnConsent.onResult(requestCode, resultCode == Activity.RESULT_OK)

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ): Boolean = when (requestCode) {
        NOTIFICATION_PERMISSION_REQUEST_CODE -> {
            skipNotificationPermissionRequest = true
            val outcome = resolveNotificationPermissionOutcome(
                userInitiated = notificationRequestUserInitiated,
                granted = isPermissionGranted(grantResults),
            )
            resolveNotification(outcome)
            true
        }

        INSTALLED_APPS_PERMISSION_REQUEST_CODE -> {
            resolveInstalledApps(isPermissionGranted(grantResults))
            true
        }

        LOCAL_NETWORK_PERMISSION_REQUEST_CODE -> {
            skipLocalNetworkPermissionRequest = true
            resolveLocalNetwork(isPermissionGranted(grantResults))
            true
        }

        else -> false
    }

    fun hasLocalNetworkPermission(): Boolean = Build.VERSION.SDK_INT < Build.VERSION_CODES.CINNAMON_BUN ||
        ContextCompat.checkSelfPermission(
            application,
            Manifest.permission.ACCESS_LOCAL_NETWORK,
        ) == PackageManager.PERMISSION_GRANTED

    private fun resolveNotification(result: Boolean) {
        isRequestingNotificationPermission = false
        notificationRequestUserInitiated = false
        requestNotificationCallback.resolve(result)
    }

    private fun resolveLocalNetwork(granted: Boolean) {
        isRequestingLocalNetworkPermission = false
        requestLocalNetworkCallback.resolve(granted)
    }

    private fun resolveInstalledApps(granted: Boolean) {
        if (granted) {
            packageResolver().invalidate()
        }
        requestInstalledAppsCallback.resolve(granted)
    }

    internal companion object {
        const val NOTIFICATION_PERMISSION_REQUEST_CODE = 1002
        const val INSTALLED_APPS_PERMISSION_REQUEST_CODE = 1003
        const val LOCAL_NETWORK_PERMISSION_REQUEST_CODE = 1004

        fun isPermissionGranted(grantResults: IntArray): Boolean =
            grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED

        fun shouldRequestNotificationPermission(
            userInitiated: Boolean,
            skipPreviouslyRequested: Boolean,
            shouldShowRationale: Boolean,
        ): Boolean = shouldRequestLocalNetworkPermission(
            userInitiated = userInitiated,
            skipPreviouslyRequested = skipPreviouslyRequested,
            shouldShowRationale = shouldShowRationale,
        )

        fun resolveNotificationPermissionOutcome(
            userInitiated: Boolean,
            granted: Boolean,
        ): Boolean = if (userInitiated) granted else true

        fun shouldRequestLocalNetworkPermission(
            userInitiated: Boolean,
            skipPreviouslyRequested: Boolean,
            shouldShowRationale: Boolean,
        ): Boolean = if (userInitiated) {
            !skipPreviouslyRequested || shouldShowRationale
        } else {
            !skipPreviouslyRequested
        }
    }
}
