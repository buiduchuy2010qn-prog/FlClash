import 'dart:io' show InternetAddress, InternetAddressType;

const androidDoTHosts = <String, List<String>>{
  '1dot1dot1dot1.cloudflare-dns.com': ['1.1.1.1', '1.0.0.1'],
  'one.one.one.one': ['1.1.1.1', '1.0.0.1'],
  'dns.cloudflare.com': ['1.1.1.1', '1.0.0.1'],
  'dns.google': ['8.8.8.8', '8.8.4.4'],
  'dns.google.com': ['8.8.8.8', '8.8.4.4'],
  'dns.quad9.net': ['9.9.9.9', '149.112.112.112'],
  'dns.adguard-dns.com': ['94.140.14.14', '94.140.15.15'],
  'dns.adguard.com': ['94.140.14.14', '94.140.15.15'],
  'dns.alidns.com': ['223.5.5.5', '223.6.6.6'],
  'common.dot.dns.yandex.net': ['77.88.8.8', '77.88.8.1'],
};

const androidFakeIpBypass = <String>[
  '+.lan',
  '+.local',
  'localhost',
  '+.localhost',
  '1dot1dot1dot1.cloudflare-dns.com',
  'one.one.one.one',
  'dns.cloudflare.com',
  'dns.google',
  'dns.google.com',
  'dns.quad9.net',
  'dns.adguard-dns.com',
  'dns.adguard.com',
  'dns.alidns.com',
  'common.dot.dns.yandex.net',
  'dns.nextdns.io',
  '*.dns.nextdns.io',
  'connectivitycheck.gstatic.com',
  'connectivitycheck.android.com',
  'www.gstatic.com',
  'captive.apple.com',
  '+.captive.apple.com',
  'connectivitycheck.platform.hicloud.com',
  'msftconnecttest.com',
  '+.msftconnecttest.com',
  'msftncsi.com',
  '+.msftncsi.com',
  'connect.rom.miui.com',
  'lens.l.google.com',
  'clients1.google.com',
  'clients3.google.com',
  'android.clients.google.com',
  'mtalk.google.com',
  'mtalk4.google.com',
  'mtalk-staging.google.com',
  'mtalk-dev.google.com',
  '*.mtalk.google.com',
  'alt1-mtalk.google.com',
  'alt2-mtalk.google.com',
  'alt3-mtalk.google.com',
  'alt4-mtalk.google.com',
  'alt5-mtalk.google.com',
  'alt6-mtalk.google.com',
  'alt7-mtalk.google.com',
  'alt8-mtalk.google.com',
  'fcm.googleapis.com',
  'fcmregistrations.googleapis.com',
  'firebaseinstallations.googleapis.com',
  'gcm-http.googleapis.com',
  '+.push.samsungosp.com',
  '+.spp.samsung.com',
  'push.apple.com',
  '+.push.apple.com',
  'courier-push-apple.com.akadns.net',
  '+.push-apple.com.akadns.net',
  '+.ess.apple.com',
  'time.apple.com',
  '+.time.apple.com',
  'edge-mqtt.facebook.com',
  '+.mqtt-mini.facebook.com',
  '+.mqtt.facebook.com',
  'mqtt.c10r.facebook.com',
  '+.push.zaloapp.com',
  'onesignal.com',
  '+.onesignal.com',
  '*.ntp.org',
  'time.*.com',
  'time.android.com',
  'time.google.com',
  'stun.*.*',
  'stun.*.*.*',
  '+.stun.*.*',
  '+.stun.*.*.*',
  '+.stun.*.*.*.*',
  '+.turn.*.*',
];

const androidTcpDnsResolvers = <String>[
  'tcp://1.1.1.1:53',
  'tcp://8.8.8.8:53',
  'https://1.1.1.1/dns-query',
  'https://8.8.8.8/dns-query',
];

