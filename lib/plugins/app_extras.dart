import 'package:fl_clash/plugins/app.dart';

export 'app_extras_models.dart';

extension AppSmartHubExtras on App {
  Future<bool> showAlertNotification({
    required int id,
    required String title,
    required String body,
  }) async {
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

  Future<bool> setAppLocale(String? localeTag) async {
    try {
      return await methodChannel.invokeMethod<bool>('setAppLocale', {
            'locale': localeTag ?? '',
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuTetherStatus> getShizukuTetherStatus() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'getShizukuTetherStatus',
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<bool> requestShizukuPermission() async {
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
    try {
      return await methodChannel.invokeMethod<bool>('openShizukuApp') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuTetherActionResult> startShizukuTether({
    bool? includeUsb,
  }) async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'startShizukuTether',
        {'includeUsb': ?includeUsb},
      );
      final statusRaw = raw?['status'];
      return ShizukuTetherActionResult(
        ok: raw?['ok'] == true,
        error: raw?['error']?.toString() ?? '',
        message: raw?['message']?.toString() ?? '',
        status: statusRaw is Map
            ? ShizukuTetherStatus.fromMap(statusRaw)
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'setTetherStrictKillSwitch',
        {'enabled': enabled},
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<ShizukuTetherStatus> setHotspotClientLimit({
    required String mac,
    required int timeLimitMinutes,
    required int dataLimitMb,
    String? nickname,
  }) async {
    try {
      final raw = await methodChannel
          .invokeMapMethod<Object?, Object?>('setHotspotClientLimit', {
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'setHotspotAutomationConfig',
        config.toMap(),
      );
      return ShizukuTetherStatus.fromMap(raw);
    } catch (_) {
      return const ShizukuTetherStatus.unsupported();
    }
  }

  Future<SoftApConfigInfo> getSoftApConfig() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'updateSoftApConfig',
        {'ssid': ssid, 'passphrase': passphrase, 'hidden': hidden},
      );
      return SoftApConfigInfo.fromMap(raw);
    } catch (e) {
      return SoftApConfigInfo.unsupported(error: e.toString());
    }
  }

  Future<AdbDiagnosticResult> runAdbDiagnostic() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'runAdbDiagnostic',
      );
      return AdbDiagnosticResult.fromMap(raw);
    } catch (_) {
      return const AdbDiagnosticResult.unsupported();
    }
  }

  Future<String?> exportHotspotState() async {
    try {
      return await methodChannel.invokeMethod<String>('exportHotspotState');
    } catch (_) {
      return null;
    }
  }

  Future<bool> importHotspotState(String rawState) async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'importHotspotState',
        {'raw': rawState},
      );
      return raw?['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openApnSettings() async {
    try {
      return await methodChannel.invokeMethod<bool>('openApnSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openDateSettings() async {
    try {
      return await methodChannel.invokeMethod<bool>('openDateSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openTetheringSettings() async {
    try {
      return await methodChannel.invokeMethod<bool>('openTetheringSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String> getHotspotLanGatewayIp() async {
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
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'resetCellularIp',
        {'airplaneMode': airplaneMode, 'holdMs': holdMs},
      );
      return CellularIpResetResult.fromMap(raw);
    } catch (e) {
      return CellularIpResetResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyStatus?> getDeveloperPrivacyStatus() async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        'getDeveloperPrivacyStatus',
      );
      if (raw == null) return null;
      return DeveloperPrivacyStatus.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  Future<DeveloperPrivacyActionResult> _invokeDeveloperPrivacyAction(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    try {
      final raw = await methodChannel.invokeMapMethod<Object?, Object?>(
        method,
        arguments,
      );
      final statusRaw = raw?['status'];
      return DeveloperPrivacyActionResult(
        ok: raw?['ok'] == true,
        message: raw?['message']?.toString() ?? '',
        error: raw?['error']?.toString() ?? '',
        status: statusRaw is Map
            ? DeveloperPrivacyStatus.fromMap(statusRaw)
            : null,
      );
    } catch (e) {
      return DeveloperPrivacyActionResult(ok: false, error: e.toString());
    }
  }

  Future<DeveloperPrivacyActionResult> setBankStealthModePreference(
    String mode,
  ) => _invokeDeveloperPrivacyAction('setBankStealthModePreference', {
    'mode': mode,
  });

  Future<DeveloperPrivacyActionResult> setDeveloperPrivacyFlag({
    required String flag,
    required bool enabled,
  }) => _invokeDeveloperPrivacyAction('setDeveloperPrivacyFlag', {
    'flag': flag,
    'enabled': enabled,
  });

  Future<DeveloperPrivacyActionResult> setBankAutoRestoreMinutes(int minutes) =>
      _invokeDeveloperPrivacyAction('setBankAutoRestoreMinutes', {
        'minutes': minutes,
      });

  Future<DeveloperPrivacyActionResult> launchBankAppWithStealth({
    required String packageName,
    String label = '',
  }) => _invokeDeveloperPrivacyAction('launchBankAppWithStealth', {
    'packageName': packageName,
    'label': label,
  });

  Future<DeveloperPrivacyActionResult> pinSafeBankShortcut({
    required String packageName,
    String label = '',
  }) => _invokeDeveloperPrivacyAction('pinSafeBankShortcut', {
    'packageName': packageName,
    'label': label,
  });

  Future<DeveloperPrivacyActionResult> setBankCustomSafeApp({
    required String packageName,
    required bool added,
  }) => _invokeDeveloperPrivacyAction('setBankCustomSafeApp', {
    'packageName': packageName,
    'added': added,
  });

  Future<DeveloperPrivacyActionResult> setBankPersistentGuard({
    required bool enabled,
  }) => _invokeDeveloperPrivacyAction('setBankPersistentGuard', {
    'enabled': enabled,
  });

  Future<DeveloperPrivacyActionResult> grantBankUsageAccess() =>
      _invokeDeveloperPrivacyAction('grantBankUsageAccess');

  Future<bool> openAccessibilitySettings() async {
    try {
      return await methodChannel.invokeMethod<bool>(
            'openAccessibilitySettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openUsageAccessSettings() async {
    try {
      return await methodChannel.invokeMethod<bool>(
            'openUsageAccessSettings',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
