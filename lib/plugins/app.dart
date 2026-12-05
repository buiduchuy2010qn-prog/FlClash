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
const _downloadPollInterval = Duration(milliseconds: 250);

bool packageInstallFailed(int status) =>
    status != _packageInstallSucceeded && status != _packageInstallAborted;

bool packageInstallAborted(int status) => status == _packageInstallAborted;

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
      final state = await methodChannel.invokeMapMethod<String, Object?>(
        'queryDownload',
        {'id': id},
      );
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

  Future<int> clearDownloads() async {
    return await methodChannel.invokeMethod<int>('clearDownloads') ?? 0;
  }

  Future<int> consumeCleanedUpdateBytes() async {
    const method = 'consumeCleanedUpdateBytes';
    return await methodChannel.invokeMethod<int>(method) ?? 0;
  }

  /// An accepted update ends this process before its status can arrive.
  Future<int?> installPackage(String path) {
    return methodChannel.invokeMethod<int>('installPackage', {'path': path});
  }

  Future<bool?> openAppSettings() async {
    if (!Platform.isAndroid) return false;
    return methodChannel.invokeMethod<bool>('openAppSettings');
  }

  Future<bool> openVpnSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openVpnSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setSecureScreen(bool enabled) async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('setSecureScreen', {
            'enabled': enabled,
          }) ??
          false;
    } catch (_) {
      return false;
    }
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

  Future<void> syncAutoVpnSettings({
    required bool onCellular,
    required bool offWifi,
    required bool startOnBoot,
    bool? trustedWifiOnly,
    bool? onUntrustedWifi,
    List<String>? trustedSsids,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await methodChannel.invokeMethod<bool>('syncAutoVpnSettings', {
        'onCellular': onCellular,
        'offWifi': offWifi,
        'startOnBoot': startOnBoot,
        'trustedWifiOnly': ?trustedWifiOnly,
        'onUntrustedWifi': ?onUntrustedWifi,
        'trustedSsids': ?trustedSsids,
      });
    } catch (_) {}
  }

  Future<void> notifyManualVpnAction() async {
    if (!Platform.isAndroid) return;
    try {
      await methodChannel.invokeMethod<bool>('notifyManualVpnAction');
    } catch (_) {}
  }

  Future<bool> setRootHotspotShare(bool enabled) async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('setRootHotspotShare', {
            'enabled': enabled,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> getRootHotspotStatus() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('getRootHotspotStatus') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showAlertNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('showAlertNotification', {
            'id': id,
            'title': title,
            'body': body,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> updateHomeWidget({
    required String profileName,
    required String activeNode,
    required int? activeDelayMs,
    required int? onlineDevices,
    required int? deviceLimit,
    required int? expireEpochSec,
    required String securityLevel,
    required int securityScore,
    required bool speedBoost,
    required bool expiryAlertsEnabled,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await methodChannel.invokeMethod<bool>('updateHomeWidget', {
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
    } catch (_) {}
  }

  Future<bool> pinHomeWidget() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('pinHomeWidget') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canPinHomeWidget() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('canPinHomeWidget') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuTetherStatus> getShizukuTetherStatus() async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'getShizukuTetherStatus',
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<bool> requestShizukuPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'requestShizukuPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openShizukuApp() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openShizukuApp') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuTetherActionResult> startShizukuTether({
    bool? includeUsb,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherActionResult(ok: false, error: 'unsupported');
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'startShizukuTether',
        {'includeUsb': ?includeUsb},
      );
      final ok = raw?['ok'] == true;
      final statusRaw = raw?['status'];
      return ShizukuTetherActionResult(
        ok: ok,
        error: raw?['error']?.toString() ?? '',
        message: raw?['message']?.toString() ?? '',
        status: statusRaw is Map
            ? ShizukuTetherStatus.fromMap(Map<String, dynamic>.from(statusRaw))
            : null,
      );
    } catch (e) {
      return ShizukuTetherActionResult(
        ok: false,
        error: 'invoke_failed',
        message: e.toString(),
      );
    }
  }

  Future<ShizukuTetherStatus> stopShizukuTether() async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'stopShizukuTether',
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> setAdbTcpMode({
    required bool enabled,
    int? port,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setAdbTcpMode',
        {'enabled': enabled, 'port': ?port},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> syncAutoShareOnVpn({
    bool? autoShareOnVpn,
    bool? includeUsb,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'syncAutoShareOnVpn',
        {'autoShareOnVpn': ?autoShareOnVpn, 'includeUsb': ?includeUsb},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> setTetherStrictKillSwitch({
    required bool enabled,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setTetherStrictKillSwitch',
        {'enabled': enabled},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<bool> prepareHotspotForVpnRestart() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'prepareHotspotForVpnRestart',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuTetherStatus> setHotspotClientLimit({
    required String mac,
    required int timeLimitMinutes,
    required int dataLimitMb,
    String? nickname,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel
          .invokeMapMethod<String, dynamic>('setHotspotClientLimit', {
            'mac': mac,
            'timeLimitMinutes': timeLimitMinutes,
            'dataLimitMb': dataLimitMb,
            'nickname': ?nickname,
          });
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> setHotspotClientBlocked({
    required String mac,
    required bool blocked,
    bool resetTodayQuota = false,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setHotspotClientBlocked',
        {'mac': mac, 'blocked': blocked, 'resetTodayQuota': resetTodayQuota},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> clearHotspotClientHistory({
    String? dayKey,
  }) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'clearHotspotClientHistory',
        {'dayKey': ?dayKey},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> setHotspotAutomationConfig(
    HotspotAutomationConfig config,
  ) async {
    if (!Platform.isAndroid) {
      return const ShizukuTetherStatus.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setHotspotAutomationConfig',
        config.toMap(),
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<SoftApConfigInfo> getSoftApConfig() async {
    if (!Platform.isAndroid) {
      return const SoftApConfigInfo.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'getSoftApConfig',
      );
      return SoftApConfigInfo.fromMap(raw);
    } catch (e) {
      return SoftApConfigInfo.unsupported(error: e.toString());
    }
  }

  Future<SoftApConfigInfo> updateSoftApConfig({
    required String ssid,
    required String passphrase,
    bool hidden = false,
  }) async {
    if (!Platform.isAndroid) {
      return const SoftApConfigInfo.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'updateSoftApConfig',
        {'ssid': ssid, 'passphrase': passphrase, 'hidden': hidden},
      );
      return SoftApConfigInfo.fromMap(raw);
    } catch (e) {
      return SoftApConfigInfo.unsupported(error: e.toString());
    }
  }

  Future<AdbDiagnosticResult> runAdbDiagnostic() async {
    if (!Platform.isAndroid) {
      return const AdbDiagnosticResult.unsupported();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'runAdbDiagnostic',
      );
      return AdbDiagnosticResult.fromMap(raw);
    } catch (_) {
      return const AdbDiagnosticResult.unsupported();
    }
  }

  Future<String?> exportHotspotState() async {
    if (!Platform.isAndroid) return null;
    try {
      return await methodChannel.invokeMethod<String>('exportHotspotState');
    } catch (_) {
      return null;
    }
  }

  Future<({bool ok, ShizukuTetherStatus status})> importHotspotState(
    String rawState,
  ) async {
    if (!Platform.isAndroid) {
      return (ok: false, status: const ShizukuTetherStatus.unsupported());
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'importHotspotState',
        {'raw': rawState},
      );
      final statusRaw = raw?['status'];
      return (
        ok: raw?['ok'] == true,
        status: statusRaw is Map
            ? ShizukuTetherStatus.fromMap(Map<String, dynamic>.from(statusRaw))
            : const ShizukuTetherStatus.unsupported(),
      );
    } catch (_) {
      return (ok: false, status: const ShizukuTetherStatus.unsupported());
    }
  }

  Future<AdbPairNotificationResult> startAdbPairNotification() async {
    if (!Platform.isAndroid) {
      return const AdbPairNotificationResult(shown: false);
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'startAdbPairNotification',
      );
      return AdbPairNotificationResult(
        shown: raw?['shown'] == true,
        host: raw?['host']?.toString(),
        port: (raw?['port'] as num?)?.toInt(),
      );
    } catch (_) {
      return const AdbPairNotificationResult(shown: false);
    }
  }

  Future<AdbPairResultData> pairAdbManual({
    required String code,
    String? host,
    int? port,
  }) async {
    if (!Platform.isAndroid) {
      return const AdbPairResultData(ok: false, message: 'Android only');
    }
    try {
      final raw = await methodChannel
          .invokeMapMethod<String, dynamic>('pairAdbManual', {
            'code': code,
            if (host != null && host.isNotEmpty) 'host': host,
            if (port != null && port > 0) 'port': port,
          });
      return AdbPairResultData(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        host: raw?['host']?.toString(),
        port: (raw?['port'] as num?)?.toInt(),
      );
    } catch (e) {
      return AdbPairResultData(ok: false, message: e.toString());
    }
  }

  Future<bool> openWirelessDebuggingSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'openWirelessDebuggingSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopAdbPairNotification() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'stopAdbPairNotification',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setAppLocale(String? localeTag) async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('setAppLocale', {
            'locale': localeTag ?? '',
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openDeveloperOptions() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openDeveloperOptions') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openOemBackgroundSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'openOemBackgroundSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<OemCompatStatus> getOemCompatStatus() async {
    if (!Platform.isAndroid) return const OemCompatStatus.standard();
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'getOemCompatStatus',
      );
      return OemCompatStatus.fromMap(raw);
    } catch (_) {
      return const OemCompatStatus.standard();
    }
  }

  Future<CarrierPlanProbeResult> probeCarrierPlans() async {
    if (!Platform.isAndroid) {
      return const CarrierPlanProbeResult.unavailable();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'probeCarrierPlans',
      );
      return CarrierPlanProbeResult.fromMap(raw);
    } catch (_) {
      return const CarrierPlanProbeResult.unavailable();
    }
  }

  Future<bool> openApnSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openApnSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openDateSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openDateSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<DeveloperPrivacyStatus> getDeveloperPrivacyStatus() async {
    if (!Platform.isAndroid) return const DeveloperPrivacyStatus.unsupported();
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'getDeveloperPrivacyStatus',
      );
      return DeveloperPrivacyStatus.fromMap(raw);
    } catch (_) {
      return const DeveloperPrivacyStatus.unsupported();
    }
  }

  Future<DeveloperPrivacyActionResult> setBankStealthMode(
    bool hide, {
    String? mode,
  }) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setBankStealthMode',
        {'hide': hide, 'mode': ?mode},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> setBankStealthModePreference(
    String mode,
  ) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setBankStealthModePreference',
        {'mode': mode},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> setDeveloperPrivacyFlag({
    required String flag,
    required bool enabled,
  }) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setDeveloperPrivacyFlag',
        {'flag': flag, 'enabled': enabled},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> grantDeveloperPrivacyPermission() async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'grantDeveloperPrivacyPermission',
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> setBankAutoRestoreMinutes(
    int minutes,
  ) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setBankAutoRestoreMinutes',
        {'minutes': minutes},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> launchBankAppWithStealth({
    required String packageName,
    String label = '',
  }) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'launchBankAppWithStealth',
        {'packageName': packageName, 'label': label},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> pinSafeBankShortcut({
    required String packageName,
    String label = '',
  }) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'pinSafeBankShortcut',
        {'packageName': packageName, 'label': label},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> setBankCustomSafeApp({
    required String packageName,
    required bool added,
  }) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'setBankCustomSafeApp',
        {'packageName': packageName, 'added': added},
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<bool> openAccessibilitySettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'openAccessibilitySettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> exportBankPrivacyState() async {
    if (!Platform.isAndroid) return null;
    try {
      return await methodChannel.invokeMethod<String>('exportBankPrivacyState');
    } catch (_) {
      return null;
    }
  }

  Future<bool> importBankPrivacyState(String rawJson) async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('importBankPrivacyState', {
            'rawJson': rawJson,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<DeveloperPrivacyActionResult> _invokeDeveloperPrivacyAction(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    if (!Platform.isAndroid) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'Android only',
      );
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        method,
        arguments,
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(
                Map<String, dynamic>.from(statusRaw),
              )
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  /// Enables or disables the continuous Bank Guard notification service.
  Future<DeveloperPrivacyActionResult> setBankPersistentGuard(bool enabled) =>
      _invokeDeveloperPrivacyAction('setBankPersistentGuard', {
        'enabled': enabled,
      });

  /// Requests Usage Access (`PACKAGE_USAGE_STATS`) via ADB/Shizuku or opens settings.
  Future<DeveloperPrivacyActionResult> grantBankUsageAccess() =>
      _invokeDeveloperPrivacyAction('grantBankUsageAccess');

  /// Opens Android Usage Access settings for this app.
  Future<bool> openUsageAccessSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>(
            'openUsageAccessSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<CustomCarrierHostProbeResult> probeCustomCarrierHost(
    String host,
  ) async {
    if (!Platform.isAndroid) {
      return const CustomCarrierHostProbeResult.unavailable();
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'probeCustomCarrierHost',
        {'host': host},
      );
      return CustomCarrierHostProbeResult.fromMap(raw);
    } catch (_) {
      return const CustomCarrierHostProbeResult.unavailable();
    }
  }

  Future<bool> openTetheringSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await methodChannel.invokeMethod<bool>('openTetheringSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String> getHotspotLanGatewayIp() async {
    if (!Platform.isAndroid) return '';
    try {
      return (await methodChannel.invokeMethod<String>(
            'getHotspotLanGatewayIp',
          ))?.trim() ??
          '';
    } catch (_) {
      return '';
    }
  }

  Future<CellularIpResetResult> resetCellularIp({
    bool airplaneMode = false,
    int holdMs = 1800,
  }) async {
    if (!Platform.isAndroid) {
      return const CellularIpResetResult(ok: false, error: 'Android only');
    }
    try {
      final raw = await methodChannel.invokeMapMethod<String, dynamic>(
        'resetCellularIp',
        {'airplaneMode': airplaneMode, 'holdMs': holdMs},
      );
      return CellularIpResetResult.fromMap(raw);
    } catch (e) {
      return CellularIpResetResult(ok: false, error: e.toString());
    }
  }
}

class TetherConnectedClient {
  const TetherConnectedClient({
    required this.ip,
    required this.mac,
    required this.hostname,
    this.nickname = '',
    this.onlineSeconds = 0,
    this.rxBytes = 0,
    this.txBytes = 0,
    this.estimatedTraffic = false,
    this.timeLimitMinutes = 0,
    this.dataLimitMb = 0,
    this.blocked = false,
    this.blockReason = '',
    this.firstSeenMs = 0,
    this.lastSeenMs = 0,
    this.sessionCount = 1,
  });

  factory TetherConnectedClient.fromMap(Map<String, dynamic> raw) {
    return TetherConnectedClient(
      ip: raw['ip']?.toString().trim() ?? '',
      mac: raw['mac']?.toString().trim() ?? '',
      hostname: raw['hostname']?.toString().trim() ?? '',
      nickname: raw['nickname']?.toString().trim() ?? '',
      onlineSeconds: (raw['onlineSeconds'] as num?)?.toInt() ?? 0,
      rxBytes: (raw['rxBytes'] as num?)?.toInt() ?? 0,
      txBytes: (raw['txBytes'] as num?)?.toInt() ?? 0,
      estimatedTraffic: raw['estimatedTraffic'] == true,
      timeLimitMinutes: (raw['timeLimitMinutes'] as num?)?.toInt() ?? 0,
      dataLimitMb: (raw['dataLimitMb'] as num?)?.toInt() ?? 0,
      blocked: raw['blocked'] == true,
      blockReason: raw['blockReason']?.toString().trim() ?? '',
      firstSeenMs: (raw['firstSeenMs'] as num?)?.toInt() ?? 0,
      lastSeenMs: (raw['lastSeenMs'] as num?)?.toInt() ?? 0,
      sessionCount: (raw['sessionCount'] as num?)?.toInt() ?? 1,
    );
  }

  final String ip;
  final String mac;
  final String hostname;
  final String nickname;
  final int onlineSeconds;
  final int rxBytes;
  final int txBytes;
  final bool estimatedTraffic;
  final int timeLimitMinutes;
  final int dataLimitMb;
  final bool blocked;
  final String blockReason;
  final int firstSeenMs;
  final int lastSeenMs;
  final int sessionCount;

  int get totalBytes => rxBytes + txBytes;

  bool get hasLimits => timeLimitMinutes > 0 || dataLimitMb > 0;

  String get normalizedMac => mac.trim().toLowerCase();

  bool get canControlByMac =>
      normalizedMac.isNotEmpty && !normalizedMac.startsWith('ip:');

  String get displayTitle {
    if (nickname.isNotEmpty) return nickname;
    if (hostname.isNotEmpty) return hostname;
    if (ip.isNotEmpty) return ip;
    return mac.toUpperCase();
  }
}

class TetherDailyHistoryDay {
  const TetherDailyHistoryDay({
    required this.dayKey,
    required this.deviceCount,
    required this.totalBytes,
    required this.totalOnlineSeconds,
    this.devices = const [],
  });

  factory TetherDailyHistoryDay.fromMap(Map<String, dynamic> raw) {
    final devicesRaw = raw['devices'];
    final devices = <TetherConnectedClient>[
      if (devicesRaw is List)
        for (final entry in devicesRaw)
          if (entry is Map)
            TetherConnectedClient.fromMap(Map<String, dynamic>.from(entry)),
    ];
    return TetherDailyHistoryDay(
      dayKey: raw['dayKey']?.toString().trim() ?? '',
      deviceCount: (raw['deviceCount'] as num?)?.toInt() ?? devices.length,
      totalBytes: (raw['totalBytes'] as num?)?.toInt() ?? 0,
      totalOnlineSeconds: (raw['totalOnlineSeconds'] as num?)?.toInt() ?? 0,
      devices: devices,
    );
  }

  final String dayKey;
  final int deviceCount;
  final int totalBytes;
  final int totalOnlineSeconds;
  final List<TetherConnectedClient> devices;
}

class HotspotAutomationConfig {
  const HotspotAutomationConfig({
    this.notifyNewClient = true,
    this.guestTimeLimitMinutes = 0,
    this.guestDataLimitMb = 0,
    this.warnAt80Percent = true,
    this.batteryGuardPercent = 0,
    this.sleepTimerEndMs = 0,
    this.idleAutoStopMinutes = 0,
  });

  factory HotspotAutomationConfig.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const HotspotAutomationConfig();
    return HotspotAutomationConfig(
      notifyNewClient: raw['notifyNewClient'] != false,
      guestTimeLimitMinutes:
          (raw['guestTimeLimitMinutes'] as num?)?.toInt() ?? 0,
      guestDataLimitMb: (raw['guestDataLimitMb'] as num?)?.toInt() ?? 0,
      warnAt80Percent: raw['warnAt80Percent'] != false,
      batteryGuardPercent: (raw['batteryGuardPercent'] as num?)?.toInt() ?? 0,
      sleepTimerEndMs: (raw['sleepTimerEndMs'] as num?)?.toInt() ?? 0,
      idleAutoStopMinutes: (raw['idleAutoStopMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  final bool notifyNewClient;
  final int guestTimeLimitMinutes;
  final int guestDataLimitMb;
  final bool warnAt80Percent;
  final int batteryGuardPercent;
  final int sleepTimerEndMs;
  final int idleAutoStopMinutes;

  HotspotAutomationConfig copyWith({
    bool? notifyNewClient,
    int? guestTimeLimitMinutes,
    int? guestDataLimitMb,
    bool? warnAt80Percent,
    int? batteryGuardPercent,
    int? sleepTimerEndMs,
    int? idleAutoStopMinutes,
  }) {
    return HotspotAutomationConfig(
      notifyNewClient: notifyNewClient ?? this.notifyNewClient,
      guestTimeLimitMinutes:
          guestTimeLimitMinutes ?? this.guestTimeLimitMinutes,
      guestDataLimitMb: guestDataLimitMb ?? this.guestDataLimitMb,
      warnAt80Percent: warnAt80Percent ?? this.warnAt80Percent,
      batteryGuardPercent: batteryGuardPercent ?? this.batteryGuardPercent,
      sleepTimerEndMs: sleepTimerEndMs ?? this.sleepTimerEndMs,
      idleAutoStopMinutes: idleAutoStopMinutes ?? this.idleAutoStopMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
    'notifyNewClient': notifyNewClient,
    'guestTimeLimitMinutes': guestTimeLimitMinutes,
    'guestDataLimitMb': guestDataLimitMb,
    'warnAt80Percent': warnAt80Percent,
    'batteryGuardPercent': batteryGuardPercent,
    'sleepTimerEndMs': sleepTimerEndMs,
    'idleAutoStopMinutes': idleAutoStopMinutes,
  };
}

class SoftApConfigInfo {
  const SoftApConfigInfo({
    required this.supported,
    this.ok = false,
    this.ssid = '',
    this.passphrase = '',
    this.hidden = false,
    this.securityType = 1,
    this.qrPayload = '',
    this.active = false,
    this.error = '',
  });

  const SoftApConfigInfo.unsupported({this.error = ''})
    : supported = false,
      ok = false,
      ssid = '',
      passphrase = '',
      hidden = false,
      securityType = 1,
      qrPayload = '',
      active = false;

  factory SoftApConfigInfo.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const SoftApConfigInfo.unsupported();
    return SoftApConfigInfo(
      supported: raw['supported'] == true,
      ok: raw['ok'] == true,
      ssid: raw['ssid']?.toString() ?? '',
      passphrase: raw['passphrase']?.toString() ?? '',
      hidden: raw['hidden'] == true,
      securityType: (raw['securityType'] as num?)?.toInt() ?? 1,
      qrPayload: raw['qrPayload']?.toString() ?? '',
      active: raw['active'] == true,
      error: raw['error']?.toString() ?? '',
    );
  }

  final bool supported;
  final bool ok;
  final String ssid;
  final String passphrase;
  final bool hidden;
  final int securityType;
  final String qrPayload;
  final bool active;
  final String error;
}

class AdbDiagnosticResult {
  const AdbDiagnosticResult({
    required this.sdkInt,
    required this.wifiConnected,
    required this.adbPaired,
    required this.daemonAlive,
    required this.contractVersion,
    required this.expectedContractVersion,
    required this.tcpModeEnabled,
    required this.tcpPort,
    required this.tcpPortListening,
    required this.wirelessPort,
    this.wirelessHost = '',
    required this.shizukuInstalled,
    required this.shizukuRunning,
    required this.shizukuGranted,
    required this.rootAvailable,
    this.usbDebuggingEnabled = true,
    this.recommendation = '',
  });

  const AdbDiagnosticResult.unsupported()
    : sdkInt = 0,
      wifiConnected = false,
      adbPaired = false,
      daemonAlive = false,
      contractVersion = 0,
      expectedContractVersion = 0,
      tcpModeEnabled = false,
      tcpPort = 5555,
      tcpPortListening = false,
      wirelessPort = -1,
      wirelessHost = '',
      shizukuInstalled = false,
      shizukuRunning = false,
      shizukuGranted = false,
      rootAvailable = false,
      usbDebuggingEnabled = true,
      recommendation = '';

  factory AdbDiagnosticResult.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const AdbDiagnosticResult.unsupported();
    return AdbDiagnosticResult(
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      wifiConnected: raw['wifiConnected'] == true,
      adbPaired: raw['adbPaired'] == true,
      daemonAlive: raw['daemonAlive'] == true,
      contractVersion: (raw['contractVersion'] as num?)?.toInt() ?? 0,
      expectedContractVersion:
          (raw['expectedContractVersion'] as num?)?.toInt() ?? 0,
      tcpModeEnabled: raw['tcpModeEnabled'] == true,
      tcpPort: (raw['tcpPort'] as num?)?.toInt() ?? 5555,
      tcpPortListening: raw['tcpPortListening'] == true,
      wirelessPort: (raw['wirelessPort'] as num?)?.toInt() ?? -1,
      wirelessHost: raw['wirelessHost']?.toString() ?? '',
      shizukuInstalled: raw['shizukuInstalled'] == true,
      shizukuRunning: raw['shizukuRunning'] == true,
      shizukuGranted: raw['shizukuGranted'] == true,
      rootAvailable: raw['rootAvailable'] == true,
      usbDebuggingEnabled: raw.containsKey('usbDebuggingEnabled')
          ? raw['usbDebuggingEnabled'] == true
          : true,
      recommendation: raw['recommendation']?.toString() ?? '',
    );
  }

  final int sdkInt;
  final bool wifiConnected;
  final bool adbPaired;
  final bool daemonAlive;
  final int contractVersion;
  final int expectedContractVersion;
  final bool tcpModeEnabled;
  final int tcpPort;
  final bool tcpPortListening;
  final int wirelessPort;
  final String wirelessHost;
  final bool shizukuInstalled;
  final bool shizukuRunning;
  final bool shizukuGranted;
  final bool rootAvailable;
  final bool usbDebuggingEnabled;
  final String recommendation;
}

enum ShizukuState { notInstalled, notRunning, noPermission, ready, active }

class ShizukuTetherStatus {
  const ShizukuTetherStatus({
    required this.state,
    required this.active,
    required this.wifiHotspotActive,
    required this.autoShareOnVpn,
    required this.includeUsb,
    required this.lastError,
    this.privilegeMode = 'none',
    this.shizukuInstalled = false,
    this.rootAvailable = false,
    this.adbPaired = false,
    this.adbHelperRunning = false,
    this.adbDaemonAlive = false,
    this.adbTcpMode = true,
    this.adbTcpPort = 5555,
    this.adbTcpActivePort = 0,
    this.usbDebuggingEnabled = true,
    this.oem = 'standard',
    this.sdkInt = 0,
    this.batteryUnrestricted = true,
    this.upstreamStatus = 'off',
    this.upstreamIface = '',
    this.sessionStartedAtMs = 0,
    this.serverNowMs = 0,
    this.shizukuVersion,
    this.connectedClients = const [],
    this.connectedClientCount = 0,
    this.strictKillSwitch = false,
    this.clientBlockingSupported = true,
    this.todayHotspotBytes = 0,
    this.blockedClients = const [],
    this.dailyClientHistory = const [],
    this.automationConfig = const HotspotAutomationConfig(),
  });

  const ShizukuTetherStatus.unsupported()
    : state = ShizukuState.notInstalled,
      active = false,
      wifiHotspotActive = false,
      autoShareOnVpn = false,
      includeUsb = false,
      lastError = '',
      privilegeMode = 'none',
      shizukuInstalled = false,
      rootAvailable = false,
      adbPaired = false,
      adbHelperRunning = false,
      adbDaemonAlive = false,
      adbTcpMode = true,
      adbTcpPort = 5555,
      adbTcpActivePort = 0,
      usbDebuggingEnabled = true,
      oem = 'standard',
      sdkInt = 0,
      batteryUnrestricted = true,
      upstreamStatus = 'off',
      upstreamIface = '',
      sessionStartedAtMs = 0,
      serverNowMs = 0,
      shizukuVersion = null,
      connectedClients = const [],
      connectedClientCount = 0,
      strictKillSwitch = false,
      clientBlockingSupported = true,
      todayHotspotBytes = 0,
      blockedClients = const [],
      dailyClientHistory = const [],
      automationConfig = const HotspotAutomationConfig();

  factory ShizukuTetherStatus.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const ShizukuTetherStatus.unsupported();
    final state = switch (raw['state']?.toString()) {
      'not_running' => ShizukuState.notRunning,
      'no_permission' => ShizukuState.noPermission,
      'ready' => ShizukuState.ready,
      'active' => ShizukuState.active,
      _ => ShizukuState.notInstalled,
    };
    final clientsRaw = raw['connectedClients'];
    final clients = <TetherConnectedClient>[
      if (clientsRaw is List)
        for (final entry in clientsRaw)
          if (entry is Map)
            TetherConnectedClient.fromMap(Map<String, dynamic>.from(entry)),
    ];
    final blockedRaw = raw['blockedClients'];
    final blocked = <TetherConnectedClient>[
      if (blockedRaw is List)
        for (final entry in blockedRaw)
          if (entry is Map)
            TetherConnectedClient.fromMap(Map<String, dynamic>.from(entry)),
    ];
    final historyRaw = raw['dailyClientHistory'];
    final history = <TetherDailyHistoryDay>[
      if (historyRaw is List)
        for (final entry in historyRaw)
          if (entry is Map)
            TetherDailyHistoryDay.fromMap(Map<String, dynamic>.from(entry)),
    ];
    final autoRaw = raw['automationConfig'];
    return ShizukuTetherStatus(
      state: state,
      active: raw['active'] == true,
      wifiHotspotActive: raw['wifiHotspotActive'] == true,
      autoShareOnVpn: raw['autoShareOnVpn'] == true,
      includeUsb: raw['includeUsb'] == true,
      lastError: raw['lastError']?.toString() ?? '',
      privilegeMode: raw['privilegeMode']?.toString() ?? 'none',
      shizukuInstalled: raw['shizukuInstalled'] == true,
      rootAvailable: raw['rootAvailable'] == true,
      adbPaired: raw['adbPaired'] == true,
      adbHelperRunning: raw['adbHelperRunning'] == true,
      adbDaemonAlive: raw['adbDaemonAlive'] == true,
      adbTcpMode: raw['adbTcpMode'] != false,
      adbTcpPort: (raw['adbTcpPort'] as num?)?.toInt() ?? 5555,
      adbTcpActivePort: (raw['adbTcpActivePort'] as num?)?.toInt() ?? 0,
      usbDebuggingEnabled: raw.containsKey('usbDebuggingEnabled')
          ? raw['usbDebuggingEnabled'] == true
          : true,
      oem: raw['oem']?.toString() ?? 'standard',
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      batteryUnrestricted: raw['batteryUnrestricted'] != false,
      upstreamStatus: raw['upstreamStatus']?.toString() ?? 'off',
      upstreamIface: raw['upstreamIface']?.toString() ?? '',
      sessionStartedAtMs: (raw['sessionStartedAtMs'] as num?)?.toInt() ?? 0,
      serverNowMs: (raw['serverNowMs'] as num?)?.toInt() ?? 0,
      shizukuVersion: (raw['shizukuVersion'] as num?)?.toInt(),
      connectedClients: clients,
      connectedClientCount:
          (raw['connectedClientCount'] as num?)?.toInt() ?? clients.length,
      strictKillSwitch: raw['strictKillSwitch'] == true,
      clientBlockingSupported: raw['clientBlockingSupported'] != false,
      todayHotspotBytes: (raw['todayHotspotBytes'] as num?)?.toInt() ?? 0,
      blockedClients: blocked,
      dailyClientHistory: history,
      automationConfig: autoRaw is Map
          ? HotspotAutomationConfig.fromMap(Map<String, dynamic>.from(autoRaw))
          : const HotspotAutomationConfig(),
    );
  }

  final ShizukuState state;
  final bool active;
  final bool wifiHotspotActive;
  final bool autoShareOnVpn;
  final bool includeUsb;
  final String lastError;
  final String privilegeMode;
  final bool shizukuInstalled;
  final bool rootAvailable;
  final bool adbPaired;
  final bool adbHelperRunning;
  final bool adbDaemonAlive;
  final bool adbTcpMode;
  final int adbTcpPort;
  final int adbTcpActivePort;
  final bool usbDebuggingEnabled;
  final String oem;
  final int sdkInt;
  final bool batteryUnrestricted;
  final String upstreamStatus;
  final String upstreamIface;
  final int sessionStartedAtMs;
  final int serverNowMs;
  final int? shizukuVersion;
  final List<TetherConnectedClient> connectedClients;
  final int connectedClientCount;
  final bool strictKillSwitch;
  final bool clientBlockingSupported;
  final int todayHotspotBytes;
  final List<TetherConnectedClient> blockedClients;
  final List<TetherDailyHistoryDay> dailyClientHistory;
  final HotspotAutomationConfig automationConfig;
}

class OemCompatStatus {
  const OemCompatStatus({
    required this.oem,
    required this.manufacturer,
    required this.model,
    required this.sdkInt,
    required this.tetherSupported,
    required this.batteryUnrestricted,
    required this.needsExtraDeveloperToggle,
  });

  const OemCompatStatus.standard()
    : oem = 'standard',
      manufacturer = '',
      model = '',
      sdkInt = 0,
      tetherSupported = true,
      batteryUnrestricted = true,
      needsExtraDeveloperToggle = false;

  factory OemCompatStatus.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const OemCompatStatus.standard();
    return OemCompatStatus(
      oem: raw['oem']?.toString() ?? 'standard',
      manufacturer: raw['manufacturer']?.toString() ?? '',
      model: raw['model']?.toString() ?? '',
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      tetherSupported: raw['tetherSupported'] != false,
      batteryUnrestricted: raw['batteryUnrestricted'] != false,
      needsExtraDeveloperToggle: raw['needsExtraDeveloperToggle'] == true,
    );
  }

  final String oem;
  final String manufacturer;
  final String model;
  final int sdkInt;
  final bool tetherSupported;
  final bool batteryUnrestricted;
  final bool needsExtraDeveloperToggle;
}

class DetectedCarrierPlan {
  const DetectedCarrierPlan({
    required this.id,
    required this.host,
    required this.reachable,
    required this.latencyMs,
    this.protocol = '',
  });

  factory DetectedCarrierPlan.fromMap(Map<String, dynamic> raw) {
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

  factory CarrierPlanProbeResult.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const CarrierPlanProbeResult.unavailable();
    final plansRaw = raw['detectedPlans'];
    final plans = <DetectedCarrierPlan>[
      if (plansRaw is List)
        for (final entry in plansRaw)
          if (entry is Map)
            DetectedCarrierPlan.fromMap(Map<String, dynamic>.from(entry)),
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

class ShizukuTetherActionResult {
  const ShizukuTetherActionResult({
    required this.ok,
    this.error = '',
    this.message = '',
    this.status,
  });

  final bool ok;
  final String error;
  final String message;
  final ShizukuTetherStatus? status;
}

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

  factory CustomCarrierHostProbeResult.fromMap(Map<String, dynamic>? raw) {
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

class DeveloperPrivacyStatus {
  const DeveloperPrivacyStatus({
    required this.sdkInt,
    required this.developerOptionsEnabled,
    required this.usbDebuggingEnabled,
    required this.wirelessDebuggingEnabled,
    required this.waitForDebuggerEnabled,
    required this.exposedCount,
    required this.isBankSafe,
    required this.hasWriteSecureSettings,
    required this.stealthActive,
    required this.hasSnapshot,
    required this.savedUsbDebugging,
    required this.savedWirelessDebugging,
    required this.hotspotActive,
    required this.canAutoGrant,
    required this.oem,
    required this.adbGrantCommand,
    this.stealthMode = 'debug_only',
    this.debugOnlyHidden = false,
    this.hotspotSafeHidden = false,
    this.hasWifi = false,
    this.adbPaired = false,
    this.autoRestoreMinutes = 0,
    this.autoRestoreDeadlineMs = 0,
    this.enabledAccessibilityServices = const [],
    this.customSafeApps = const [],
    this.canPinShortcuts = false,
    this.persistentGuardEnabled = false,
    this.hasUsageStatsPermission = false,
    this.hasNotificationPermission = true,
  });

  const DeveloperPrivacyStatus.unsupported()
    : sdkInt = 0,
      developerOptionsEnabled = false,
      usbDebuggingEnabled = false,
      wirelessDebuggingEnabled = false,
      waitForDebuggerEnabled = false,
      exposedCount = 0,
      isBankSafe = true,
      hasWriteSecureSettings = false,
      stealthActive = false,
      hasSnapshot = false,
      savedUsbDebugging = true,
      savedWirelessDebugging = false,
      hotspotActive = false,
      canAutoGrant = false,
      oem = 'standard',
      adbGrantCommand =
          'adb shell pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS',
      stealthMode = 'debug_only',
      debugOnlyHidden = false,
      hotspotSafeHidden = false,
      hasWifi = false,
      adbPaired = false,
      autoRestoreMinutes = 0,
      autoRestoreDeadlineMs = 0,
      enabledAccessibilityServices = const [],
      customSafeApps = const [],
      canPinShortcuts = false,
      persistentGuardEnabled = false,
      hasUsageStatsPermission = false,
      hasNotificationPermission = true;

  factory DeveloperPrivacyStatus.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) return const DeveloperPrivacyStatus.unsupported();
    final dev = raw['developerOptionsEnabled'] == true;
    final usb = raw['usbDebuggingEnabled'] == true;
    final wifi = raw['wirelessDebuggingEnabled'] == true;
    final waitDbg = raw['waitForDebuggerEnabled'] == true;
    final exposed =
        (raw['exposedCount'] as num?)?.toInt() ??
        ((dev ? 1 : 0) + (usb ? 1 : 0) + (wifi ? 1 : 0) + (waitDbg ? 1 : 0));
    final rawA11y = raw['enabledAccessibilityServices'];
    final a11y = <({String packageName, String label})>[];
    if (rawA11y is List) {
      for (final item in rawA11y) {
        if (item is Map) {
          final pkg = item['package']?.toString().trim() ?? '';
          final lbl = item['label']?.toString().trim() ?? '';
          if (pkg.isNotEmpty) {
            a11y.add((packageName: pkg, label: lbl.isEmpty ? pkg : lbl));
          }
        }
      }
    }
    final rawCustom = raw['customSafeApps'];
    final customApps = <String>[
      if (rawCustom is List)
        for (final item in rawCustom)
          if (item.toString().trim().isNotEmpty) item.toString().trim(),
    ];
    return DeveloperPrivacyStatus(
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      developerOptionsEnabled: dev,
      usbDebuggingEnabled: usb,
      wirelessDebuggingEnabled: wifi,
      waitForDebuggerEnabled: waitDbg,
      exposedCount: exposed,
      isBankSafe: raw['isBankSafe'] == true || exposed == 0,
      hasWriteSecureSettings: raw['hasWriteSecureSettings'] == true,
      stealthActive: raw['stealthActive'] == true,
      hasSnapshot: raw['hasSnapshot'] == true,
      savedUsbDebugging: raw['savedUsbDebugging'] != false,
      savedWirelessDebugging: raw['savedWirelessDebugging'] == true,
      hotspotActive: raw['hotspotActive'] == true,
      canAutoGrant: raw['canAutoGrant'] == true,
      oem: raw['oem']?.toString() ?? 'standard',
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ??
          'adb shell pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS',
      stealthMode: raw['stealthMode']?.toString() ?? 'debug_only',
      debugOnlyHidden:
          raw['debugOnlyHidden'] == true || (!usb && !wifi && !waitDbg),
      hotspotSafeHidden: raw['hotspotSafeHidden'] == true,
      hasWifi: raw['hasWifi'] == true,
      adbPaired: raw['adbPaired'] == true,
      autoRestoreMinutes: (raw['autoRestoreMinutes'] as num?)?.toInt() ?? 0,
      autoRestoreDeadlineMs:
          (raw['autoRestoreDeadlineMs'] as num?)?.toInt() ?? 0,
      enabledAccessibilityServices: a11y,
      customSafeApps: customApps,
      canPinShortcuts: raw['canPinShortcuts'] == true,
      persistentGuardEnabled: raw['persistentGuardEnabled'] == true,
      hasUsageStatsPermission: raw['hasUsageStatsPermission'] == true,
      hasNotificationPermission: raw['hasNotificationPermission'] != false,
    );
  }

  final int sdkInt;
  final bool developerOptionsEnabled;
  final bool usbDebuggingEnabled;
  final bool wirelessDebuggingEnabled;
  final bool waitForDebuggerEnabled;
  final int exposedCount;
  final bool isBankSafe;
  final bool hasWriteSecureSettings;
  final bool stealthActive;
  final bool hasSnapshot;
  final bool savedUsbDebugging;
  final bool savedWirelessDebugging;
  final bool hotspotActive;
  final bool canAutoGrant;
  final String oem;
  final String adbGrantCommand;
  final String stealthMode;
  final bool debugOnlyHidden;
  final bool hotspotSafeHidden;
  final bool hasWifi;
  final bool adbPaired;
  final int autoRestoreMinutes;
  final int autoRestoreDeadlineMs;
  final List<({String packageName, String label})> enabledAccessibilityServices;
  final List<String> customSafeApps;
  final bool canPinShortcuts;
  final bool persistentGuardEnabled;
  final bool hasUsageStatsPermission;
  final bool hasNotificationPermission;

  bool get isDebugOnlyMode => stealthMode == 'debug_only';

  bool get isKeepHotspotMode => stealthMode == 'keep_hotspot';

  bool get isFullMode => stealthMode == 'full';

  int get debugExposedCount =>
      (usbDebuggingEnabled ? 1 : 0) +
      (wirelessDebuggingEnabled ? 1 : 0) +
      (waitForDebuggerEnabled ? 1 : 0);

  bool get isBankReady => isBankSafe || debugOnlyHidden;

  bool get isHiddenForCurrentMode => switch (stealthMode) {
    'keep_hotspot' => isBankSafe || hotspotSafeHidden,
    'debug_only' => debugOnlyHidden,
    _ => isBankSafe,
  };
}

class DeveloperPrivacyActionResult {
  const DeveloperPrivacyActionResult({
    required this.ok,
    this.error = '',
    this.message = '',
    this.status,
  });

  final bool ok;
  final String error;
  final String message;
  final DeveloperPrivacyStatus? status;
}

class CellularIpResetResult {
  const CellularIpResetResult({
    required this.ok,
    this.mode = 'none',
    this.downgraded = false,
    this.needPrivilege = false,
    this.error = '',
  });

  factory CellularIpResetResult.fromMap(Map<String, dynamic>? raw) {
    if (raw == null) {
      return const CellularIpResetResult(ok: false);
    }
    return CellularIpResetResult(
      ok: raw['ok'] == true,
      mode: raw['mode']?.toString().trim() ?? 'none',
      downgraded: raw['downgraded'] == true,
      needPrivilege: raw['needPrivilege'] == true,
      error: raw['error']?.toString().trim() ?? '',
    );
  }

  final bool ok;
  final String mode;
  final bool downgraded;
  final bool needPrivilege;
  final String error;
}

class AdbPairNotificationResult {
  const AdbPairNotificationResult({required this.shown, this.host, this.port});

  final bool shown;
  final String? host;
  final int? port;
}

class AdbPairResultData {
  const AdbPairResultData({
    required this.ok,
    required this.message,
    this.host,
    this.port,
  });

  final bool ok;
  final String message;
  final String? host;
  final int? port;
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
