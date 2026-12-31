part of '../action.dart';

@immutable
class DetectedCarrierPlan {
  const DetectedCarrierPlan({
    required this.id,
    required this.host,
    required this.reachable,
    required this.latencyMs,
    this.protocol = '',
  });

  factory DetectedCarrierPlan.fromMap(Map<Object?, Object?> raw) {
    return DetectedCarrierPlan(
      id: raw['id']?.toString() ?? '',
      host: raw['host']?.toString() ?? '',
      reachable: raw['reachable'] == true,
      latencyMs: (raw['latencyMs'] as num?)?.toInt() ?? -1,
      protocol: raw['protocol']?.toString() ?? '',
    );
  }

  final String id;
  final String host;
  final bool reachable;
  final int latencyMs;
  final String protocol;
}

@immutable
class CarrierPlanProbeResult {
  const CarrierPlanProbeResult({
    required this.ok,
    required this.state,
    required this.carrier,
    required this.hasGeneralData,
    required this.cellularValidated,
    required this.detectedPlans,
    this.hostCarrier = '',
    this.recommendedApn = '',
    this.networkGeneration = '',
    this.http80Open = false,
    this.http80LatencyMs = -1,
    this.dnsWorks = false,
    this.dnsCount = 0,
    this.captivePortalDetected = false,
    this.apnHttpProxy = '',
    this.hasIpv4 = false,
    this.hasIpv6 = false,
    this.mtu = 0,
    this.clockSkewSeconds,
  });

  const CarrierPlanProbeResult.unavailable()
    : ok = false,
      state = 'no_cellular',
      carrier = '4G/5G',
      hasGeneralData = false,
      cellularValidated = false,
      detectedPlans = const [],
      hostCarrier = '',
      recommendedApn = '',
      networkGeneration = '',
      http80Open = false,
      http80LatencyMs = -1,
      dnsWorks = false,
      dnsCount = 0,
      captivePortalDetected = false,
      apnHttpProxy = '',
      hasIpv4 = false,
      hasIpv6 = false,
      mtu = 0,
      clockSkewSeconds = null;

  factory CarrierPlanProbeResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const CarrierPlanProbeResult.unavailable();
    final plansRaw = raw['detectedPlans'];
    final plans = <DetectedCarrierPlan>[
      if (plansRaw is List)
        for (final entry in plansRaw)
          if (entry is Map) DetectedCarrierPlan.fromMap(entry),
    ];
    return CarrierPlanProbeResult(
      ok: raw['ok'] == true,
      state: raw['state']?.toString() ?? 'no_cellular',
      carrier: raw['carrier']?.toString() ?? '4G/5G',
      hasGeneralData: raw['hasGeneralData'] == true,
      cellularValidated: raw['cellularValidated'] == true,
      detectedPlans: plans,
      hostCarrier: raw['hostCarrier']?.toString().trim() ?? '',
      recommendedApn: raw['recommendedApn']?.toString().trim() ?? '',
      networkGeneration: raw['networkGeneration']?.toString().trim() ?? '',
      http80Open: raw['http80Open'] == true,
      http80LatencyMs: (raw['http80LatencyMs'] as num?)?.toInt() ?? -1,
      dnsWorks: raw['dnsWorks'] == true,
      dnsCount: (raw['dnsCount'] as num?)?.toInt() ?? 0,
      captivePortalDetected: raw['captivePortalDetected'] == true,
      apnHttpProxy: raw['apnHttpProxy']?.toString().trim() ?? '',
      hasIpv4: raw['hasIpv4'] == true,
      hasIpv6: raw['hasIpv6'] == true,
      mtu: (raw['mtu'] as num?)?.toInt() ?? 0,
      clockSkewSeconds: (raw['clockSkewSeconds'] as num?)?.toInt(),
    );
  }

  final bool ok;
  final String state;
  final String carrier;
  final bool hasGeneralData;
  final bool cellularValidated;
  final List<DetectedCarrierPlan> detectedPlans;
  final String hostCarrier;
  final String recommendedApn;
  final String networkGeneration;
  final bool http80Open;
  final int http80LatencyMs;
  final bool dnsWorks;
  final int dnsCount;
  final bool captivePortalDetected;
  final String apnHttpProxy;
  final bool hasIpv4;
  final bool hasIpv6;
  final int mtu;
  final int? clockSkewSeconds;

  String get carrierDisplayLabel {
    final base =
        (hostCarrier.isNotEmpty &&
            hostCarrier.toLowerCase() != carrier.toLowerCase())
        ? '$carrier ($hostCarrier)'
        : carrier;
    if (networkGeneration.isNotEmpty &&
        !base.toUpperCase().contains(networkGeneration.toUpperCase())) {
      return '$base $networkGeneration';
    }
    return base;
  }

  String get effectiveCarrierFamily =>
      hostCarrier.isNotEmpty ? hostCarrier : carrier;

  List<DetectedCarrierPlan> get reachablePlans =>
      detectedPlans.where((p) => p.reachable).toList();

  bool get hasApnProxyIssue => apnHttpProxy.isNotEmpty;

  bool get missingClatIpv4 => hasIpv6 && !hasIpv4;

  bool get hasClockSkewIssue =>
      clockSkewSeconds != null && clockSkewSeconds!.abs() > 90;
}

