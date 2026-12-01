import 'dart:convert';

import 'package:fl_clash/common/common.dart';

/// Encodes and restores Smart Hub / AutoVPN / Hotspot settings that live in
/// app preferences and Android shared state outside `Config` / Drift DB.
abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 1;

  static Future<Map<String, dynamic>> exportExtras({
    Future<String?> Function()? exportHotspotState,
  }) async {
    final hotspotJson = exportHotspotState == null
        ? null
        : await exportHotspotState();
    return <String, dynamic>{
      'v': schemaVersion,
      'adBlockShield': await preferences.getAdBlockShield(),
      'optimize4gPreset': await preferences.getOptimize4gPreset(),
      'speedBoostPreset': await preferences.getSpeedBoostPreset(),
      'autoVpnOnCellular': await preferences.getAutoVpnOnCellular(),
      'autoVpnOffWifi': await preferences.getAutoVpnOffWifi(),
      'autoStartOnBoot': await preferences.getAutoStartOnBoot(),
      'autoVpnTrustedWifiOnly': await preferences.getAutoVpnTrustedWifiOnly(),
      'autoVpnOnUntrustedWifi': await preferences.getAutoVpnOnUntrustedWifi(),
      'autoShareOnVpn': await preferences.getAutoShareOnVpn(),
      'tetherIncludeUsb': await preferences.getTetherIncludeUsb(),
      'autoSwitchNodeByNetwork': await preferences.getAutoSwitchNodeByNetwork(),
      'expiryAlertsEnabled': await preferences.getExpiryAlertsEnabled(),
      'dailyTrafficEnabled': await preferences.getDailyTrafficEnabled(),
      'dailyTrafficHistory': await preferences.getDailyTrafficHistory(),
      'trustedSecurityProfiles': await preferences.getTrustedSecurityProfiles(),
      if (hotspotJson != null && hotspotJson.isNotEmpty)
        'hotspotStateJson': hotspotJson,
    };
  }

  static Future<void> restoreExtras(
    Map<String, dynamic> raw, {
    Future<void> Function(String rawJson)? importHotspotState,
  }) async {
    if (raw['adBlockShield'] case final bool value) {
      await preferences.setAdBlockShield(value);
    }
    if (raw['optimize4gPreset'] case final bool value) {
      await preferences.setOptimize4gPreset(value);
    }
    if (raw['speedBoostPreset'] case final bool value) {
      await preferences.setSpeedBoostPreset(value);
    }
    if (raw['autoVpnOnCellular'] case final bool value) {
      await preferences.setAutoVpnOnCellular(value);
    }
    if (raw['autoVpnOffWifi'] case final bool value) {
      await preferences.setAutoVpnOffWifi(value);
    }
    if (raw['autoStartOnBoot'] case final bool value) {
      await preferences.setAutoStartOnBoot(value);
    }
    if (raw['autoVpnTrustedWifiOnly'] case final bool value) {
      await preferences.setAutoVpnTrustedWifiOnly(value);
    }
    if (raw['autoVpnOnUntrustedWifi'] case final bool value) {
      await preferences.setAutoVpnOnUntrustedWifi(value);
    }
    if (raw['autoShareOnVpn'] case final bool value) {
      await preferences.setAutoShareOnVpn(value);
    }
    if (raw['tetherIncludeUsb'] case final bool value) {
      await preferences.setTetherIncludeUsb(value);
    }
    if (raw['autoSwitchNodeByNetwork'] case final bool value) {
      await preferences.setAutoSwitchNodeByNetwork(value);
    }
    if (raw['expiryAlertsEnabled'] case final bool value) {
      await preferences.setExpiryAlertsEnabled(value);
    }
    if (raw['dailyTrafficEnabled'] case final bool value) {
      await preferences.setDailyTrafficEnabled(value);
    }
    if (raw['dailyTrafficHistory'] case final String rawTraffic
        when _isValidJson(rawTraffic)) {
      await preferences.setDailyTrafficHistory(rawTraffic);
    }
    if (raw['trustedSecurityProfiles'] case final String rawTrusted
        when _isValidJson(rawTrusted)) {
      await preferences.setTrustedSecurityProfiles(rawTrusted);
    }
    if (importHotspotState != null) {
      if (raw['hotspotStateJson'] case final String hotspotJson
          when _isValidJson(hotspotJson)) {
        await importHotspotState(hotspotJson);
      }
    }
  }

  static bool _isValidJson(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return false;
    try {
      json.decode(trimmed);
      return true;
    } catch (_) {
      return false;
    }
  }
}