const _maxTemplateBrutalCapBps = 300 * 1000 * 1000 ~/ 8;
const _defaultGrpcPingIntervalSec = 25;
const _quicInitStreamRecvWin = 8 * 1024 * 1024;
const _quicMaxStreamRecvWin = 16 * 1024 * 1024;
const _quicInitConnRecvWin = 24 * 1024 * 1024;
const _quicMaxConnRecvWin = 48 * 1024 * 1024;

final _dummyProxyNamePattern = RegExp(
  r'(剩余流量|套餐到期|距离下次重置|官网|群组|频道|'
  r'traffic\s*[:：]|expire\s*[:：]|dung\s*lượng\s*[:：]|'
  r'hạn\s*(?:sử\s*)?d[uùụ]ng\s*[:：])',
  caseSensitive: false,
);

const _sensitiveHostKeywords = <String>[
  'vietcombank',
  'techcombank',
  'mbbank',
  'bidv',
  'vpbank',
  'acb',
  'tpbank',
  'vib',
  'sacombank',
  'agribank',
  'momo',
  'zalopay',
  'vnpay',
  'vneid',
  'dichvucong',
  'gov.vn',
  'paypal',
  'binance',
  'okx',
  'coinbase',
  'google.com',
  'accounts.google',
  'icloud.com',
  'appleid.apple.com',
  'apple.com',
  'microsoft.com',
  'live.com',
  'facebook.com',
  'telegram.org',
  'zalo.me',
  'github.com',
];

const _builtinProxyTargets = {
  'DIRECT',
  'REJECT',
  'REJECT-DROP',
  'PASS',
  'COMPATIBLE',
};

const _legacyAndroidNameservers = {
  'system',
  'system://',
  '1.1.1.1',
  '1.1.1.1:53',
  'udp://1.1.1.1',
  'udp://1.1.1.1:53',
  '8.8.8.8',
  '8.8.8.8:53',
  'udp://8.8.8.8',
  'udp://8.8.8.8:53',
};

bool isDummyInfoProxyName(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && _dummyProxyNamePattern.hasMatch(trimmed);
}

bool isDummyProxyEntry(Map<Object?, Object?> item) {
  if (isDummyInfoProxyName(item['name']?.toString() ?? '')) {
    return true;
  }
  final server = (item['server']?.toString() ?? '').trim().toLowerCase();
  if (const {
        '127.0.0.1',
        '0.0.0.0',
        '::',
        '::1',
        'localhost',
        'example.com',
      }.contains(server) ||
      server.endsWith('.invalid') ||
      server.endsWith('.local')) {
    return true;
  }
  final rawPort = item['port'];
  final port = rawPort is num
      ? rawPort.toInt()
      : int.tryParse(rawPort?.toString() ?? '');
  return port != null && port <= 1;
}

bool _isSensitiveHostDomain(String domain) {
  final lower = domain.trim().toLowerCase();
  if (lower.isEmpty ||
      lower == 'localhost' ||
      lower.endsWith('.local') ||
      lower.endsWith('.lan') ||
      androidDoTHosts.containsKey(lower)) {
    return false;
  }
  return _sensitiveHostKeywords.any(lower.contains);
}

bool _isSafeLoopbackHostValue(Object? value) {
  bool isSafeScalar(Object? item) {
    final s = item?.toString().trim().toLowerCase() ?? '';
    return s == '127.0.0.1' || s == '::1' || s == '0.0.0.0' || s == 'localhost';
  }

  if (value is List) {
    return value.isNotEmpty && value.every(isSafeScalar);
  }
  return isSafeScalar(value);
}

Map<String, dynamic> sanitizeUntrustedHosts(Map<String, dynamic> config) {
  final rawHosts = config['hosts'];
  if (rawHosts is! Map || rawHosts.isEmpty) return config;
  final kept = <String, Object?>{};
  var changed = false;
  for (final entry in rawHosts.entries) {
    final domain = entry.key?.toString() ?? '';
    if (_isSensitiveHostDomain(domain) &&
        !_isSafeLoopbackHostValue(entry.value)) {
      changed = true;
      continue;
    }
    kept[domain] = entry.value;
  }
  if (!changed) return config;
  return {...config, 'hosts': kept};
}

