import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_clash/common/yaml.dart';

enum ProfileRiskLevel { safe, caution, danger }

typedef ProfileSecurityLevel = ProfileRiskLevel;

enum SecurityFindingSeverity { critical, warning, info }

enum SecurityFindingCode {
  mitmEnabled,
  externalControllerExposed,
  sensitiveHostsHijack,
  plaintextNodes,
  skipCertVerifyNodes,
  carrierSniTunnelNodes,
  insecureSubscriptionUrl,
  insecureProviderUrls,
  allowLanForced,
  privateLanRoutedToProxy,
  unencryptedCustomDns,
  unscannedYaml,
}

const defaultMaxAuditYamlBytes = 4 * 1024 * 1024;
const _maxSamples = 4;

bool isHardDangerFindingCode(SecurityFindingCode code) => switch (code) {
  SecurityFindingCode.mitmEnabled ||
  SecurityFindingCode.externalControllerExposed ||
  SecurityFindingCode.sensitiveHostsHijack => true,
  _ => false,
};

class ProfileSecurityFinding {
  const ProfileSecurityFinding({
    required this.code,
    required this.severity,
    this.affectedCount = 0,
    this.samples = const [],
  });

  final SecurityFindingCode code;
  final SecurityFindingSeverity severity;
  final int affectedCount;
  final List<String> samples;
}

class ProfileSecurityReport {
  const ProfileSecurityReport({
    required this.score,
    required this.level,
    required this.scannedProxies,
    required this.scannedRules,
    required this.findings,
    required this.scannedAt,
  });

  final int score;
  final ProfileRiskLevel level;
  final int scannedProxies;
  final int scannedRules;
  final List<ProfileSecurityFinding> findings;
  final DateTime scannedAt;

  int get criticalCount => findings
      .where((f) => f.severity == SecurityFindingSeverity.critical)
      .length;

  int get warningCount => findings
      .where((f) => f.severity == SecurityFindingSeverity.warning)
      .length;

  bool get isDangerous => level == ProfileRiskLevel.danger;

  Set<String> get hardDangerCodes => {
    for (final f in findings)
      if (isHardDangerFindingCode(f.code)) f.code.name,
  };

  bool get canAutoHarden => findings.any(
    (f) => switch (f.code) {
      SecurityFindingCode.mitmEnabled ||
      SecurityFindingCode.externalControllerExposed ||
      SecurityFindingCode.sensitiveHostsHijack ||
      SecurityFindingCode.allowLanForced ||
      SecurityFindingCode.privateLanRoutedToProxy ||
      SecurityFindingCode.unencryptedCustomDns ||
      SecurityFindingCode.skipCertVerifyNodes => true,
      _ => false,
    },
  );
}

const _loopbackHosts = {'127.0.0.1', 'localhost', '::1', '[::1]'};
const _safeHijackIps = {'127.0.0.1', '::1', '0.0.0.0', 'localhost'};
const _weakCiphers = {
  'none',
  'plain',
  'table',
  'rc4',
  'rc4-md5',
  'aes-128-cfb',
  'aes-192-cfb',
  'aes-256-cfb',
};
const _wellKnownPlainResolvers = {
  '1.1.1.1',
  '1.0.0.1',
  '8.8.8.8',
  '8.8.4.4',
  '9.9.9.9',
  '223.5.5.5',
  '119.29.29.29',
  '208.67.222.222',
  '94.140.14.14',
};
const _sensitiveHostKeywords = [
  'vietcombank',
  'techcombank',
  'mbbank',
  'bidv',
  'acb',
  'vpbank',
  'tpbank',
  'sacombank',
  'agribank',
  'momo',
  'zalopay',
  'vnpay',
  'gov.vn',
  'google.com',
  'apple.com',
  'icloud.com',
  'facebook.com',
  'zalo.me',
  'microsoft.com',
  'live.com',
  'github.com',
  'paypal.com',
  'binance.com',
  'okx.com',
  'coinbase.com',
  'telegram.org',
];
const _directTargets = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};
final _ipv6UlaPattern = RegExp(r'^f[cd][0-9a-f]{2}:');

