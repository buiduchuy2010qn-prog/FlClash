import 'dart:convert';

import 'package:fl_clash/common/common.dart';

/// Encodes and restores Smart Hub / AutoVPN / Hotspot settings that live in
/// app preferences and Android shared state outside `Config` / Drift DB.
abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 2;

  static Future<Map<String, dynamic>> exportExtras({
    Future<String?> Function()? exportHotspotState,
    Future<String?> Function()? exportBankPrivacyState,
  }) async {
    final hotspotJson = exportHotspotState == null
        ? null
        : await exportHotspotState();
    final bankPrivacyJson = exportBankPrivacyState == null
        ? null
        : await exportBankPrivacyState();
    final customSni = (await preferences.getCustomSniOverride())?.trim() ?? '';
    final optimize4gSnapshot =
        (await preferences.getOptimize4gSnapshot())?.trim() ?? '';
    final speedBoostSnapshot =
        (await preferences.getSpeedBoostSnapshot())?.trim() ?? '';
    return <String, dynamic>{
      'v': schemaVersion,
      'adBlockShield': await preferences.getAdBlockShield(),
      'optimize4gPreset': await preferences.getOptimize4gPreset(),
      'speedBoostPreset': await preferences.getSpeedBoostPreset(),
      'autoFailover': await preferences.getAutoFailover(),
      'coreMemoryMode': await preferences.getCoreMemoryMode(),
      'mobileDelayTestConcurrency': await preferences
          .getMobileDelayTestConcurrency(),
      'privacyScreenShield': await preferences.getPrivacyScreenShield(),
      'rootHotspotShare': await preferences.getRootHotspotShare(),
      'autoTestAfterSubUpdate': await preferences.getAutoTestAfterSubUpdate(),
      'autoSortAfterDelayTest': await preferences.getAutoSortAfterDelayTest(),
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
      if (optimize4gSnapshot.isNotEmpty)
        'optimize4gSnapshot': optimize4gSnapshot,
      if (speedBoostSnapshot.isNotEmpty)
        'speedBoostSnapshot': speedBoostSnapshot,
      if (customSni.isNotEmpty) 'customSniOverride': customSni,
      if (hotspotJson != null && hotspotJson.isNotEmpty)
        'hotspotStateJson': hotspotJson,
      if (bankPrivacyJson != null && bankPrivacyJson.isNotEmpty)
        'bankPrivacyStateJson': bankPrivacyJson,
    };
  }

  static Future<void> restoreExtras(
    Map<String, dynamic> raw, {
    Future<void> Function(String rawJson)? importHotspotState,
    Future<void> Function(String rawJson)? importBankPrivacyState,
  }) async {
    final schemaV = raw['v'] is num ? (raw['v'] as num).toInt() : 0;
    if (raw['adBlockShield'] case final bool value) {
      await preferences.setAdBlockShield(value);
    }
    if (raw['optimize4gPreset'] case final bool value) {
      await preferences.setBetltone0dSyncV0936(true);
      await preferences.setOptimize4gPreset(value);
    }
    if (raw['speedBoostPreset'] case final bool value) {
      await preferences.setSpeedBoostPreset(value);
    }
    if (raw['autoFailover'] case final bool value) {
      await preferences.setAutoFailover(value);
    }
    if (raw['coreMemoryMode'] case final String rawMode) {
      final mode = rawMode.trim().toLowerCase();
      if (mode == 'low' || mode == 'balanced' || mode == 'maximum') {
        await preferences.setCoreMemoryMode(mode);
      }
    }
    if (raw['mobileDelayTestConcurrency'] case final num rawSlots) {
      final slots = rawSlots.toInt();
      if (mobileDelayTestConcurrencyOptions.contains(slots)) {
        await preferences.setMobileDelayTestConcurrency(slots);
      }
    }
    if (raw['privacyScreenShield'] case final bool value) {
      await preferences.setPrivacyScreenShield(value);
    }
    if (raw['rootHotspotShare'] case final bool value) {
      await preferences.setRootHotspotShare(value);
    }
    if (raw['autoTestAfterSubUpdate'] case final bool value) {
      await preferences.setAutoTestAfterSubUpdate(value);
    }
    if (raw['autoSortAfterDelayTest'] case final bool value) {
      await preferences.setAutoSortAfterDelayTest(value);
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
    } else if (schemaV >= 2) {
      await preferences.setDailyTrafficHistory(null);
    }
    if (raw['trustedSecurityProfiles'] case final String rawTrusted
        when _isValidJson(rawTrusted)) {
      await preferences.setTrustedSecurityProfiles(rawTrusted);
    } else if (schemaV >= 2) {
      await preferences.setTrustedSecurityProfiles(null);
    }
    if (raw['optimize4gSnapshot'] case final String rawSnap
        when _isValidJson(rawSnap)) {
      await preferences.setOptimize4gSnapshot(rawSnap);
    } else if (schemaV >= 2) {
      await preferences.setOptimize4gSnapshot(null);
    }
    if (raw['speedBoostSnapshot'] case final String rawSnap
        when _isValidJson(rawSnap)) {
      await preferences.setSpeedBoostSnapshot(rawSnap);
    } else if (schemaV >= 2) {
      await preferences.setSpeedBoostSnapshot(null);
    }
    if (raw['customSniOverride'] case final String rawSni) {
      await preferences.setCustomSniOverride(rawSni);
    } else if (raw.containsKey('v')) {
      await preferences.setCustomSniOverride(null);
    }
    if (importHotspotState != null) {
      if (raw['hotspotStateJson'] case final String hotspotJson
          when _isValidJson(hotspotJson)) {
        await importHotspotState(hotspotJson);
      }
    }
    if (importBankPrivacyState != null) {
      if (raw['bankPrivacyStateJson'] case final String bankJson
          when _isValidJson(bankJson)) {
        await importBankPrivacyState(bankJson);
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