Map<String, dynamic> optimizeAndroid4gConfig(
  Map<String, dynamic> rawConfig, {
  required bool isAndroid,
  bool isWindows = false,
  bool optimize4gActive = false,
  bool forceSnifferEnable = false,
  bool? allowIpv6,
}) {
  final next = sanitizeUntrustedHosts(Map<String, dynamic>.from(rawConfig));

  if (isAndroid || isWindows || optimize4gActive) {
    _ensureStaticDotHosts(next);
    _ensureProfileFakeIpPersistence(next);
  }

  if (isAndroid) {
    if (optimize4gActive) {
      next['unified-delay'] = true;
      next['tcp-concurrent'] = false;
    } else {
      next.putIfAbsent('unified-delay', () => true);
    }
    if (allowIpv6 == true) {
      next['ipv6'] = true;
    } else {
      next.putIfAbsent('ipv6', () => false);
    }
    _optimizeProxyNodes(next, allowIpv6: allowIpv6 ?? (next['ipv6'] == true));
    _reorderDummySelectorProxies(next);
    if (optimize4gActive) {
      _disableProxyProviderHealthChecks(next);
    }
    _ensureAndroidSniffer(next, forceEnable: forceSnifferEnable);
    _ensureAndroidDnsDefaults(next);
  } else if (forceSnifferEnable) {
    _ensureAndroidSniffer(next, forceEnable: true);
  }

  return next;
}

void _ensureStaticDotHosts(Map<String, dynamic> config) {
  final hosts = config['hosts'] is Map
      ? Map<String, Object?>.from(config['hosts'] as Map)
      : <String, Object?>{};
  for (final entry in androidDoTHosts.entries) {
    hosts.putIfAbsent(entry.key, () => List<String>.from(entry.value));
  }
  config['hosts'] = hosts;
}

void _ensureProfileFakeIpPersistence(Map<String, dynamic> config) {
  final profile = config['profile'] is Map
      ? Map<String, Object?>.from(config['profile'] as Map)
      : <String, Object?>{};
  profile.putIfAbsent('store-fake-ip', () => true);
  config['profile'] = profile;
}

void _ensureAndroidSniffer(
  Map<String, dynamic> config, {
  required bool forceEnable,
}) {
  final sniffer = config['sniffer'] is Map
      ? Map<String, Object?>.from(config['sniffer'] as Map)
      : <String, Object?>{};
  if (!forceEnable && sniffer['enable'] == false) {
    return;
  }
  sniffer['enable'] = true;
  sniffer.putIfAbsent('force-dns-mapping', () => true);
  sniffer.putIfAbsent('parse-pure-ip', () => true);

  final sniff = sniffer['sniff'] is Map
      ? Map<String, Object?>.from(sniffer['sniff'] as Map)
      : <String, Object?>{};
  _ensureSniffProtocol(
    sniff,
    'HTTP',
    defaultPorts: const ['80', '8080-8880'],
    overrideDestination: false,
  );
  _ensureSniffProtocol(
    sniff,
    'TLS',
    defaultPorts: const [
      '443',
      '853',
      '2197',
      '5222',
      '5223',
      '5228',
      '5229',
      '5230',
      '8443',
    ],
    extraPorts: const ['853', '2197', '5222', '5223', '5228', '5229', '5230'],
  );
  _ensureSniffProtocol(sniff, 'QUIC', defaultPorts: const ['443', '8443']);
  sniffer['sniff'] = sniff;
  config['sniffer'] = sniffer;
}