@immutable
class CustomCarrierHostProbeResult {
  const CustomCarrierHostProbeResult({
    required this.ok,
    required this.host,
    this.carrier = '',
    this.networkGeneration = '',
    this.dnsResolved = false,
    this.resolvedIp = '',
    this.tls443Ok = false,
    this.tls443Ms = -1,
    this.http80Ok = false,
    this.http80Ms = -1,
    this.captiveDetected = false,
    this.error = '',
  });

  const CustomCarrierHostProbeResult.unavailable()
    : ok = false,
      host = '',
      carrier = '',
      networkGeneration = '',
      dnsResolved = false,
      resolvedIp = '',
      tls443Ok = false,
      tls443Ms = -1,
      http80Ok = false,
      http80Ms = -1,
      captiveDetected = false,
      error = 'unavailable';

  factory CustomCarrierHostProbeResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const CustomCarrierHostProbeResult.unavailable();
    return CustomCarrierHostProbeResult(
      ok: raw['ok'] == true,
      host: raw['host']?.toString() ?? '',
      carrier: raw['carrier']?.toString() ?? '',
      networkGeneration: raw['networkGeneration']?.toString() ?? '',
      dnsResolved: raw['dnsResolved'] == true,
      resolvedIp: raw['resolvedIp']?.toString() ?? '',
      tls443Ok: raw['tls443Ok'] == true,
      tls443Ms: (raw['tls443Ms'] as num?)?.toInt() ?? -1,
      http80Ok: raw['http80Ok'] == true,
      http80Ms: (raw['http80Ms'] as num?)?.toInt() ?? -1,
      captiveDetected: raw['captiveDetected'] == true,
      error: raw['error']?.toString() ?? '',
    );
  }

  final bool ok;
  final String host;
  final String carrier;
  final String networkGeneration;
  final bool dnsResolved;
  final String resolvedIp;
  final bool tls443Ok;
  final int tls443Ms;
  final bool http80Ok;
  final int http80Ms;
  final bool captiveDetected;
  final String error;

  bool get anyPortOpen => tls443Ok || http80Ok;
}

@immutable
class OemCompatInfo {
  const OemCompatInfo({
    required this.oem,
    required this.manufacturer,
    required this.model,
    required this.sdkInt,
    required this.tetherSupported,
    required this.wirelessAdbSupported,
    required this.batteryUnrestricted,
    required this.usbDebuggingEnabled,
    required this.needsExtraDeveloperToggle,
  });

  const OemCompatInfo.standard()
    : oem = 'standard',
      manufacturer = '',
      model = '',
      sdkInt = 0,
      tetherSupported = false,
      wirelessAdbSupported = false,
      batteryUnrestricted = true,
      usbDebuggingEnabled = false,
      needsExtraDeveloperToggle = false;

  factory OemCompatInfo.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const OemCompatInfo.standard();
    final tether = raw['tetherSupported'] == true;
    return OemCompatInfo(
      oem: raw['oem']?.toString() ?? 'standard',
      manufacturer: raw['manufacturer']?.toString() ?? '',
      model: raw['model']?.toString() ?? '',
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      tetherSupported: tether,
      wirelessAdbSupported: raw['wirelessAdbSupported'] == true || tether,
      batteryUnrestricted: raw['batteryUnrestricted'] != false,
      usbDebuggingEnabled: raw['usbDebuggingEnabled'] == true,
      needsExtraDeveloperToggle: raw['needsExtraDeveloperToggle'] == true,
    );
  }

  final String oem;
  final String manufacturer;
  final String model;
  final int sdkInt;
  final bool tetherSupported;
  final bool wirelessAdbSupported;
  final bool batteryUnrestricted;
  final bool usbDebuggingEnabled;
  final bool needsExtraDeveloperToggle;
}

