import 'package:fl_clash/common/sni_override.dart';
import 'package:flutter/foundation.dart' show immutable;

const _eligibleDecoyTypes = <String>{
  'vless',
  'vmess',
  'trojan',
  'anytls',
  'http',
  'socks5',
  'ss',
  'naive',
  'snell',
};

const _alwaysTlsTypes = <String>{'trojan', 'anytls', 'naive'};

const _nonTcpNetworks = <String>{'kcp', 'quic', 'hysteria', 'hysteria2'};

const _carrierZeroRatedHostKeywords = <String>[
  'tiktok',
  'bytedance',
  'byteoversea',
  'ttlivecdn',
  'musical.ly',
  'garenanow',
  'kgvn',
  'lienquan',
  'youtube',
  'googlevideo',
  'ytimg',
  'ggpht',
  'facebook',
  'fbcdn',
  'fbsbx',
  'instagram',
  'cdninstagram',
  'zalo',
  'zadn',
  'tv360',
  'mytv',
  'vieon',
  'cliptv',
  'fptplay',
  'spotify',
  'scdn.co',
  'netflix',
  'nflxvideo',
  'viettel',
  'vinaphone',
  'mobifone',
];

bool _isCarrierZeroRatedHost(String host) {
  final lower = host.trim().toLowerCase();
  if (lower.isEmpty) return false;
  return _carrierZeroRatedHostKeywords.any(lower.contains);
}

const defaultDecoyMethod = 'hello';
const supportedDecoyMethods = <String>['hello', 'swap', 'get', 'post', 'hex'];

const defaultDecoyDropMode = 'auto';
const supportedDecoyDropModes = <String>['auto', 'ipopt', 'md5'];

const defaultFragmentLength = '50-100';
const defaultFragmentInterval = '10-20';

enum DpiFragmentPreset { fastMerge, balanced, aggressive }

String sanitizeDecoyMethod(String raw) {
  return switch (raw.trim().toLowerCase()) {
    'hello' || 'decoy222' || 'clienthello' => 'hello',
    'swap' || 'fullhello' => 'swap',
    'get' => 'get',
    'post' => 'post',
    'hex' => 'hex',
    _ => defaultDecoyMethod,
  };
}

String sanitizeDecoyDropMode(String raw) {
  return switch (raw.trim().toLowerCase()) {
    'ipopt' => 'ipopt',
    'md5' => 'md5',
    _ => defaultDecoyDropMode,
  };
}

String sanitizeDecoyHex(String raw) {
  final compact = raw.replaceAll(RegExp(r'\s+'), '').toLowerCase();
  final stripped = compact.startsWith('0x') ? compact.substring(2) : compact;
  if (stripped.length < 12 || stripped.length.isOdd) return '';
  if (!RegExp(r'^[0-9a-f]+$').hasMatch(stripped)) return '';
  return stripped;
}

int sanitizeDecoyTtl(int raw) => raw < 0 ? 0 : (raw > 255 ? 255 : raw);

int sanitizeFragmentMaxSplit(int raw) =>
    raw < 0 ? 0 : (raw > 65535 ? 65535 : raw);

String sanitizeFragmentRange(String raw, String fallback) {
  final parts = <String>[];
  for (final item in raw.split(',')) {
    final s = item.trim();
    if (s.isEmpty) continue;
    final dash = s.indexOf('-');
    if (dash >= 0) {
      final a = int.tryParse(s.substring(0, dash).trim());
      final b = int.tryParse(s.substring(dash + 1).trim());
      if (a == null || b == null || a < 0 || b < 0 || a > 65535 || b > 65535) {
        continue;
      }
      final lo = a <= b ? a : b;
      final hi = a <= b ? b : a;
      parts.add(lo == hi ? '$lo' : '$lo-$hi');
    } else {
      final v = int.tryParse(s);
      if (v == null || v < 0 || v > 65535) continue;
      parts.add('$v');
    }
  }
  return parts.isEmpty ? fallback : parts.join(',');
}

