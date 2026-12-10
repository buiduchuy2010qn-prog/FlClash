import 'dart:convert';

import 'package:fl_clash/common/converter.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';

const _validDnsModes = {'normal', 'fake-ip', 'redir-host', 'hosts'};
const _validDnsCacheAlgorithms = {'lru', 'arc'};
const _validFakeIpFilterModes = {'blacklist', 'whitelist', 'rule'};
const _validModes = {'rule', 'global', 'direct'};
const _validLogLevels = {'debug', 'info', 'warning', 'error', 'silent'};
const _validExternalControllers = {'', '127.0.0.1:9090'};

class PresetSnapshot {
  const PresetSnapshot({
    required this.clash,
    required this.vpn,
    required this.network,
  });

  final PatchClashConfig clash;
  final VpnProps vpn;
  final NetworkProps network;
}

Map<String, Object?> _stringKeyMap(Map raw) => {
  for (final entry in raw.entries) entry.key.toString(): entry.value,
};

List<String>? _filterOverrideKeys<K extends OverrideKey>(
  Object? raw,
  List<K> values,
) {
  if (raw is! List) return null;
  final byPath = {for (final key in values) key.path: key.path};
  final byName = {for (final key in values) key.name: key.path};
  final kept = <String>{};
  for (final item in raw) {
    if (item is! String) continue;
    final resolved = byPath[item] ?? byName[item];
    if (resolved != null) kept.add(resolved);
  }
  return kept.toList();
}

Map<String, Object?> _sanitizeTunMap(Map rawTun) {
  final tun = _stringKeyMap(rawTun)
    ..remove('stack')
    ..remove('gso')
    ..remove('auto-route')
    ..remove('auto-detect-interface')
    ..remove('auto-redirect');
  if (tun.containsKey('congestion-controller')) {
    final value = tun['congestion-controller'];
    if (value is! String || !congestionControllers.contains(value)) {
      tun['congestion-controller'] = defaultCongestionController;
    }
  }
  if (tun.containsKey('mtu') && tun['mtu'] is! num) tun.remove('mtu');
  if (tun.containsKey('enable') && tun['enable'] is! bool) tun.remove('enable');
  return tun;
}

Map<String, Object?> _sanitizeDnsMap(Map rawDns) {
  final dns = _stringKeyMap(rawDns);
  if (dns.containsKey('enhanced-mode') &&
      !_validDnsModes.contains(dns['enhanced-mode'])) {
    dns['enhanced-mode'] = 'fake-ip';
  }
  if (dns.containsKey('cache-algorithm') &&
      !_validDnsCacheAlgorithms.contains(dns['cache-algorithm'])) {
    dns.remove('cache-algorithm');
  }
  if (dns.containsKey('fake-ip-filter-mode') &&
      !_validFakeIpFilterModes.contains(dns['fake-ip-filter-mode'])) {
    dns.remove('fake-ip-filter-mode');
  }
  return dns;
}

void _sanitizeOverrideKeyField<K extends OverrideKey>(
  Map<String, Object?> jsonMap, {
  required String kebabKey,
  required String camelKey,
  required List<K> values,
}) {
  if (!jsonMap.containsKey(kebabKey) && !jsonMap.containsKey(camelKey)) return;
  final filtered = _filterOverrideKeys(
    jsonMap[kebabKey] ?? jsonMap[camelKey],
    values,
  );
  jsonMap.remove(camelKey);
  if (filtered != null) {
    jsonMap[kebabKey] = filtered;
  } else {
    jsonMap.remove(kebabKey);
  }
}

Map<String, Object?> _sanitizeLegacyClashJson(Map<String, Object?> raw) {
  final sanitized = Map<String, Object?>.from(raw);
  if (sanitized.containsKey('mode') &&
      !_validModes.contains(sanitized['mode'])) {
    sanitized.remove('mode');
  }
  if (sanitized.containsKey('log-level') &&
      !_validLogLevels.contains(sanitized['log-level'])) {
    sanitized.remove('log-level');
  }
  if (sanitized.containsKey('external-controller') &&
      !_validExternalControllers.contains(sanitized['external-controller'])) {
    sanitized.remove('external-controller');
  }
  if (sanitized['tun'] case final Map rawTun) {
    sanitized['tun'] = _sanitizeTunMap(rawTun);
  } else {
    sanitized.remove('tun');
  }
  if (sanitized['tun-override'] case final Map rawTunOverride) {
    sanitized['tun-override'] = _sanitizeTunMap(rawTunOverride);
  } else {
    sanitized.remove('tun-override');
  }
  if (sanitized['dns'] case final Map rawDns) {
    sanitized['dns'] = _sanitizeDnsMap(rawDns);
  } else {
    sanitized.remove('dns');
  }
  _sanitizeOverrideKeyField(
    sanitized,
    kebabKey: 'tun-override-keys',
    camelKey: 'tunOverrideKeys',
    values: TunOverrideKey.values,
  );
  if (!sanitized.containsKey('tun-override') &&
      sanitized.containsKey('tun-override-keys') &&
      sanitized['tun'] is Map) {
    sanitized['tun-override'] = _stringKeyMap(sanitized['tun'] as Map);
  }
  _sanitizeOverrideKeyField(
    sanitized,
    kebabKey: 'dns-override-keys',
    camelKey: 'dnsOverrideKeys',
    values: DnsOverrideKey.values,
  );
  _sanitizeOverrideKeyField(
    sanitized,
    kebabKey: 'general-override-keys',
    camelKey: 'generalOverrideKeys',
    values: GeneralOverrideKey.values,
  );
  return sanitized;
}

Map<String, Object?> _sanitizeLegacyNetworkJson(Map<String, Object?> raw) {
  final sanitized = Map<String, Object?>.from(raw);
  if (sanitized.containsKey('routeMode') &&
      !sanitized.containsKey('bypassPrivateRoute')) {
    sanitized['bypassPrivateRoute'] = sanitized['routeMode'] == 'bypassPrivate';
  }
  sanitized.remove('routeMode');
  return sanitized;
}

PresetSnapshot? decodeSafePresetSnapshot(String rawJson) {
  final Object? decoded;
  try {
    decoded = json.decode(rawJson);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;
  final root = _stringKeyMap(decoded);
  final hasSection =
      root['clash'] is Map || root['vpn'] is Map || root['network'] is Map;
  if (!hasSection) return null;
  var clash = defaultClashConfig;
  if (root['clash'] case final Map rawClash) {
    try {
      clash = PatchClashConfig.safeFormJson(
        _sanitizeLegacyClashJson(_stringKeyMap(rawClash)),
      );
    } catch (_) {
      clash = defaultClashConfig;
    }
  }
  var vpn = defaultVpnProps;
  if (root['vpn'] case final Map rawVpn) {
    try {
      vpn = decodeSalvaging(
        'preset vpn',
        _stringKeyMap(rawVpn),
        VpnProps.fromJson,
      );
    } catch (_) {
      vpn = defaultVpnProps;
    }
  }
  var network = defaultNetworkProps;
  if (root['network'] case final Map rawNetwork) {
    try {
      network = decodeSalvaging(
        'preset network',
        _sanitizeLegacyNetworkJson(_stringKeyMap(rawNetwork)),
        NetworkProps.fromJson,
      );
    } catch (_) {
      network = defaultNetworkProps;
    }
  }
  return PresetSnapshot(clash: clash, vpn: vpn, network: network);
}
