part of '../action.dart';

extension SystemSmartHubActions on SystemAction {
  Future<DeveloperPrivacyStatus?> getDeveloperPrivacyStatus() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return null;
    return plugin.getDeveloperPrivacyStatus();
  }

  Future<DeveloperPrivacyActionResult> setBankStealthModePreference(
    String mode,
  ) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.setBankStealthModePreference(mode);
  }

  Future<DeveloperPrivacyActionResult> setDeveloperPrivacyFlag({
    required String flag,
    required bool enabled,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.setDeveloperPrivacyFlag(flag: flag, enabled: enabled);
  }

  Future<DeveloperPrivacyActionResult> setBankAutoRestoreMinutes(
    int minutes,
  ) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.setBankAutoRestoreMinutes(minutes);
  }

  Future<DeveloperPrivacyActionResult> launchBankAppWithStealth({
    required String packageName,
    String label = '',
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.launchBankAppWithStealth(
      packageName: packageName,
      label: label,
    );
  }

  Future<DeveloperPrivacyActionResult> pinSafeBankShortcut({
    required String packageName,
    String label = '',
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.pinSafeBankShortcut(packageName: packageName, label: label);
  }

  Future<DeveloperPrivacyActionResult> setBankCustomSafeApp({
    required String packageName,
    required bool added,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.setBankCustomSafeApp(packageName: packageName, added: added);
  }

  Future<DeveloperPrivacyActionResult> setBankPersistentGuard({
    required bool enabled,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.setBankPersistentGuard(enabled: enabled);
  }

  Future<DeveloperPrivacyActionResult> grantBankUsageAccess() async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const DeveloperPrivacyActionResult(
        ok: false,
        error: 'unavailable',
      );
    }
    return plugin.grantBankUsageAccess();
  }

  Future<bool> openAccessibilitySettings() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openAccessibilitySettings();
  }

  Future<bool> openUsageAccessSettings() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openUsageAccessSettings();
  }

  Future<ShizukuTetherStatus> getShizukuTetherStatus() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.getShizukuTetherStatus();
  }

  Future<bool> requestShizukuPermission() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.requestShizukuPermission();
  }

  Future<bool> openShizukuApp() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openShizukuApp();
  }

  Future<ShizukuTetherActionResult> startShizukuTether({
    bool? includeUsb,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const ShizukuTetherActionResult(ok: false, error: 'unavailable');
    }
    return plugin.startShizukuTether(includeUsb: includeUsb);
  }

  Future<ShizukuTetherStatus> stopShizukuTether() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.stopShizukuTether();
  }

  Future<ShizukuTetherStatus> setAdbTcpMode({
    required bool enabled,
    int? port,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.setAdbTcpMode(enabled: enabled, port: port);
  }

  Future<ShizukuTetherStatus> syncAutoShareOnVpn({
    bool? autoShareOnVpn,
    bool? includeUsb,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.syncAutoShareOnVpn(
      autoShareOnVpn: autoShareOnVpn,
      includeUsb: includeUsb,
    );
  }

  Future<ShizukuTetherStatus> setTetherStrictKillSwitch({
    required bool enabled,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.setTetherStrictKillSwitch(enabled: enabled);
  }

  Future<ShizukuTetherStatus> setHotspotClientLimit({
    required String mac,
    required int timeLimitMinutes,
    required int dataLimitMb,
    String? nickname,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.setHotspotClientLimit(
      mac: mac,
      timeLimitMinutes: timeLimitMinutes,
      dataLimitMb: dataLimitMb,
      nickname: nickname,
    );
  }

  Future<ShizukuTetherStatus> setHotspotClientBlocked({
    required String mac,
    required bool blocked,
    bool resetTodayQuota = false,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.setHotspotClientBlocked(
      mac: mac,
      blocked: blocked,
      resetTodayQuota: resetTodayQuota,
    );
  }

  Future<ShizukuTetherStatus> clearHotspotClientHistory({
    String? dayKey,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.clearHotspotClientHistory(dayKey: dayKey);
  }

  Future<ShizukuTetherStatus> setHotspotAutomationConfig(
    HotspotAutomationConfig config,
  ) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const ShizukuTetherStatus.unsupported();
    return plugin.setHotspotAutomationConfig(config);
  }

  Future<SoftApConfigInfo> getSoftApConfig() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const SoftApConfigInfo.unsupported();
    return plugin.getSoftApConfig();
  }

  Future<SoftApConfigInfo> updateSoftApConfig({
    required String ssid,
    required String passphrase,
    bool hidden = false,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const SoftApConfigInfo.unsupported();
    return plugin.updateSoftApConfig(
      ssid: ssid,
      passphrase: passphrase,
      hidden: hidden,
    );
  }

  Future<AdbDiagnosticResult> runAdbDiagnostic() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return const AdbDiagnosticResult.unsupported();
    return plugin.runAdbDiagnostic();
  }

  Future<bool> openTetheringSettings() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openTetheringSettings();
  }

  Future<String> getHotspotLanGatewayIp() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return '';
    return plugin.getHotspotLanGatewayIp();
  }

  Future<bool> openApnSettings() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openApnSettings();
  }

  Future<bool> openDateSettings() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.openDateSettings();
  }

  Future<CellularIpResetResult> resetCellularIp({
    bool airplaneMode = false,
    int holdMs = 1800,
  }) async {
    final plugin = _mobilePlugin;
    if (plugin == null) {
      return const CellularIpResetResult(ok: false, error: 'unavailable');
    }
    return plugin.resetCellularIp(airplaneMode: airplaneMode, holdMs: holdMs);
  }

  Future<String?> exportHotspotState() async {
    final plugin = _mobilePlugin;
    if (plugin == null) return null;
    return plugin.exportHotspotState();
  }

  Future<bool> importHotspotState(String rawJson) async {
    final plugin = _mobilePlugin;
    if (plugin == null) return false;
    return plugin.importHotspotState(rawJson);
  }
}