@immutable
class AdbPairingStatus {
  const AdbPairingStatus({
    required this.supported,
    required this.sdkInt,
    required this.paired,
    required this.pairingServiceRunning,
    required this.shown,
    required this.state,
    required this.discoveredHost,
    required this.discoveredPort,
    required this.hasWriteSecureSettings,
    this.lastMessage = '',
    this.lastError = '',
  });

  const AdbPairingStatus.unsupported()
    : supported = false,
      sdkInt = 0,
      paired = false,
      pairingServiceRunning = false,
      shown = false,
      state = 'unsupported',
      discoveredHost = '',
      discoveredPort = -1,
      hasWriteSecureSettings = false,
      lastMessage = '',
      lastError = '';

  factory AdbPairingStatus.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const AdbPairingStatus.unsupported();
    return AdbPairingStatus(
      supported: raw['supported'] == true,
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      paired: raw['paired'] == true,
      pairingServiceRunning: raw['pairingServiceRunning'] == true,
      shown: raw['shown'] == true,
      state: raw['state']?.toString() ?? 'idle',
      discoveredHost: raw['discoveredHost']?.toString() ?? '',
      discoveredPort: (raw['discoveredPort'] as num?)?.toInt() ?? -1,
      hasWriteSecureSettings: raw['hasWriteSecureSettings'] == true,
      lastMessage: raw['lastMessage']?.toString() ?? '',
      lastError: raw['lastError']?.toString() ?? '',
    );
  }

  final bool supported;
  final int sdkInt;
  final bool paired;
  final bool pairingServiceRunning;
  final bool shown;
  final String state;
  final String discoveredHost;
  final int discoveredPort;
  final bool hasWriteSecureSettings;
  final String lastMessage;
  final String lastError;

  bool get hasDiscoveredPort => discoveredPort > 0;
}

@immutable
class AdbPairActionResult {
  const AdbPairActionResult({
    required this.ok,
    required this.message,
    this.host,
    this.port,
    this.paired = false,
    this.permissionGranted = false,
    this.status,
  });

  const AdbPairActionResult.unavailable()
    : ok = false,
      message = '',
      host = null,
      port = null,
      paired = false,
      permissionGranted = false,
      status = null;

  factory AdbPairActionResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const AdbPairActionResult.unavailable();
    final rawStatus = raw['status'];
    return AdbPairActionResult(
      ok: raw['ok'] == true,
      message: raw['message']?.toString() ?? '',
      host: raw['host']?.toString(),
      port: (raw['port'] as num?)?.toInt(),
      paired: raw['paired'] == true,
      permissionGranted: raw['permissionGranted'] == true,
      status: rawStatus is Map ? AdbPairingStatus.fromMap(rawStatus) : null,
    );
  }

  final bool ok;
  final String message;
  final String? host;
  final int? port;
  final bool paired;
  final bool permissionGranted;
  final AdbPairingStatus? status;
}

