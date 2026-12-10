import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:dio/dio.dart' show CancelToken, ProgressCallback;
import 'package:fl_clash/common/boot_record.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:rust_api/rust_api.dart' show NetworkState;

const _platformProbeTimeout = Duration(seconds: 2);

// The status codes of Android's PackageInstaller and DownloadManager.
const _packageInstallSucceeded = 0;
const _packageInstallAborted = 3;
const _downloadSuccessful = 8;
const _downloadFailed = 16;
const _downloadPollInterval = Duration(milliseconds: 500);
const _defaultBankGrantCommand =
    'pm grant $packageName android.permission.WRITE_SECURE_SETTINGS';
const _defaultBankAdbGrantCommand = 'adb shell $_defaultBankGrantCommand';

@immutable
class BankPrivacyStatus {
  const BankPrivacyStatus({
    required this.supported,
    required this.sdkInt,
    required this.hasWriteSecureSettings,
    required this.developerOptionsEnabled,
    required this.usbDebuggingEnabled,
    required this.wirelessDebuggingEnabled,
    required this.exposedCount,
    required this.isBankSafe,
    required this.debugOnlyHidden,
    required this.stealthMode,
    required this.stealthActive,
    required this.grantCommand,
    required this.adbGrantCommand,
    this.adbPaired = false,
    this.canAutoGrant = false,
    this.oem = 'standard',
  });

  const BankPrivacyStatus.unsupported()
    : supported = false,
      sdkInt = 0,
      hasWriteSecureSettings = false,
      developerOptionsEnabled = false,
      usbDebuggingEnabled = false,
      wirelessDebuggingEnabled = false,
      exposedCount = 0,
      isBankSafe = false,
      debugOnlyHidden = false,
      stealthMode = 'debug_only',
      stealthActive = false,
      grantCommand = _defaultBankGrantCommand,
      adbGrantCommand = _defaultBankAdbGrantCommand,
      adbPaired = false,
      canAutoGrant = false,
      oem = 'standard';

  factory BankPrivacyStatus.fromMap(Map<Object?, Object?> raw) {
    return BankPrivacyStatus(
      supported: raw['supported'] != false,
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      hasWriteSecureSettings: raw['hasWriteSecureSettings'] == true,
      developerOptionsEnabled: raw['developerOptionsEnabled'] == true,
      usbDebuggingEnabled: raw['usbDebuggingEnabled'] == true,
      wirelessDebuggingEnabled: raw['wirelessDebuggingEnabled'] == true,
      exposedCount: (raw['exposedCount'] as num?)?.toInt() ?? 0,
      isBankSafe: raw['isBankSafe'] == true,
      debugOnlyHidden: raw['debugOnlyHidden'] == true,
      stealthMode: raw['stealthMode']?.toString() ?? 'debug_only',
      stealthActive: raw['stealthActive'] == true,
      grantCommand: raw['grantCommand']?.toString() ?? _defaultBankGrantCommand,
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ?? _defaultBankAdbGrantCommand,
      adbPaired: raw['adbPaired'] == true,
      canAutoGrant: raw['canAutoGrant'] == true,
      oem: raw['oem']?.toString() ?? 'standard',
    );
  }

  final bool supported;
  final int sdkInt;
  final bool hasWriteSecureSettings;
  final bool developerOptionsEnabled;
  final bool usbDebuggingEnabled;
  final bool wirelessDebuggingEnabled;
  final int exposedCount;
  final bool isBankSafe;
  final bool debugOnlyHidden;
  final String stealthMode;
  final bool stealthActive;
  final String grantCommand;
  final String adbGrantCommand;
  final bool adbPaired;
  final bool canAutoGrant;
  final String oem;

  bool get isHiddenForCurrentMode =>
      stealthMode == 'full' ? isBankSafe : debugOnlyHidden;
}

