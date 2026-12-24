import 'dart:convert';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/yaml_writer.dart';

export 'package:fl_clash/common/android_4g_config_optimizer.dart';
export 'package:fl_clash/common/security_utils.dart';
export 'package:fl_clash/common/subscription_insights.dart';
export 'package:fl_clash/common/tls_evasion.dart';

abstract final class SmartHubBackupCodec {
  static const key = 'smartHubExtras';
  static const schemaVersion = 2;
  static const _validWallpaperQualities = {'standard', 'uhd2k', 'ultra8k'};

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
    return <String, dynamic>{
      'v': schemaVersion,
      'adBlockShield': await preferences.getAdBlockShield(),
      'autoDecoySni': await preferences.getAutoDecoySni(),
      'tlsFragment': await preferences.getTlsFragment(),
      'decoyMethod': decoyMethod,
      'decoyTtl': decoyTtl,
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
      'expertMode': await preferences.getExpertMode(),
      'singleDeviceGuard': await preferences.getSingleDeviceGuard(),
      'portalRememberLogin': await preferences.getPortalRememberLogin(),
      'wallpaperScrimOpacity': await preferences.getWallpaperScrimOpacity(),
      'hideTimeoutProxies': ?hideTimeoutProxies,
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
    Future<void> Function(String rawJson)? importHotspotState,
    Future<void> Function(String rawJson)? importBankPrivacyState,
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final schemaV = raw['v'] is num ? (raw['v'] as num).toInt() : 0;
    await _restoreBoolFlags(raw, setHideTimeoutProxies: setHideTimeoutProxies);
    await _restoreNumericAndTheme(
      raw,
      schemaV: schemaV,
      isOverride: isOverride,
    );
    await _restoreStructuredFields(
      raw,
      schemaV: schemaV,
      isOverride: isOverride,
      importHotspotState: importHotspotState,
      importBankPrivacyState: importBankPrivacyState,
    );
  }