@immutable
class DpiAdvancedConfig {
  const DpiAdvancedConfig({
    this.decoyDropMode = defaultDecoyDropMode,
    this.decoyHex = '',
    this.fragmentLength = defaultFragmentLength,
    this.fragmentInterval = defaultFragmentInterval,
    this.fragmentMaxSplit = 0,
    this.rawTcpSplit = false,
  });

  factory DpiAdvancedConfig.fromPreset(
    DpiFragmentPreset preset, {
    DpiAdvancedConfig base = const DpiAdvancedConfig(),
  }) {
    return switch (preset) {
      DpiFragmentPreset.fastMerge => base.copyWith(
        fragmentLength: '30-60',
        fragmentInterval: '0',
        fragmentMaxSplit: 0,
        rawTcpSplit: false,
      ),
      DpiFragmentPreset.balanced => base.copyWith(
        fragmentLength: '50-100',
        fragmentInterval: '10-20',
        fragmentMaxSplit: 0,
        rawTcpSplit: false,
      ),
      DpiFragmentPreset.aggressive => base.copyWith(
        fragmentLength: '10-20',
        fragmentInterval: '10-20',
        fragmentMaxSplit: 0,
        rawTcpSplit: true,
      ),
    };
  }

  factory DpiAdvancedConfig.fromJson(Map<String, dynamic> json) {
    return DpiAdvancedConfig(
      decoyDropMode: sanitizeDecoyDropMode(
        json['decoyDropMode']?.toString() ?? defaultDecoyDropMode,
      ),
      decoyHex: sanitizeDecoyHex(json['decoyHex']?.toString() ?? ''),
      fragmentLength: sanitizeFragmentRange(
        json['fragmentLength']?.toString() ?? '',
        defaultFragmentLength,
      ),
      fragmentInterval: sanitizeFragmentRange(
        json['fragmentInterval']?.toString() ?? '',
        defaultFragmentInterval,
      ),
      fragmentMaxSplit: sanitizeFragmentMaxSplit(
        (json['fragmentMaxSplit'] as num?)?.toInt() ?? 0,
      ),
      rawTcpSplit: json['rawTcpSplit'] == true,
    );
  }

  final String decoyDropMode;
  final String decoyHex;
  final String fragmentLength;
  final String fragmentInterval;
  final int fragmentMaxSplit;
  final bool rawTcpSplit;

  bool get isDefault =>
      decoyDropMode == defaultDecoyDropMode &&
      decoyHex.isEmpty &&
      fragmentLength == defaultFragmentLength &&
      fragmentInterval == defaultFragmentInterval &&
      fragmentMaxSplit == 0 &&
      !rawTcpSplit;