@immutable
class BankPrivacyResult {
  const BankPrivacyResult({
    required this.ok,
    required this.permissionRequired,
    required this.grantCommand,
    required this.adbGrantCommand,
    this.message = '',
    this.error = '',
    this.status,
    this.alreadyGranted = false,
    this.needsPairing = false,
  });

  const BankPrivacyResult.unavailable()
    : ok = false,
      permissionRequired = false,
      grantCommand = _defaultBankGrantCommand,
      adbGrantCommand = _defaultBankAdbGrantCommand,
      message = '',
      error = '',
      status = null,
      alreadyGranted = false,
      needsPairing = false;

  factory BankPrivacyResult.fromMap(Map<Object?, Object?> raw) {
    final rawStatus = raw['status'];
    return BankPrivacyResult(
      ok: raw['ok'] == true,
      permissionRequired: raw['permissionRequired'] == true,
      grantCommand: raw['grantCommand']?.toString() ?? _defaultBankGrantCommand,
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ?? _defaultBankAdbGrantCommand,
      message: raw['message']?.toString() ?? '',
      error: raw['error']?.toString() ?? '',
      status: rawStatus is Map ? BankPrivacyStatus.fromMap(rawStatus) : null,
      alreadyGranted: raw['alreadyGranted'] == true,
      needsPairing: raw['needsPairing'] == true,
    );
  }

  final bool ok;
  final bool permissionRequired;
  final String grantCommand;
  final String adbGrantCommand;
  final String message;
  final String error;
  final BankPrivacyStatus? status;
  final bool alreadyGranted;
  final bool needsPairing;
}

