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

enum AppliedConfigKind { none, emptyFallback, valid }

@immutable
class AppliedConfigMark {
  final AppliedConfigKind kind;
  final String? md5;

  const AppliedConfigMark.none() : kind = AppliedConfigKind.none, md5 = null;

  const AppliedConfigMark.emptyFallback()
    : kind = AppliedConfigKind.emptyFallback,
      md5 = null;

  const AppliedConfigMark.valid(String this.md5)
    : assert(md5 != ''),
      kind = AppliedConfigKind.valid;

  factory AppliedConfigMark.fromStored(String? raw) => switch (raw) {
    null => const AppliedConfigMark.none(),
    '' => const AppliedConfigMark.emptyFallback(),
    final md5 => AppliedConfigMark.valid(md5),
  };

  bool get isEmptyFallback => kind == AppliedConfigKind.emptyFallback;

  @override
  bool operator ==(Object other) =>
      other is AppliedConfigMark && other.kind == kind && other.md5 == md5;

  @override
  int get hashCode => Object.hash(kind, md5);

  @override
  String toString() => switch (kind) {
    AppliedConfigKind.none => 'AppliedConfigMark.none()',
    AppliedConfigKind.emptyFallback => 'AppliedConfigMark.emptyFallback()',
    AppliedConfigKind.valid => 'AppliedConfigMark.valid($md5)',
  };
}

class Preferences {
  static const _versionGateCacheKey = 'version_gate_cache_v1';
  static const _deviceHwidKey = 'device_hwid_v1';
  static final _hwidPattern = RegExp(r'^[0-9a-f]{32}$');

  static Preferences? _instance;
  var _store = ResolveOnce(_open);
  String? _cachedDeviceHwid;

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

  Future<void> saveShareState(SharedState shareState) async {
    final preferences = await _store.value;
    await preferences?.setString('sharedState', json.encode(shareState));
  }

  /// The state of the config.yaml the Core last accepted, which is also what
  /// the Android service applies when it starts without Flutter.
  Future<AppliedConfigMark> getAppliedConfigMark() async {
    final preferences = await _store.value;
    return AppliedConfigMark.fromStored(
      preferences?.getString(appliedConfigMd5Key),
    );
  }

  Future<void> saveAppliedConfigMark(AppliedConfigMark mark) async {
    final preferences = await _store.value;
    final raw = switch (mark.kind) {
      AppliedConfigKind.none => null,
      AppliedConfigKind.emptyFallback => '',
      AppliedConfigKind.valid => mark.md5,
    };
    if (raw == null) {
      await preferences?.remove(appliedConfigMd5Key);
    } else {
      await preferences?.setString(appliedConfigMd5Key, raw);
    }
  }

  /// Stored apart from the config, so a backup never carries it and a
  /// restored install makes its own.
  Future<String> getHostCredential() async {
    final preferences = await _store.value;
    final stored = preferences?.getString(hostCredentialKey);
    if (stored != null && stored.isNotEmpty) {
      return stored;
    }
    final created = '${generateRandomSecret(16)}:${generateRandomSecret(32)}';
    await preferences?.setString(hostCredentialKey, created);
    return created;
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

  Future<String?> _getString(String key) async {
    final sharedPreferencesIns = await _store.value;
    return sharedPreferencesIns?.getString(key);
  }

  Future<void> _setString(String key, String? value) async {
    final sharedPreferencesIns = await _store.value;
    if (sharedPreferencesIns == null) return;
    if (value == null) {
      await sharedPreferencesIns.remove(key);
    } else {
      await sharedPreferencesIns.setString(key, value);
    }
  }

  Future<String?> getVersionGateCache() => _getString(_versionGateCacheKey);

  Future<void> setVersionGateCache(String? value) =>
      _setString(_versionGateCacheKey, value);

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

  Future<void> clearPreferences() async {
    _cachedDeviceHwid = null;
    final sharedPreferencesIns = await _store.value;
    await sharedPreferencesIns?.clear();
  }
}

final preferences = Preferences();
