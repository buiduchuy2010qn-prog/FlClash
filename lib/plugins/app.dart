import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:dio/dio.dart' show CancelToken, ProgressCallback;
import 'package:fl_clash/common/boot_record.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_bank_models.dart';
import 'package:fl_clash/plugins/app_icon.dart';
import 'package:fl_clash/plugins/app_tether_models.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rust_api/rust_api.dart' show NetworkState;

export 'package:fl_clash/plugins/app_bank_models.dart';
export 'package:fl_clash/plugins/app_ip_hunter.dart';
export 'package:fl_clash/plugins/app_tether_models.dart';

const _platformProbeTimeout = Duration(seconds: 2);

// The status codes of Android's PackageInstaller and DownloadManager.
const _packageInstallSucceeded = 0;
const _packageInstallAborted = 3;
const _packageInstallHandedOff = 100;
const _downloadPaused = 4;
const _downloadSuccessful = 8;
const _downloadFailed = 16;
const _downloadPollInterval = Duration(milliseconds: 500);
const _downloadPausedStallTimeout = Duration(seconds: 15);
const _downloadProgressStallTimeout = Duration(seconds: 35);

bool packageInstallFailed(int status) =>
    status != _packageInstallSucceeded &&
    status != _packageInstallAborted &&
    status != _packageInstallHandedOff;

class App extends AppIconSource {
  static App? _instance;
  late MethodChannel methodChannel;
  Function()? onExit;
  Function()? onPackagesChanged;
  Function()? onSwitchFastestProxy;
  final floatingKeyboard = ValueNotifier(false);
  late final _networkChanges = StreamController<NetworkState>.broadcast(
    onListen: () => methodChannel.invokeMethod<bool>('watchNetwork', true),
    onCancel: () => methodChannel.invokeMethod<bool>('watchNetwork', false),
  );

  Stream<NetworkState> get networkChanges => _networkChanges.stream;

