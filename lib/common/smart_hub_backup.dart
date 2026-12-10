import 'dart:convert';

import 'package:fl_clash/common/common.dart';

abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 2;

  static Future<Map<String, dynamic>> exportExtras({
    Future<String?> Function()? exportBankPrivacyState,
  }) async {
    final bankPrivacyJson = exportBankPrivacyState == null
        ? null
        : (await exportBankPrivacyState())?.trim();
    final customSni = sanitizeSniOverrideHost(
      await preferences.getCustomSniOverride() ?? '',
    );
    final optimize4gSnapshot =
        (await preferences.getOptimize4gSnapshot())?.trim() ?? '';
    final speedBoostSnapshot =
        (await preferences.getSpeedBoostSnapshot())?.trim() ?? '';
    final trustedProfiles =
        (await preferences.getTrustedSecurityProfiles())?.trim() ?? '';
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
      if (trustedProfiles.isNotEmpty)
        'trustedSecurityProfiles': trustedProfiles,
      if (optimize4gSnapshot.isNotEmpty)
        'optimize4gSnapshot': optimize4gSnapshot,
      if (speedBoostSnapshot.isNotEmpty)
        'speedBoostSnapshot': speedBoostSnapshot,
      if (customSni.isNotEmpty) 'customSniOverride': customSni,
      if (bankPrivacyJson != null && bankPrivacyJson.isNotEmpty)
        'bankPrivacyStateJson': bankPrivacyJson,
    };
  }

  static Future<void> restoreExtras(
    Map<String, dynamic> raw, {
    Future<void> Function(String rawJson)? importBankPrivacyState,
  }) async {
    final schemaV = raw['v'] is num ? (raw['v'] as num).toInt() : 0;
    if (raw['adBlockShield'] case final bool value) {
      await preferences.setAdBlockShield(value);
    }
    if (raw['optimize4gPreset'] case final bool value) {
      await preferences.setOptimize4gPreset(value);
    }
    if (raw['speedBoostPreset'] case final bool value) {
      await preferences.setSpeedBoostPreset(value);
    }
    if (raw['autoFailover'] case final bool value) {
      await preferences.setAutoFailover(value);
    }
    if (raw['privacyScreenShield'] case final bool value) {
      await preferences.setPrivacyScreenShield(value);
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
    if (raw['expiryAlertsEnabled'] case final bool value) {
      await preferences.setExpiryAlertsEnabled(value);
    }
    if (raw['trustedSecurityProfiles'] case final String rawTrusted
        when _isValidJsonObject(rawTrusted)) {
      await preferences.setTrustedSecurityProfiles(rawTrusted);
    } else if (schemaV >= 2) {
      await preferences.setTrustedSecurityProfiles(null);
    }
    if (raw['optimize4gSnapshot'] case final String rawSnap
        when _isValidJsonObject(rawSnap)) {
      await preferences.setOptimize4gSnapshot(rawSnap);
    } else if (schemaV >= 2) {
      await preferences.setOptimize4gSnapshot(null);
    }
    if (raw['speedBoostSnapshot'] case final String rawSnap
        when _isValidJsonObject(rawSnap)) {
      await preferences.setSpeedBoostSnapshot(rawSnap);
    } else if (schemaV >= 2) {
      await preferences.setSpeedBoostSnapshot(null);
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