bool _asBool(Object? value) {
  if (value is bool) return value;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }
  if (value is num) return value != 0;
  return false;
}

String _str(Object? value) => value?.toString().trim() ?? '';

Map<String, Object?> _asStringMap(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final entry in raw.entries)
      if (entry.key != null) entry.key.toString().toLowerCase(): entry.value,
  };
}

String _extractHost(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('[')) {
    final end = trimmed.indexOf(']');
    if (end > 1) return trimmed.substring(1, end).toLowerCase();
  }
  final colon = trimmed.lastIndexOf(':');
  if (colon > 0 && !trimmed.substring(0, colon).contains(':')) {
    return trimmed.substring(0, colon).toLowerCase();
  }
  return trimmed.toLowerCase();
}

String _extractWsHost(Map<String, Object?> proxy) {
  final wsOpts = _asStringMap(proxy['ws-opts']);
  final headers = _asStringMap(wsOpts['headers']);
  return _str(headers['host']);
}

bool _isCarrierWsTunnelProxy(Map<String, Object?> proxy) {
  final type = _str(proxy['type']).toLowerCase();
  if (type != 'vless' && type != 'vmess' && type != 'trojan') {
    return false;
  }
  if (type == 'vmess') {
    final cipher = _str(proxy['cipher']).toLowerCase();
    final security = _str(proxy['security']).toLowerCase();
    if (cipher == 'none' ||
        cipher == 'zero' ||
        security == 'none' ||
        security == 'zero') {
      return false;
    }
  }
  final hasReality =
      proxy['reality-opts'] is Map && (proxy['reality-opts'] as Map).isNotEmpty;
  if (_asBool(proxy['tls']) || hasReality) {
    return false;
  }
  final network = _str(proxy['network']).toLowerCase();
  if (network != 'ws' &&
      network != 'httpupgrade' &&
      network != 'h2' &&
      network != 'grpc') {
    return false;
  }
  final wsOpts = _asStringMap(proxy['ws-opts']);
  return _extractWsHost(proxy).isNotEmpty ||
      _str(wsOpts['path']).isNotEmpty ||
      proxy['grpc-opts'] is Map ||
      proxy['http-opts'] is Map ||
      _str(proxy['servername']).isNotEmpty ||
      _str(proxy['sni']).isNotEmpty;
}

bool _isCarrierBugHostTlsProxy(Map<String, Object?> proxy) {
  final type = _str(proxy['type']).toLowerCase();
  if (type != 'vless' &&
      type != 'vmess' &&
      type != 'trojan' &&
      type != 'hysteria2' &&
      type != 'tuic') {
    return false;
  }
  final implicitTls = type == 'trojan' || type == 'hysteria2' || type == 'tuic';
  if (!(implicitTls || _asBool(proxy['tls'])) ||
      !_asBool(proxy['skip-cert-verify'])) {
    return false;
  }
  final server = _extractHost(_str(proxy['server']));
  if (server.isEmpty) return false;
  final candidates = [
    _extractHost(_str(proxy['servername'])),
    _extractHost(_str(proxy['sni'])),
    _extractHost(_extractWsHost(proxy)),
  ];
  final sniHost = candidates.firstWhere(
    (item) => item.isNotEmpty,
    orElse: () => '',
  );
  return sniHost.isNotEmpty && server != sniHost;
}