  App._internal() {
    methodChannel = const MethodChannel('$packageName/app');
    methodChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'exit':
          if (onExit != null) {
            await onExit!();
          }
        case 'packagesChanged':
          onPackagesChanged?.call();
        case 'switchFastestProxy':
          onSwitchFastestProxy?.call();
        case 'floatingImeChanged':
          floatingKeyboard.value = call.arguments as bool;
        case 'networkChanged':
          final state = call.arguments as Map;
          _networkChanges.add(
            NetworkState(
              wifi: state['wifi'] as bool,
              vpn: state['vpn'] as bool,
            ),
          );
        default:
          throw MissingPluginException();
      }
    });
  }

  factory App() {
    _instance ??= App._internal();
    return _instance!;
  }

  Future<({int sdkInt, bool isTelevision})> getDeviceInfo() async {
    final info = await methodChannel.invokeMapMethod<String, Object?>(
      'getDeviceInfo',
    );
    return (
      sdkInt: info!['sdkInt'] as int,
      isTelevision: info['isTelevision'] as bool,
    );
  }

  /// The name the user gave the device, when there is one, then its model.
  Future<List<String>> getDeviceNames() async {
    try {
      return await methodChannel.invokeListMethod<String>('getDeviceNames') ??
          const [];
    } catch (error) {
      commonPrint.log(
        'Failed to read the device name: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return const [];
    }
  }

  Future<bool?> moveTaskToBack() async {
    return methodChannel.invokeMethod<bool>('moveTaskToBack');
  }

  Future<List<Package>> getPackages() async {
    final packagesString = await methodChannel.invokeMethod<String>(
      'getPackages',
    );
    if (packagesString == null || packagesString.isEmpty) {
      return const [];
    }
    return Isolate.run(() => _parsePackages(packagesString));
  }

  Future<bool> isInstalledAppsPermissionGranted() async =>
      await methodChannel.invokeMethod<bool>(
        'isInstalledAppsPermissionGranted',
      ) ??
      true;

  Future<bool> requestInstalledAppsPermission() =>
      _invokeBoolSafe('requestInstalledAppsPermission');

  Future<bool> hasLocalNetworkPermission() =>
      _invokeBoolSafe('hasLocalNetworkPermission');

  /// Android 17 blocks local-network traffic until granted; older versions return true.
  Future<bool> requestLocalNetworkPermission({bool userInitiated = false}) =>
      _invokeBoolSafe('requestLocalNetworkPermission', {
        'userInitiated': userInitiated,
      });

  Future<List<String>> getChinaPackageNames() async {
    final packageNamesString = await methodChannel.invokeMethod<String>(
      'getChinaPackageNames',
    );
    if (packageNamesString == null || packageNamesString.isEmpty) {
      return const [];
    }
    return Isolate.run(() => _parsePackageNames(packageNamesString));
  }

  @override
  Future<String?> loadIconFile(String id) =>
      methodChannel.invokeMethod<String>('getPackageIcon', {'packageName': id});

  Future<String?> getPackageLabel(String packageName) => methodChannel
      .invokeMethod<String>('getPackageLabel', {'packageName': packageName});

  Future<bool?> tip(String? message) async {
    return methodChannel.invokeMethod<bool>('tip', {'message': '$message'});
  }

  Future<bool?> initShortcuts() async {
    return methodChannel.invokeMethod<bool>('initShortcuts', {
      'start': currentAppLocalizations.start,
      'stop': currentAppLocalizations.stop,
      'toggle': currentAppLocalizations.toggle,
    });
  }

  Future<bool?> updateExcludeFromRecents(bool value) async {
    return methodChannel.invokeMethod<bool>('updateExcludeFromRecents', {
      'value': value,
    });
  }

  Future<void> extractAsset(String asset, String path) async {
    await methodChannel.invokeMethod<bool>('extractAsset', {
      'asset': asset,
      'path': path,
    });
  }

  Future<void> downloadFile(
    Uri uri,
    String path, {
    required String title,
    required ProgressCallback onReceiveProgress,
    required CancelToken cancelToken,
  }) async {
    final int id;
    try {
      id = (await methodChannel.invokeMethod<int>('enqueueDownload', {
        'url': uri.toString(),
        'path': path,
        'title': title,
        'userAgent': browserUa,
      }))!;
    } on PlatformException catch (error) {
      commonPrint.log(
        'System download unavailable: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      throw const SystemDownloadException(null);
    }
    var lastReceived = -1;
    var lastProgressAt = DateTime.now();
    while (true) {
      await Future.any([
        Future<void>.delayed(_downloadPollInterval),
        cancelToken.whenCancel,
      ]);
      if (cancelToken.cancelError case final error?) {
        unawaited(removeDownload(id).catchError((_) {}));
        throw error;
      }
      final Map<String, Object?>? state;
      try {
        state = await methodChannel.invokeMapMethod<String, Object?>(
          'queryDownload',
          {'id': id},
        );
      } on PlatformException catch (error) {
        commonPrint.log(
          'System download query failed: ${compactError(error)}',
          logLevel: LogLevel.warning,
        );
        throw const SystemDownloadException(null);
      }
      if (state == null) {
        throw const SystemDownloadException(null);
      }
      final received = state['received'] as int;
      final total = state['total'] as int;
      if (received > lastReceived) {
        lastReceived = received;
        lastProgressAt = DateTime.now();
      }
      onReceiveProgress(received, total);
      final status = state['status'];
      if (status == _downloadSuccessful) {
        return;
      }
      if (status == _downloadFailed) {
        throw SystemDownloadException(state['reason'] as int?);
      }
      final stalledFor = DateTime.now().difference(lastProgressAt);
      if ((status == _downloadPaused &&
              stalledFor >= _downloadPausedStallTimeout) ||
          stalledFor >= _downloadProgressStallTimeout) {
        await removeDownload(id).catchError((_) {});
        throw SystemDownloadException(state['reason'] as int?);
      }
    }
  }

  Future<void> clearDownloads() async {
    await methodChannel.invokeMethod<bool>('clearDownloads');
  }

  Future<void> removeDownload(int id) async {
    await methodChannel.invokeMethod<bool>('removeDownload', {'id': id});
  }

  Future<bool> canRequestPackageInstalls() async =>
      await methodChannel.invokeMethod<bool>('canRequestPackageInstalls') ??
      true;

  Future<bool> openInstallPermissionSettings() async =>
      await methodChannel.invokeMethod<bool>('openInstallPermissionSettings') ??
      false;

  /// An accepted update ends this process before its status can arrive.
  Future<int?> installPackage(String path) {
    return methodChannel.invokeMethod<int>('installPackage', {'path': path});
  }

  Future<bool?> openAppSettings() async {
    if (!Platform.isAndroid) return false;
    return methodChannel.invokeMethod<bool>('openAppSettings');
  }

  Future<({bool user, bool system, bool root})> locateCaCertificate(
    List<int> der,
  ) async {
    final found = await methodChannel.invokeMapMethod<String, bool>(
      'locateCaCertificate',
      {'der': Uint8List.fromList(der)},
    );
    return (
      user: found?['user'] == true,
      system: found?['system'] == true,
      root: found?['root'] == true,
    );
  }

  /// Null when su was denied.
  Future<MitmInstallOutcome?> installCaCertificateWithRoot(
    List<int> der,
  ) async {
    final outcome = await methodChannel.invokeMethod<String>(
      'installCaCertificateWithRoot',
      {'der': Uint8List.fromList(der)},
    );
    return switch (outcome) {
      'installed' => MitmInstallOutcome.installed,
      'untilReboot' => MitmInstallOutcome.untilReboot,
      _ => null,
    };
  }

  Future<bool> hasRootAccess() => _invokeBoolSafe('hasRootAccess');

  Future<bool> removeCaCertificateWithRoot(List<int> der) async {
    final removed = await methodChannel.invokeMethod<bool>(
      'removeCaCertificateWithRoot',
      {'der': Uint8List.fromList(der)},
    );
    return removed == true;
  }

  /// Saves [der] to Downloads where Android no longer takes it from an app;
  /// null when the system's installer would not open.
  Future<MitmInstallOutcome?> installCaCertificate(
    List<int> der, {
    required String name,
    required String fileName,
  }) async {
    final outcome = await methodChannel.invokeMethod<String>(
      'installCaCertificate',
      {'der': Uint8List.fromList(der), 'name': name, 'fileName': fileName},
    );
    return switch (outcome) {
      'prompted' => MitmInstallOutcome.prompted,
      'saved' => MitmInstallOutcome.saved,
      _ => null,
    };
  }

  Future<bool?> openCertificateSettings({bool userCredentials = false}) {
    return methodChannel.invokeMethod<bool>('openCertificateSettings', {
      'userCredentials': userCredentials,
    });
  }

  Future<AppExitInfo?> getLastExitInfo() async {
    try {
      final raw = await methodChannel
          .invokeMapMethod<String, Object?>('getLastExitInfo')
          .timeout(_platformProbeTimeout);
      return AppExitInfo.fromJson(raw);
    } catch (error) {
      commonPrint.log(
        'Failed to read the last process exit info: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<Map<Object?, Object?>?> _invokeMapSafe(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await methodChannel.invokeMapMethod<Object?, Object?>(
        method,
        arguments,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> _invokeBoolSafe(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await methodChannel.invokeMethod<bool>(method, arguments) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> _invokeStringSafe(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await methodChannel.invokeMethod<String>(method, arguments);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<BankPrivacyResult> _invokeBankPrivacyAction(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final raw = await _invokeMapSafe(method, arguments);
    if (raw == null) {
      return const BankPrivacyResult.unavailable();
    }
    return BankPrivacyResult.fromMap(raw);
  }

  Future<ShizukuTetherStatus> _invokeTetherStatus(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final raw = await _invokeMapSafe(method, arguments);
    return ShizukuTetherStatus.fromMap(raw);
  }

  Future<bool> syncAutoVpnSettings({
    required bool onCellular,
    required bool offWifi,
    required bool startOnBoot,
    required bool trustedWifiOnly,
    required bool onUntrustedWifi,
    required List<String> trustedSsids,
    bool standbyOnWifi = false,
  }) => _invokeBoolSafe('syncAutoVpnSettings', {
    'onCellular': onCellular,
    'offWifi': offWifi,
    'startOnBoot': startOnBoot,
    'trustedWifiOnly': trustedWifiOnly,
    'onUntrustedWifi': onUntrustedWifi,
    'trustedSsids': trustedSsids,
    'standbyOnWifi': standbyOnWifi,
  });

  Future<void> notifyManualVpnAction({bool started = true}) async {
    await _invokeBoolSafe('notifyManualVpnAction', {'started': started});
  }

  Future<bool> setPrivacyScreenShield(bool enabled) =>
      _invokeBoolSafe('setPrivacyScreenShield', {'enabled': enabled});

  Future<int> consumeCleanedUpdateBytes() async {
    try {
      return await methodChannel.invokeMethod<int>(
            'consumeCleanedUpdateBytes',
          ) ??
          0;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }

  // ---- Bank Privacy & Developer Stealth ----

  Future<BankPrivacyStatus> getBankPrivacyStatus() async {
    final raw = await _invokeMapSafe('getBankPrivacyStatus');
    if (raw == null) return const BankPrivacyStatus.unsupported();
    return BankPrivacyStatus.fromMap(raw);
  }

  Future<BankPrivacyResult> enableBankPrivacy({
    String? mode,
    bool persistMode = true,
  }) => _invokeBankPrivacyAction('enableBankPrivacy', {
    'mode': ?mode,
    'persistMode': persistMode,
  });

  Future<BankPrivacyResult> disableBankPrivacy() =>
      _invokeBankPrivacyAction('disableBankPrivacy');

  Future<BankPrivacyResult> setBankStealthModePreference(String mode) =>
      _invokeBankPrivacyAction('setBankStealthModePreference', {'mode': mode});

  Future<BankPrivacyResult> setDeveloperPrivacyFlag({
    required String flag,
    required bool enabled,
  }) => _invokeBankPrivacyAction('setDeveloperPrivacyFlag', {
    'flag': flag,
    'enabled': enabled,
  });

  Future<BankPrivacyResult> setBankAutoRestoreMinutes(int minutes) =>
      _invokeBankPrivacyAction('setBankAutoRestoreMinutes', {
        'minutes': minutes,
      });

  Future<BankPrivacyResult> launchBankAppWithStealth({
    required String packageName,
    String label = '',
  }) => _invokeBankPrivacyAction('launchBankAppWithStealth', {
    'packageName': packageName,
    'label': label,
  });

  Future<BankPrivacyResult> pinSafeBankShortcut({
    required String packageName,
    String label = '',
  }) => _invokeBankPrivacyAction('pinSafeBankShortcut', {
    'packageName': packageName,
    'label': label,
  });

  Future<BankPrivacyResult> setBankCustomSafeApp({
    required String packageName,
    required bool added,
  }) => _invokeBankPrivacyAction('setBankCustomSafeApp', {
    'packageName': packageName,
    'added': added,
  });

  Future<BankPrivacyResult> setBankPersistentGuard(bool enabled) =>
      _invokeBankPrivacyAction('setBankPersistentGuard', {'enabled': enabled});

  Future<BankPrivacyResult> grantBankUsageAccess() =>
      _invokeBankPrivacyAction('grantBankUsageAccess');

  Future<bool> openUsageAccessSettings() =>
      _invokeBoolSafe('openUsageAccessSettings');

  Future<bool> openAccessibilitySettings() =>
      _invokeBoolSafe('openAccessibilitySettings');

  Future<String?> exportBankPrivacyState() =>
      _invokeStringSafe('exportBankPrivacyState');

  Future<bool> importBankPrivacyState(String rawJson) =>
      _invokeBoolSafe('importBankPrivacyState', {'rawJson': rawJson});

  Future<bool> openDeveloperOptions() =>
      _invokeBoolSafe('openDeveloperOptions');

  Future<BankPrivacyResult> autoGrantBankPermissionViaAdb() =>
      _invokeBankPrivacyAction('autoGrantBankPermissionViaAdb');

  // ---- Home Widget & Misc Native Bridges ----

  Future<bool> updateWidgetState({
    required String profileName,
    required String activeNode,
    int? activeDelayMs,
    int? onlineDevices,
    int? deviceLimit,
    int? expireEpochSec,
    String securityLevel = 'safe',
    int securityScore = 100,
    bool speedBoost = false,
    bool expiryAlertsEnabled = true,
    bool optimize4gPreset = false,
    bool autoDecoySni = false,
  }) => _invokeBoolSafe('updateWidgetState', {
    'profileName': profileName,
    'activeNode': activeNode,
    'activeDelayMs': activeDelayMs,
    'onlineDevices': onlineDevices,
    'deviceLimit': deviceLimit,
    'expireEpochSec': expireEpochSec,
    'securityLevel': securityLevel,
    'securityScore': securityScore,
    'speedBoost': speedBoost,
    'expiryAlertsEnabled': expiryAlertsEnabled,
    'optimize4gPreset': optimize4gPreset,
    'autoDecoySni': autoDecoySni,
  });

  Future<bool> canPinHomeWidget() => _invokeBoolSafe('canPinHomeWidget');

  Future<bool> pinHomeWidget() => _invokeBoolSafe('pinHomeWidget');

  Future<bool> setAppLocale(String? localeTag) =>
      _invokeBoolSafe('setAppLocale', {'locale': localeTag ?? ''});

  Future<bool> showAlertNotification({
    required int id,
    required String title,
    required String body,
  }) => _invokeBoolSafe('showAlertNotification', {
    'id': id,
    'title': title,
    'body': body,
  });

  Future<bool> openApnSettings() => _invokeBoolSafe('openApnSettings');

  Future<bool> openDateSettings() => _invokeBoolSafe('openDateSettings');

  Future<bool> setAutoFailover(bool enabled) =>
      _invokeBoolSafe('setAutoFailover', {'enabled': enabled});

  // ---- Carrier Probe, OEM Compat & Wireless ADB Pairing ----

  Future<Map<Object?, Object?>?> probeCarrierPlans() =>
      _invokeMapSafe('probeCarrierPlans');

  Future<Map<Object?, Object?>?> probeCustomCarrierHost(String host) =>
      _invokeMapSafe('probeCustomCarrierHost', {'host': host});

  Future<Map<Object?, Object?>?> getOemCompatInfo() =>
      _invokeMapSafe('getOemCompatInfo');

  Future<bool> openOemBackgroundSettings() =>
      _invokeBoolSafe('openOemBackgroundSettings');

  Future<bool> setRootHotspotShare(bool enabled) =>
      _invokeBoolSafe('setRootHotspotShare', {'enabled': enabled});

  Future<bool> isRootHotspotActive() => _invokeBoolSafe('isRootHotspotActive');

  Future<Map<Object?, Object?>?> startAdbPairing() =>
      _invokeMapSafe('startAdbPairing');

  Future<bool> cancelAdbPairing() => _invokeBoolSafe('cancelAdbPairing');

  Future<Map<Object?, Object?>?> submitAdbPairingCode({
    required String code,
    String? host,
    int? port,
  }) => _invokeMapSafe('submitAdbPairingCode', {
    'code': code,
    if (host != null && host.isNotEmpty) 'host': host,
    if (port != null && port > 0) 'port': port,
  });

  Future<Map<Object?, Object?>?> getAdbPairingStatus() =>
      _invokeMapSafe('getAdbPairingStatus');

  Future<bool> openWirelessDebuggingSettings() =>
      _invokeBoolSafe('openWirelessDebuggingSettings');

  Future<bool> openVpnSettings() => _invokeBoolSafe('openVpnSettings');

  // ---- Shizuku / ADB / Root VPN Hotspot Tethering ----

  Future<ShizukuTetherStatus> getShizukuTetherStatus() =>
      _invokeTetherStatus('getShizukuTetherStatus');

  Future<bool> requestShizukuPermission() =>
      _invokeBoolSafe('requestShizukuPermission');

  Future<bool> requestTetherRootAccess() =>
      _invokeBoolSafe('requestTetherRootAccess');

  Future<bool> setPreferredShareMode(String mode) =>
      _invokeBoolSafe('setPreferredShareMode', {'mode': mode});

  Future<bool> isVpnReadyForTether() => _invokeBoolSafe('isVpnReadyForTether');

  Future<bool> openShizukuApp() => _invokeBoolSafe('openShizukuApp');

  Future<ShizukuTetherActionResult> startShizukuTether({
    bool? includeUsb,
  }) async => ShizukuTetherActionResult.fromMap(
    await _invokeMapSafe('startShizukuTether', {'includeUsb': ?includeUsb}),
  );

  Future<ShizukuTetherStatus> stopShizukuTether() =>
      _invokeTetherStatus('stopShizukuTether');

  Future<ShizukuTetherStatus> setWaitHotspotMode({
    required bool enabled,
    required String mode,
  }) => _invokeTetherStatus('setWaitHotspotMode', {
    'enabled': enabled,
    'mode': mode,
  });

  Future<ShizukuTetherStatus> startSystemHotspotNow() =>
      _invokeTetherStatus('startSystemHotspotNow');

  Future<ShizukuTetherStatus> setAdbTcpMode({
    required bool enabled,
    int? port,
  }) =>
      _invokeTetherStatus('setAdbTcpMode', {'enabled': enabled, 'port': ?port});

  Future<ShizukuTetherStatus> syncAutoShareOnVpn({
    bool? autoShareOnVpn,
    bool? includeUsb,
  }) => _invokeTetherStatus('syncAutoShareOnVpn', {
    'autoShareOnVpn': ?autoShareOnVpn,
    'includeUsb': ?includeUsb,
  });

  Future<ShizukuTetherStatus> setTetherStrictKillSwitch({
    required bool enabled,
  }) => _invokeTetherStatus('setTetherStrictKillSwitch', {'enabled': enabled});

  Future<bool> prepareHotspotForVpnRestart() =>
      _invokeBoolSafe('prepareHotspotForVpnRestart');

  Future<ShizukuTetherStatus> setHotspotClientLimit({
    required String mac,
    required int timeLimitMinutes,
    required int dataLimitMb,
    String? nickname,
  }) => _invokeTetherStatus('setHotspotClientLimit', {
    'mac': mac,
    'timeLimitMinutes': timeLimitMinutes,
    'dataLimitMb': dataLimitMb,
    'nickname': ?nickname,
  });

  Future<ShizukuTetherStatus> setHotspotClientBlocked({
    required String mac,
    required bool blocked,
    bool resetTodayQuota = false,
  }) => _invokeTetherStatus('setHotspotClientBlocked', {
    'mac': mac,
    'blocked': blocked,
    'resetTodayQuota': resetTodayQuota,
  });

  Future<ShizukuTetherStatus> clearHotspotClientHistory({String? dayKey}) =>
      _invokeTetherStatus('clearHotspotClientHistory', {'dayKey': ?dayKey});

  Future<ShizukuTetherStatus> setHotspotAutomationConfig(
    HotspotAutomationConfig config,
  ) => _invokeTetherStatus('setHotspotAutomationConfig', config.toMap());

  Future<SoftApConfigData> getSoftApConfig() async =>
      SoftApConfigData.fromMap(await _invokeMapSafe('getSoftApConfig'));

  Future<SoftApConfigData> updateSoftApConfig({
    required String ssid,
    required String passphrase,
    bool hidden = false,
    int? band,
    int? securityType,
    bool? wifi6Enabled,
  }) async => SoftApConfigData.fromMap(
    await _invokeMapSafe('updateSoftApConfig', {
      'ssid': ssid,
      'passphrase': passphrase,
      'hidden': hidden,
      'band': ?band,
      'securityType': ?securityType,
      'wifi6Enabled': ?wifi6Enabled,
    }),
  );

  Future<AdbDiagnosticReport> runAdbDiagnostic() async =>
      AdbDiagnosticReport.fromMap(await _invokeMapSafe('runAdbDiagnostic'));

  Future<String?> exportHotspotState() =>
      _invokeStringSafe('exportHotspotState');

  Future<({bool ok, ShizukuTetherStatus status})> importHotspotState(
    String rawState,
  ) async {
    final raw = await _invokeMapSafe('importHotspotState', {'raw': rawState});
    final statusRaw = raw?['status'];
    return (
      ok: raw?['ok'] == true,
      status: statusRaw is Map
          ? ShizukuTetherStatus.fromMap(statusRaw)
          : const ShizukuTetherStatus.unsupported(),
    );
  }

  Future<CellularIpResetResult> resetCellularIp({
    bool airplaneMode = true,
    int holdMs = 3200,
  }) async => CellularIpResetResult.fromMap(
    await _invokeMapSafe('resetCellularIp', {
      'airplaneMode': airplaneMode,
      'holdMs': holdMs,
    }),
  );

  Future<bool> openTetheringSettings() =>
      _invokeBoolSafe('openTetheringSettings');

  Future<String> getHotspotLanGatewayIp() async =>
      (await _invokeStringSafe('getHotspotLanGatewayIp'))?.trim() ?? '';
}

List<Package> _parsePackages(String raw) => {
  for (final item in json.decode(raw) as List<dynamic>) Package.fromJson(item),
}.toList();

List<String> _parsePackageNames(String raw) => [
  for (final item in json.decode(raw) as List<dynamic>) item.toString(),
];

final app = system.isAndroid ? App() : null;

// Android's host name is "localhost".
Future<List<String>> readDeviceNames() async =>
    await app?.getDeviceNames() ?? hostDeviceNames(Platform.localHostname);

List<String> hostDeviceNames(String hostName) => [hostName.split('.').first];