  static Future<void> _restoreBoolFlags(
    Map<String, dynamic> raw, {
    void Function(bool value)? setHideTimeoutProxies,
  }) async {
    final boolWriters = <String, Future<void> Function(bool)>{
      'adBlockShield': preferences.setAdBlockShield,
      'autoDecoySni': preferences.setAutoDecoySni,
      'tlsFragment': preferences.setTlsFragment,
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
      'expertMode': preferences.setExpertMode,
      'singleDeviceGuard': preferences.setSingleDeviceGuard,
      'portalRememberLogin': preferences.setPortalRememberLogin,
    };
    if (raw['optimize4gPreset'] is bool) {
      await preferences.setBetltone0dSyncV0936(true);
    }
    for (final entry in boolWriters.entries) {
      if (raw[entry.key] case final bool value) {
        await entry.value(value);
      }
    }
    if (raw['optimize4gPreset'] == true && raw['speedBoostPreset'] == true) {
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
  }) async {
    if (raw['mobileDelayTestConcurrency'] case final num value
        when value.isFinite) {
      await preferences.setMobileDelayTestConcurrency(value.toInt());
    }
    if (raw['decoyMethod'] case final String value) {
      await preferences.setDecoyMethod(value);
    } else if (isOverride && schemaV >= 2) {
      await preferences.setDecoyMethod(defaultDecoyMethod);
    }
    if (raw['decoyTtl'] case final num value when value.isFinite) {
      await preferences.setDecoyTtl(value.toInt());
    } else if (isOverride && schemaV >= 2) {
      await preferences.setDecoyTtl(0);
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
    Future<void> Function(String rawJson)? importHotspotState,
    Future<void> Function(String rawJson)? importBankPrivacyState,
  }) async {
    final jsonWriters = <String, Future<void> Function(String?)>{
      'dailyTrafficHistory': preferences.setDailyTrafficHistory,
      'trustedSecurityProfiles': preferences.setTrustedSecurityProfiles,
      'subscriptionInsights': preferences.setSubscriptionInsights,
      'optimize4gSnapshot': preferences.setOptimize4gSnapshot,
      'speedBoostSnapshot': preferences.setSpeedBoostSnapshot,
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
      final clean = sanitizeSniOverrideHost(rawSni);
      await preferences.setCustomSniOverride(clean.isEmpty ? null : clean);
    } else if (isOverride && schemaV >= 2) {
      await preferences.setCustomSniOverride(null);
    }
    if (raw['customDecoySni'] case final String rawDecoySni) {
      final clean = sanitizeSniOverrideHost(rawDecoySni);
      await preferences.setCustomDecoySni(clean.isEmpty ? null : clean);
    } else if (isOverride && schemaV >= 2) {
      await preferences.setCustomDecoySni(null);
    }
    if (importHotspotState != null) {
      if (raw['hotspotStateJson'] case final String hotspotJson
          when _isValidJsonObject(hotspotJson)) {
        await importHotspotState(hotspotJson);
      }
    }
    if (importBankPrivacyState != null) {
      if (raw['bankPrivacyStateJson'] case final String bankJson
          when _isValidJsonObject(bankJson)) {
        await importBankPrivacyState(bankJson);
      }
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
      await preferences.setPortalAccounts(restoredAccounts);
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

typedef CompatShareDecodeResult = ({
  List<Map<String, dynamic>> proxies,
  List<String> innerLinks,
});

const _compatShareSchemes = {'v2rayn', 'wireguard', 'wg', 'socks4', 'socks4a'};

bool isCompatShareLink(String raw) {
  final line = raw.trim();
  if (line.isEmpty) return false;
  if (line.startsWith('{') || line.startsWith('[')) return true;
  final sep = line.indexOf('://');
  return sep > 0 &&
      _compatShareSchemes.contains(line.substring(0, sep).toLowerCase());
}

CompatShareDecodeResult decodeCompatShareLine(String rawLine) {
  final line = rawLine.trim();
  if (line.isEmpty || line.startsWith('#') || line.startsWith(';')) {
    return const (proxies: [], innerLinks: []);
  }
  final sep = line.indexOf('://');
  if (sep > 0) {
    switch (line.substring(0, sep).toLowerCase()) {
      case 'v2rayn':
        return _decodeV2RayNWrapper(line);
      case 'wireguard' || 'wg':
        return (proxies: parseWireGuardShareLink(line), innerLinks: const []);
      case 'socks4' || 'socks4a':
        return (proxies: parseSocks4ShareLink(line), innerLinks: const []);
    }
  }
  if (line.startsWith('{') || line.startsWith('[')) {
    return (proxies: parseXrayJsonOutbounds(line), innerLinks: const []);
  }
  return const (proxies: [], innerLinks: []);
}

Uint8List? normalizeCompatProfileBytes(Uint8List bytes) {
  if (bytes.isEmpty) return null;
  final String text;
  try {
    text = utf8.decode(bytes).trim();
  } catch (_) {
    return null;
  }
  if (text.isEmpty) return null;
  final lower = text.toLowerCase();
  if (lower.contains('[interface]') && lower.contains('[peer]')) {
    final proxies = parseWireGuardConf(text);
    if (proxies.isEmpty) return null;
    return Uint8List.fromList(utf8.encode(writeYaml({'proxies': proxies})));
  }
  if (text.startsWith('{') || text.startsWith('[')) {
    final proxies = parseXrayJsonOutbounds(text);
    if (proxies.isEmpty) return null;
    return Uint8List.fromList(utf8.encode(writeYaml({'proxies': proxies})));
  }
  final lines = [
    for (final raw in text.split('\n'))
      if (raw.trim().isNotEmpty &&
          !raw.trim().startsWith('#') &&
          !raw.trim().startsWith(';'))
        raw.trim(),
  ];
  if (lines.isEmpty || !lines.every(isCompatShareLink)) return null;
  final proxies = <Map<String, dynamic>>[];
  final innerLinks = <String>[];
  for (final line in lines) {
    final res = decodeCompatShareLine(line);
    proxies.addAll(res.proxies);
    innerLinks.addAll(res.innerLinks);
  }
  if (proxies.isNotEmpty && innerLinks.isEmpty) {
    return Uint8List.fromList(utf8.encode(writeYaml({'proxies': proxies})));
  }
  if (proxies.isEmpty && innerLinks.isNotEmpty) {
    return Uint8List.fromList(utf8.encode(innerLinks.join('\n')));
  }
  return null;
}

CompatShareDecodeResult _decodeV2RayNWrapper(String line) {
  final body = line.substring(line.indexOf('://') + 3);
  final hash = body.indexOf('#');
  final payload = hash >= 0 ? body.substring(0, hash) : body;
  final fragment = hash >= 0 ? body.substring(hash + 1).trim() : '';
  final decodedBytes = decodeCompatBase64(payload);
  if (decodedBytes == null) return const (proxies: [], innerLinks: []);
  final text = utf8.decode(decodedBytes, allowMalformed: true).trim();
  if (text.isEmpty) return const (proxies: [], innerLinks: []);
  if (text.startsWith('{') || text.startsWith('[')) {
    final proxies = parseXrayJsonOutbounds(text);
    if (proxies.isNotEmpty) {
      return (
        proxies: _applyFallbackFragmentName(proxies, fragment),
        innerLinks: const [],
      );
    }
  }
  final wg = parseWireGuardConf(text);
  if (wg.isNotEmpty) {
    return (
      proxies: _applyFallbackFragmentName(wg, fragment),
      innerLinks: const [],
    );
  }
  final proxies = <Map<String, dynamic>>[];
  final innerLinks = <String>[];
  for (final raw in text.split('\n')) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) continue;
    if (isCompatShareLink(trimmed)) {
      final nested = decodeCompatShareLine(trimmed);
      proxies.addAll(nested.proxies);
      innerLinks.addAll(nested.innerLinks);
    } else if (trimmed.contains('://')) {
      innerLinks.add(trimmed);
    }
  }
  return (
    proxies: _applyFallbackFragmentName(proxies, fragment),
    innerLinks: innerLinks,
  );
}

List<Map<String, dynamic>> _applyFallbackFragmentName(
  List<Map<String, dynamic>> proxies,
  String fragment,
) {
  if (fragment.isEmpty || proxies.length != 1) return proxies;
  final name = Uri.decodeQueryComponent(fragment).trim();
  if (name.isEmpty) return proxies;
  final existing = proxies.first['name']?.toString().trim() ?? '';
  if (existing.isEmpty) proxies.first['name'] = name;
  return proxies;
}

List<Map<String, dynamic>> parseXrayJsonOutbounds(String content) {
  final Object? raw;
  try {
    raw = json.decode(content);
  } catch (_) {
    return const [];
  }
  final outbounds = <Map<String, dynamic>>[];
  if (raw is Map) {
    final map = Map<String, dynamic>.from(raw);
    const clashKeys = ['proxies', 'proxy-providers', 'proxy-groups', 'rules'];
    if (clashKeys.any(map.containsKey)) return const [];
    final list = map['outbounds'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) outbounds.add(Map<String, dynamic>.from(item));
      }
    } else if (map['protocol'] is String) {
      outbounds.add(map);
    }
  } else if (raw is List) {
    for (final item in raw) {
      if (item is Map) outbounds.add(Map<String, dynamic>.from(item));
    }
  }
  return [
    for (var i = 0; i < outbounds.length; i++)
      ?_convertXrayOutbound(outbounds[i], i),
  ];
}

