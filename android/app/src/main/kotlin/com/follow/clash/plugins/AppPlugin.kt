package com.follow.clash.plugins

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.WindowManager
import androidx.core.view.OnApplyWindowInsetsListener
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.follow.clash.AutoVpnController
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.SystemCaStore
import com.follow.clash.UpdateStorageCleaner
import com.follow.clash.VpnConsentRequest
import com.follow.clash.common.Components
import com.follow.clash.common.GlobalState
import com.follow.clash.common.ServiceRuntimeHooks
import com.follow.clash.common.registerReceiverCompat
import com.follow.clash.common.saveAppLocale
import com.follow.clash.getPackageIconPath
import com.follow.clash.getPackageLabel
import com.follow.clash.packages.PackageResolver
import com.follow.clash.showToast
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
import java.io.File
import java.util.concurrent.atomic.AtomicInteger

class AppPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {

    private var activity: Activity? = null

    private var activityBinding: ActivityPluginBinding? = null

    private lateinit var channel: MethodChannel

    private var networkWatcher: DefaultNetworkWatcher? = null

    private lateinit var flutterAssets: FlutterPlugin.FlutterAssets

    private lateinit var scope: CoroutineScope

    private val gson = Gson()

    private val mainHandler = Handler(Looper.getMainLooper())

    private val packageResolver by lazy {
        PackageResolver(
            GlobalState.application.packageManager,
            GlobalState.application.packageName,
        )
    }

    private val downloads by lazy { AppDownloadManager(GlobalState.application) }

    private val installer by lazy {
        AppPackageInstaller(
            application = GlobalState.application,
            scope = { scope },
            currentActivity = { activity },
            onMainThread = ::onMainThread,
        )
    }

    private val permissions by lazy {
        AppPermissionBridge(
            application = GlobalState.application,
            packageResolver = { packageResolver },
            currentActivity = { activity },
            onMainThread = ::onMainThread,
        )
    }

    private val systemActions by lazy {
        AppSystemActions(
            application = GlobalState.application,
            currentActivity = { activity },
        )
    }

    private val nativeExtras by lazy {
        AppNativeExtras(
            application = GlobalState.application,
            requestNotificationPermission = ::requestNotificationPermission,
            reply = ::reply,
            onMainThread = ::onMainThread,
        )
    }

    private val activityResultListener =
        PluginRegistry.ActivityResultListener { requestCode, resultCode, data ->
            installer.onActivityResult(requestCode, resultCode, data) ||
                permissions.onActivityResult(requestCode, resultCode, data)
        }

    private val permissionsResultListener =
        PluginRegistry.RequestPermissionsResultListener { requestCode, perms, grantResults ->
            permissions.onRequestPermissionsResult(requestCode, perms, grantResults)
        }

    private var packageChangeContext: Context? = null

    private var switchFastestContext: Context? = null