bool _isPlaintextProxy(Map<String, Object?> proxy) {
  final type = _str(proxy['type']).toLowerCase();
  final tls = _asBool(proxy['tls']);
  if (type == 'http' || type == 'socks5' || type == 'socks') {
    return !tls;
  }
  if (type == 'ss' || type == 'ssr') {
    final cipher = _str(proxy['cipher']).toLowerCase();
    return cipher.isNotEmpty && _weakCiphers.contains(cipher);
  }
  if (type == 'vmess') {
    final cipher = _str(proxy['cipher']).toLowerCase();
    final security = _str(proxy['security']).toLowerCase();
    return (cipher == 'none' ||
            cipher == 'zero' ||
            security == 'none' ||
            security == 'zero') &&
        !tls;
  }
  if (type == 'vless') {
    final hasReality =
        proxy['reality-opts'] is Map &&
        (proxy['reality-opts'] as Map).isNotEmpty;
    return !tls && !hasReality;
  }
  return false;
}

bool _isHttpInsecureUrl(String raw) {
  final trimmed = raw.trim();
  if (!trimmed.toLowerCase().startsWith('http://')) return false;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return true;
  return !_loopbackHosts.contains(uri.host.toLowerCase());
}

bool _isSensitiveDomain(String domain) {
  final normalized = domain.toLowerCase().trim();
  if (normalized.isEmpty) return false;
  if (normalized == 'vib' ||
      normalized.endsWith('.vib.com.vn') ||
      normalized == 'vib.com.vn') {
    return true;
  }
  final labels = normalized.split('.');
  for (final keyword in _sensitiveHostKeywords) {
    if (keyword.contains('.')) {
      if (normalized == keyword || normalized.endsWith('.$keyword')) {
        return true;
      }
    } else if (keyword.length <= 4) {
      if (labels.contains(keyword)) {
        return true;
      }
    } else if (normalized.contains(keyword)) {
      return true;
    }
  }
  return false;
}

bool _isPrivateIpRuleTarget(String criterion) {
  final lower = criterion.toLowerCase().trim();
  if (lower.startsWith('192.168.') ||
      lower.startsWith('10.') ||
      lower.startsWith('127.') ||
      _ipv6UlaPattern.hasMatch(lower) ||
      lower.startsWith('fe80:') ||
      lower == '::1' ||
      lower.startsWith('::1/')) {
    return true;
  }
  if (lower.startsWith('172.')) {
    final parts = lower.split('.');
    if (parts.length >= 2) {
      final second = int.tryParse(parts[1]);
      if (second != null && second >= 16 && second <= 31) {
        return true;
      }
    }
  }
  return false;
}

bool _isPrivateDomainRuleTarget(String criterion) {
  final lower = criterion.toLowerCase().trim();
  return lower == 'localhost' ||
      lower.endsWith('.localhost') ||
      lower == 'local' ||
      lower.endsWith('.local') ||
      lower == 'lan' ||
      lower.endsWith('.lan');
}

String _bareDnsAddress(String server) {
  var s = server.trim().toLowerCase();
  if (s.startsWith('udp://') || s.startsWith('tcp://')) {
    s = s.substring(6);
  }
  final hash = s.indexOf('#');
  if (hash > 0) s = s.substring(0, hash);
  return _extractHost(s);
}

bool _isEncryptedOrSystemResolver(String server) {
  final lower = server.trim().toLowerCase();
  return lower.startsWith('https://') ||
      lower.startsWith('tls://') ||
      lower.startsWith('quic://') ||
      lower.startsWith('h3://') ||
      lower.startsWith('dhcp://') ||
      lower == 'system';
}

bool _hasProxyAuthentication(Map<String, Object?> root) {
  final auth = root['authentication'];
  if (auth is! List) return false;
  return auth.any((entry) {
    final pair = _str(entry);
    final sep = pair.indexOf(':');
    return sep > 0 && sep < pair.length - 1;
  });
}

({Map<String, Object?> root, String? unscannedReason}) _parseAuditRoot(
  String rawYaml, {
  required int maxBytes,
  required bool oversizedYaml,
}) {
  if (oversizedYaml) {
    return (root: const {}, unscannedReason: 'oversized');
  }
  if (rawYaml.trim().isEmpty) {
    return (root: const {}, unscannedReason: null);
  }
  if (rawYaml.length > maxBytes || utf8.encode(rawYaml).length > maxBytes) {
    return (root: const {}, unscannedReason: 'oversized');
  }
  try {
    final parsed = loadPlainYaml(rawYaml);
    if (parsed is Map) {
      return (root: _asStringMap(parsed), unscannedReason: null);
    }
    return (root: const {}, unscannedReason: 'malformed');
  } catch (_) {
    return (root: const {}, unscannedReason: 'malformed');
  }
}