@Riverpod(keepAlive: true)
class SystemAction extends _$SystemAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  SystemExitCoordinator? _exitCoordinator;
  var _autoDecoyToggleSeq = 0;

  @override
  void build() {}

  Future<List<Package>> getPackages() async {
    final packages = await app?.getPackages() ?? [];
    if (!listEquals(packages, ref.read(packagesProvider))) {
      ref.read(packagesProvider.notifier).value = packages;
    }
    return ref.read(packagesProvider);
  }

  Future<List<String>> getChinaPackageNames() async {
    return await app?.getChinaPackageNames() ?? [];
  }

  Future<bool> isInstalledAppsPermissionGranted() async {
    return await app?.isInstalledAppsPermissionGranted() ?? true;
  }

  Future<bool> requestInstalledAppsPermission() async {
    return await app?.requestInstalledAppsPermission() ?? false;
  }

  Future<bool> requestLocalNetworkPermission() async {
    return await app?.requestLocalNetworkPermission() ?? true;
  }

  Future<bool?> openAppSettings() async {
    return app?.openAppSettings();
  }

  Future<bool?> openCertificateSettings({bool userCredentials = false}) async {
    return app?.openCertificateSettings(userCredentials: userCredentials);
  }

  Future<BankPrivacyStatus> getBankPrivacyStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const BankPrivacyStatus.unsupported();
    return plugin.getBankPrivacyStatus();
  }

  Future<BankPrivacyResult> enableBankPrivacy({
    String? mode,
    bool persistMode = true,
  }) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const BankPrivacyResult.unavailable();
    return plugin.enableBankPrivacy(mode: mode, persistMode: persistMode);
  }

  Future<BankPrivacyResult> disableBankPrivacy() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const BankPrivacyResult.unavailable();
    return plugin.disableBankPrivacy();
  }

  Future<bool> openDeveloperOptions() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.openDeveloperOptions();
  }

  Future<CarrierPlanProbeResult> probeCarrierPlans() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const CarrierPlanProbeResult.unavailable();
    return CarrierPlanProbeResult.fromMap(await plugin.probeCarrierPlans());
  }

  Future<CustomCarrierHostProbeResult> probeCustomCarrierHost(
    String host,
  ) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const CustomCarrierHostProbeResult.unavailable();
    return CustomCarrierHostProbeResult.fromMap(
      await plugin.probeCustomCarrierHost(host),
    );
  }

  Future<OemCompatInfo> getOemCompatInfo() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const OemCompatInfo.standard();
    return OemCompatInfo.fromMap(await plugin.getOemCompatInfo());
  }

  Future<bool> openOemBackgroundSettings() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.openOemBackgroundSettings();
  }

  Future<bool> setRootHotspotShare(bool enabled) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.setRootHotspotShare(enabled);
  }

  Future<bool> isRootHotspotActive() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.isRootHotspotActive();
  }

  Future<AdbPairingStatus> startAdbPairing() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const AdbPairingStatus.unsupported();
    return AdbPairingStatus.fromMap(await plugin.startAdbPairing());
  }

  Future<bool> cancelAdbPairing() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.cancelAdbPairing();
  }

  Future<AdbPairActionResult> submitAdbPairingCode({
    required String code,
    String? host,
    int? port,
  }) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const AdbPairActionResult.unavailable();
    return AdbPairActionResult.fromMap(
      await plugin.submitAdbPairingCode(code: code, host: host, port: port),
    );
  }

  Future<AdbPairingStatus> getAdbPairingStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const AdbPairingStatus.unsupported();
    return AdbPairingStatus.fromMap(await plugin.getAdbPairingStatus());
  }

  Future<BankPrivacyResult> autoGrantBankPermissionViaAdb() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return const BankPrivacyResult.unavailable();
    return plugin.autoGrantBankPermissionViaAdb();
  }

  Future<bool> openWirelessDebuggingSettings() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.openWirelessDebuggingSettings();
  }

  Future<bool> openVpnSettings() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.openVpnSettings();
  }

  Future<bool> canPinVpnWidget() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.canPinHomeWidget();
  }

  Future<bool> requestPinVpnWidget() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return false;
    return plugin.pinHomeWidget();
  }

  Future<void> handleExit([bool needSave = true]) {
    ref.read(setupActionProvider.notifier).endTrafficFeedForExit();
    final coordinator = _exitCoordinator ??= SystemExitCoordinator(
      watchdogDuration: exitWatchdogDuration,
      // sing-box's FatalStopTimeout, which bounds its whole close, the system
      // proxy reset included.
      restoreDeadline: const Duration(seconds: 10),
      restoreSystemProxy: restoreSystemProxy,
      closeWindow: closeWindow,
      closeCore: closeCore,
      exitApplication: exitApplication,
    );
    return coordinator.exit(cleanup: () => cleanupExitResources(needSave));
  }

  @protected
  Duration get exitWatchdogDuration => const Duration(seconds: 3);

  @protected
  Future<void> cleanupExitResources(bool needSave) async {
    final saveOperation = needSave ? _savePreferencesSafely() : null;
    final tray = trayPort;
    if (tray != null) {
      await tray.shutdown().onError<Object>((error, stackTrace) {
        commonPrint.log(
          'Tray shutdown failed: ${compactError(error)}',
          logLevel: LogLevel.error,
        );
      });
    }
    await Future.wait([?saveOperation, bootGuard.markClosed()]);
  }

  @protected
  Future<void> restoreSystemProxy() async {
    await systemProxyQueue?.close();
  }

  Future<void> _savePreferencesSafely() async {
    try {
      await savePreferences();
    } catch (error) {
      commonPrint.log(
        'Preferences save failed: ${compactError(error)}',
        logLevel: LogLevel.error,
      );
    }
  }

  @protected
  Future<void> savePreferences() async {
    final port = windowPort;
    if (port != null) {
      try {
        final current = ref.read(windowSettingProvider);
        final geometry = await port.captureNormalGeometry(current);
        if (geometry != null) {
          ref.read(windowSettingProvider.notifier).value = geometry;
        }
      } catch (error) {
        commonPrint.log(
          'Window geometry capture failed: ${compactError(error)}',
          logLevel: LogLevel.warning,
        );
      }
    }
    await preferences.saveConfig(ref.read(configProvider));
  }

  @protected
  Future<void> closeWindow() async {
    await windowPort?.close();
  }

  @protected
  Future<void> closeCore() async {
    await ref.read(usageActionProvider.notifier).collectLast();
    await _core.close();
    commonPrint.log('exit');
  }

  @protected
  Future<void> exitApplication() async {
    await system.exit();
    windowPort?.forceExit();
  }

  Future<void> handleClose([bool exit = true]) async {
    if (ref.read(appSettingProvider).minimizeOnExit || !exit) {
      if (system.isDesktop) {
        await _savePreferencesSafely();
      }
      await system.back();
      await windowPort?.hide();
    } else {
      await handleExit();
    }
  }

  Future<void> updateVisible() async {
    await windowPort?.toggle();
  }

  void updateTun() {
    ref
        .read(setupActionProvider.notifier)
        .setTun(!ref.read(patchClashConfigProvider).tun.enable);
  }

  void updateSystemProxy() {
    ref
        .read(networkSettingProvider.notifier)
        .update((state) => state.copyWith(systemProxy: !state.systemProxy));
  }

  Future<void> copyProxyEnv() async {
    final port = ref.read(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    await Clipboard.setData(
      ClipboardData(text: proxyEnvCommand(port, isWindows: system.isWindows)),
    );
  }

  void updateAutoLaunch() {
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(autoLaunch: !state.autoLaunch));
  }

  Future<void> toggleAutoDecoySni() async {
    final seq = ++_autoDecoyToggleSeq;
    final previous = ref.read(autoDecoySniProvider);
    ref.read(autoDecoySniProvider.notifier).value = !previous;
    var applied = false;
    Object? failure;
    try {
      applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
    } catch (error) {
      failure = error;
    }
    if (!ref.mounted || seq != _autoDecoyToggleSeq || applied) {
      return;
    }
    ref.read(autoDecoySniProvider.notifier).value = previous;
    if (failure != null) {
      commonPrint.log(
        'toggleAutoDecoySni failed: ${compactError(failure)}',
        logLevel: LogLevel.warning,
      );
      dialogs.showBanner(
        userFacingErrorMessage(failure, currentAppLocalizations),
        level: BannerLevel.error,
      );
    }
  }

  void toggleAllowLan() {
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(allowLan: !state.allowLan));
  }

  /// Logs a tray the platform refuses rather than throwing, as the first
  /// show at startup has no caller to report to.
  Future<void> updateTray() async {
    try {
      await trayPort?.update(
        trayState: ref.read(trayStateProvider),
        traffic: ref.read(
          trafficsProvider.select(
            (state) => state.list.safeLast(const Traffic()),
          ),
        ),
        read: globalState.container.read,
      );
    } catch (error) {
      commonPrint.log(
        'Tray operation failed: ${compactError(error)}',
        logLevel: LogLevel.error,
      );
    }
  }

  Future<void> updateLocalIp() async {
    await Future.delayed(commonDuration);
    ref.read(localIpProvider.notifier).value = await getLocalIpAddress();
  }

  Future<({bool saved, String? location})> saveQrImageToGallery(
    Uint8List bytes,
    String fileName,
  ) async {
    final plugin = app;
    if (!system.isAndroid || plugin == null || bytes.isEmpty) {
      return (saved: false, location: null);
    }
    try {
      final raw = await plugin.methodChannel.invokeMapMethod<String, Object?>(
        'saveImageToGallery',
        {'bytes': bytes, 'fileName': fileName},
      );
      if (raw != null && raw['saved'] == true) {
        return (saved: true, location: raw['location']?.toString());
      }
      return (saved: false, location: null);
    } catch (error) {
      commonPrint.log(
        'saveQrImageToGallery failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return (saved: false, location: null);
    }
  }
}