bool packageInstallFailed(int status) =>
    status != _packageInstallSucceeded && status != _packageInstallAborted;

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

  Future<bool> isInstalledAppsPermissionGranted() async {
    return await methodChannel.invokeMethod<bool>(
          'isInstalledAppsPermissionGranted',
        ) ??
        true;
  }

  Future<bool> requestInstalledAppsPermission() async {
    return await methodChannel.invokeMethod<bool>(
          'requestInstalledAppsPermission',
        ) ??
        false;
  }

  /// Android 17 drops traffic between the app and the local network until the
  /// user grants this; earlier versions answer true.
  Future<bool> requestLocalNetworkPermission() async {
    return await methodChannel.invokeMethod<bool>(
          'requestLocalNetworkPermission',
        ) ??
        false;
  }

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
    while (true) {
      await Future.any([
        Future<void>.delayed(_downloadPollInterval),
        cancelToken.whenCancel,
      ]);
      if (cancelToken.cancelError case final error?) {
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
      onReceiveProgress(state['received'] as int, state['total'] as int);
      switch (state['status']) {
        case _downloadSuccessful:
          return;
        case _downloadFailed:
          throw SystemDownloadException(state['reason'] as int?);
      }
    }
  }

  Future<void> clearDownloads() async {
    await methodChannel.invokeMethod<bool>('clearDownloads');
  }

  Future<int> consumeCleanedUpdateBytes() async {
    if (!Platform.isAndroid) return 0;
    try {
      final bytes = await methodChannel.invokeMethod<int>(
        'consumeCleanedUpdateBytes',
      );
      return bytes ?? 0;
    } catch (_) {
      return 0;
    }
  }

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

  Future<bool> hasRootAccess() async {
    return await methodChannel.invokeMethod<bool>('hasRootAccess') ?? false;
  }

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

  Future<bool> syncAutoVpnSettings({
    required bool onCellular,
    required bool offWifi,
    required bool startOnBoot,
    required bool trustedWifiOnly,
    required bool onUntrustedWifi,
    required List<String> trustedSsids,
  }) async {
    try {
      final result = await methodChannel
          .invokeMethod<bool>('syncAutoVpnSettings', {
            'onCellular': onCellular,
            'offWifi': offWifi,
            'startOnBoot': startOnBoot,
            'trustedWifiOnly': trustedWifiOnly,
            'onUntrustedWifi': onUntrustedWifi,
            'trustedSsids': trustedSsids,
          });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> notifyManualVpnAction({required bool started}) async {
    try {
      await methodChannel.invokeMethod<bool>('notifyManualVpnAction', {
        'started': started,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<bool> setPrivacyScreenShield(bool enabled) async {
    try {
      final result = await methodChannel.invokeMethod<bool>(
        'setPrivacyScreenShield',
        {'enabled': enabled},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<int> consumeCleanedUpdateBytes() async {
    try {
      final result = await methodChannel.invokeMethod<int>(
        'consumeCleanedUpdateBytes',
      );
      return result ?? 0;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }

  Future<BankPrivacyStatus> getBankPrivacyStatus() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'getBankPrivacyStatus',
      );
      if (raw == null) {
        return const BankPrivacyStatus.unsupported();
      }
      return BankPrivacyStatus.fromMap(raw);
    } on MissingPluginException {
      return const BankPrivacyStatus.unsupported();
    } on PlatformException {
      return const BankPrivacyStatus.unsupported();
    }
  }

  Future<BankPrivacyResult> enableBankPrivacy({String? mode}) async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'enableBankPrivacy',
        {'mode': ?mode},
      );
      if (raw == null) {
        return const BankPrivacyResult.unavailable();
      }
      return BankPrivacyResult.fromMap(raw);
    } on MissingPluginException {
      return const BankPrivacyResult.unavailable();
    } on PlatformException {
      return const BankPrivacyResult.unavailable();
    }
  }

  Future<BankPrivacyResult> disableBankPrivacy() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'disableBankPrivacy',
      );
      if (raw == null) {
        return const BankPrivacyResult.unavailable();
      }
      return BankPrivacyResult.fromMap(raw);
    } on MissingPluginException {
      return const BankPrivacyResult.unavailable();
    } on PlatformException {
      return const BankPrivacyResult.unavailable();
    }
  }

  Future<String?> exportBankPrivacyState() async {
    try {
      return await methodChannel.invokeMethod<String>('exportBankPrivacyState');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> importBankPrivacyState(String rawJson) async {
    try {
      final result = await methodChannel.invokeMethod<bool>(
        'importBankPrivacyState',
        {'rawJson': rawJson},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> openDeveloperOptions() async {
    try {
      final result = await methodChannel.invokeMethod<bool>(
        'openDeveloperOptions',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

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
  }) async {
    try {
      final result = await methodChannel
          .invokeMethod<bool>('updateWidgetState', {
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
          });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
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

  Future<BankPrivacyResult> autoGrantBankPermissionViaAdb() async {
    final raw = await _invokeMapSafe('autoGrantBankPermissionViaAdb');
    if (raw == null) {
      return const BankPrivacyResult.unavailable();
    }
    return BankPrivacyResult.fromMap(raw);
  }

  Future<bool> openWirelessDebuggingSettings() =>
      _invokeBoolSafe('openWirelessDebuggingSettings');

  Future<bool> openVpnSettings() => _invokeBoolSafe('openVpnSettings');

  Future<bool> canPinHomeWidget() => _invokeBoolSafe('canPinHomeWidget');

  Future<bool> pinHomeWidget() => _invokeBoolSafe('pinHomeWidget');
}

List<Package> _parsePackages(String raw) {
  final decoded = json.decode(raw) as List<dynamic>;
  return {for (final item in decoded) Package.fromJson(item)}.toList();
}

List<String> _parsePackageNames(String raw) {
  final decoded = json.decode(raw) as List<dynamic>;
  return [for (final item in decoded) item.toString()];
}

final app = system.isAndroid ? App() : null;

// Android's host name is "localhost".
Future<List<String>> readDeviceNames() async =>
    await app?.getDeviceNames() ?? hostDeviceNames(Platform.localHostname);

List<String> hostDeviceNames(String hostName) => [hostName.split('.').first];