int _auditCoreExposure(
  Map<String, Object?> root,
  List<ProfileSecurityFinding> findings,
) {
  var penalty = 0;
  final mitm = _asStringMap(root['mitm']);
  if (_asBool(mitm['enable']) ||
      _asBool(mitm['decrypt-untrusted']) ||
      _asBool(mitm['capture'])) {
    findings.add(
      const ProfileSecurityFinding(
        code: SecurityFindingCode.mitmEnabled,
        severity: SecurityFindingSeverity.critical,
        affectedCount: 1,
      ),
    );
    penalty += 35;
  }

  final controllerRaw = _str(root['external-controller']);
  final controllerUnix = _str(root['external-controller-unix']);
  final controllerPipe = _str(root['external-controller-pipe']);
  final exposed = <String>[];
  if (controllerRaw.isNotEmpty) {
    final host = _extractHost(controllerRaw);
    final secret = _str(root['secret']);
    if ((host.isNotEmpty && !_loopbackHosts.contains(host)) || secret.isEmpty) {
      exposed.add(controllerRaw);
    }
  }
  if (controllerUnix.isNotEmpty) exposed.add(controllerUnix);
  if (controllerPipe.isNotEmpty) exposed.add(controllerPipe);
  if (exposed.isNotEmpty) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.externalControllerExposed,
        severity: SecurityFindingSeverity.critical,
        affectedCount: exposed.length,
        samples: exposed.take(_maxSamples).toList(),
      ),
    );
    penalty += 30;
  }

  final hosts = _asStringMap(root['hosts']);
  if (hosts.isNotEmpty) {
    final hijacked = <String>[];
    for (final entry in hosts.entries) {
      final domain = entry.key;
      if (!_isSensitiveDomain(domain)) continue;
      final val = entry.value;
      final targets = val is List
          ? [for (final item in val) _str(item)]
          : [_str(val)];
      final suspicious = targets.any((ip) {
        final lower = ip.toLowerCase();
        return lower.isNotEmpty &&
            !_safeHijackIps.contains(lower) &&
            lower != domain.toLowerCase();
      });
      if (suspicious) hijacked.add(domain);
    }
    if (hijacked.isNotEmpty) {
      findings.add(
        ProfileSecurityFinding(
          code: SecurityFindingCode.sensitiveHostsHijack,
          severity: SecurityFindingSeverity.critical,
          affectedCount: hijacked.length,
          samples: hijacked.take(_maxSamples).toList(),
        ),
      );
      penalty += 35;
    }
  }
  return penalty;
}

