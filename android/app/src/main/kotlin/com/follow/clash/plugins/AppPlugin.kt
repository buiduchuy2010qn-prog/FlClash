package com.follow.clash.plugins

import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.app.DownloadManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.security.KeyChain
import android.view.WindowManager
import androidx.annotation.RequiresApi
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.ContextCompat.getSystemService
import androidx.core.content.FileProvider
import androidx.core.content.IntentCompat
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import androidx.core.net.toUri
import androidx.core.view.OnApplyWindowInsetsListener
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.follow.clash.AutoVpnController
import com.follow.clash.BankGuardService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import com.follow.clash.R
import com.follow.clash.RootHotspotManager
import com.follow.clash.ServiceController
import com.follow.clash.SystemCaStore
import com.follow.clash.UpdateStorageCleaner
import com.follow.clash.adbpair.AdbPairClient
import com.follow.clash.adbpair.AdbPairingService
import com.follow.clash.carrier.CarrierPlanProbe
import com.follow.clash.tether.AdbTetherLauncher
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.PendingCallback
import com.follow.clash.common.QuickAction
import com.follow.clash.common.postAlertNotification
import com.follow.clash.common.quickIntent
import com.follow.clash.common.registerReceiverCompat
import com.follow.clash.common.saveAppLocale
import com.follow.clash.common.shortcutId
import com.follow.clash.getPackageIconPath
import com.follow.clash.packages.PackageResolver
import com.follow.clash.showToast
import com.follow.clash.tether.ShizukuTetherManager
import com.follow.clash.widget.VpnWidgetController
import com.follow.clash.widget.VpnWidgetSnapshot
import com.google.gson.Gson
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.util.concurrent.atomic.AtomicInteger
import java.io.IOException
import java.net.Inet4Address
import java.net.NetworkInterface
import kotlin.coroutines.resume

class AppPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {

    private var activity: Activity? = null

    private var activityBinding: ActivityPluginBinding? = null

    private val activityResultListener =
        PluginRegistry.ActivityResultListener(::onActivityResult)

    private val permissionsResultListener =
        PluginRegistry.RequestPermissionsResultListener(::onRequestPermissionsResultListener)

    private lateinit var channel: MethodChannel

    private var networkWatcher: DefaultNetworkWatcher? = null

    private lateinit var flutterAssets: FlutterPlugin.FlutterAssets

    private lateinit var scope: CoroutineScope

    private val vpnPrepareCallback = PendingCallback<Boolean>()

    private val requestNotificationCallback = PendingCallback<Boolean>()

    private val requestInstalledAppsCallback = PendingCallback<Boolean>()

    private val requestLocalNetworkCallback = PendingCallback<Boolean>()

    private val installPackageCallback = PendingCallback<Int>()

    private var pendingInstallApk: File? = null

    private var isRequestingNotificationPermission = false

    private var isRequestingLocalNetworkPermission = false

    private var skipLocalNetworkPermissionRequest = false

    private val gson = Gson()

    private val packageResolver by lazy {
        PackageResolver(
            GlobalState.application.packageManager,
            GlobalState.application.packageName,
        )
    }

    private var packageChangeContext: Context? = null