String _str(Map<String, dynamic>? m, String key) =>
    m?[key] is String ? (m![key] as String).trim() : '';

int _num(Map<String, dynamic>? m, String key) => switch (m?[key]) {
  final int v => v,
  final num v => v.toInt(),
  final String v => int.tryParse(v.trim()) ?? 0,
  _ => 0,
};

Map<String, dynamic>? _map(Map<String, dynamic>? m, String key) =>
    m?[key] is Map ? Map<String, dynamic>.from(m![key] as Map) : null;

Map<String, dynamic>? _firstMap(Map<String, dynamic>? m, String key) {
  final list = m?[key];
  if (list is List && list.isNotEmpty && list.first is Map) {
    return Map<String, dynamic>.from(list.first as Map);
  }
  return null;
}

List<String> _strList(Map<String, dynamic>? m, String key) {
  final list = m?[key];
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is String && item.trim().isNotEmpty) item.trim(),
  ];
}

Map<String, dynamic>? _convertXrayOutbound(
  Map<String, dynamic> outbound,
  int index,
) {
  final protocol = _str(outbound, 'protocol').toLowerCase();
  if (protocol.isEmpty ||
      const {'freedom', 'blackhole', 'dns', 'loopback'}.contains(protocol)) {
    return null;
  }
  final settings = _map(outbound, 'settings');
  final stream = _map(outbound, 'streamSettings');
  var tag = _str(outbound, 'tag');
  if (tag.isEmpty || tag == 'proxy') tag = '$protocol-${index + 1}';
  if (protocol == 'vless' || protocol == 'vmess') {
    final vnext = _firstMap(settings, 'vnext');
    final user = _firstMap(vnext, 'users');
    final server = _str(vnext, 'address');
    final port = _num(vnext, 'port');
    final uuid = _str(user, 'id');
    if (server.isEmpty || port <= 0 || uuid.isEmpty) return null;
    final proxy = <String, dynamic>{
      'name': tag,
      'type': protocol,
      'server': server,
      'port': port,
      'uuid': uuid,
      'udp': true,
    };
    if (protocol == 'vmess') {
      final cipher = _str(user, 'security');
      proxy['alterId'] = _num(user, 'alterId');
      proxy['cipher'] = cipher.isEmpty ? 'auto' : cipher;
    } else if (_str(user, 'flow').isNotEmpty) {
      proxy['flow'] = _str(user, 'flow');
    }
    _applyXrayStream(proxy, stream, protocol);
    return proxy;
  }
  if (protocol == 'trojan' ||
      protocol == 'shadowsocks' ||
      protocol == 'socks' ||
      protocol == 'http') {
    return _convertXrayServerOutbound(protocol, tag, settings, stream);
  }
  if (protocol == 'wireguard') {
    final secretKey = _str(settings, 'secretKey');
    final peer = _firstMap(settings, 'peers');
    final pubKey = _str(peer, 'publicKey');
    final ep = splitCompatHostPort(_str(peer, 'endpoint'));
    if (secretKey.isEmpty || pubKey.isEmpty || ep == null) return null;
    final proxy = <String, dynamic>{
      'name': tag,
      'type': 'wireguard',
      'server': ep.$1,
      'port': ep.$2,
      'private-key': secretKey,
      'public-key': pubKey,
      'udp': true,
      'remote-dns-resolve': true,
    };
    final psk = _str(peer, 'preSharedKey');
    if (psk.isNotEmpty) proxy['pre-shared-key'] = psk;
    final mtu = _num(settings, 'mtu');
    if (mtu > 0) proxy['mtu'] = mtu;
    final addrs = _strList(settings, 'address');
    if (addrs.isNotEmpty) {
      final (v4, v6) = splitWireGuardAddresses(addrs.join(','));
      if (v4.isNotEmpty) proxy['ip'] = v4;
      if (v6.isNotEmpty) proxy['ipv6'] = v6;
    }
    return proxy;
  }
  return null;
}

