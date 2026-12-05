import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:fl_clash/common/boot_record.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/system_dns.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Preferences {
  static Preferences? _instance;
  var _store = ResolveOnce(_open);

  Future<bool> get isInit async => await _store.value != null;

  Preferences._internal();

  static Future<SharedPreferences?> _open() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  Future<void> rebind() async {
    _cachedDeviceHwid = null;
    _store = ResolveOnce(_open);
    await _store.value;
  }

  factory Preferences() {
    _instance ??= Preferences._internal();
    return _instance!;
  }

  Future<int> getVersion() async {
    final preferences = await _store.value;
    return preferences?.getInt('version') ?? 0;
  }

  Future<void> setVersion(int version) async {
    final preferences = await _store.value;
    await preferences?.setInt('version', version);
  }

  Future<int> getUpgradeVersion() async {
    final preferences = await _store.value;
    return preferences?.getInt('upgradeVersion') ?? 0;
  }

  Future<void> setUpgradeVersion(int version) async {
    final preferences = await _store.value;
    await preferences?.setInt('upgradeVersion', version);
  }

  static const _autoFailoverKey = 'smart_auto_failover_v2';
  static const _autoVpnOnCellularKey = 'auto_vpn_on_cellular';
  static const _autoVpnOffWifiKey = 'auto_vpn_off_wifi';
  static const _autoStartOnBootKey = 'auto_start_on_boot';
  static const _rootHotspotShareKey = 'root_hotspot_share';
  static const _optimize4gPresetKey = 'optimize_4g_preset';
  static const _optimize4gSnapshotKey = 'optimize_4g_snapshot_v1';
  static const _betltone0dSyncV0936Key = 'betltone_0d_sync_v0936';
  static const _privacyScreenShieldKey = 'privacy_screen_shield';
  static const _dailyTrafficEnabledKey = 'daily_traffic_enabled';
  static const _dailyTrafficHistoryKey = 'daily_traffic_history_v1';
  static const _subscriptionInsightsKey = 'subscription_insights_v1';
  static const _portalAccountsKey = 'portal_accounts_v1';
  static const _versionGateCacheKey = 'version_gate_cache_v1';
  static const _deviceHwidKey = 'device_hwid_v1';
  static const _expiryAlertsEnabledKey = 'expiry_alerts_enabled_v1';
  static const _lastSubAlertLedgerKey = 'last_sub_alert_ledger_v1';
  static const _speedBoostPresetKey = 'speed_boost_preset_v1';
  static const _speedBoostSnapshotKey = 'speed_boost_snapshot_v1';
  static const _trustedSecurityProfilesKey = 'trusted_security_profiles_v1';
  static const _portalRememberLoginKey = 'portal_remember_login_v1';
  static const _portalSavedOriginKey = 'portal_saved_origin_v1';
  static const _portalSavedEmailKey = 'portal_saved_email_v1';
  static const _portalSavedPasswordKey = 'portal_saved_password_v1';
  static const _autoShareOnVpnKey = 'auto_share_on_vpn_v1';
  static const _tetherIncludeUsbKey = 'tether_include_usb_v1';
  static const _autoTestAfterSubUpdateKey = 'auto_test_after_sub_update_v1';
  static const _autoSortAfterDelayTestKey = 'auto_sort_after_delay_test_v1';
  static const _autoSwitchNodeByNetworkKey = 'auto_switch_node_by_network';
  static const _wallpaperPathKey = 'custom_wallpaper_path_v1';
  static const _wallpaperQualityKey = 'custom_wallpaper_quality_v1';
  static const _wallpaperScrimOpacityKey = 'custom_wallpaper_scrim_opacity_v1';
  static const _adBlockShieldKey = 'ad_block_shield_v1';
  static const _autoVpnTrustedWifiOnlyKey = 'auto_vpn_trusted_wifi_only_v1';
  static const _autoVpnOnUntrustedWifiKey = 'auto_vpn_on_untrusted_wifi_v1';
  static const _customSniOverrideKey = 'custom_sni_override_v1';
  static const _coreMemoryModeKey = 'core_memory_mode_v1';
  static const _mobileDelayTestConcurrencyKey =
      'mobile_delay_test_concurrency_v1';
  static final _hwidPattern = RegExp(r'^[0-9a-f]{32}$');
  String? _cachedDeviceHwid;

  Future<bool> _getBool(String key, bool fallback) async {
    final preferences = await _store.value;
    return preferences?.getBool(key) ?? fallback;
  }

  Future<void> _setBool(String key, bool value) async {
    final preferences = await _store.value;
    await preferences?.setBool(key, value);
  }

  Future<String?> _getString(String key) async {
    final preferences = await _store.value;
    return preferences?.getString(key);
  }

  Future<void> _setString(String key, String? value) async {
    final preferences = await _store.value;
    if (value == null) {
      await preferences?.remove(key);
    } else {
      await preferences?.setString(key, value);
    }
  }

  Future<bool> getAutoFailover() => _getBool(_autoFailoverKey, false);

  Future<void> setAutoFailover(bool value) => _setBool(_autoFailoverKey, value);

  Future<bool> getAutoVpnOnCellular() => _getBool(_autoVpnOnCellularKey, false);

  Future<void> setAutoVpnOnCellular(bool value) =>
      _setBool(_autoVpnOnCellularKey, value);

  Future<bool> getAutoVpnOffWifi() => _getBool(_autoVpnOffWifiKey, false);

  Future<void> setAutoVpnOffWifi(bool value) =>
      _setBool(_autoVpnOffWifiKey, value);

  Future<bool> getAutoStartOnBoot() => _getBool(_autoStartOnBootKey, false);

  Future<void> setAutoStartOnBoot(bool value) =>
      _setBool(_autoStartOnBootKey, value);

  Future<bool> getRootHotspotShare() => _getBool(_rootHotspotShareKey, false);

  Future<void> setRootHotspotShare(bool value) =>
      _setBool(_rootHotspotShareKey, value);

  Future<bool> getOptimize4gPreset() => _getBool(_optimize4gPresetKey, false);

  Future<void> setOptimize4gPreset(bool value) =>
      _setBool(_optimize4gPresetKey, value);

  Future<String?> getOptimize4gSnapshot() => _getString(_optimize4gSnapshotKey);

  Future<void> setOptimize4gSnapshot(String? value) =>
      _setString(_optimize4gSnapshotKey, value);

  Future<bool> getPrivacyScreenShield() =>
      _getBool(_privacyScreenShieldKey, false);

  Future<void> setPrivacyScreenShield(bool value) =>
      _setBool(_privacyScreenShieldKey, value);

  Future<bool> getDailyTrafficEnabled() =>
      _getBool(_dailyTrafficEnabledKey, true);

  Future<void> setDailyTrafficEnabled(bool value) =>
      _setBool(_dailyTrafficEnabledKey, value);

  Future<String?> getDailyTrafficHistory() =>
      _getString(_dailyTrafficHistoryKey);

  Future<void> setDailyTrafficHistory(String? value) =>
      _setString(_dailyTrafficHistoryKey, value);

  Future<String?> getSubscriptionInsights() =>
      _getString(_subscriptionInsightsKey);

  Future<void> setSubscriptionInsights(String? value) =>
      _setString(_subscriptionInsightsKey, value);

  Future<String?> getPortalAccounts() => _getString(_portalAccountsKey);

  Future<void> setPortalAccounts(String? value) =>
      _setString(_portalAccountsKey, value);

  Future<String?> getVersionGateCache() => _getString(_versionGateCacheKey);

  Future<void> setVersionGateCache(String? value) =>
      _setString(_versionGateCacheKey, value);

  Future<bool> getExpiryAlertsEnabled() =>
      _getBool(_expiryAlertsEnabledKey, true);

  Future<void> setExpiryAlertsEnabled(bool value) =>
      _setBool(_expiryAlertsEnabledKey, value);

  Future<String?> getLastSubAlertLedger() => _getString(_lastSubAlertLedgerKey);

  Future<void> setLastSubAlertLedger(String? value) =>
      _setString(_lastSubAlertLedgerKey, value);

  Future<bool> getSpeedBoostPreset() => _getBool(_speedBoostPresetKey, false);

  Future<void> setSpeedBoostPreset(bool value) =>
      _setBool(_speedBoostPresetKey, value);

  Future<String?> getSpeedBoostSnapshot() => _getString(_speedBoostSnapshotKey);

  Future<void> setSpeedBoostSnapshot(String? value) =>
      _setString(_speedBoostSnapshotKey, value);

  Future<String?> getTrustedSecurityProfiles() =>
      _getString(_trustedSecurityProfilesKey);

  Future<void> setTrustedSecurityProfiles(String? value) =>
      _setString(_trustedSecurityProfilesKey, value);

  Future<bool> getAdBlockShield() => _getBool(_adBlockShieldKey, false);

  Future<void> setAdBlockShield(bool value) =>
      _setBool(_adBlockShieldKey, value);

  Future<bool> getAutoVpnTrustedWifiOnly() =>
      _getBool(_autoVpnTrustedWifiOnlyKey, false);

  Future<void> setAutoVpnTrustedWifiOnly(bool value) =>
      _setBool(_autoVpnTrustedWifiOnlyKey, value);

  Future<bool> getAutoVpnOnUntrustedWifi() =>
      _getBool(_autoVpnOnUntrustedWifiKey, false);

  Future<void> setAutoVpnOnUntrustedWifi(bool value) =>
      _setBool(_autoVpnOnUntrustedWifiKey, value);

  Future<double> _getDouble(String key, double fallback) async {
    final sharedPreferencesIns = await _store.value;
    return sharedPreferencesIns?.getDouble(key) ?? fallback;
  }

  Future<void> _setDouble(String key, double value) async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.setDouble(key, value);
  }

  Future<int> _getInt(String key, int fallback) async {
    final sharedPreferencesIns = await _store.value;
    return sharedPreferencesIns?.getInt(key) ?? fallback;
  }

  Future<void> _setInt(String key, int value) async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.setInt(key, value);
  }

  Future<bool> getPortalRememberLogin() =>
      _getBool(_portalRememberLoginKey, false);

  Future<void> setPortalRememberLogin(bool value) =>
      _setBool(_portalRememberLoginKey, value);

  Future<String?> getPortalSavedOrigin() => _getString(_portalSavedOriginKey);

  Future<void> setPortalSavedOrigin(String? value) =>
      _setString(_portalSavedOriginKey, value);

  Future<String?> getPortalSavedEmail() => _getString(_portalSavedEmailKey);

  Future<void> setPortalSavedEmail(String? value) =>
      _setString(_portalSavedEmailKey, value);

  Future<String?> getPortalSavedPassword() =>
      _getString(_portalSavedPasswordKey);

  Future<void> setPortalSavedPassword(String? value) =>
      _setString(_portalSavedPasswordKey, value);

  Future<bool> getAutoShareOnVpn() => _getBool(_autoShareOnVpnKey, false);

  Future<void> setAutoShareOnVpn(bool value) =>
      _setBool(_autoShareOnVpnKey, value);

  Future<bool> getTetherIncludeUsb() => _getBool(_tetherIncludeUsbKey, false);

  Future<void> setTetherIncludeUsb(bool value) =>
      _setBool(_tetherIncludeUsbKey, value);

  Future<bool> getAutoTestAfterSubUpdate() =>
      _getBool(_autoTestAfterSubUpdateKey, false);

  Future<void> setAutoTestAfterSubUpdate(bool value) =>
      _setBool(_autoTestAfterSubUpdateKey, value);

  Future<bool> getAutoSortAfterDelayTest() =>
      _getBool(_autoSortAfterDelayTestKey, false);

  Future<void> setAutoSortAfterDelayTest(bool value) =>
      _setBool(_autoSortAfterDelayTestKey, value);

  Future<bool> getAutoSwitchNodeByNetwork() =>
      _getBool(_autoSwitchNodeByNetworkKey, false);

  Future<void> setAutoSwitchNodeByNetwork(bool value) =>
      _setBool(_autoSwitchNodeByNetworkKey, value);

  Future<String?> getCustomSniOverride() => _getString(_customSniOverrideKey);

  Future<void> setCustomSniOverride(String? value) {
    final trimmed = value?.trim().toLowerCase() ?? '';
    return _setString(_customSniOverrideKey, trimmed.isEmpty ? null : trimmed);
  }

  Future<String> getCoreMemoryMode() async {
    final saved = (await _getString(_coreMemoryModeKey))?.trim().toLowerCase();
    return switch (saved) {
      'low' || 'balanced' || 'maximum' => saved!,
      _ => system.isAndroid ? 'balanced' : 'maximum',
    };
  }

  Future<void> setCoreMemoryMode(String value) =>
      _setString(_coreMemoryModeKey, value);

  Future<int> getMobileDelayTestConcurrency() async {
    final saved = await _getInt(
      _mobileDelayTestConcurrencyKey,
      maxConcurrentMobileDelayTests,
    );
    return mobileDelayTestConcurrencyOptions.contains(saved)
        ? saved
        : maxConcurrentMobileDelayTests;
  }

  Future<void> setMobileDelayTestConcurrency(int value) =>
      _setInt(_mobileDelayTestConcurrencyKey, value);

  Future<bool> getBetltone0dSyncV0936() =>
      _getBool(_betltone0dSyncV0936Key, false);

  Future<void> setBetltone0dSyncV0936(bool value) =>
      _setBool(_betltone0dSyncV0936Key, value);

  Future<String?> getWallpaperPath() => _getString(_wallpaperPathKey);

  Future<void> setWallpaperPath(String? value) =>
      _setString(_wallpaperPathKey, value);

  Future<String?> getWallpaperQuality() => _getString(_wallpaperQualityKey);

  Future<void> setWallpaperQuality(String? value) =>
      _setString(_wallpaperQualityKey, value);

  Future<double> getWallpaperScrimOpacity() =>
      _getDouble(_wallpaperScrimOpacityKey, 0.72);

  Future<void> setWallpaperScrimOpacity(double value) =>
      _setDouble(_wallpaperScrimOpacityKey, value);

  Future<String> getOrCreateDeviceHwid() async {
    final cached = _cachedDeviceHwid;
    if (cached != null && _hwidPattern.hasMatch(cached)) {
      return cached;
    }
    final stored = await _getString(_deviceHwidKey);
    if (stored != null && _hwidPattern.hasMatch(stored)) {
      _cachedDeviceHwid = stored;
      return stored;
    }
    final random = Random.secure();
    final generated = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _setString(_deviceHwidKey, generated);
    _cachedDeviceHwid = generated;
    return generated;
  }

  Future<void> saveShareState(SharedState shareState) async {
    final preferences = await _store.value;
    await preferences?.setString('sharedState', json.encode(shareState));
  }

  /// The md5 of the config.yaml the Core last accepted, which is also what
  /// the Android service applies when it starts without Flutter.
  Future<String?> getAppliedConfigMd5() async {
    final preferences = await _store.value;
    return preferences?.getString(appliedConfigMd5Key);
  }

  Future<void> saveAppliedConfigMd5(String? md5) async {
    final preferences = await _store.value;
    if (md5 == null) {
      await preferences?.remove(appliedConfigMd5Key);
    } else {
      await preferences?.setString(appliedConfigMd5Key, md5);
    }
  }

  Future<Map<String, Object?>?> getConfigMap() async {
    try {
      final preferences = await _store.value;
      final configString = preferences?.getString(configKey);
      if (configString == null) return null;
      final Map<String, Object?>? configMap = json.decode(configString);
      return configMap;
    } catch (e) {
      commonPrint.log(
        'getConfigMap error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<Map<String, Object?>?> getClashConfigMap() async {
    try {
      final preferences = await _store.value;
      final clashConfigString = preferences?.getString(clashConfigKey);
      if (clashConfigString == null) return null;
      return json.decode(clashConfigString);
    } catch (e) {
      commonPrint.log(
        'getClashConfigMap error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> clearClashConfig() async {
    try {
      final preferences = await _store.value;
      await preferences?.remove(clashConfigKey);
      return;
    } catch (e) {
      commonPrint.log(
        'clearClashConfig error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return;
    }
  }

  Future<Config?> getConfig() async {
    final configMap = await getConfigMap();
    if (configMap == null) {
      return null;
    }
    return Config.fromJson(configMap);
  }

  Future<bool> saveConfig(Config config) async {
    final preferences = await _store.value;
    return preferences?.setString(configKey, json.encode(config)) ?? false;
  }

  Future<SystemDnsRecord?> getSystemDnsRecord() async {
    try {
      final sharedPreferencesIns = await _store.value;
      final raw = sharedPreferencesIns?.getString(systemDnsRecordKey);
      if (raw == null) {
        return null;
      }
      return SystemDnsRecord.fromJson(json.decode(raw));
    } catch (e) {
      commonPrint.log(
        'getSystemDnsRecord error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> clearSystemDnsRecord() async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.remove(systemDnsRecordKey);
  }

  Future<BootRecord?> getBootRecord() async {
    try {
      final sharedPreferencesIns = await _store.value;
      final raw = sharedPreferencesIns?.getString(bootRecordKey);
      if (raw == null) {
        return null;
      }
      return BootRecord.fromJson(json.decode(raw));
    } catch (e) {
      commonPrint.log(
        'getBootRecord error ${e.toString()}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> saveBootRecord(BootRecord record) async {
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.setString(bootRecordKey, json.encode(record));
  }

  Future<void> clearPreferences() async {
    _cachedDeviceHwid = null;
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.clear();
  }
}

final preferences = Preferences();