  DpiFragmentPreset? get matchingPreset {
    if (fragmentLength == '30-60' &&
        fragmentInterval == '0' &&
        fragmentMaxSplit == 0 &&
        !rawTcpSplit) {
      return DpiFragmentPreset.fastMerge;
    }
    if (fragmentLength == '50-100' &&
        fragmentInterval == '10-20' &&
        fragmentMaxSplit == 0 &&
        !rawTcpSplit) {
      return DpiFragmentPreset.balanced;
    }
    if (fragmentLength == '10-20' &&
        fragmentInterval == '10-20' &&
        fragmentMaxSplit == 0 &&
        rawTcpSplit) {
      return DpiFragmentPreset.aggressive;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'decoyDropMode': sanitizeDecoyDropMode(decoyDropMode),
    'decoyHex': sanitizeDecoyHex(decoyHex),
    'fragmentLength': sanitizeFragmentRange(
      fragmentLength,
      defaultFragmentLength,
    ),
    'fragmentInterval': sanitizeFragmentRange(
      fragmentInterval,
      defaultFragmentInterval,
    ),
    'fragmentMaxSplit': sanitizeFragmentMaxSplit(fragmentMaxSplit),
    'rawTcpSplit': rawTcpSplit,
  };

  DpiAdvancedConfig copyWith({
    String? decoyDropMode,
    String? decoyHex,
    String? fragmentLength,
    String? fragmentInterval,
    int? fragmentMaxSplit,
    bool? rawTcpSplit,
  }) {
    return DpiAdvancedConfig(
      decoyDropMode: decoyDropMode == null
          ? this.decoyDropMode
          : sanitizeDecoyDropMode(decoyDropMode),
      decoyHex: decoyHex == null ? this.decoyHex : sanitizeDecoyHex(decoyHex),
      fragmentLength: fragmentLength == null
          ? this.fragmentLength
          : sanitizeFragmentRange(fragmentLength, defaultFragmentLength),
      fragmentInterval: fragmentInterval == null
          ? this.fragmentInterval
          : sanitizeFragmentRange(fragmentInterval, defaultFragmentInterval),
      fragmentMaxSplit: fragmentMaxSplit == null
          ? this.fragmentMaxSplit
          : sanitizeFragmentMaxSplit(fragmentMaxSplit),
      rawTcpSplit: rawTcpSplit ?? this.rawTcpSplit,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DpiAdvancedConfig &&
      other.decoyDropMode == decoyDropMode &&
      other.decoyHex == decoyHex &&
      other.fragmentLength == fragmentLength &&
      other.fragmentInterval == fragmentInterval &&
      other.fragmentMaxSplit == fragmentMaxSplit &&
      other.rawTcpSplit == rawTcpSplit;

  @override
  int get hashCode => Object.hash(
    decoyDropMode,
    decoyHex,
    fragmentLength,
    fragmentInterval,
    fragmentMaxSplit,
    rawTcpSplit,
  );
}

@immutable
class TlsEvasionSettings {
  const TlsEvasionSettings({
    this.autoDecoySni = false,
    this.customDecoySni = '',
    this.decoyMethod = defaultDecoyMethod,
    this.decoyTtl = 0,
    this.tlsFragment = false,
    this.decoyDropMode = defaultDecoyDropMode,
    this.decoyHex = '',
    this.fragmentLength = defaultFragmentLength,
    this.fragmentInterval = defaultFragmentInterval,
    this.fragmentMaxSplit = 0,
    this.rawTcpSplit = false,
  });

  final bool autoDecoySni;
  final String customDecoySni;
  final String decoyMethod;
  final int decoyTtl;
  final bool tlsFragment;
  final String decoyDropMode;
  final String decoyHex;
  final String fragmentLength;
  final String fragmentInterval;
  final int fragmentMaxSplit;
  final bool rawTcpSplit;

  bool get hasAny =>
      autoDecoySni ||
      sanitizeSniOverrideHost(customDecoySni).isNotEmpty ||
      (sanitizeDecoyMethod(decoyMethod) == 'hex' &&
          sanitizeDecoyHex(decoyHex).isNotEmpty) ||
      tlsFragment ||
      rawTcpSplit;

  @override
  bool operator ==(Object other) =>
      other is TlsEvasionSettings &&
      other.autoDecoySni == autoDecoySni &&
      other.customDecoySni == customDecoySni &&
      other.decoyMethod == decoyMethod &&
      other.decoyTtl == decoyTtl &&
      other.tlsFragment == tlsFragment &&
      other.decoyDropMode == decoyDropMode &&
      other.decoyHex == decoyHex &&
      other.fragmentLength == fragmentLength &&
      other.fragmentInterval == fragmentInterval &&
      other.fragmentMaxSplit == fragmentMaxSplit &&
      other.rawTcpSplit == rawTcpSplit;

  @override
  int get hashCode => Object.hash(
    autoDecoySni,
    customDecoySni,
    decoyMethod,
    decoyTtl,
    tlsFragment,
    decoyDropMode,
    decoyHex,
    fragmentLength,
    fragmentInterval,
    fragmentMaxSplit,
    rawTcpSplit,
  );
}

class TlsEvasionResult {
  const TlsEvasionResult({
    required this.config,
    required this.decoyCount,
    required this.fragmentCount,
    required this.applied,
  });

  factory TlsEvasionResult.unchanged(Map<String, dynamic> config) =>
      TlsEvasionResult(
        config: config,
        decoyCount: 0,
        fragmentCount: 0,
        applied: false,
      );

  final Map<String, dynamic> config;
  final int decoyCount;
  final int fragmentCount;
  final bool applied;
}

bool _isExplicitTrue(Object? value) {
  if (value == true) return true;
  if (value is String) return value.trim().toLowerCase() == 'true';
  return false;
}

bool _isExplicitFalse(Object? value) {
  if (value == false) return true;
  if (value is String) return value.trim().toLowerCase() == 'false';
  return false;
}

Map<String, dynamic> _cloneMap(Map raw) => {
  for (final entry in raw.entries) entry.key.toString(): entry.value,
};

String _headerHost(Map? opts) {
  if (opts == null) return '';
  final headers = opts['headers'];
  if (headers is! Map) return '';
  for (final entry in headers.entries) {
    if (entry.key.toString().toLowerCase() == 'host') {
      final value = entry.value;
      if (value is List && value.isNotEmpty) {
        return sanitizeSniOverrideHost(value.first?.toString() ?? '');
      }
      return sanitizeSniOverrideHost(value?.toString() ?? '');
    }
  }
  return '';
}

String _hostField(Object? value) {
  if (value is List && value.isNotEmpty) {
    return sanitizeSniOverrideHost(value.first?.toString() ?? '');
  }
  return sanitizeSniOverrideHost(value?.toString() ?? '');
}

String _effectiveSniOf(Map proxy, String fallbackServerDomain) {
  final pluginOpts = proxy['plugin-opts'] is Map
      ? proxy['plugin-opts'] as Map
      : null;
  final candidates = <String>[
    _hostField(proxy['servername']),
    _hostField(proxy['sni']),
    _headerHost(proxy['ws-opts'] is Map ? proxy['ws-opts'] as Map : null),
    _headerHost(proxy['http-opts'] is Map ? proxy['http-opts'] as Map : null),
    _hostField(
      proxy['h2-opts'] is Map ? (proxy['h2-opts'] as Map)['host'] : null,
    ),
    _hostField(
      proxy['xhttp-opts'] is Map ? (proxy['xhttp-opts'] as Map)['host'] : null,
    ),
    _headerHost(proxy['xhttp-opts'] is Map ? proxy['xhttp-opts'] as Map : null),
    _headerHost(pluginOpts),
    _hostField(pluginOpts?['host']),
  ];
  for (final candidate in candidates) {
    if (candidate.isNotEmpty) return candidate;
  }
  return fallbackServerDomain;
}

bool _hasNonEmptyDecoyOpts(Map map) {
  final existing = map['decoy-opts'];
  return existing is Map && existing.isNotEmpty;
}

bool _hasTls(Map proxy, String proxyType, {bool inheritTls = false}) {
  if (proxyType == 'ss') {
    final plugin = proxy['plugin']?.toString().trim().toLowerCase() ?? '';
    final opts = proxy['plugin-opts'];
    if ((plugin == 'v2ray-plugin' || plugin == 'gost-plugin') && opts is Map) {
      return _isExplicitTrue(opts['tls']);
    }
    return false;
  }
  if (proxyType == 'snell') {
    return false;
  }
  if (proxy['reality-opts'] != null) return true;
  if (_isExplicitFalse(proxy['tls'])) return false;
  if (_alwaysTlsTypes.contains(proxyType)) return true;
  if (_isExplicitTrue(proxy['tls'])) return true;
  if (inheritTls) return true;
  return _hostField(proxy['servername']).isNotEmpty ||
      _hostField(proxy['sni']).isNotEmpty;
}

String _pickDecoySni(
  Map proxy,
  TlsEvasionSettings settings, {
  String? fallbackServer,
  String? fallbackServername,
}) {
  final manual = sanitizeSniOverrideHost(settings.customDecoySni);
  if (manual.isNotEmpty) return manual;
  if (!settings.autoDecoySni) return '';
  final rawServer = proxy['server']?.toString() ?? fallbackServer ?? '';
  final serverDomain = sanitizeSniOverrideHost(rawServer);
  if (serverDomain.isEmpty) return '';
  var effectiveSni = _effectiveSniOf(proxy, '');
  if (effectiveSni.isEmpty && fallbackServername != null) {
    effectiveSni = sanitizeSniOverrideHost(fallbackServername);
  }
  if (effectiveSni.isEmpty || serverDomain == effectiveSni) return '';
  // Guard zero-rated carrier plans (TikTok, Lien Quan, YouTube, FB, Zalo...):
  // when SNI already carries a carrier zero-rated host while server is an
  // ordinary VPS domain, never send the VPS domain first as an auto decoy.
  if (_isCarrierZeroRatedHost(effectiveSni) &&
      !_isCarrierZeroRatedHost(serverDomain)) {
    return '';
  }
  return serverDomain;
}

Map<String, dynamic> _buildFragmentMap(
  TlsEvasionSettings settings, {
  required String mode,
}) {
  final length = sanitizeFragmentRange(
    settings.fragmentLength,
    defaultFragmentLength,
  );
  final interval = sanitizeFragmentRange(
    settings.fragmentInterval,
    defaultFragmentInterval,
  );
  final maxSplit = sanitizeFragmentMaxSplit(settings.fragmentMaxSplit);
  return <String, dynamic>{
    'enable': true,
    'length': length,
    'interval': interval,
    if (mode != 'tls') 'mode': mode,
    if (maxSplit > 0) 'max-split': maxSplit,
  };
}

({bool changed, int decoyDelta, int fragmentDelta}) _applyToTarget(
  Map<String, dynamic> target,
  TlsEvasionSettings settings, {
  required bool hasTls,
  String? fallbackServer,
  String? fallbackServername,
}) {
  if (!hasTls) {
    if (settings.rawTcpSplit && target['tls-fragment'] == null) {
      target['tls-fragment'] = _buildFragmentMap(settings, mode: 'tcp');
      return (changed: true, decoyDelta: 0, fragmentDelta: 1);
    }
    return (changed: false, decoyDelta: 0, fragmentDelta: 0);
  }

  var changed = false;
  var decoyDelta = 0;
  var fragmentDelta = 0;

  if (_hasNonEmptyDecoyOpts(target)) {
    final removedTfo = target.remove('tfo') != null;
    final removedMptcp = target.remove('mptcp') != null;
    changed = removedTfo || removedMptcp;
  } else {
    final method = sanitizeDecoyMethod(settings.decoyMethod);
    final hex = method == 'hex' ? sanitizeDecoyHex(settings.decoyHex) : '';
    final decoySni = method == 'hex'
        ? ''
        : _pickDecoySni(
            target,
            settings,
            fallbackServer: fallbackServer,
            fallbackServername: fallbackServername,
          );
    final canEmitDecoy = method == 'hex'
        ? hex.length >= 12 && hex.length.isEven
        : decoySni.isNotEmpty;
    if (canEmitDecoy) {
      final ttl = sanitizeDecoyTtl(settings.decoyTtl);
      final drop = sanitizeDecoyDropMode(settings.decoyDropMode);
      target['decoy-opts'] = <String, dynamic>{
        if (decoySni.isNotEmpty) 'sni': decoySni,
        'method': method,
        if (hex.isNotEmpty) 'hex': hex,
        if (ttl > 0)
          'ttl': ttl
        else if (drop != defaultDecoyDropMode)
          'drop': drop,
      };
      target.remove('tfo');
      target.remove('mptcp');
      changed = true;
      decoyDelta = 1;
    }
  }

  // Non-mutually-exclusive: keep tls-fragment alongside decoy-opts so Concord
  // seamlessly falls back to FragmentStream on chained/dialer-proxy streams.
  if (settings.tlsFragment && target['tls-fragment'] == null) {
    target['tls-fragment'] = _buildFragmentMap(settings, mode: 'tls');
    changed = true;
    if (decoyDelta == 0 && !_hasNonEmptyDecoyOpts(target)) {
      fragmentDelta = 1;
    }
  }

  return (
    changed: changed,
    decoyDelta: decoyDelta,
    fragmentDelta: fragmentDelta,
  );
}

({Object? value, bool changed, int decoyDelta, int fragmentDelta})
_rewriteProxyForEvasion(Object? item, TlsEvasionSettings settings) {
  if (item is! Map) {
    return (value: item, changed: false, decoyDelta: 0, fragmentDelta: 0);
  }
  final proxyType = item['type']?.toString().trim().toLowerCase() ?? '';
  if (!_eligibleDecoyTypes.contains(proxyType)) {
    return (value: item, changed: false, decoyDelta: 0, fragmentDelta: 0);
  }
  final network = item['network']?.toString().trim().toLowerCase() ?? '';
  if (_nonTcpNetworks.contains(network)) {
    return (value: item, changed: false, decoyDelta: 0, fragmentDelta: 0);
  }
  final proxy = _cloneMap(item);
  final parentTls = _hasTls(proxy, proxyType);
  final res = _applyToTarget(proxy, settings, hasTls: parentTls);
  var changed = res.changed;
  var decoyDelta = res.decoyDelta;
  var fragmentDelta = res.fragmentDelta;

  final rawXhttp = proxy['xhttp-opts'];
  if (rawXhttp is Map && rawXhttp['download-settings'] is Map) {
    final nextXhttp = _cloneMap(rawXhttp);
    final nextDownload = _cloneMap(rawXhttp['download-settings'] as Map);
    final dlTls = _hasTls(nextDownload, proxyType, inheritTls: parentTls);
    final dlRes = _applyToTarget(
      nextDownload,
      settings,
      hasTls: dlTls,
      fallbackServer: proxy['server']?.toString(),
      fallbackServername: _effectiveSniOf(proxy, ''),
    );
    if (dlRes.changed) {
      nextXhttp['download-settings'] = nextDownload;
      proxy['xhttp-opts'] = nextXhttp;
      changed = true;
      decoyDelta += dlRes.decoyDelta;
      fragmentDelta += dlRes.fragmentDelta;
    }
  }

  return (
    value: changed ? proxy : item,
    changed: changed,
    decoyDelta: decoyDelta,
    fragmentDelta: fragmentDelta,
  );
}

TlsEvasionResult applyTlsEvasionToRawConfig(
  Map<String, dynamic> rawConfig,
  TlsEvasionSettings settings,
) {
  if (!settings.hasAny) {
    return TlsEvasionResult.unchanged(rawConfig);
  }
  final rawProxies = rawConfig['proxies'];
  if (rawProxies is! List) {
    return TlsEvasionResult.unchanged(rawConfig);
  }
  var changed = false;
  var decoyCount = 0;
  var fragmentCount = 0;
  final nextProxies = List<Object?>.generate(rawProxies.length, (i) {
    final res = _rewriteProxyForEvasion(rawProxies[i], settings);
    if (res.changed) {
      changed = true;
      decoyCount += res.decoyDelta;
      fragmentCount += res.fragmentDelta;
    }
    return res.value;
  });
  if (!changed) {
    return TlsEvasionResult.unchanged(rawConfig);
  }
  final nextConfig = Map<String, dynamic>.from(rawConfig)
    ..['proxies'] = nextProxies;
  return TlsEvasionResult(
    config: nextConfig,
    decoyCount: decoyCount,
    fragmentCount: fragmentCount,
    applied: true,
  );
}

({int decoy, int fragment, int plain}) countTlsEvasionStrategies(
  Map<String, dynamic> rawConfig,
  TlsEvasionSettings settings,
) {
  final rawProxies = rawConfig['proxies'];
  if (rawProxies is! List) return (decoy: 0, fragment: 0, plain: 0);
  var decoy = 0;
  var fragment = 0;
  var plain = 0;
  for (final item in rawProxies) {
    if (item is! Map) continue;
    if (_hasNonEmptyDecoyOpts(item)) {
      decoy++;
      continue;
    }
    final res = _rewriteProxyForEvasion(item, settings);
    if (res.decoyDelta > 0) {
      decoy++;
    } else if (res.fragmentDelta > 0 || item['tls-fragment'] is Map) {
      fragment++;
    } else {
      plain++;
    }
  }
  return (decoy: decoy, fragment: fragment, plain: plain);
}
