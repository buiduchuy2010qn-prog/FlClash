import 'dart:convert';

import 'package:fl_clash/common/common.dart';

export 'package:fl_clash/common/android_4g_config_optimizer.dart';
export 'package:fl_clash/common/compat_share_links.dart';
export 'package:fl_clash/common/security_utils.dart';
export 'package:fl_clash/common/subscription_insights.dart';
export 'package:fl_clash/common/tls_evasion.dart';

abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 3;
  static const _validWallpaperQualities = {'standard', 'uhd2k', 'ultra8k'};
  static const _validTetherShareModes = {
    'autoTesttun',
    'rootIptables',
    'proxyLan',
  };

  static Future<Map<String, dynamic>> exportExtras({
    Future<String?> Function()? exportHotspotState,
    Future<String?> Function()? exportBankPrivacyState,
    bool? hideTimeoutProxies,
  }) async {
    final hotspotJson = exportHotspotState == null
        ? null
        : (await exportHotspotState())?.trim();
    final bankPrivacyJson = exportBankPrivacyState == null
        ? null
        : (await exportBankPrivacyState())?.trim();
    final customSni = sanitizeSniOverrideHost(
      await preferences.getCustomSniOverride() ?? '',
    );
    final customDecoySni = sanitizeSniOverrideHost(
      await preferences.getCustomDecoySni() ?? '',
    );
    final decoyMethod = sanitizeDecoyMethod(await preferences.getDecoyMethod());
    final decoyTtl = sanitizeDecoyTtl(await preferences.getDecoyTtl());
    final optimize4gSnapshot =
        (await preferences.getOptimize4gSnapshot())?.trim() ?? '';
    final speedBoostSnapshot =
        (await preferences.getSpeedBoostSnapshot())?.trim() ?? '';
    final singleDeviceGuardSnapshot =
        (await preferences.getSingleDeviceGuardSnapshot())?.trim() ?? '';
    final trustedProfiles =
        (await preferences.getTrustedSecurityProfiles())?.trim() ?? '';
    final subscriptionInsights =
        (await preferences.getSubscriptionInsights())?.trim() ?? '';
    final portalAccounts = _exportRedactedPortalAccounts(
      await preferences.getPortalAccounts(),
    );
    final portalSavedOrigin = derivePortalOrigin(
      await preferences.getPortalSavedOrigin(),
    );
    final portalSavedEmail =
        (await preferences.getPortalSavedEmail())?.trim() ?? '';
    final dailyTrafficHistory =
        (await preferences.getDailyTrafficHistory())?.trim() ?? '';
    final wallpaperQuality =
        (await preferences.getWallpaperQuality())?.trim() ?? '';
    final dpiAdvanced = await preferences.getDpiAdvancedConfig();
    final certPins = await preferences.getCertPins();
    final tetherPreferredMode =
        (await preferences.getTetherPreferredShareMode())?.trim() ?? '';
    return <String, dynamic>{
      'v': schemaVersion,
      'adBlockShield': await preferences.getAdBlockShield(),
      'autoDecoySni': await preferences.getAutoDecoySni(),
      'tlsFragment': await preferences.getTlsFragment(),
      'decoyMethod': decoyMethod,
      'decoyTtl': decoyTtl,
      'smartGroupUpgrade': await preferences.getSmartGroupUpgrade(),
      'optimize4gPreset': await preferences.getOptimize4gPreset(),
      'speedBoostPreset': await preferences.getSpeedBoostPreset(),
      'autoFailover': await preferences.getAutoFailover(),
      'privacyScreenShield': await preferences.getPrivacyScreenShield(),
      'autoVpnOnCellular': await preferences.getAutoVpnOnCellular(),
      'autoVpnOffWifi': await preferences.getAutoVpnOffWifi(),
      'autoStartOnBoot': await preferences.getAutoStartOnBoot(),
      'autoVpnTrustedWifiOnly': await preferences.getAutoVpnTrustedWifiOnly(),
      'autoVpnOnUntrustedWifi': await preferences.getAutoVpnOnUntrustedWifi(),
      'autoVpnStandbyOnWifi': await preferences.getAutoVpnStandbyOnWifi(),
      'oomGuardRoot': await preferences.getOomGuardRoot(),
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
      'expertMode': await preferences.getExpertMode(),
      'singleDeviceGuard': await preferences.getSingleDeviceGuard(),
      'portalRememberLogin': await preferences.getPortalRememberLogin(),
      'wallpaperScrimOpacity': await preferences.getWallpaperScrimOpacity(),
      'hideTimeoutProxies': ?hideTimeoutProxies,
      if (!dpiAdvanced.isDefault) 'dpiAdvancedConfig': dpiAdvanced.toJson(),
      if (certPins.isNotEmpty) 'certPins': certPins,
      if (_validTetherShareModes.contains(tetherPreferredMode))
        'tetherPreferredShareMode': tetherPreferredMode,
      if (_validWallpaperQualities.contains(wallpaperQuality))
        'wallpaperQuality': wallpaperQuality,
      if (dailyTrafficHistory.isNotEmpty)
        'dailyTrafficHistory': dailyTrafficHistory,
      if (trustedProfiles.isNotEmpty)
        'trustedSecurityProfiles': trustedProfiles,
      if (subscriptionInsights.isNotEmpty)
        'subscriptionInsights': subscriptionInsights,
      'portalAccounts': ?portalAccounts,
      'portalSavedOrigin': ?portalSavedOrigin,
      if (portalSavedEmail.isNotEmpty) 'portalSavedEmail': portalSavedEmail,
      if (optimize4gSnapshot.isNotEmpty)
        'optimize4gSnapshot': optimize4gSnapshot,
      if (speedBoostSnapshot.isNotEmpty)
        'speedBoostSnapshot': speedBoostSnapshot,
      if (singleDeviceGuardSnapshot.isNotEmpty)
        'singleDeviceGuardSnapshot': singleDeviceGuardSnapshot,
      if (customSni.isNotEmpty) 'customSniOverride': customSni,
      if (customDecoySni.isNotEmpty) 'customDecoySni': customDecoySni,
      if (hotspotJson != null && hotspotJson.isNotEmpty)
        'hotspotStateJson': hotspotJson,
      if (bankPrivacyJson != null && bankPrivacyJson.isNotEmpty)
        'bankPrivacyStateJson': bankPrivacyJson,
    };
  }

  static Future<void> restoreExtras(
    Map<String, dynamic> raw, {
    bool isOverride = true,
    Future<String?> Function()? exportHotspotState,
    Future<void> Function(String rawJson)? importHotspotState,
    Future<String?> Function()? exportBankPrivacyState,
    Future<void> Function(String rawJson)? importBankPrivacyState,
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final schemaV = raw['v'] is num ? (raw['v'] as num).toInt() : 0;
    final keepLocalDpi =
        !isOverride && !(await preferences.getDpiAdvancedConfig()).isDefault;
    final localTetherMode =
        (await preferences.getTetherPreferredShareMode())?.trim() ?? '';
    final keepLocalTether = !isOverride && localTetherMode.isNotEmpty;
    final keepLocalPreset =
        !isOverride &&
        (await preferences.getOptimize4gPreset() ||
            await preferences.getSpeedBoostPreset());
    final keepLocalGuard =
        !isOverride && await preferences.getSingleDeviceGuard();
    await _restoreWaveExtras(raw, schemaV: schemaV, isOverride: isOverride);
    await _restoreBoolFlags(
      raw,
      keepLocalDpi: keepLocalDpi,
      keepLocalTether: keepLocalTether,
      keepLocalPreset: keepLocalPreset,
      keepLocalGuard: keepLocalGuard,
      setHideTimeoutProxies: setHideTimeoutProxies,
    );
    await _restoreNumericAndTheme(
      raw,
      schemaV: schemaV,
      isOverride: isOverride,
      keepLocalDpi: keepLocalDpi,
    );
    await _restoreStructuredFields(
      raw,
      schemaV: schemaV,
      isOverride: isOverride,
      keepLocalDpi: keepLocalDpi,
      keepLocalPreset: keepLocalPreset,
      keepLocalGuard: keepLocalGuard,
      exportHotspotState: exportHotspotState,
      importHotspotState: importHotspotState,
      exportBankPrivacyState: exportBankPrivacyState,
      importBankPrivacyState: importBankPrivacyState,
    );
  }

  static Future<void> _restoreBoolFlags(
    Map<String, dynamic> raw, {
    required bool keepLocalDpi,
    required bool keepLocalTether,
    required bool keepLocalPreset,
    required bool keepLocalGuard,
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final skipped = <String>{
      if (keepLocalDpi) ...const ['autoDecoySni', 'tlsFragment'],
      if (keepLocalTether) ...const [
        'rootHotspotShare',
        'autoShareOnVpn',
        'tetherIncludeUsb',
      ],
      if (keepLocalPreset) ...const ['optimize4gPreset', 'speedBoostPreset'],
      if (keepLocalGuard) ...const [
        'singleDeviceGuard',
        'autoFailover',
        'smartGroupUpgrade',
      ],
    };
    final boolWriters = <String, Future<void> Function(bool)>{
      'adBlockShield': preferences.setAdBlockShield,
      'autoDecoySni': preferences.setAutoDecoySni,
      'tlsFragment': preferences.setTlsFragment,
      'smartGroupUpgrade': preferences.setSmartGroupUpgrade,
      'optimize4gPreset': preferences.setOptimize4gPreset,
      'speedBoostPreset': preferences.setSpeedBoostPreset,
      'autoFailover': preferences.setAutoFailover,
      'privacyScreenShield': preferences.setPrivacyScreenShield,
      'autoVpnOnCellular': preferences.setAutoVpnOnCellular,
      'autoVpnOffWifi': preferences.setAutoVpnOffWifi,
      'autoStartOnBoot': preferences.setAutoStartOnBoot,
      'autoVpnTrustedWifiOnly': preferences.setAutoVpnTrustedWifiOnly,
      'autoVpnOnUntrustedWifi': preferences.setAutoVpnOnUntrustedWifi,
      'autoVpnStandbyOnWifi': preferences.setAutoVpnStandbyOnWifi,
      'oomGuardRoot': preferences.setOomGuardRoot,
      'expiryAlertsEnabled': preferences.setExpiryAlertsEnabled,
      'dailyTrafficEnabled': preferences.setDailyTrafficEnabled,
      'autoTestAfterSubUpdate': preferences.setAutoTestAfterSubUpdate,
      'autoSortAfterDelayTest': preferences.setAutoSortAfterDelayTest,
      'autoShareOnVpn': preferences.setAutoShareOnVpn,
      'tetherIncludeUsb': preferences.setTetherIncludeUsb,
      'autoSwitchNodeByNetwork': preferences.setAutoSwitchNodeByNetwork,
      'rootHotspotShare': preferences.setRootHotspotShare,
      'expertMode': preferences.setExpertMode,
      'singleDeviceGuard': preferences.setSingleDeviceGuard,
      'portalRememberLogin': preferences.setPortalRememberLogin,
    };
    if (!keepLocalPreset && raw['optimize4gPreset'] is bool) {
      await preferences.setBetltone0dSyncV0936(true);
    }
    for (final entry in boolWriters.entries) {
      if (skipped.contains(entry.key)) continue;
      if (raw[entry.key] case final bool value) {
        await entry.value(value);
      }
    }
    if (await preferences.getOptimize4gPreset() &&
        await preferences.getSpeedBoostPreset()) {
      await preferences.setSpeedBoostPreset(false);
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
    required bool isOverride,
    required bool keepLocalDpi,
  }) async {
    if (raw['mobileDelayTestConcurrency'] case final num value
        when value.isFinite) {
      await preferences.setMobileDelayTestConcurrency(value.toInt());
    }
    if (!keepLocalDpi) {
      final effectiveDpi = await preferences.getDpiAdvancedConfig();
      if (raw['decoyMethod'] case final String value) {
        final cleanMethod = sanitizeDecoyMethod(value);
        if (cleanMethod != 'hex' || effectiveDpi.decoyHex.length >= 12) {
          await preferences.setDecoyMethod(cleanMethod);
        } else if (isOverride) {
          await preferences.setDecoyMethod(defaultDecoyMethod);
        }
      } else if (isOverride && schemaV >= 2) {
        await preferences.setDecoyMethod(defaultDecoyMethod);
      }
      if (raw['decoyTtl'] case final num value when value.isFinite) {
        await preferences.setDecoyTtl(value.toInt());
      } else if (isOverride && schemaV >= 2) {
        await preferences.setDecoyTtl(0);
      }
    }
    if (raw['wallpaperQuality'] case final String quality
        when _validWallpaperQualities.contains(quality.trim())) {
      await preferences.setWallpaperQuality(quality.trim());
    } else if (isOverride && schemaV >= 2) {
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
    required bool isOverride,
    required bool keepLocalDpi,
    required bool keepLocalPreset,
    required bool keepLocalGuard,
    Future<String?> Function()? exportHotspotState,
    Future<void> Function(String rawJson)? importHotspotState,
    Future<String?> Function()? exportBankPrivacyState,
    Future<void> Function(String rawJson)? importBankPrivacyState,
  }) async {
    await _restoreMergeableJsonField(
      raw,
      key: 'dailyTrafficHistory',
      schemaV: schemaV,
      isOverride: isOverride,
      read: preferences.getDailyTrafficHistory,
      write: preferences.setDailyTrafficHistory,
      merge: _mergeDailyTrafficHistory,
    );
    await _restoreMergeableJsonField(
      raw,
      key: 'trustedSecurityProfiles',
      schemaV: schemaV,
      isOverride: isOverride,
      read: preferences.getTrustedSecurityProfiles,
      write: preferences.setTrustedSecurityProfiles,
      merge: _mergeTrustedSecurityProfiles,
    );
    await _restoreMergeableJsonField(
      raw,
      key: 'subscriptionInsights',
      schemaV: schemaV,
      isOverride: isOverride,
      read: preferences.getSubscriptionInsights,
      write: preferences.setSubscriptionInsights,
      merge: _mergeSubscriptionInsights,
    );
    final jsonWriters = <String, Future<void> Function(String?)>{
      if (!keepLocalPreset) ...{
        'optimize4gSnapshot': preferences.setOptimize4gSnapshot,
        'speedBoostSnapshot': preferences.setSpeedBoostSnapshot,
      },
      if (!keepLocalGuard)
        'singleDeviceGuardSnapshot': preferences.setSingleDeviceGuardSnapshot,
    };
    for (final entry in jsonWriters.entries) {
      if (raw[entry.key] case final String value
          when _isValidJsonObject(value)) {
        await entry.value(value);
      } else if (isOverride && schemaV >= 2) {
        await entry.value(null);
      }
    }
    await _restorePortalFields(raw, schemaV: schemaV, isOverride: isOverride);
    if (raw['customSniOverride'] case final String rawSni) {
      final existing = (await preferences.getCustomSniOverride())?.trim() ?? '';
      if (isOverride || existing.isEmpty) {
        final clean = sanitizeSniOverrideHost(rawSni);
        await preferences.setCustomSniOverride(clean.isEmpty ? null : clean);
      }
    } else if (isOverride && schemaV >= 2) {
      await preferences.setCustomSniOverride(null);
    }
    if (!keepLocalDpi) {
      if (raw['customDecoySni'] case final String rawDecoySni) {
        final existing = (await preferences.getCustomDecoySni())?.trim() ?? '';
        if (isOverride || existing.isEmpty) {
          final clean = sanitizeSniOverrideHost(rawDecoySni);
          await preferences.setCustomDecoySni(clean.isEmpty ? null : clean);
        }
      } else if (isOverride && schemaV >= 2) {
        await preferences.setCustomDecoySni(null);
      }
    }
    await _restoreSingletonBlob(
      raw['hotspotStateJson'],
      isOverride: isOverride,
      readLocal: exportHotspotState,
      writeLocal: importHotspotState,
    );
    await _restoreSingletonBlob(
      raw['bankPrivacyStateJson'],
      isOverride: isOverride,
      readLocal: exportBankPrivacyState,
      writeLocal: importBankPrivacyState,
    );
  }

  static Future<void> _restoreSingletonBlob(
    Object? rawValue, {
    required bool isOverride,
    Future<String?> Function()? readLocal,
    Future<void> Function(String rawJson)? writeLocal,
  }) async {
    if (writeLocal == null) return;
    if (rawValue is! String || !_isValidJsonObject(rawValue)) return;
    if (!isOverride) {
      if (readLocal == null) return;
      final existing = await readLocal();
      if (!_isUnsetJsonObject(existing)) return;
    }
    await writeLocal(rawValue);
  }

  static Future<void> _restoreMergeableJsonField(
    Map<String, dynamic> raw, {
    required String key,
    required int schemaV,
    required bool isOverride,
    required Future<String?> Function() read,
    required Future<void> Function(String?) write,
    required String Function(String existing, String incoming) merge,
  }) async {
    if (raw[key] case final String value when _isValidJsonObject(value)) {
      if (isOverride) {
        await write(value);
      } else {
        final existing = await read();
        if (existing == null || !_isValidJsonObject(existing)) {
          await write(value);
        } else {
          await write(merge(existing, value));
        }
      }
    } else if (isOverride && schemaV >= 2) {
      await write(null);
    }
  }

  static Future<void> _restoreWaveExtras(
    Map<String, dynamic> raw, {
    required int schemaV,
    required bool isOverride,
  }) async {
    final rawDpi = raw['dpiAdvancedConfig'];
    Map<String, dynamic>? dpiMap;
    if (rawDpi is Map) {
      dpiMap = Map<String, dynamic>.from(rawDpi);
    } else if (rawDpi is String && _isValidJsonObject(rawDpi)) {
      dpiMap = Map<String, dynamic>.from(json.decode(rawDpi) as Map);
    }
    if (dpiMap != null) {
      if (isOverride || (await preferences.getDpiAdvancedConfig()).isDefault) {
        await preferences.setDpiAdvancedConfig(
          DpiAdvancedConfig.fromJson(dpiMap),
        );
      }
    } else if (isOverride && schemaV >= 3) {
      await preferences.setDpiAdvancedConfig(const DpiAdvancedConfig());
    }
    if (raw['certPins'] case final Map rawPins) {
      final cleanPins = <String, String>{};
      for (final e in rawPins.entries) {
        final host = e.key?.toString().trim().toLowerCase() ?? '';
        final pin = CertPinning.normalizeSha256Pin(e.value?.toString() ?? '');
        if (host.isNotEmpty && pin.isNotEmpty) cleanPins[host] = pin;
      }
      if (isOverride) {
        await preferences.setCertPins(cleanPins);
      } else {
        final existing = await preferences.getCertPins();
        await preferences.setCertPins({...cleanPins, ...existing});
      }
    } else if (isOverride && schemaV >= 3) {
      await preferences.setCertPins(const <String, String>{});
    }
    if (raw['tetherPreferredShareMode'] case final String mode
        when _validTetherShareModes.contains(mode.trim())) {
      final existing = (await preferences.getTetherPreferredShareMode())
          ?.trim();
      if (isOverride || existing == null || existing.isEmpty) {
        await preferences.setTetherPreferredShareMode(mode.trim());
      }
    } else if (isOverride && schemaV >= 3) {
      await preferences.setTetherPreferredShareMode(null);
    }
  }

  static Future<void> _restorePortalFields(
    Map<String, dynamic> raw, {
    required int schemaV,
    required bool isOverride,
  }) async {
    await preferences.clearLegacyPortalSavedPassword();
    final restoredAccounts = switch (raw['portalAccounts']) {
      final String rawAccounts => _sanitizeRestoredPortalAccounts(rawAccounts),
      _ => null,
    };
    if (restoredAccounts != null) {
      if (isOverride) {
        await preferences.setPortalAccounts(restoredAccounts);
      } else {
        final existing = await preferences.getPortalAccounts();
        await preferences.setPortalAccounts(
          existing == null || !_isValidJsonObject(existing)
              ? restoredAccounts
              : _mergePortalAccounts(existing, restoredAccounts),
        );
      }
    } else if (isOverride && schemaV >= 2) {
      await preferences.setPortalAccounts(null);
    }
    final savedOrigin = switch (raw['portalSavedOrigin']) {
      final String origin => derivePortalOrigin(origin),
      _ => null,
    };
    if (savedOrigin != null) {
      await preferences.setPortalSavedOrigin(savedOrigin);
    } else if (isOverride && schemaV >= 2) {
      await preferences.setPortalSavedOrigin(null);
    }
    final savedEmail = switch (raw['portalSavedEmail']) {
      final String email => email.trim(),
      _ => '',
    };
    if (savedEmail.isNotEmpty) {
      await preferences.setPortalSavedEmail(savedEmail);
    } else if (isOverride && schemaV >= 2) {
      await preferences.setPortalSavedEmail(null);
    }
  }

  static String? _exportRedactedPortalAccounts(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final ledger = PortalAccountsLedger.decode(raw);
    if (ledger.entries.isEmpty) return null;
    return json.encode({
      'v': 1,
      'entries': {
        for (final entry in ledger.entries.entries)
          entry.key.toString(): {
            'origin': entry.value.origin,
            'email': entry.value.email,
            if (entry.value.lastSyncedAt != null)
              'lastSyncedAt': entry.value.lastSyncedAt!.millisecondsSinceEpoch,
            'authExpired': true,
          },
      },
    });
  }

  static String? _sanitizeRestoredPortalAccounts(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = json.decode(trimmed);
      if (decoded is! Map) return null;
      final rawEntries = decoded['entries'];
      if (rawEntries is! Map) return null;
      final parsed = <int, PortalAccountBinding>{};
      for (final entry in rawEntries.entries) {
        final id = int.tryParse(entry.key?.toString() ?? '');
        final val = entry.value;
        if (id == null || val is! Map) continue;
        final origin = derivePortalOrigin(val['origin']?.toString());
        final email = val['email']?.toString().trim() ?? '';
        if (origin == null || email.isEmpty) continue;
        final syncedMs = (val['lastSyncedAt'] as num?)?.toInt();
        parsed[id] = PortalAccountBinding(
          origin: origin,
          email: email,
          authToken: '<redacted>',
          lastSyncedAt: syncedMs != null
              ? DateTime.fromMillisecondsSinceEpoch(syncedMs)
              : null,
          authExpired: true,
        );
      }
      if (parsed.isEmpty) return null;
      return PortalAccountsLedger(entries: parsed).encode();
    } catch (_) {
      return null;
    }
  }

  static Map<String, DailyTrafficDay> _decodeDailyTrafficDays(String raw) {
    final decoded = DailyTrafficLedger.decode(raw);
    if (decoded.days.isNotEmpty) return decoded.days;
    final rawMap = json.decode(raw) as Map;
    if (rawMap['days'] is Map) return const {};
    final legacy = <String, DailyTrafficDay>{};
    for (final entry in rawMap.entries) {
      final key = entry.key?.toString() ?? '';
      final value = entry.value;
      if (parseDailyTrafficDayKey(key) != null && value is num && value >= 0) {
        legacy[key] = DailyTrafficDay(dayKey: key, up: 0, down: value.toInt());
      }
    }
    return legacy;
  }

  static String _mergeDailyTrafficHistory(String existing, String incoming) {
    final localDays = _decodeDailyTrafficDays(existing);
    final backupDays = _decodeDailyTrafficDays(incoming);
    if (localDays.isNotEmpty || backupDays.isNotEmpty) {
      return DailyTrafficLedger(days: {...backupDays, ...localDays}).encode();
    }
    final localMap = Map<String, dynamic>.from(json.decode(existing) as Map);
    final backupMap = Map<String, dynamic>.from(json.decode(incoming) as Map);
    return json.encode({...backupMap, ...localMap});
  }

  static String _mergeTrustedSecurityProfiles(
    String existing,
    String incoming,
  ) {
    final localMap = Map<String, dynamic>.from(json.decode(existing) as Map);
    final backupMap = Map<String, dynamic>.from(json.decode(incoming) as Map);
    final localEntries = localMap['entries'] is Map
        ? Map<String, dynamic>.from(localMap['entries'] as Map)
        : const <String, dynamic>{};
    final backupEntries = backupMap['entries'] is Map
        ? Map<String, dynamic>.from(backupMap['entries'] as Map)
        : const <String, dynamic>{};
    final hardened = <String>{
      if (backupMap['hardened'] is List)
        for (final item in backupMap['hardened'] as List) item.toString(),
      if (localMap['hardened'] is List)
        for (final item in localMap['hardened'] as List) item.toString(),
    }.toList()..sort();
    return json.encode({
      'v': 1,
      'entries': {...backupEntries, ...localEntries},
      if (hardened.isNotEmpty) 'hardened': hardened,
    });
  }

  static String _mergeSubscriptionInsights(String existing, String incoming) {
    final local = SubscriptionInsightsLedger.decode(existing);
    final backup = SubscriptionInsightsLedger.decode(incoming);
    return SubscriptionInsightsLedger(
      entries: Map.unmodifiable({...backup.entries, ...local.entries}),
    ).encode();
  }

  static String _mergePortalAccounts(String existing, String incoming) {
    final local = PortalAccountsLedger.decode(existing);
    final backup = PortalAccountsLedger.decode(incoming);
    return PortalAccountsLedger(
      entries: Map.unmodifiable({...backup.entries, ...local.entries}),
    ).encode();
  }

  static bool _isUnsetJsonObject(String? input) {
    if (input == null) return true;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return true;
    try {
      final decoded = json.decode(trimmed);
      return decoded is Map && decoded.isEmpty;
    } catch (_) {
      return false;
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