    private val switchFastestReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val action = intent?.action ?: return
            if (action == "${GlobalState.application.packageName}.action.SWITCH_FASTEST" ||
                action == Components.ACTION_SWITCH_FASTEST
            ) {
                onMainThread { channel.invokeMethod("switchFastestProxy", null) }
            }
        }
    }

    private var privacyScreenShieldEnabled = false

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

    @Suppress("DEPRECATION")
    private val isTelevision by lazy {
        val packageManager = GlobalState.application.packageManager
        packageManager.hasSystemFeature(PackageManager.FEATURE_TELEVISION) ||
            packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
    }

    private var floatingIme = false

    // A TV keyboard floats over the app and reports a zero-height IME inset.
    private val imeInsetsListener = OnApplyWindowInsetsListener { view, insets ->
        val ime = WindowInsetsCompat.Type.ime()
        reportFloatingIme(insets.isVisible(ime) && insets.getInsets(ime).bottom == 0)
        ViewCompat.onApplyWindowInsets(view, insets)
    }

    // Plain main-looper post rather than the plugin scope: engine detach cancels
    // the scope, which would drop callbacks whose caller still awaits an answer.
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
                if (call.arguments == true) networkWatcher?.start() else networkWatcher?.stop()
                result.success(true)
            }

            "getDeviceInfo" -> result.success(
                mapOf("sdkInt" to Build.VERSION.SDK_INT, "isTelevision" to isTelevision),
            )

            "getDeviceNames" -> reply(result) {
                listOfNotNull(
                    Settings.Global.getString(
                        GlobalState.application.contentResolver,
                        Settings.Global.DEVICE_NAME,
                    ),
                    Build.MODEL,
                )
            }

            "moveTaskToBack" -> {
                activity?.moveTaskToBack(true)
                result.success(true)
            }

            "updateExcludeFromRecents" -> {
                systemActions.updateExcludeFromRecents(call.argument<Boolean>("value"))
                result.success(true)
            }

            "initShortcuts" -> {
                val labels = parseShortcutLabels(call.arguments)
                if (labels == null) {
                    result.error(
                        "INVALID_ARGUMENT",
                        "Shortcut labels must map every quick action to a string",
                        null,
                    )
                } else {
                    systemActions.initShortcuts(labels)
                    result.success(true)
                }
            }

            "getPackages" -> reply(result) { gson.toJson(packageResolver.installedPackages) }
            "getChinaPackageNames" -> reply(result) { gson.toJson(packageResolver.getChinaPackageNames()) }
            "isInstalledAppsPermissionGranted" -> reply(result) { packageResolver.hasInstalledAppsPermission() }
            "requestInstalledAppsPermission" ->
                permissions.requestInstalledAppsPermission { granted -> result.success(granted) }
            "requestLocalNetworkPermission" ->
                permissions.requestLocalNetworkPermission { granted -> result.success(granted) }
            "getPackageIcon" -> reply(result) {
                GlobalState.application.packageManager.getPackageIconPath(
                    call.argument<String>("packageName") ?: "",
                )
            }

            "getPackageLabel" -> reply(result) {
                GlobalState.application.packageManager.getPackageLabel(
                    call.argument<String>("packageName") ?: "",
                )
            }

            "tip" -> {
                GlobalState.application.showToast(call.argument<String>("message"))
                result.success(true)
            }

            "openAppSettings" -> result.success(systemActions.openAppSettings())
            "getLastExitInfo" -> reply(result) { GlobalState.lastExitInfo() }
            "locateCaCertificate" -> reply(result) {
                SystemCaStore.locate(requireNotNull(call.argument<ByteArray>("der")))
            }
            "installCaCertificateWithRoot" -> reply(result) {
                SystemCaStore.install(
                    GlobalState.application,
                    requireNotNull(call.argument<ByteArray>("der")),
                )
            }
            "hasRootAccess" -> reply(result) { SystemCaStore.hasRootAccess(GlobalState.application) }
            "removeCaCertificateWithRoot" -> reply(result) {
                SystemCaStore.remove(
                    GlobalState.application,
                    requireNotNull(call.argument<ByteArray>("der")),
                )
            }
            "installCaCertificate" -> reply(result) {
                systemActions.installCaCertificate(
                    requireNotNull(call.argument<ByteArray>("der")),
                    requireNotNull(call.argument<String>("name")),
                    requireNotNull(call.argument<String>("fileName")),
                )
            }
            "openCertificateSettings" -> {
                val userCredentials = call.argument<Boolean>("userCredentials") == true
                onMainThread { result.success(systemActions.openCertificateSettings(userCredentials)) }
            }

            "extractAsset" -> reply(result) {
                systemActions.extractAsset(
                    flutterAssets,
                    requireNotNull(call.argument<String>("asset")),
                    requireNotNull(call.argument<String>("path")),
                )
                true
            }

            "enqueueDownload" -> reply(result) {
                downloads.enqueue(
                    requireNotNull(call.argument<String>("url")),
                    File(requireNotNull(call.argument<String>("path"))),
                    call.argument<String>("title"),
                    call.argument<String>("userAgent"),
                )
            }
            "queryDownload" -> reply(result) {
                downloads.query(requireNotNull(call.argument<Number>("id")).toLong())
            }
            "clearDownloads" -> reply(result) {
                downloads.clear()
                true
            }
            "installPackage" -> {
                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("INVALID_ARGUMENT", "installPackage needs a path", null)
                } else {
                    installer.install(File(path)) { status -> result.success(status) }
                }
            }

            "setPrivacyScreenShield", "setSecureScreen" -> {
                val enabled = call.argument<Boolean>("enabled") == true
                onMainThread {
                    privacyScreenShieldEnabled = enabled
                    applyPrivacyScreenShield()
                    result.success(true)
                }
            }

            "syncAutoVpnSettings" -> reply(result) {
                val trustedList = call.argument<List<Any?>>("trustedSsids")
                    ?.mapNotNull { it?.toString() }
                AutoVpnController.updateSettings(
                    context = GlobalState.application,
                    onCellular = call.argument<Boolean>("onCellular") == true,
                    offWifi = call.argument<Boolean>("offWifi") == true,
                    startOnBoot = call.argument<Boolean>("startOnBoot") == true,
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

            "consumeCleanedUpdateBytes" -> reply(result) {
                UpdateStorageCleaner.consumeCleanedBytes(GlobalState.application)
            }

            "getBankPrivacyStatus" -> reply(result) {
                DeveloperPrivacyManager.getStatusMap(GlobalState.application)
            }

            "enableBankPrivacy" -> reply(result) {
                DeveloperPrivacyManager.enableBankPrivacy(
                    GlobalState.application,
                    modeOverride = call.argument<String>("mode"),
                )
            }

            "disableBankPrivacy" -> reply(result) {
                DeveloperPrivacyManager.disableBankPrivacy(GlobalState.application)
            }

            "exportBankPrivacyState" -> reply(result) {
                DeveloperPrivacyManager.exportPreferencesJson(GlobalState.application)
            }

            "importBankPrivacyState" -> reply(result) {
                DeveloperPrivacyManager.importPreferencesJson(
                    GlobalState.application,
                    call.argument<String>("rawJson").orEmpty(),
                )
            }

            "openDeveloperOptions" -> {
                onMainThread { result.success(systemActions.openDeveloperOptions()) }
            }

            "openVpnSettings" -> {
                onMainThread { result.success(systemActions.openVpnSettings()) }
            }

            "openTetheringSettings" -> {
                onMainThread { result.success(systemActions.openTetheringSettings()) }
            }

            "openApnSettings" -> {
                onMainThread { result.success(systemActions.openApnSettings()) }
            }

            "openDateSettings" -> {
                onMainThread { result.success(systemActions.openDateSettings()) }
            }

            "updateWidgetState", "updateHomeWidget" -> reply(result) {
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

            "canPinHomeWidget" -> {
                result.success(VpnWidgetController.canPinWidget(GlobalState.application))
            }

            "pinHomeWidget" -> {
                result.success(VpnWidgetController.pinWidget(GlobalState.application))
            }

            "setAppLocale" -> reply(result) {
                GlobalState.application.saveAppLocale(call.argument<String>("locale"))
                VpnWidgetController.refreshNow(GlobalState.application)
                true
            }

            else -> if (!nativeExtras.handle(call, result)) {
                result.notImplemented()
            }
        }
    }

    // A throw inside the plugin scope has no handler and ends the process;
    // the Dart caller gets a PlatformException to handle instead.
    private fun reply(result: Result, block: suspend () -> Any?) {
        scope.launch(Dispatchers.IO) {
            try {
                result.success(block())
            } catch (error: Exception) {
                GlobalState.log("Platform call failed: $error")
                result.error("PLATFORM_ERROR", error.toString(), null)
            }
        }
    }

    fun requestNotificationPermission(callback: (Boolean) -> Unit) =
        permissions.requestNotificationPermission(callback)

    fun requestLocalNetworkPermission(callback: (Boolean) -> Unit) =
        permissions.requestLocalNetworkPermission(callback)

    internal fun prepareVpn(request: VpnConsentRequest) = permissions.prepareVpn(request)

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        attachedEngineCount.incrementAndGet()
        val appCtx = flutterPluginBinding.applicationContext
        GlobalState.launch(Dispatchers.IO) {
            VpnWidgetController.refreshNow(appCtx)
        }
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
        channel =
            MethodChannel(flutterPluginBinding.binaryMessenger, "${Components.PACKAGE_NAME}/app")
        channel.setMethodCallHandler(this)
        flutterAssets = flutterPluginBinding.flutterAssets
        watchPackageChanges(flutterPluginBinding.applicationContext)
        watchSwitchFastest(flutterPluginBinding.applicationContext)
        ServiceRuntimeHooks.switchFastestHandler = { _ ->
            onMainThread { channel.invokeMethod("switchFastestProxy", null) }
            true
        }
        networkWatcher = flutterPluginBinding.applicationContext
            .getSystemService(ConnectivityManager::class.java)
            ?.let { connectivity ->
                DefaultNetworkWatcher(connectivity) { state ->
                    channel.invokeMethod("networkChanged", state)
                }
            }
        installer.register(flutterPluginBinding.applicationContext)
    }

    private fun watchSwitchFastest(context: Context) {
        val filter = IntentFilter().apply {
            addAction("${GlobalState.application.packageName}.action.SWITCH_FASTEST")
            addAction(Components.ACTION_SWITCH_FASTEST)
        }
        context.registerReceiverCompat(switchFastestReceiver, filter, exported = false)
        switchFastestContext = context
    }

    private fun applyPrivacyScreenShield() {
        val window = activity?.window ?: return
        if (privacyScreenShieldEnabled) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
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
        attachedEngineCount.updateAndGet { count -> (count - 1).coerceAtLeast(0) }
        if (attachedEngineCount.get() == 0) {
            ServiceRuntimeHooks.switchFastestHandler = null
        }
        val appCtx = binding.applicationContext
        GlobalState.launch(Dispatchers.IO) {
            VpnWidgetController.refreshNow(appCtx)
        }
        networkWatcher?.stop()
        networkWatcher = null
        packageChangeContext?.unregisterReceiver(packageChangeReceiver)
        packageChangeContext = null
        switchFastestContext?.let { ctx ->
            runCatching { ctx.unregisterReceiver(switchFastestReceiver) }
        }
        switchFastestContext = null
        installer.unregister(binding.applicationContext)
        channel.setMethodCallHandler(null)
        scope.cancel()
        permissions.cancelAll()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachToActivity(binding)
    }

    private fun attachToActivity(binding: ActivityPluginBinding) {
        detachFromActivity()
        activityBinding = binding
        activity = binding.activity
        applyPrivacyScreenShield()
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
        permissions.cancelAll()
    }

    companion object {
        private val attachedEngineCount = AtomicInteger(0)

        val hasAttachedEngine: Boolean
            get() = attachedEngineCount.get() > 0
    }
}