Map<String, dynamic>? _convertXrayServerOutbound(
  String protocol,
  String tag,
  Map<String, dynamic>? settings,
  Map<String, dynamic>? stream,
) {
  final srv = _firstMap(settings, 'servers');
  final server = _str(srv, 'address');
  final port = _num(srv, 'port');
  if (server.isEmpty || port <= 0) return null;
  if (protocol == 'trojan') {
    final password = _str(srv, 'password');
    if (password.isEmpty) return null;
    final proxy = <String, dynamic>{
      'name': tag,
      'type': 'trojan',
      'server': server,
      'port': port,
      'password': password,
      'udp': true,
    };
    _applyXrayStream(proxy, stream, protocol);
    return proxy;
  }
  if (protocol == 'shadowsocks') {
    final method = _str(srv, 'method');
    if (method.isEmpty) return null;
    return {
      'name': tag,
      'type': 'ss',
      'server': server,
      'port': port,
      'cipher': method,
      'password': _str(srv, 'password'),
      'udp': true,
    };
  }
  final kind = protocol == 'http' ? 'http' : 'socks5';
  final proxy = <String, dynamic>{
    'name': tag,
    'type': kind,
    'server': server,
    'port': port,
  };
  final user = _firstMap(srv, 'users');
  if (_str(user, 'user').isNotEmpty) proxy['username'] = _str(user, 'user');
  if (_str(user, 'pass').isNotEmpty) proxy['password'] = _str(user, 'pass');
  _applyXrayStream(proxy, stream, kind);
  return proxy;
}

