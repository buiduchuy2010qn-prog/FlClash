import 'package:fl_clash/common/constant.dart';
import 'package:flutter/foundation.dart' show immutable;

const defaultBankGrantCommand =
    'pm grant $packageName android.permission.WRITE_SECURE_SETTINGS';
const defaultBankAdbGrantCommand = 'adb shell $defaultBankGrantCommand';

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
    this.activeStealthMode,
    required this.stealthActive,
    required this.grantCommand,
    required this.adbGrantCommand,
    this.adbPaired = false,
    this.canAutoGrant = false,
    this.oem = 'standard',
    this.waitForDebuggerEnabled = false,
    this.hotspotSafeHidden = false,
    this.hasWifi = false,
    this.hasSnapshot = false,
    this.savedUsbDebugging = true,
    this.savedWirelessDebugging = false,
    this.hotspotActive = false,
    this.autoRestoreMinutes = 0,
    this.autoRestoreDeadlineMs = 0,
    this.enabledAccessibilityServices = const [],
    this.customSafeApps = const [],
    this.canPinShortcuts = false,
    this.persistentGuardEnabled = false,
    this.hasUsageStatsPermission = false,
    this.hasNotificationPermission = true,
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
      activeStealthMode = null,
      stealthActive = false,
      grantCommand = defaultBankGrantCommand,
      adbGrantCommand = defaultBankAdbGrantCommand,
      adbPaired = false,
      canAutoGrant = false,
      oem = 'standard',
      waitForDebuggerEnabled = false,
      hotspotSafeHidden = false,
      hasWifi = false,
      hasSnapshot = false,
      savedUsbDebugging = true,
      savedWirelessDebugging = false,
      hotspotActive = false,
      autoRestoreMinutes = 0,
      autoRestoreDeadlineMs = 0,
      enabledAccessibilityServices = const [],
      customSafeApps = const [],
      canPinShortcuts = false,
      persistentGuardEnabled = false,
      hasUsageStatsPermission = false,
      hasNotificationPermission = true;

  factory BankPrivacyStatus.fromMap(Map<Object?, Object?> raw) {
    final dev = raw['developerOptionsEnabled'] == true;
    final usb = raw['usbDebuggingEnabled'] == true;
    final wifi = raw['wirelessDebuggingEnabled'] == true;
    final waitDbg = raw['waitForDebuggerEnabled'] == true;
    final exposed =
        (raw['exposedCount'] as num?)?.toInt() ??
        ((dev ? 1 : 0) + (usb ? 1 : 0) + (wifi ? 1 : 0) + (waitDbg ? 1 : 0));
    final isSafe = raw.containsKey('isBankSafe')
        ? raw['isBankSafe'] == true
        : exposed == 0;
    final debugHidden = raw.containsKey('debugOnlyHidden')
        ? raw['debugOnlyHidden'] == true
        : (!usb && !wifi && !waitDbg);
    final a11y = _parseAccessibilityServices(
      raw['enabledAccessibilityServices'],
    );
    final customApps = _parseStringList(raw['customSafeApps']);
    return BankPrivacyStatus(
      supported: raw['supported'] != false,
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      hasWriteSecureSettings: raw['hasWriteSecureSettings'] == true,
      developerOptionsEnabled: dev,
      usbDebuggingEnabled: usb,
      wirelessDebuggingEnabled: wifi,
      waitForDebuggerEnabled: waitDbg,
      exposedCount: exposed,
      isBankSafe: isSafe,
      debugOnlyHidden: debugHidden,
      hotspotSafeHidden: raw['hotspotSafeHidden'] == true,
      stealthMode: raw['stealthMode']?.toString() ?? 'debug_only',
      activeStealthMode: raw['activeStealthMode']?.toString(),
      stealthActive: raw['stealthActive'] == true,
      grantCommand: raw['grantCommand']?.toString() ?? defaultBankGrantCommand,
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ?? defaultBankAdbGrantCommand,
      adbPaired: raw['adbPaired'] == true,
      canAutoGrant: raw['canAutoGrant'] == true,
      oem: raw['oem']?.toString() ?? 'standard',
      hasWifi: raw['hasWifi'] == true,
      hasSnapshot: raw['hasSnapshot'] == true,
      savedUsbDebugging: raw['savedUsbDebugging'] != false,
      savedWirelessDebugging: raw['savedWirelessDebugging'] == true,
      hotspotActive: raw['hotspotActive'] == true,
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

  final bool supported;
  final int sdkInt;
  final bool hasWriteSecureSettings;
  final bool developerOptionsEnabled;
  final bool usbDebuggingEnabled;
  final bool wirelessDebuggingEnabled;
  final bool waitForDebuggerEnabled;
  final int exposedCount;
  final bool isBankSafe;
  final bool debugOnlyHidden;
  final bool hotspotSafeHidden;
  final String stealthMode;
  final String? activeStealthMode;
  final bool stealthActive;
  final String grantCommand;
  final String adbGrantCommand;
  final bool adbPaired;
  final bool canAutoGrant;
  final String oem;
  final bool hasWifi;
  final bool hasSnapshot;
  final bool savedUsbDebugging;
  final bool savedWirelessDebugging;
  final bool hotspotActive;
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

  bool get isHiddenForCurrentMode {
    if (stealthActive) return true;
    return switch (activeStealthMode ?? stealthMode) {
      'keep_hotspot' => isBankSafe || hotspotSafeHidden,
      'debug_only' => debugOnlyHidden,
      _ => isBankSafe,
    };
  }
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

  const BankPrivacyResult.unavailable({this.error = ''})
    : ok = false,
      permissionRequired = false,
      grantCommand = defaultBankGrantCommand,
      adbGrantCommand = defaultBankAdbGrantCommand,
      message = '',
      status = null,
      alreadyGranted = false,
      needsPairing = false;

  factory BankPrivacyResult.fromMap(Map<Object?, Object?> raw) {
    final rawStatus = raw['status'];
    return BankPrivacyResult(
      ok: raw['ok'] == true,
      permissionRequired: raw['permissionRequired'] == true,
      grantCommand: raw['grantCommand']?.toString() ?? defaultBankGrantCommand,
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ?? defaultBankAdbGrantCommand,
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

@immutable
class AdbPairNotificationResult {
  const AdbPairNotificationResult({required this.shown, this.host, this.port});

  factory AdbPairNotificationResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) {
      return const AdbPairNotificationResult(shown: false);
    }
    return AdbPairNotificationResult(
      shown: raw['shown'] == true,
      host: raw['host']?.toString(),
      port: (raw['port'] as num?)?.toInt(),
    );
  }

  final bool shown;
  final String? host;
  final int? port;
}

@immutable
class AdbPairResultData {
  const AdbPairResultData({
    required this.ok,
    required this.message,
    this.host,
    this.port,
  });

  factory AdbPairResultData.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) {
      return const AdbPairResultData(ok: false, message: '');
    }
    return AdbPairResultData(
      ok: raw['ok'] == true,
      message: raw['message']?.toString() ?? '',
      host: raw['host']?.toString(),
      port: (raw['port'] as num?)?.toInt(),
    );
  }

  final bool ok;
  final String message;
  final String? host;
  final int? port;
}

List<({String packageName, String label})> _parseAccessibilityServices(
  Object? raw,
) {
  if (raw is! List) return const [];
  final result = <({String packageName, String label})>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final pkg =
        (item['package'] ?? item['packageName'])?.toString().trim() ?? '';
    if (pkg.isEmpty) continue;
    final lbl = item['label']?.toString().trim() ?? '';
    result.add((packageName: pkg, label: lbl.isEmpty ? pkg : lbl));
  }
  return result;
}

List<String> _parseStringList(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item.toString().trim().isNotEmpty) item.toString().trim(),
  ];
}