    private val packageChangeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent == null || intent.data?.schemeSpecificPart == GlobalState.application.packageName) {
                return
            }
            val addedByUpdate = intent.action == Intent.ACTION_PACKAGE_ADDED &&
                intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)
            if (addedByUpdate) {
                return
            }
            packageResolver.invalidate()
            channel.invokeMethod("packagesChanged", null)
        }
    }

    private val installStatusReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent == null) {
                return
            }
            val expectedSession = activeInstallSessionId
            val sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
            if (expectedSession < 0 || sessionId != expectedSession) {
                GlobalState.log("Ignoring unexpected install status broadcast for session=$sessionId (expected=$expectedSession)")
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
            activeInstallSessionId = -1
            if (status != PackageInstaller.STATUS_SUCCESS) {
                val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                GlobalState.log("Package install ended with $status: $message")
            }
            installPackageCallback.resolve(status)
        }
    }

    private val switchFastestReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == "${GlobalState.application.packageName}.action.SWITCH_FASTEST") {
                onMainThread { channel.invokeMethod("switchFastestProxy", null) }
            }
        }
    }

    private var skipNotificationPermissionRequest = false

    @Volatile
    private var activeInstallSessionId: Int = -1

    @Suppress("DEPRECATION")
    private val isTelevision by lazy {
        val packageManager = GlobalState.application.packageManager
        packageManager.hasSystemFeature(PackageManager.FEATURE_TELEVISION) ||
            packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
    }

    private var floatingIme = false

    private var secureScreenEnabled = false

    // A TV keyboard floats over the app and reports a zero-height IME inset.
    private val imeInsetsListener = OnApplyWindowInsetsListener { view, insets ->
        val ime = WindowInsetsCompat.Type.ime()
        reportFloatingIme(insets.isVisible(ime) && insets.getInsets(ime).bottom == 0)
        ViewCompat.onApplyWindowInsets(view, insets)
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    /**
     * The permission and consent hops below touch the Activity — starting an
     * activity for result, raising a permission prompt — and read the state that
     * tracks whether one is already up. Their callers are coroutines on
     * [Dispatchers.Default], while the answers come back on the main thread
     * through the ActivityAware listeners, so main is the one thread both ends
     * can agree on. A plain main-looper post rather than the plugin scope: the
     * scope is cancelled when the engine detaches, and a request dropped there
     * would leave its caller waiting for a callback that can no longer run.
     */
    private fun onMainThread(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            mainHandler.post(block)
        }
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "watchNetwork" -> {
                if (call.arguments == true) {
                    networkWatcher?.start()
                } else {
                    networkWatcher?.stop()
                }
                result.success(true)
            }

            "getDeviceInfo" -> {
                result.success(
                    mapOf(
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "isTelevision" to isTelevision,
                    )
                )
            }

            "moveTaskToBack" -> {
                activity?.moveTaskToBack(true)
                result.success(true)
            }

            "updateExcludeFromRecents" -> {
                val value = call.argument<Boolean>("value")
                updateExcludeFromRecents(value)
                result.success(true)
            }

            "initShortcuts" -> {
                val labels = shortcutLabels(call.arguments)
                if (labels == null) {
                    result.error(
                        "INVALID_ARGUMENT",
                        "Shortcut labels must map every quick action to a string",
                        null,
                    )
                } else {
                    reply(result) {
                        initShortcuts(labels)
                        true
                    }
                }
            }

            "getPackages" -> reply(result) {
                gson.toJson(packageResolver.installedPackages)
            }

            "getChinaPackageNames" -> reply(result) {
                gson.toJson(packageResolver.getChinaPackageNames())
            }

            "isInstalledAppsPermissionGranted" -> reply(result) {
                packageResolver.hasInstalledAppsPermission()
            }

            "requestInstalledAppsPermission" -> {
                requestInstalledAppsPermission { granted -> result.success(granted) }
            }

            "requestLocalNetworkPermission" -> {
                requestLocalNetworkPermission { granted -> result.success(granted) }
            }

            "getPackageIcon" -> {
                handleGetPackageIcon(call, result)
            }

            "tip" -> {
                val message = call.argument<String>("message")
                GlobalState.application.showToast(message)
                result.success(true)
            }

            "openAppSettings" -> {
                result.success(openAppSettings())
            }

            "openVpnSettings" -> {
                onMainThread { result.success(openVpnSettings()) }
            }

            "setSecureScreen" -> {
                val enabled = call.argument<Boolean>("enabled") == true
                onMainThread {
                    secureScreenEnabled = enabled
                    applySecureScreen()
                    result.success(true)
                }
            }

            "getLastExitInfo" -> reply(result) {
                GlobalState.lastExitInfo()
            }

            "locateCaCertificate" -> reply(result) {
                SystemCaStore.locate(requireNotNull(call.argument<ByteArray>("der")))
            }

            "installCaCertificateWithRoot" -> reply(result) {
                SystemCaStore.install(
                    GlobalState.application,
                    requireNotNull(call.argument<ByteArray>("der")),
                )
            }

            "hasRootAccess" -> reply(result) {
                SystemCaStore.hasRootAccess(GlobalState.application)
            }

            "removeCaCertificateWithRoot" -> reply(result) {
                SystemCaStore.remove(
                    GlobalState.application,
                    requireNotNull(call.argument<ByteArray>("der")),
                )
            }

            "installCaCertificate" -> reply(result) {
                installCaCertificate(
                    requireNotNull(call.argument<ByteArray>("der")),
                    requireNotNull(call.argument<String>("name")),
                    requireNotNull(call.argument<String>("fileName")),
                )
            }

            "openCertificateSettings" -> {
                val userCredentials = call.argument<Boolean>("userCredentials") == true
                onMainThread { result.success(openCertificateSettings(userCredentials)) }
            }

            "extractAsset" -> reply(result) {
                extractAsset(
                    requireNotNull(call.argument<String>("asset")),
                    requireNotNull(call.argument<String>("path")),
                )
                true
            }

            "enqueueDownload" -> reply(result) {
                enqueueDownload(
                    requireNotNull(call.argument<String>("url")),
                    File(requireNotNull(call.argument<String>("path"))),
                    call.argument<String>("title"),
                    call.argument<String>("userAgent"),
                )
            }

            "queryDownload" -> reply(result) {
                queryDownload(requireNotNull(call.argument<Number>("id")).toLong())
            }

            "clearDownloads" -> reply(result) {
                UpdateStorageCleaner.clean(GlobalState.application)
            }

            "consumeCleanedUpdateBytes" -> reply(result) {
                UpdateStorageCleaner.consumeCleanedBytes(GlobalState.application)
            }

            "installPackage" -> {
                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("INVALID_ARGUMENT", "installPackage needs a path", null)
                } else {
                    installPackage(File(path)) { status -> result.success(status) }
                }
            }

            "syncAutoVpnSettings" -> reply(result) {
                @Suppress("UNCHECKED_CAST")
                val trustedList = call.argument<List<Any?>>("trustedSsids")
                    ?.mapNotNull { it?.toString() }
                AutoVpnController.updateSettings(
                    GlobalState.application,
                    call.argument<Boolean>("onCellular") == true,
                    call.argument<Boolean>("offWifi") == true,
                    call.argument<Boolean>("startOnBoot") == true,
                    trustedWifiOnly = call.argument<Boolean>("trustedWifiOnly"),
                    onUntrustedWifi = call.argument<Boolean>("onUntrustedWifi"),
                    trustedSsids = trustedList,
                )
                true
            }

            "notifyManualVpnAction" -> {
                AutoVpnController.notifyManualAction()
                result.success(true)
            }

            "setRootHotspotShare" -> reply(result) {
                if (call.argument<Boolean>("enabled") == true) {
                    if (ShizukuTetherManager.isActive()) {
                        ShizukuTetherManager.stop(GlobalState.application)
                    }
                    RootHotspotManager.enable(GlobalState.application)
                } else {
                    RootHotspotManager.disable()
                    false
                }
            }

            "getRootHotspotStatus" -> {
                result.success(RootHotspotManager.isActive)
            }

            "showAlertNotification" -> {
                val id = call.argument<Number>("id")?.toInt() ?: 2100
                val title = call.argument<String>("title").orEmpty()
                val body = call.argument<String>("body").orEmpty()
                result.success(
                    if (title.isNotEmpty() || body.isNotEmpty()) {
                        GlobalState.application.postAlertNotification(id, title, body)
                    } else {
                        false
                    },
                )
            }

            "updateHomeWidget" -> reply(result) {
                VpnWidgetController.updateSnapshot(
                    GlobalState.application,
                    VpnWidgetSnapshot(
                        profileName = call.argument<String>("profileName").orEmpty(),
                        activeNode = call.argument<String>("activeNode").orEmpty(),
                        activeDelayMs = call.argument<Number>("activeDelayMs")?.toInt(),
                        onlineDevices = call.argument<Number>("onlineDevices")?.toInt(),
                        deviceLimit = call.argument<Number>("deviceLimit")?.toInt(),
                        expireEpochSec = call.argument<Number>("expireEpochSec")?.toLong(),
                        securityLevel = call.argument<String>("securityLevel") ?: "safe",
                        securityScore = call.argument<Number>("securityScore")?.toInt() ?: 100,
                        speedBoost = call.argument<Boolean>("speedBoost") == true,
                        expiryAlertsEnabled = call.argument<Boolean>("expiryAlertsEnabled") != false,
                    ),
                )
                true
            }

            "pinHomeWidget" -> {
                result.success(VpnWidgetController.pinWidget(GlobalState.application))
            }

            "canPinHomeWidget" -> {
                result.success(VpnWidgetController.canPinWidget(GlobalState.application))
            }

            "getShizukuTetherStatus" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.getStatus(GlobalState.application)
                }
            }

            "requestShizukuPermission" -> reply(result) {
                suspendCancellableCoroutine { cont ->
                    ShizukuTetherManager.requestPermission { granted ->
                        if (cont.isActive) cont.resume(granted)
                    }
                }
            }

            "openShizukuApp" -> {
                result.success(ShizukuTetherManager.openShizukuApp(GlobalState.application))
            }

            "startShizukuTether" -> reply(result) {
                val includeUsb = call.argument<Boolean>("includeUsb")
                    ?: ShizukuTetherManager.isIncludeUsb(GlobalState.application)
                ShizukuTetherManager.startWithAutoVpn(GlobalState.application, includeUsb)
            }

            "stopShizukuTether" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.stop(GlobalState.application)
                }
            }

            "setAdbTcpMode" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    AdbPairClient.setTcpMode(GlobalState.application, enabled)
                    call.argument<Number>("port")?.toInt()?.let { port ->
                        AdbPairClient.setTcpPort(GlobalState.application, port)
                    }
                    AdbTetherLauncher.resetWarmCooldown()
                    ShizukuTetherManager.getStatus(GlobalState.application)
                }
            }

            "syncAutoShareOnVpn" -> reply(result) {
                withContext(Dispatchers.IO) {
                    call.argument<Boolean>("autoShareOnVpn")?.let {
                        ShizukuTetherManager.setAutoShareOnVpn(GlobalState.application, it)
                    }
                    call.argument<Boolean>("includeUsb")?.let {
                        ShizukuTetherManager.setIncludeUsb(GlobalState.application, it)
                    }
                    ShizukuTetherManager.getStatus(GlobalState.application)
                }
            }

            "setTetherStrictKillSwitch" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    ShizukuTetherManager.setStrictKillSwitch(GlobalState.application, enabled)
                    ShizukuTetherManager.getStatus(GlobalState.application)
                }
            }

            "prepareHotspotForVpnRestart" -> {
                ShizukuTetherManager.prepareForVpnRestart()
                result.success(true)
            }

            "setHotspotClientLimit" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val mac = call.argument<String>("mac").orEmpty()
                    val timeLimitMinutes = call.argument<Number>("timeLimitMinutes")?.toInt() ?: 0
                    val dataLimitMb = call.argument<Number>("dataLimitMb")?.toInt() ?: 0
                    val nickname = call.argument<String>("nickname")
                    ShizukuTetherManager.setClientLimit(
                        GlobalState.application,
                        mac = mac,
                        timeLimitMinutes = timeLimitMinutes,
                        dataLimitMb = dataLimitMb,
                        nickname = nickname,
                    )
                }
            }

            "setHotspotClientBlocked" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val mac = call.argument<String>("mac").orEmpty()
                    val blocked = call.argument<Boolean>("blocked") ?: false
                    val resetTodayQuota = call.argument<Boolean>("resetTodayQuota") ?: false
                    ShizukuTetherManager.setClientBlocked(
                        GlobalState.application,
                        mac = mac,
                        blocked = blocked,
                        resetTodayQuota = resetTodayQuota,
                    )
                }
            }

            "clearHotspotClientHistory" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val dayKey = call.argument<String>("dayKey")
                    ShizukuTetherManager.clearClientHistory(GlobalState.application, dayKey)
                }
            }

            "setHotspotAutomationConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val cfg = com.follow.clash.tether.HotspotAutomationConfig(
                        notifyNewClient = call.argument<Boolean>("notifyNewClient") ?: true,
                        guestTimeLimitMinutes = call.argument<Number>("guestTimeLimitMinutes")?.toInt() ?: 0,
                        guestDataLimitMb = call.argument<Number>("guestDataLimitMb")?.toInt() ?: 0,
                        warnAt80Percent = call.argument<Boolean>("warnAt80Percent") ?: true,
                        batteryGuardPercent = call.argument<Number>("batteryGuardPercent")?.toInt() ?: 0,
                        sleepTimerEndMs = call.argument<Number>("sleepTimerEndMs")?.toLong() ?: 0L,
                        idleAutoStopMinutes = call.argument<Number>("idleAutoStopMinutes")?.toInt() ?: 0,
                    )
                    ShizukuTetherManager.setAutomationConfig(GlobalState.application, cfg)
                }
            }

            "getSoftApConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.getSoftApConfig(GlobalState.application)
                }
            }

            "updateSoftApConfig" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val ssid = call.argument<String>("ssid").orEmpty()
                    val passphrase = call.argument<String>("passphrase").orEmpty()
                    val hidden = call.argument<Boolean>("hidden") ?: false
                    ShizukuTetherManager.updateSoftApConfig(
                        GlobalState.application,
                        ssid = ssid,
                        passphrase = passphrase,
                        hidden = hidden,
                    )
                }
            }

            "runAdbDiagnostic" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.runAdbDiagnostic(GlobalState.application)
                }
            }

            "exportHotspotState" -> reply(result) {
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.exportHotspotState(GlobalState.application)
                }
            }

            "importHotspotState" -> reply(result) {
                withContext(Dispatchers.IO) {
                    val raw = call.argument<String>("raw").orEmpty()
                    ShizukuTetherManager.importHotspotState(GlobalState.application, raw)
                }
            }

            "startAdbPairNotification" -> reply(result) {
                val granted = if (AdbPairingService.hasNotificationPermission(GlobalState.application)) {
                    true
                } else {
                    suspendCancellableCoroutine { cont ->
                        requestNotificationPermission { ok ->
                            if (cont.isActive) cont.resume(ok)
                        }
                    }
                }
                val started = if (granted) AdbPairingService.start(GlobalState.application) else false
                val cachedPort = AdbPairClient.latestDiscoveredPairingPort.takeIf { it in 1..65535 }
                mapOf(
                    "shown" to started,
                    "host" to cachedPort?.let { AdbPairClient.latestDiscoveredPairingHost },
                    "port" to cachedPort,
                )
            }

            "stopAdbPairNotification" -> {
                AdbPairingService.stop(GlobalState.application)
                result.success(true)
            }

            "setAppLocale" -> {
                GlobalState.application.saveAppLocale(call.argument<String>("locale"))
                VpnWidgetController.refreshNow(GlobalState.application)
                result.success(true)
            }

            "pairAdbManual" -> reply(result) {
                val code = call.argument<String>("code").orEmpty()
                val host = call.argument<String>("host")?.takeIf { it.isNotBlank() }
                val port = call.argument<Number>("port")?.toInt()
                val pairResult = withContext(Dispatchers.IO) {
                    if (host != null && port != null && port in 1..65535) {
                        AdbPairClient.pair(GlobalState.application, host, port, code)
                    } else {
                        AdbPairClient.pairWithAutoDiscovery(GlobalState.application, code)
                    }
                }
                if (pairResult.ok) {
                    AdbTetherLauncher.resetWarmCooldown()
                    AdbTetherLauncher.ensureDaemonWarmAsync(GlobalState.application)
                }
                mapOf(
                    "ok" to pairResult.ok,
                    "message" to pairResult.message,
                    "host" to pairResult.host,
                    "port" to pairResult.port,
                )
            }

            "openWirelessDebuggingSettings" -> {
                result.success(AdbPairClient.openWirelessDebuggingSettings(GlobalState.application))
            }

            "openDeveloperOptions" -> {
                result.success(OemCompatHelper.openDeveloperOptions(GlobalState.application))
            }

            "openOemBackgroundSettings" -> {
                result.success(OemCompatHelper.openOemBackgroundSettings(GlobalState.application))
            }

            "getOemCompatStatus" -> reply(result) {
                OemCompatHelper.getDeviceCompatStatus(GlobalState.application)
            }

            "getDeveloperPrivacyStatus" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.getStatusMap(GlobalState.application)
                }
            }

            "setBankStealthMode" -> reply(result) {
                val hide = call.argument<Boolean>("hide") ?: true
                val mode = call.argument<String>("mode")
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setBankStealthMode(GlobalState.application, hide, mode)
                }
            }

            "setBankStealthModePreference" -> reply(result) {
                val mode = call.argument<String>("mode").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setStealthModePreference(GlobalState.application, mode)
                }
            }

            "setDeveloperPrivacyFlag" -> reply(result) {
                val flag = call.argument<String>("flag").orEmpty()
                val enabled = call.argument<Boolean>("enabled") ?: false
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setSingleFlag(GlobalState.application, flag, enabled)
                }
            }

            "grantDeveloperPrivacyPermission" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.grantPermission(GlobalState.application)
                }
            }

            "setBankAutoRestoreMinutes" -> reply(result) {
                val minutes = call.argument<Int>("minutes") ?: 0
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setAutoRestoreMinutes(GlobalState.application, minutes)
                }
            }

            "launchBankAppWithStealth" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val label = call.argument<String>("label").orEmpty()
                DeveloperPrivacyManager.launchBankAppWithStealth(
                    GlobalState.application,
                    packageName,
                    label,
                )
            }

            "pinSafeBankShortcut" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val label = call.argument<String>("label").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.pinSafeBankShortcut(
                        GlobalState.application,
                        packageName,
                        label,
                    )
                }
            }

            "setBankCustomSafeApp" -> reply(result) {
                val packageName = call.argument<String>("packageName").orEmpty()
                val added = call.argument<Boolean>("added") ?: false
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.setCustomSafeApp(
                        GlobalState.application,
                        packageName,
                        added,
                    )
                }
            }

            "openAccessibilitySettings" -> {
                result.success(OemCompatHelper.openAccessibilitySettings(GlobalState.application))
            }

            "exportBankPrivacyState" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.exportPreferencesJson(GlobalState.application)
                }
            }

            "importBankPrivacyState" -> reply(result) {
                val rawJson = call.argument<String>("rawJson").orEmpty()
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.importPreferencesJson(GlobalState.application, rawJson)
                }
            }

            "setBankPersistentGuard" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                reply(result) {
                    if (enabled &&
                        !BankGuardService.hasNotificationPermission(GlobalState.application) &&
                        !skipNotificationPermissionRequest
                    ) {
                        suspendCancellableCoroutine<Boolean> { cont ->
                            requestNotificationPermission { ok ->
                                if (cont.isActive) cont.resume(ok)
                            }
                        }
                    }
                    withContext(Dispatchers.IO) {
                        DeveloperPrivacyManager.setPersistentGuardEnabled(GlobalState.application, enabled)
                    }
                }
            }

            "grantBankUsageAccess" -> reply(result) {
                withContext(Dispatchers.IO) {
                    DeveloperPrivacyManager.grantUsageStatsPermission(GlobalState.application)
                }
            }

            "openUsageAccessSettings" -> {
                result.success(OemCompatHelper.openUsageAccessSettings(GlobalState.application))
            }

            "probeCarrierPlans" -> reply(result) {
                CarrierPlanProbe.probe(GlobalState.application)
            }

            "probeCustomCarrierHost" -> reply(result) {
                val host = call.argument<String>("host").orEmpty()
                CarrierPlanProbe.probeCustomHost(GlobalState.application, host)
            }

            "resetCellularIp" -> reply(result) {
                val airplaneMode = call.argument<Boolean>("airplaneMode") ?: false
                val holdMs = call.argument<Int>("holdMs") ?: 1800
                withContext(Dispatchers.IO) {
                    ShizukuTetherManager.resetCellularIp(
                        GlobalState.application,
                        airplaneMode = airplaneMode,
                        holdMs = holdMs,
                    )
                }
            }

            "openTetheringSettings" -> {
                result.success(openTetheringSettings())
            }

            "getHotspotLanGatewayIp" -> reply(result) {
                withContext(Dispatchers.IO) {
                    getHotspotLanGatewayIp()
                }
            }

            "openApnSettings" -> {
                result.success(
                    startSettings(Intent(Settings.ACTION_APN_SETTINGS)) ||
                        startSettings(Intent(Settings.ACTION_DATA_ROAMING_SETTINGS)),
                )
            }

            "openDateSettings" -> {
                result.success(startSettings(Intent(Settings.ACTION_DATE_SETTINGS)))
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    // From Android 11 an app can no longer hand a CA certificate to the
    // installer; the user picks the saved file under Settings instead.
    private suspend fun installCaCertificate(der: ByteArray, name: String, fileName: String): String {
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
        val resolver = GlobalState.application.contentResolver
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

    // The list of user certificates is a Settings screen without a public
    // action on every ROM, so the security screen stands in for it.
    private fun openCertificateSettings(userCredentials: Boolean): Boolean {
        val intents = buildList {
            if (userCredentials) {
                add(Intent("com.android.settings.TRUSTED_CREDENTIALS_USER"))
            }
            add(Intent(Settings.ACTION_SECURITY_SETTINGS))
            add(Intent(Settings.ACTION_SETTINGS))
        }
        return intents.any(::startSettings)
    }

    private fun startSettings(intent: Intent): Boolean {
        val context: Context = activity ?: GlobalState.application.also {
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

    private fun extractAsset(asset: String, path: String) {
        val partial = File("$path.part")
        val key = flutterAssets.getAssetFilePathByName(asset)
        GlobalState.application.assets.open(key).use { input ->
            partial.outputStream().use { output -> input.copyTo(output, 1 shl 16) }
        }
        if (!partial.renameTo(File(path))) {
            throw IOException("Unable to move $asset to $path")
        }
    }

    private val downloadManager: DownloadManager
        get() = requireNotNull(
            GlobalState.application.getSystemService(DownloadManager::class.java),
        )

    // The system download service keeps going while this app is in the
    // background, where its own network access may be cut off.
    private fun enqueueDownload(
        url: String,
        destination: File,
        title: String?,
        userAgent: String?,
    ): Long {
        var existingId: Long? = null
        val staleIds = mutableListOf<Long>()
        runCatching {
            downloadManager.query(DownloadManager.Query())?.use { cursor ->
                val idCol = cursor.getColumnIndex(DownloadManager.COLUMN_ID)
                val statusCol = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS)
                val uriCol = cursor.getColumnIndex(DownloadManager.COLUMN_URI)
                if (idCol < 0 || statusCol < 0) return@use
                while (cursor.moveToNext()) {
                    val id = cursor.getLong(idCol)
                    val status = cursor.getInt(statusCol)
                    val entryUri = if (uriCol >= 0) cursor.getString(uriCol) else null
                    val active = status == DownloadManager.STATUS_PENDING ||
                        status == DownloadManager.STATUS_RUNNING ||
                        status == DownloadManager.STATUS_PAUSED
                    if (active && entryUri == url && existingId == null) {
                        existingId = id
                    } else {
                        staleIds.add(id)
                    }
                }
            }
        }
        if (staleIds.isNotEmpty()) {
            runCatching { downloadManager.remove(*staleIds.toLongArray()) }
        }
        existingId?.let { return it }
        destination.parentFile?.mkdirs()
        destination.delete()
        val request = DownloadManager.Request(url.toUri())
            .setDestinationUri(Uri.fromFile(destination))
            .setTitle(title)
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE)
        userAgent?.let { request.addRequestHeader("User-Agent", it) }
        return downloadManager.enqueue(request)
    }

    private fun queryDownload(id: Long): Map<String, Any>? {
        val query = DownloadManager.Query().setFilterById(id)
        return downloadManager.query(query)?.use { cursor ->
            if (!cursor.moveToFirst()) {
                return@use null
            }
            fun column(name: String) = cursor.getColumnIndexOrThrow(name)
            mapOf(
                "status" to cursor.getInt(column(DownloadManager.COLUMN_STATUS)),
                "reason" to cursor.getInt(column(DownloadManager.COLUMN_REASON)),
                "received" to cursor.getLong(
                    column(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR),
                ),
                "total" to cursor.getLong(column(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)),
            )
        }
    }

    private fun installPackage(apk: File, callback: (Int) -> Unit) = onMainThread {
        if (!apk.exists() || apk.length() <= 0L) {
            callback(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        installPackageCallback.replace(
            callback,
            supersededValue = PackageInstaller.STATUS_FAILURE_ABORTED,
        )
        val currentActivity = activity
        if (currentActivity == null || currentActivity.isFinishing || currentActivity.isDestroyed) {
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
            return@onMainThread
        }
        val application = GlobalState.application
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !application.packageManager.canRequestPackageInstalls()
        ) {
            pendingInstallApk = apk
            val settingsIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                "package:${application.packageName}".toUri(),
            )
            try {
                @Suppress("DEPRECATION")
                currentActivity.startActivityForResult(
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

    private fun launchApkInstaller(apk: File) {
        val application = GlobalState.application
        val currentActivity = activity
        if (currentActivity == null || currentActivity.isFinishing || currentActivity.isDestroyed) {
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                application,
                "${application.packageName}.update.fileprovider",
                apk,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                putExtra(Intent.EXTRA_RETURN_RESULT, true)
                putExtra(Intent.EXTRA_INSTALLER_PACKAGE_NAME, application.packageName)
            }
            @Suppress("DEPRECATION")
            currentActivity.startActivityForResult(intent, INSTALL_APK_REQUEST_CODE)
        } catch (error: Exception) {
            GlobalState.log("FileProvider APK launch failed, falling back to PackageInstaller: $error")
            scope.launch(Dispatchers.IO) {
                try {
                    commitInstallSession(apk)
                } catch (sessionError: Exception) {
                    GlobalState.log("Package install failed: $sessionError")
                    installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
                }
            }
        }
    }

    private fun commitInstallSession(apk: File) {
        val application = GlobalState.application
        val installer = application.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        ).apply { setAppPackageName(application.packageName) }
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
            activeInstallSessionId = -1
            runCatching { installer.abandonSession(sessionId) }
            throw error
        }
    }

    private fun installStatusIntent(sessionId: Int): PendingIntent {
        val application = GlobalState.application
        val intent = Intent(INSTALL_STATUS_ACTION).setPackage(application.packageName)
        // The installer writes the status into the intent's extras.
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
        val pm = GlobalState.application.packageManager
        val resolvedPkg = confirmation?.let {
            pm.resolveActivity(it, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName
        }
        val validTarget = confirmation != null &&
            resolvedPkg != null &&
            resolvedPkg != GlobalState.application.packageName
        if (!validTarget) {
            activeInstallSessionId = -1
            installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE)
            return@onMainThread
        }
        val activity = activity
        if (activity != null) {
            activity.startActivity(confirmation)
        } else {
            GlobalState.application.startActivity(
                confirmation.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }

    private fun handleGetPackageIcon(call: MethodCall, result: Result) = reply(result) {
        val packageName = call.argument<String>("packageName") ?: ""
        GlobalState.application.packageManager.getPackageIconPath(packageName)
    }

    // A throw inside the plugin scope has no handler and ends the process;
    // the Dart caller gets a PlatformException to handle instead.
    private fun reply(result: Result, block: suspend () -> Any?) {
        scope.launch(Dispatchers.IO) {
            try {
                val value = block()
                withContext(Dispatchers.Main.immediate) {
                    result.success(value)
                }
            } catch (error: Exception) {
                GlobalState.log("Platform call failed: $error")
                withContext(Dispatchers.Main.immediate) {
                    result.error("PLATFORM_ERROR", error.toString(), null)
                }
            }
        }
    }

    private fun shortcutLabels(arguments: Any?): Map<QuickAction, String>? {
        val map = arguments as? Map<*, *> ?: return null
        return QuickAction.entries.associateWith { action ->
            map[action.shortcutId] as? String ?: return null
        }
    }

    private fun initShortcuts(labels: Map<QuickAction, String>) {
        val shortcuts = SHORTCUT_ORDER.mapIndexed { rank, action ->
            with(ShortcutInfoCompat.Builder(GlobalState.application, action.shortcutId)) {
                setShortLabel(labels.getValue(action))
                setIcon(IconCompat.createWithResource(GlobalState.application, action.shortcutIcon))
                setIntent(action.quickIntent)
                setRank(rank)
                build()
            }
        }
        ShortcutManagerCompat.setDynamicShortcuts(GlobalState.application, shortcuts)
    }

    // Plain circles, not adaptive icons: an adaptive shortcut icon takes the
    // launcher's own mask, which is a square on many devices.
    private val QuickAction.shortcutIcon: Int
        get() = when (this) {
            QuickAction.START -> R.drawable.ic_shortcut_start
            QuickAction.STOP -> R.drawable.ic_shortcut_stop
            QuickAction.TOGGLE -> R.drawable.ic_shortcut_toggle
        }

    private fun openAppSettings(): Boolean {
        val activity = activity ?: return false
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = "package:${GlobalState.application.packageName}".toUri()
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openVpnSettings(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_VPN_SETTINGS),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        return intents.any(::startSettings)
    }

    private fun openTetheringSettings(): Boolean {
        val intents = listOf(
            Intent("android.settings.TETHER_SETTINGS"),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        return intents.any(::startSettings)
    }

    private fun getHotspotLanGatewayIp(): String {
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

    private fun applySecureScreen() {
        val win = activity?.window ?: return
        if (secureScreenEnabled) {
            win.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            win.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    @Suppress("DEPRECATION")
    private fun updateExcludeFromRecents(value: Boolean?) {
        val taskId = activity?.taskId ?: return
        val am = getSystemService(GlobalState.application, ActivityManager::class.java)
        val task = am?.appTasks?.firstOrNull {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                it.taskInfo?.taskId == taskId
            } else {
                it.taskInfo?.id == taskId
            }
        }
        task?.setExcludeFromRecents(value ?: false)
    }

    fun requestNotificationPermission(callback: (Boolean) -> Unit) = onMainThread {
        requestNotificationCallback.replace(callback, supersededValue = false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val permission = ContextCompat.checkSelfPermission(
                GlobalState.application,
                Manifest.permission.POST_NOTIFICATIONS,
            )
            if (permission == PackageManager.PERMISSION_GRANTED || skipNotificationPermissionRequest) {
                invokeRequestNotificationCallback(true)
                return@onMainThread
            }
            if (isRequestingNotificationPermission) {
                return@onMainThread
            }
            isRequestingNotificationPermission = true
            activity?.let {
                ActivityCompat.requestPermissions(
                    it,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    NOTIFICATION_PERMISSION_REQUEST_CODE,
                )
            } ?: invokeRequestNotificationCallback(true)
            return@onMainThread
        }
        invokeRequestNotificationCallback(true)
    }

    private fun invokeRequestNotificationCallback(shouldStart: Boolean) {
        isRequestingNotificationPermission = false
        requestNotificationCallback.resolve(shouldStart)
    }

    fun requestLocalNetworkPermission(callback: (Boolean) -> Unit) = onMainThread {
        requestLocalNetworkCallback.replace(callback, supersededValue = false)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.CINNAMON_BUN || hasLocalNetworkPermission()) {
            invokeRequestLocalNetworkCallback(true)
            return@onMainThread
        }
        if (skipLocalNetworkPermissionRequest) {
            invokeRequestLocalNetworkCallback(false)
            return@onMainThread
        }
        if (isRequestingLocalNetworkPermission) {
            return@onMainThread
        }
        val activity = activity
        if (activity == null) {
            invokeRequestLocalNetworkCallback(false)
            return@onMainThread
        }
        isRequestingLocalNetworkPermission = true
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.ACCESS_LOCAL_NETWORK),
            LOCAL_NETWORK_PERMISSION_REQUEST_CODE,
        )
    }

    private fun hasLocalNetworkPermission(): Boolean = ContextCompat.checkSelfPermission(
        GlobalState.application,
        Manifest.permission.ACCESS_LOCAL_NETWORK,
    ) == PackageManager.PERMISSION_GRANTED

    private fun invokeRequestLocalNetworkCallback(granted: Boolean) {
        isRequestingLocalNetworkPermission = false
        requestLocalNetworkCallback.resolve(granted)
    }

    private fun requestInstalledAppsPermission(callback: (Boolean) -> Unit) = onMainThread {
        requestInstalledAppsCallback.replace(callback, supersededValue = false)
        val activity = activity
        if (packageResolver.hasInstalledAppsPermission()) {
            invokeRequestInstalledAppsCallback(true)
            return@onMainThread
        }
        if (activity == null) {
            invokeRequestInstalledAppsCallback(false)
            return@onMainThread
        }
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(PackageResolver.GET_INSTALLED_APPS),
            INSTALLED_APPS_PERMISSION_REQUEST_CODE,
        )
    }

    private fun invokeRequestInstalledAppsCallback(granted: Boolean) {
        if (granted) {
            packageResolver.invalidate()
        }
        requestInstalledAppsCallback.resolve(granted)
    }

    fun prepareVpn(needPrepare: Boolean, callback: (Boolean) -> Unit) = onMainThread {
        vpnPrepareCallback.replace(callback, supersededValue = false)
        if (!needPrepare) {
            invokeVpnPrepareCallback(true)
            return@onMainThread
        }
        val intent = VpnService.prepare(GlobalState.application)
        if (intent != null) {
            val activity = activity
            if (activity == null) {
                invokeVpnPrepareCallback(false)
            } else {
                @Suppress("DEPRECATION")
                activity.startActivityForResult(intent, VPN_PERMISSION_REQUEST_CODE)
            }
            return@onMainThread
        }
        invokeVpnPrepareCallback(true)
    }

    // Posted rather than run where the cancellation lands, so it stays ordered
    // behind the prepareVpn that installed the callback it is cancelling.
    fun cancelVpnPreparation(callback: (Boolean) -> Unit) = onMainThread {
        vpnPrepareCallback.cancel(callback)
    }

    private fun invokeVpnPrepareCallback(granted: Boolean) {
        vpnPrepareCallback.resolve(granted)
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
        channel =
            MethodChannel(flutterPluginBinding.binaryMessenger, "${Components.PACKAGE_NAME}/app")
        channel.setMethodCallHandler(this)
        flutterAssets = flutterPluginBinding.flutterAssets
        watchPackageChanges(flutterPluginBinding.applicationContext)
        networkWatcher = flutterPluginBinding.applicationContext
            .getSystemService(ConnectivityManager::class.java)
            ?.let { connectivity ->
                DefaultNetworkWatcher(connectivity) { state ->
                    channel.invokeMethod("networkChanged", state)
                }
            }
        flutterPluginBinding.applicationContext.registerReceiverCompat(
            installStatusReceiver,
            IntentFilter(INSTALL_STATUS_ACTION),
            exported = false,
        )
        flutterPluginBinding.applicationContext.registerReceiverCompat(
            switchFastestReceiver,
            IntentFilter("${flutterPluginBinding.applicationContext.packageName}.action.SWITCH_FASTEST"),
        )
        attachedEngineCount.incrementAndGet()
        VpnWidgetController.refreshNow(flutterPluginBinding.applicationContext)
    }

    private fun watchPackageChanges(context: Context) {
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addAction(Intent.ACTION_PACKAGE_FULLY_REMOVED)
            addDataScheme("package")
        }
        context.registerReceiverCompat(packageChangeReceiver, filter)
        packageChangeContext = context
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        networkWatcher?.stop()
        networkWatcher = null
        packageChangeContext?.unregisterReceiver(packageChangeReceiver)
        packageChangeContext = null
        binding.applicationContext.unregisterReceiver(installStatusReceiver)
        binding.applicationContext.unregisterReceiver(switchFastestReceiver)
        attachedEngineCount.updateAndGet { (it - 1).coerceAtLeast(0) }
        VpnWidgetController.refreshNow(binding.applicationContext)
        channel.setMethodCallHandler(null)
        scope.cancel()
        invokeVpnPrepareCallback(false)
        invokeRequestNotificationCallback(false)
        invokeRequestLocalNetworkCallback(false)
        invokeRequestInstalledAppsCallback(false)
        pendingInstallApk = null
        activeInstallSessionId = -1
        installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachToActivity(binding)
    }

    private fun attachToActivity(binding: ActivityPluginBinding) {
        detachFromActivity()
        activityBinding = binding
        activity = binding.activity
        applySecureScreen()
        binding.addActivityResultListener(activityResultListener)
        binding.addRequestPermissionsResultListener(permissionsResultListener)
        if (isTelevision) {
            ViewCompat.setOnApplyWindowInsetsListener(
                binding.activity.window.decorView,
                imeInsetsListener,
            )
        }
    }

    private fun detachFromActivity() {
        if (isTelevision) {
            activity?.window?.decorView?.let {
                ViewCompat.setOnApplyWindowInsetsListener(it, null)
            }
            reportFloatingIme(false)
        }
        activity = null
        val binding = activityBinding ?: return
        activityBinding = null
        binding.removeActivityResultListener(activityResultListener)
        binding.removeRequestPermissionsResultListener(permissionsResultListener)
    }

    private fun reportFloatingIme(floating: Boolean) {
        if (floating == floatingIme) {
            return
        }
        floatingIme = floating
        channel.invokeMethod("floatingImeChanged", floating)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachFromActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        channel.invokeMethod("exit", null)
        detachFromActivity()
        invokeVpnPrepareCallback(false)
        invokeRequestNotificationCallback(false)
        invokeRequestLocalNetworkCallback(false)
        invokeRequestInstalledAppsCallback(false)
    }

    private fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        return when (requestCode) {
            VPN_PERMISSION_REQUEST_CODE -> {
                invokeVpnPrepareCallback(resultCode == Activity.RESULT_OK)
                true
            }

            INSTALL_PACKAGES_PERMISSION_REQUEST_CODE -> {
                val apk = pendingInstallApk
                pendingInstallApk = null
                val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    GlobalState.application.packageManager.canRequestPackageInstalls()
                if (granted && apk != null && apk.exists()) {
                    launchApkInstaller(apk)
                } else {
                    installPackageCallback.resolve(PackageInstaller.STATUS_FAILURE_ABORTED)
                }
                true
            }

            INSTALL_APK_REQUEST_CODE -> {
                val status = when (resultCode) {
                    Activity.RESULT_OK -> PackageInstaller.STATUS_SUCCESS
                    Activity.RESULT_CANCELED -> PackageInstaller.STATUS_FAILURE_ABORTED
                    else -> PackageInstaller.STATUS_FAILURE
                }
                installPackageCallback.resolve(status)
                true
            }

            else -> false
        }
    }

    private fun onRequestPermissionsResultListener(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ): Boolean = when (requestCode) {
        NOTIFICATION_PERMISSION_REQUEST_CODE -> {
            skipNotificationPermissionRequest = true
            invokeRequestNotificationCallback(true)
            true
        }

        INSTALLED_APPS_PERMISSION_REQUEST_CODE -> {
            invokeRequestInstalledAppsCallback(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED,
            )
            true
        }

        LOCAL_NETWORK_PERMISSION_REQUEST_CODE -> {
            skipLocalNetworkPermissionRequest = true
            invokeRequestLocalNetworkCallback(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED,
            )
            true
        }

        else -> false
    }

    companion object {
        private val attachedEngineCount = AtomicInteger(0)

        internal val hasAttachedEngine: Boolean
            get() = attachedEngineCount.get() > 0

        private val SHORTCUT_ORDER = listOf(QuickAction.START, QuickAction.STOP, QuickAction.TOGGLE)
        private const val VPN_PERMISSION_REQUEST_CODE = 1001
        private const val NOTIFICATION_PERMISSION_REQUEST_CODE = 1002
        private const val INSTALLED_APPS_PERMISSION_REQUEST_CODE = 1003
        private const val LOCAL_NETWORK_PERMISSION_REQUEST_CODE = 1004
        private const val INSTALL_PACKAGES_PERMISSION_REQUEST_CODE = 1005
        private const val INSTALL_APK_REQUEST_CODE = 1006
        private const val INSTALL_STATUS_ACTION = "${Components.PACKAGE_NAME}.action.INSTALL_STATUS"
    }
}