void _ensureSniffProtocol(
  Map<String, Object?> sniff,
  String canonicalKey, {
  required List<String> defaultPorts,
  List<String> extraPorts = const [],
  bool? overrideDestination,
}) {
  var key = canonicalKey;
  for (final existing in sniff.keys) {
    if (existing.toLowerCase() == canonicalKey.toLowerCase()) {
      key = existing;
      break;
    }
  }
  final section = sniff[key] is Map
      ? Map<String, Object?>.from(sniff[key] as Map)
      : <String, Object?>{};
  final rawPorts = section['ports'];
  if (rawPorts is! List || rawPorts.isEmpty) {
    section['ports'] = List<String>.from(defaultPorts);
  } else {
    final ports = [for (final item in rawPorts) item.toString()];
    final seen = ports.toSet();
    for (final extra in extraPorts) {
      if (seen.add(extra)) ports.add(extra);
    }
    section['ports'] = ports;
  }
  if (overrideDestination != null) {
    section.putIfAbsent('override-destination', () => overrideDestination);
  }
  sniff[key] = section;
}

void ensureAndroidFakeIpBypass(Map<String, dynamic> dns) {
  if (dns['enable'] != true) return;
  final enhancedMode = (dns['enhanced-mode']?.toString() ?? '')
      .trim()
      .toLowerCase();
  if (enhancedMode != 'fake-ip') return;
  final filterMode = (dns['fake-ip-filter-mode']?.toString() ?? '')
      .trim()
      .toLowerCase();
  if (filterMode == 'whitelist' || filterMode == 'rule') return;
  final rawFilter = dns['fake-ip-filter'];
  final existing = switch (rawFilter) {
    final List list => [for (final item in list) item.toString()],
    final String single when single.trim().isNotEmpty => [single.trim()],
    _ => <String>[],
  };
  final seen = existing.toSet();
  for (final domain in androidFakeIpBypass) {
    if (seen.add(domain)) existing.add(domain);
  }
  dns['fake-ip-filter'] = existing;
}

void _ensureAndroidDnsDefaults(Map<String, dynamic> config) {
  final rawDns = config['dns'];
  if (rawDns is! Map) return;
  final dns = Map<String, Object?>.from(rawDns);
  if (dns['enable'] == false) return;

  _ensureSystemDnsList(dns, 'default-nameserver');
  _ensureSystemDnsList(dns, 'proxy-server-nameserver');
  final direct = dns['direct-nameserver'];
  if (direct == null || direct is! List || direct.isNotEmpty) {
    _ensureSystemDnsList(dns, 'direct-nameserver');
  }

  final rawNs = dns['nameserver'];
  final nextNs = <String>[];
  if (rawNs is List) {
    for (final item in rawNs) {
      final value = item.toString().trim();
      if (value.isEmpty) continue;
      if (_legacyAndroidNameservers.contains(value.toLowerCase())) continue;
      nextNs.add(value);
    }
  }
  final seenNs = nextNs.toSet();
  for (final resolver in androidTcpDnsResolvers) {
    if (seenNs.add(resolver)) nextNs.add(resolver);
  }
  dns['nameserver'] = nextNs;

  dns.putIfAbsent('prefer-h3', () => false);
  dns.putIfAbsent('respect-rules', () => true);
  dns.putIfAbsent('use-hosts', () => true);
  dns.putIfAbsent('ipv6', () => false);

  final filterMode = (dns['fake-ip-filter-mode']?.toString() ?? '')
      .trim()
      .toLowerCase();
  if (filterMode != 'whitelist' && filterMode != 'rule') {
    final existing = dns['fake-ip-filter'] is List
        ? [for (final item in dns['fake-ip-filter'] as List) item.toString()]
        : <String>[];
    final seen = existing.toSet();
    for (final domain in androidFakeIpBypass) {
      if (seen.add(domain)) existing.add(domain);
    }
    dns['fake-ip-filter'] = existing;
  }
  config['dns'] = dns;
}

void _ensureSystemDnsList(Map<String, Object?> dns, String key) {
  final raw = dns[key];
  if (raw is! List || raw.isEmpty) {
    dns[key] = <String>['system'];
    return;
  }
  final items = [for (final entry in raw) entry.toString().trim()];
  if (items.any((v) => v == 'system' || v == 'system://')) {
    return;
  }
  dns[key] = <String>['system', ...items];
}