({int penalty, int scannedProxies}) _auditProxies(
  Map<String, Object?> root,
  List<ProfileSecurityFinding> findings,
) {
  final rawProxies = root['proxies'];
  final proxies = rawProxies is List ? rawProxies : const [];
  var scanned = 0;
  final plaintextSamples = <String>[];
  var plaintextCount = 0;
  final skipVerifySamples = <String>[];
  var skipVerifyCount = 0;
  final carrierSniSamples = <String>[];
  var carrierSniCount = 0;

  for (final item in proxies) {
    if (item is! Map) continue;
    final proxy = _asStringMap(item);
    scanned++;
    final label = _str(proxy['name']).isNotEmpty
        ? _str(proxy['name'])
        : _str(proxy['server']);
    final isCarrierWs = _isCarrierWsTunnelProxy(proxy);
    final isCarrierBugTls = _isCarrierBugHostTlsProxy(proxy);
    if (isCarrierWs || isCarrierBugTls) {
      carrierSniCount++;
      if (carrierSniSamples.length < _maxSamples && label.isNotEmpty) {
        carrierSniSamples.add(label);
      }
    }
    if (!isCarrierWs && _isPlaintextProxy(proxy)) {
      plaintextCount++;
      if (plaintextSamples.length < _maxSamples && label.isNotEmpty) {
        plaintextSamples.add(label);
      }
    }
    if (!isCarrierBugTls && _asBool(proxy['skip-cert-verify'])) {
      skipVerifyCount++;
      if (skipVerifySamples.length < _maxSamples && label.isNotEmpty) {
        skipVerifySamples.add(label);
      }
    }
  }

  var penalty = 0;
  if (plaintextCount > 0) {
    final severe =
        plaintextCount >= 3 || (scanned > 0 && plaintextCount * 2 >= scanned);
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.plaintextNodes,
        severity: severe
            ? SecurityFindingSeverity.critical
            : SecurityFindingSeverity.warning,
        affectedCount: plaintextCount,
        samples: plaintextSamples,
      ),
    );
    penalty += severe ? 25 : 12;
  }
  if (skipVerifyCount > 0) {
    final severe = scanned > 0 && skipVerifyCount * 2 >= scanned;
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.skipCertVerifyNodes,
        severity: severe
            ? SecurityFindingSeverity.critical
            : SecurityFindingSeverity.warning,
        affectedCount: skipVerifyCount,
        samples: skipVerifySamples,
      ),
    );
    penalty += severe ? 25 : 15;
  }
  if (carrierSniCount > 0) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.carrierSniTunnelNodes,
        severity: SecurityFindingSeverity.info,
        affectedCount: carrierSniCount,
        samples: carrierSniSamples,
      ),
    );
    penalty += 8;
  }
  return (penalty: penalty, scannedProxies: scanned);
}

({int penalty, int scannedRules}) _auditNetworkAndRules(
  Map<String, Object?> root,
  List<ProfileSecurityFinding> findings,
) {
  var penalty = 0;
  final insecureProviders = <String>[];
  for (final section in const ['proxy-providers', 'rule-providers']) {
    final map = _asStringMap(root[section]);
    for (final entry in map.entries) {
      final cfg = _asStringMap(entry.value);
      final url = _str(cfg['url']);
      if (url.isNotEmpty && _isHttpInsecureUrl(url)) {
        insecureProviders.add(entry.key);
      }
    }
  }
  if (insecureProviders.isNotEmpty) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.insecureProviderUrls,
        severity: SecurityFindingSeverity.warning,
        affectedCount: insecureProviders.length,
        samples: insecureProviders.take(_maxSamples).toList(),
      ),
    );
    penalty += 12;
  }

  if (_asBool(root['allow-lan']) && !_hasProxyAuthentication(root)) {
    findings.add(
      const ProfileSecurityFinding(
        code: SecurityFindingCode.allowLanForced,
        severity: SecurityFindingSeverity.warning,
        affectedCount: 1,
      ),
    );
    penalty += 12;
  }

  final rawRules = root['rules'];
  final rules = rawRules is List ? rawRules : const [];
  var scannedRules = 0;
  final leakedLanRules = <String>[];
  for (final item in rules) {
    final line = _str(item);
    if (line.isEmpty) continue;
    scannedRules++;
    final parts = line.split(',');
    if (parts.length < 3) continue;
    final kind = parts[0].trim().toUpperCase();
    final criterion = parts[1].trim();
    final target = parts[2].trim();
    final isLanMatch =
        ((kind == 'IP-CIDR' || kind == 'IP-CIDR6') &&
            _isPrivateIpRuleTarget(criterion)) ||
        ((kind == 'DOMAIN' || kind == 'DOMAIN-SUFFIX') &&
            _isPrivateDomainRuleTarget(criterion));
    if (isLanMatch && !_directTargets.contains(target.toUpperCase())) {
      leakedLanRules.add(line);
    }
  }
  if (leakedLanRules.isNotEmpty) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.privateLanRoutedToProxy,
        severity: SecurityFindingSeverity.warning,
        affectedCount: leakedLanRules.length,
        samples: leakedLanRules.take(_maxSamples).toList(),
      ),
    );
    penalty += 15;
  }

  final dns = _asStringMap(root['dns']);
  final rawNameservers = dns['nameserver'];
  if (_asBool(dns['enable']) &&
      rawNameservers is List &&
      rawNameservers.isNotEmpty) {
    final customPlain = [
      for (final item in rawNameservers)
        if (_str(item).isNotEmpty &&
            !_isEncryptedOrSystemResolver(_str(item)) &&
            !_wellKnownPlainResolvers.contains(_bareDnsAddress(_str(item))))
          _str(item),
    ];
    if (customPlain.isNotEmpty) {
      findings.add(
        ProfileSecurityFinding(
          code: SecurityFindingCode.unencryptedCustomDns,
          severity: SecurityFindingSeverity.warning,
          affectedCount: customPlain.length,
          samples: customPlain.take(_maxSamples).toList(),
        ),
      );
      penalty += 8;
    }
  }
  return (penalty: penalty, scannedRules: scannedRules);
}