void _applyXrayStream(
  Map<String, dynamic> proxy,
  Map<String, dynamic>? stream,
  String protocol,
) {
  if (stream == null || stream.isEmpty) return;
  final sniKey = protocol == 'trojan' ? 'sni' : 'servername';
  final security = _str(stream, 'security').toLowerCase();
  if (security == 'tls') {
    proxy['tls'] = true;
    final tls = _map(stream, 'tlsSettings');
    if (_str(tls, 'serverName').isNotEmpty) {
      proxy[sniKey] = _str(tls, 'serverName');
    }
    if (tls?['allowInsecure'] == true) proxy['skip-cert-verify'] = true;
    final alpn = _strList(tls, 'alpn');
    if (alpn.isNotEmpty) proxy['alpn'] = alpn;
    final fp = _str(tls, 'fingerprint');
    proxy['client-fingerprint'] = fp.isNotEmpty ? fp : 'chrome120';
  } else if (security == 'reality') {
    proxy['tls'] = true;
    final reality = _map(stream, 'realitySettings');
    if (_str(reality, 'serverName').isNotEmpty) {
      proxy[sniKey] = _str(reality, 'serverName');
    }
    final fp = _str(reality, 'fingerprint');
    proxy['client-fingerprint'] = fp.isNotEmpty ? fp : 'chrome';
    final opts = <String, dynamic>{
      if (_str(reality, 'publicKey').isNotEmpty)
        'public-key': _str(reality, 'publicKey'),
      if (_str(reality, 'shortId').isNotEmpty)
        'short-id': _str(reality, 'shortId'),
    };
    if (opts.isNotEmpty) proxy['reality-opts'] = opts;
  }
  final network = _str(stream, 'network').toLowerCase();
  if (network == 'ws' || network == 'httpupgrade') {
    proxy['network'] = 'ws';
    final ws = _map(
      stream,
      network == 'httpupgrade' ? 'httpupgradeSettings' : 'wsSettings',
    );
    final headers = <String, String>{
      for (final e in (_map(ws, 'headers') ?? const {}).entries)
        if (e.value is String) e.key: e.value as String,
      if (_str(ws, 'host').isNotEmpty) 'Host': _str(ws, 'host'),
    };
    final opts = <String, dynamic>{
      if (_str(ws, 'path').isNotEmpty) 'path': _str(ws, 'path'),
      if (headers.isNotEmpty) 'headers': headers,
      if (network == 'httpupgrade') 'v2ray-http-upgrade': true,
    };
    if (opts.isNotEmpty) proxy['ws-opts'] = opts;
  } else if (network == 'grpc') {
    proxy['network'] = 'grpc';
    final svc = _str(_map(stream, 'grpcSettings'), 'serviceName');
    if (svc.isNotEmpty) proxy['grpc-opts'] = {'grpc-service-name': svc};
  } else if (network == 'h2' || network == 'http') {
    proxy['network'] = 'h2';
    final h2 = _map(stream, 'httpSettings');
    final hosts = _strList(h2, 'host');
    final opts = <String, dynamic>{
      if (_str(h2, 'path').isNotEmpty) 'path': _str(h2, 'path'),
      if (hosts.isNotEmpty) 'host': hosts,
    };
    if (opts.isNotEmpty) proxy['h2-opts'] = opts;
  }
}