void _optimizeProxyNodes(
  Map<String, dynamic> config, {
  required bool allowIpv6,
}) {
  final rawProxies = config['proxies'];
  if (rawProxies is! List || rawProxies.isEmpty) return;
  final updated = <Object?>[];
  for (final entry in rawProxies) {
    if (entry is! Map) {
      updated.add(entry);
      continue;
    }
    final item = Map<String, Object?>.from(entry);
    final type = (item['type']?.toString() ?? '').trim().toLowerCase();
    switch (type) {
      case 'vless' || 'vmess' || 'trojan' || 'anytls' || 'ss':
        _optimizeStreamProxy(item, type);
      case 'hysteria2':
        _optimizeHysteria2Proxy(item);
      case 'wireguard':
        final mtu = (item['mtu'] as num?)?.toInt();
        if (mtu != null && mtu > 1280) item['mtu'] = 1280;
      case 'tuic':
        item.putIfAbsent('recv-window-conn', () => _quicMaxStreamRecvWin);
        item.putIfAbsent('recv-window', () => _quicMaxConnRecvWin);
    }
    final server = (item['server']?.toString() ?? '').trim();
    final isIpv6Addr =
        InternetAddress.tryParse(server)?.type == InternetAddressType.IPv6;
    if (!allowIpv6 && !isIpv6Addr && item['ip-version'] == null) {
      item['ip-version'] = 'ipv4';
    }
    updated.add(item);
  }
  config['proxies'] = updated;
}

void _optimizeStreamProxy(Map<String, Object?> item, String type) {
  item.putIfAbsent('udp', () => true);
  if ((type == 'vless' || type == 'vmess') &&
      item['packet-encoding'] == null &&
      item['udp'] != false) {
    item['packet-encoding'] = 'xudp';
  }
  final hasReality = item['reality-opts'] != null;
  final isTlsNode =
      type != 'ss' &&
      item['tls'] != false &&
      (type == 'trojan' ||
          type == 'anytls' ||
          item['tls'] == true ||
          hasReality);
  if (isTlsNode) {
    final fp = item['client-fingerprint']?.toString().trim() ?? '';
    if (fp.isEmpty) {
      item['client-fingerprint'] = hasReality ? 'chrome' : 'chrome120';
    }
  }
  final network = item['network']?.toString().trim().toLowerCase() ?? '';
  if (!isTlsNode && type != 'ss' && network == 'ws' && item['ws-opts'] is Map) {
    final wsOpts = Map<String, Object?>.from(item['ws-opts'] as Map);
    final rawHeaders = wsOpts['headers'];
    final headers = rawHeaders is Map
        ? Map<String, Object?>.from(rawHeaders)
        : <String, Object?>{};
    final hasUa = headers.keys.any(
      (k) => k.trim().toLowerCase() == 'user-agent',
    );
    if (!hasUa) {
      headers['User-Agent'] =
          'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
      wsOpts['headers'] = headers;
      item['ws-opts'] = wsOpts;
    }
  }
  if (type != 'ss' && network == 'grpc') {
    final grpcOpts = item['grpc-opts'] is Map
        ? Map<String, Object?>.from(item['grpc-opts'] as Map)
        : <String, Object?>{};
    final ping = (grpcOpts['ping-interval'] as num?)?.toInt() ?? 0;
    if (ping <= 0) {
      grpcOpts['ping-interval'] = _defaultGrpcPingIntervalSec;
    }
    item['grpc-opts'] = grpcOpts;
  }
}

