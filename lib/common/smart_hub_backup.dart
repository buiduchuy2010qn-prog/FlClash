import 'dart:convert';

import 'package:fl_clash/common/common.dart';

abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 2;
  static const _validWallpaperQualities = {'standard', 'uhd2k', 'ultra8k'};

  static Future<Map<String, dynamic>> exportExtras({
    Future<String?> Function()? exportBankPrivacyState,
    Future<String?> Function()? exportHotspotState,
    bool? hideTimeoutProxies,
  }) async {
    final bankPrivacyJson = exportBankPrivacyState == null
        ? null
        : (await exportBankPrivacyState())?.trim();
    final hotspotJson = exportHotspotState == null
        ? null
        : (await exportHotspotState())?.trim();
    final customSni = sanitizeSniOverrideHost(
      await preferences.getCustomSniOverride() ?? '',
    );
    final optimize4gSnapshot =
        (await preferences.getOptimize4gSnapshot())?.trim() ?? '';
    final speedBoostSnapshot =
        (await preferences.getSpeedBoostSnapshot())?.trim() ?? '';
    final trustedProfiles =
        (await preferences.getTrustedSecurityProfiles())?.trim() ?? '';
    final dailyTrafficHistory =
        (await preferences.getDailyTrafficHistory())?.trim() ?? '';
    final wallpaperQuality =
        (await preferences.getWallpaperQuality())?.trim() ?? '';
    return <String, dynamic>{
      'v': schemaVersion,
      'adBlockShield': await preferences.getAdBlockShield(),
      'optimize4gPreset': await preferences.getOptimize4gPreset(),
      'speedBoostPreset': await preferences.getSpeedBoostPreset(),
      'autoFailover': await preferences.getAutoFailover(),
      'privacyScreenShield': await preferences.getPrivacyScreenShield(),
      'autoVpnOnCellular': await preferences.getAutoVpnOnCellular(),
      'autoVpnOffWifi': await preferences.getAutoVpnOffWifi(),
      'autoStartOnBoot': await preferences.getAutoStartOnBoot(),
      'autoVpnTrustedWifiOnly': await preferences.getAutoVpnTrustedWifiOnly(),
      'autoVpnOnUntrustedWifi': await preferences.getAutoVpnOnUntrustedWifi(),
      'expiryAlertsEnabled': await preferences.getExpiryAlertsEnabled(),
      'dailyTrafficEnabled': await preferences.getDailyTrafficEnabled(),
      'autoTestAfterSubUpdate': await preferences.getAutoTestAfterSubUpdate(),
      'autoSortAfterDelayTest': await preferences.getAutoSortAfterDelayTest(),
      'mobileDelayTestConcurrency': await preferences
          .getMobileDelayTestConcurrency(),
      'autoShareOnVpn': await preferences.getAutoShareOnVpn(),
      'tetherIncludeUsb': await preferences.getTetherIncludeUsb(),
      'autoSwitchNodeByNetwork': await preferences.getAutoSwitchNodeByNetwork(),
      'rootHotspotShare': await preferences.getRootHotspotShare(),
      'wallpaperScrimOpacity': await preferences.getWallpaperScrimOpacity(),
      'hideTimeoutProxies': ?hideTimeoutProxies,
      if (_validWallpaperQualities.contains(wallpaperQuality))
        'wallpaperQuality': wallpaperQuality,
      if (dailyTrafficHistory.isNotEmpty)
        'dailyTrafficHistory': dailyTrafficHistory,
      if (trustedProfiles.isNotEmpty)
        'trustedSecurityProfiles': trustedProfiles,
      if (optimize4gSnapshot.isNotEmpty)
        'optimize4gSnapshot': optimize4gSnapshot,
      if (speedBoostSnapshot.isNotEmpty)
        'speedBoostSnapshot': speedBoostSnapshot,
      if (customSni.isNotEmpty) 'customSniOverride': customSni,
      if (bankPrivacyJson != null && bankPrivacyJson.isNotEmpty)
        'bankPrivacyStateJson': bankPrivacyJson,
      if (hotspotJson case final jsonStr? when jsonStr.isNotEmpty)
        'hotspotStateJson': jsonStr,
    };
  }

  static Future<void> restoreExtras(
    Map<String, dynamic> raw, {
    Future<void> Function(String rawJson)? importBankPrivacyState,
    Future<void> Function(String rawJson)? importHotspotState,
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final schemaV = raw['v'] is num ? (raw['v'] as num).toInt() : 0;
    await _restoreBoolFlags(raw, setHideTimeoutProxies: setHideTimeoutProxies);
    await _restoreNumericAndTheme(raw, schemaV: schemaV);
    await _restoreStructuredFields(
      raw,
      schemaV: schemaV,
      importBankPrivacyState: importBankPrivacyState,
      importHotspotState: importHotspotState,
    );
  }

  static Future<void> _restoreBoolFlags(
    Map<String, dynamic> raw, {
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final boolWriters = <String, Future<void> Function(bool)>{
      'adBlockShield': preferences.setAdBlockShield,
      'optimize4gPreset': preferences.setOptimize4gPreset,
      'speedBoostPreset': preferences.setSpeedBoostPreset,
      'autoFailover': preferences.setAutoFailover,
      'privacyScreenShield': preferences.setPrivacyScreenShield,
      'autoVpnOnCellular': preferences.setAutoVpnOnCellular,
      'autoVpnOffWifi': preferences.setAutoVpnOffWifi,
      'autoStartOnBoot': preferences.setAutoStartOnBoot,
      'autoVpnTrustedWifiOnly': preferences.setAutoVpnTrustedWifiOnly,
      'autoVpnOnUntrustedWifi': preferences.setAutoVpnOnUntrustedWifi,
      'expiryAlertsEnabled': preferences.setExpiryAlertsEnabled,
      'dailyTrafficEnabled': preferences.setDailyTrafficEnabled,
      'autoTestAfterSubUpdate': preferences.setAutoTestAfterSubUpdate,
      'autoSortAfterDelayTest': preferences.setAutoSortAfterDelayTest,
      'autoShareOnVpn': preferences.setAutoShareOnVpn,
      'tetherIncludeUsb': preferences.setTetherIncludeUsb,
      'autoSwitchNodeByNetwork': preferences.setAutoSwitchNodeByNetwork,
      'rootHotspotShare': preferences.setRootHotspotShare,
    };
    for (final entry in boolWriters.entries) {
      if (raw[entry.key] case final bool value) {
        await entry.value(value);
      }
    }
    if (setHideTimeoutProxies != null) {
      if (raw['hideTimeoutProxies'] case final bool value) {
        setHideTimeoutProxies(value);
      }
    }
  }

  static Future<void> _restoreNumericAndTheme(
    Map<String, dynamic> raw, {
    required int schemaV,
  }) async {
    if (raw['mobileDelayTestConcurrency'] case final num value
        when value.isFinite) {
      await preferences.setMobileDelayTestConcurrency(value.toInt());
    }
    if (raw['wallpaperQuality'] case final String quality
        when _validWallpaperQualities.contains(quality.trim())) {
      await preferences.setWallpaperQuality(quality.trim());
    } else if (schemaV >= 2) {
      await preferences.setWallpaperQuality(null);
    }
    if (raw['wallpaperScrimOpacity'] case final num scrim when scrim.isFinite) {
      final clamped = scrim.toDouble().clamp(0.35, 0.90).toDouble();
      await preferences.setWallpaperScrimOpacity(clamped);
    }
  }

  static Future<void> _restoreStructuredFields(
    Map<String, dynamic> raw, {
    required int schemaV,
    Future<void> Function(String rawJson)? importBankPrivacyState,
    Future<void> Function(String rawJson)? importHotspotState,
  }) async {
    final jsonWriters = <String, Future<void> Function(String?)>{
      'dailyTrafficHistory': preferences.setDailyTrafficHistory,
      'trustedSecurityProfiles': preferences.setTrustedSecurityProfiles,
      'optimize4gSnapshot': preferences.setOptimize4gSnapshot,
      'speedBoostSnapshot': preferences.setSpeedBoostSnapshot,
    };
    for (final entry in jsonWriters.entries) {
      if (raw[entry.key] case final String value
          when _isValidJsonObject(value)) {
        await entry.value(value);
      } else if (schemaV >= 2) {
        await entry.value(null);
      }
    }
    if (raw['customSniOverride'] case final String rawSni) {
      final clean = sanitizeSniOverrideHost(rawSni);
      await preferences.setCustomSniOverride(clean.isEmpty ? null : clean);
    } else if (schemaV >= 2) {
      await preferences.setCustomSniOverride(null);
    }
    if (importBankPrivacyState != null) {
      if (raw['bankPrivacyStateJson'] case final String bankJson
          when _isValidJsonObject(bankJson)) {
        await importBankPrivacyState(bankJson);
      }
    }
    if (importHotspotState != null) {
      if (raw['hotspotStateJson'] case final String hotspotJson
          when _isValidJsonObject(hotspotJson)) {
        await importHotspotState(hotspotJson);
      }
    }
  }

  static bool _isValidJsonObject(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return false;
    try {
      return json.decode(trimmed) is Map;
    } catch (_) {
      return false;
    }
  }
}