ProfileSecurityReport auditProfileSecurityTask(
  ({String rawYaml, String? subscriptionUrl}) input,
) {
  return auditProfileSecurity(
    rawYaml: input.rawYaml,
    subscriptionUrl: input.subscriptionUrl,
  );
}

ProfileSecurityReport auditProfileYaml(
  String yaml, {
  String? subscriptionUrl,
  DateTime? now,
  int maxBytes = defaultMaxAuditYamlBytes,
}) {
  return auditProfileSecurity(
    rawYaml: yaml,
    subscriptionUrl: subscriptionUrl,
    now: now,
    maxBytes: maxBytes,
  );
}

ProfileSecurityReport auditProfileSecurity({
  required String rawYaml,
  String? subscriptionUrl,
  DateTime? now,
  int maxBytes = defaultMaxAuditYamlBytes,
  bool oversizedYaml = false,
}) {
  final refNow = now ?? DateTime.now();
  final findings = <ProfileSecurityFinding>[];
  var penalty = 0;

  if (subscriptionUrl != null && _isHttpInsecureUrl(subscriptionUrl)) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.insecureSubscriptionUrl,
        severity: SecurityFindingSeverity.warning,
        affectedCount: 1,
        samples: [subscriptionUrl.trim()],
      ),
    );
    penalty += 15;
  }

  final (:root, :unscannedReason) = _parseAuditRoot(
    rawYaml,
    maxBytes: maxBytes,
    oversizedYaml: oversizedYaml,
  );
  penalty += _auditCoreExposure(root, findings);
  final proxyResult = _auditProxies(root, findings);
  penalty += proxyResult.penalty;
  final netResult = _auditNetworkAndRules(root, findings);
  penalty += netResult.penalty;

  final yamlUnscanned = unscannedReason != null;
  if (yamlUnscanned) {
    findings.add(
      ProfileSecurityFinding(
        code: SecurityFindingCode.unscannedYaml,
        severity: SecurityFindingSeverity.warning,
        affectedCount: 1,
        samples: [unscannedReason],
      ),
    );
    penalty = math.max(penalty, 45);
  }

  final score = math.max(0, math.min(100, 100 - penalty));
  final hasCritical = findings.any(
    (f) => f.severity == SecurityFindingSeverity.critical,
  );
  final level = (hasCritical && score < 70) || score < 50
      ? ProfileRiskLevel.danger
      : (yamlUnscanned || score < 85 || findings.isNotEmpty)
      ? ProfileRiskLevel.caution
      : ProfileRiskLevel.safe;

  return ProfileSecurityReport(
    score: score,
    level: level,
    scannedProxies: proxyResult.scannedProxies,
    scannedRules: netResult.scannedRules,
    findings: List.unmodifiable(findings),
    scannedAt: refNow,
  );
}