void _optimizeHysteria2Proxy(Map<String, Object?> item) {
  item.putIfAbsent('udp', () => true);
  final upBps = _parseRateBps(item['up']?.toString());
  final downBps = _parseRateBps(item['down']?.toString());
  final lowUp = upBps > 0 && upBps <= _maxTemplateBrutalCapBps;
  final lowDown = downBps > 0 && downBps <= _maxTemplateBrutalCapBps;
  final isLowTemplateCap = (upBps > 0 && downBps > 0)
      ? (lowUp && lowDown)
      : (lowUp || lowDown);
  if (isLowTemplateCap) {
    item.remove('up');
    item.remove('down');
  }
  item.putIfAbsent(
    'initial-stream-receive-window',
    () => _quicInitStreamRecvWin,
  );
  item.putIfAbsent('max-stream-receive-window', () => _quicMaxStreamRecvWin);
  item.putIfAbsent(
    'initial-connection-receive-window',
    () => _quicInitConnRecvWin,
  );
  item.putIfAbsent('max-connection-receive-window', () => _quicMaxConnRecvWin);
}

int _parseRateBps(String? raw) {
  if (raw == null) return 0;
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return 0;
  final match = RegExp(
    r'^(\d+(?:\.\d+)?)\s*([kmgt]?)(bps|b/s)?$',
  ).firstMatch(s);
  if (match == null) return 0;
  final numVal = double.tryParse(match.group(1)!) ?? 0;
  final unit = match.group(2) ?? '';
  final suffix = match.group(3) ?? '';
  final factor = switch (unit) {
    'k' => 1000.0,
    'm' => 1000.0 * 1000.0,
    'g' => 1000.0 * 1000.0 * 1000.0,
    't' => 1000.0 * 1000.0 * 1000.0 * 1000.0,
    // Per Clash / Mihomo / Concord spec, bare numbers mean Mbps.
    _ => suffix.isEmpty ? 1000.0 * 1000.0 : 1.0,
  };
  return (numVal * factor / 8.0).round();
}

void _disableProxyProviderHealthChecks(Map<String, dynamic> config) {
  final rawProviders = config['proxy-providers'];
  if (rawProviders is! Map || rawProviders.isEmpty) return;
  final nextProviders = <String, Object?>{};
  for (final entry in rawProviders.entries) {
    final key = entry.key.toString();
    final provider = entry.value;
    if (provider is! Map) {
      nextProviders[key] = provider;
      continue;
    }
    final nextProvider = Map<String, Object?>.from(provider);
    final rawHc = nextProvider['health-check'];
    if (rawHc is Map) {
      final hc = Map<String, Object?>.from(rawHc)
        ..['enable'] = false
        ..remove('interval');
      nextProvider['health-check'] = hc;
    }
    nextProviders[key] = nextProvider;
  }
  config['proxy-providers'] = nextProviders;
}

void _reorderDummySelectorProxies(Map<String, dynamic> config) {
  final rawGroups = config['proxy-groups'];
  if (rawGroups is! List || rawGroups.isEmpty) return;
  final dummyNames = <String>{};
  final rawProxies = config['proxies'];
  if (rawProxies is List) {
    for (final entry in rawProxies) {
      if (entry is Map && isDummyProxyEntry(entry)) {
        final name = entry['name']?.toString().trim() ?? '';
        if (name.isNotEmpty) dummyNames.add(name);
      }
    }
  }
  final updatedGroups = <Object?>[];
  for (final entry in rawGroups) {
    if (entry is! Map) {
      updatedGroups.add(entry);
      continue;
    }
    final group = Map<String, Object?>.from(entry);
    final type = (group['type']?.toString() ?? '').trim().toLowerCase();
    final members = group['proxies'];
    if (type == 'select' && members is List && members.length > 1) {
      final regular = <String>[];
      final dummy = <String>[];
      final builtins = <String>[];
      for (final rawMember in members) {
        final name = rawMember.toString().trim();
        if (name.isEmpty) continue;
        if (_builtinProxyTargets.contains(name)) {
          builtins.add(name);
        } else if (dummyNames.contains(name) || isDummyInfoProxyName(name)) {
          dummy.add(name);
        } else {
          regular.add(name);
        }
      }
      if (dummy.isNotEmpty) {
        group['proxies'] = [...regular, ...dummy, ...builtins];
      }
    }
    updatedGroups.add(group);
  }
  config['proxy-groups'] = updatedGroups;
}
