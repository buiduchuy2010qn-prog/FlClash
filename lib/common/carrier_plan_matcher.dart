import 'package:fl_clash/common/yaml.dart';

enum CarrierPlanCategory {
  lienquan('lienquan'),
  tiktok('tiktok'),
  youtube('youtube'),
  facebook('facebook'),
  zalo('zalo'),
  tv360('tv360'),
  mytv('mytv'),
  vieon('vieon'),
  genericZeroDong('generic_zero'),
  standard('standard');

  const CarrierPlanCategory(this.id);

  final String id;

  bool get isZeroRated => this != CarrierPlanCategory.standard;
}

class ClassifiedCarrierNode {
  const ClassifiedCarrierNode({
    required this.proxyName,
    required this.proxyType,
    required this.category,
    required this.bugHost,
  });

  final String proxyName;
  final String proxyType;
  final CarrierPlanCategory category;
  final String bugHost;
}

class ProfileCarrierPlanSummary {
  const ProfileCarrierPlanSummary({
    required this.nodes,
    required this.byCategory,
  });

  const ProfileCarrierPlanSummary.empty()
    : nodes = const [],
      byCategory = const {};

  final List<ClassifiedCarrierNode> nodes;
  final Map<CarrierPlanCategory, List<ClassifiedCarrierNode>> byCategory;

  bool get isEmpty => nodes.isEmpty;

  int get zeroRatedCount => nodes.where((n) => n.category.isZeroRated).length;
}

final _dummyProxyRegex = RegExp(
  r'(剩余流量|套餐到期|距离下次重置|官网|群组|频道|traffic\s*[:：]|expire\s*[:：]|dung\s*lượng\s*[:：]|hạn\s*dùng\s*[:：])',
  caseSensitive: false,
);

final _lqWordRegex = RegExp(
  r'(?:^|[\s\-_\[\]().|/])(lq|lien\s*quan|liên\s*quân)(?:$|[\s\-_\[\]().|/0-9])',
  caseSensitive: false,
);

final _zeroDongHintRegex = RegExp(
  r'(0đ|0d|nền|nen\s*4g|viettel|vina|mobi|free\s*4g|bug\s*host)',
  caseSensitive: false,
);

Map<String, Object?> _asLowerMap(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final entry in raw.entries)
      if (entry.key != null) entry.key.toString().toLowerCase(): entry.value,
  };
}

String _strVal(Object? raw) => raw?.toString().trim() ?? '';

bool _boolVal(Object? raw) {
  if (raw is bool) return raw;
  if (raw is String) {
    final s = raw.trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }
  if (raw is num) return raw != 0;
  return false;
}

String _stripPort(String host) {
  final t = host.trim().toLowerCase();
  if (t.isEmpty) return '';
  if (t.startsWith('[')) {
    final end = t.indexOf(']');
    if (end > 1) return t.substring(1, end);
  }
  final colon = t.lastIndexOf(':');
  if (colon > 0 && !t.substring(0, colon).contains(':')) {
    return t.substring(0, colon);
  }
  return t;
}

String _extractBugHost(Map<String, Object?> proxy) {
  final wsOpts = _asLowerMap(proxy['ws-opts']);
  final wsHeaders = _asLowerMap(wsOpts['headers']);
  final httpOpts = _asLowerMap(proxy['http-opts']);
  final httpHeaders = _asLowerMap(httpOpts['headers']);
  final h2Opts = _asLowerMap(proxy['h2-opts']);

  final rawHttpHost = httpHeaders['host'];
  final httpHost = rawHttpHost is List
      ? (rawHttpHost.isNotEmpty ? _strVal(rawHttpHost.first) : '')
      : _strVal(rawHttpHost);
  final rawH2Host = h2Opts['host'];
  final h2Host = rawH2Host is List
      ? (rawH2Host.isNotEmpty ? _strVal(rawH2Host.first) : '')
      : _strVal(rawH2Host);

  final candidates = [
    _strVal(proxy['servername']),
    _strVal(proxy['sni']),
    _strVal(wsHeaders['host']),
    httpHost,
    h2Host,
  ];
  for (final c in candidates) {
    if (c.isNotEmpty) return _stripPort(c);
  }
  return '';
}

CarrierPlanCategory _matchDomainOrName(
  String bugHost,
  String name,
  String server,
  Map<String, Object?> proxy,
) {
  final h = bugHost.toLowerCase();
  final n = name.toLowerCase();
  final combined = '$h $n';

  if (h.contains('garenanow') ||
      h.contains('kgvn') ||
      h.contains('lienquan') ||
      _lqWordRegex.hasMatch(n)) {
    return CarrierPlanCategory.lienquan;
  }
  if (h.contains('tiktok') ||
      h.contains('bytedance') ||
      h.contains('byteoversea') ||
      h.contains('ttlivecdn') ||
      h.contains('musical.ly') ||
      n.contains('tiktok')) {
    return CarrierPlanCategory.tiktok;
  }
  if (h.contains('youtube') ||
      h.contains('googlevideo') ||
      h.contains('ytimg') ||
      h.contains('ggpht') ||
      n.contains('youtube') ||
      n.contains('ytb')) {
    return CarrierPlanCategory.youtube;
  }
  if (h.contains('facebook') ||
      h.contains('fbcdn') ||
      h.contains('fbsbx') ||
      h.contains('instagram') ||
      h.contains('cdninstagram') ||
      n.contains('facebook') ||
      n.contains('fb30')) {
    return CarrierPlanCategory.facebook;
  }
  if (h.contains('zalo') || h.contains('zadn') || n.contains('zalo')) {
    return CarrierPlanCategory.zalo;
  }
  if (combined.contains('tv360')) {
    return CarrierPlanCategory.tv360;
  }
  if (combined.contains('mytv')) {
    return CarrierPlanCategory.mytv;
  }
  if (combined.contains('vieon') || combined.contains('cliptv')) {
    return CarrierPlanCategory.vieon;
  }

  final network = _strVal(proxy['network']).toLowerCase();
  final tls = _boolVal(proxy['tls']);
  final hasReality =
      proxy['reality-opts'] is Map && (proxy['reality-opts'] as Map).isNotEmpty;
  final isWsTunnel =
      !tls &&
      !hasReality &&
      (network == 'ws' || network == 'httpupgrade' || network == 'http');
  final hasDifferentSni =
      bugHost.isNotEmpty && server.isNotEmpty && bugHost != server;
  if (isWsTunnel || hasDifferentSni || _zeroDongHintRegex.hasMatch(name)) {
    return CarrierPlanCategory.genericZeroDong;
  }
  return CarrierPlanCategory.standard;
}

ProfileCarrierPlanSummary classifyProfileCarrierNodesTask(String rawYaml) {
  return classifyProfileCarrierNodes(rawYaml);
}

ProfileCarrierPlanSummary classifyProfileCarrierNodes(String rawYaml) {
  if (rawYaml.trim().isEmpty) {
    return const ProfileCarrierPlanSummary.empty();
  }
  Map<String, Object?> root;
  try {
    final parsed = loadPlainYaml(rawYaml);
    if (parsed is! Map) return const ProfileCarrierPlanSummary.empty();
    root = _asLowerMap(parsed);
  } catch (_) {
    return const ProfileCarrierPlanSummary.empty();
  }

  final rawProxies = root['proxies'];
  if (rawProxies is! List) return const ProfileCarrierPlanSummary.empty();

  final nodes = <ClassifiedCarrierNode>[];
  final grouped = <CarrierPlanCategory, List<ClassifiedCarrierNode>>{};

  for (final item in rawProxies) {
    final proxy = _asLowerMap(item);
    final name = _strVal(proxy['name']);
    final type = _strVal(proxy['type']).toLowerCase();
    final server = _stripPort(_strVal(proxy['server']));
    if (name.isEmpty || type.isEmpty) continue;
    if (_dummyProxyRegex.hasMatch(name)) continue;
    if (server == '127.0.0.1' ||
        server == '0.0.0.0' ||
        server == 'localhost' ||
        server == 'example.com') {
      continue;
    }
    final bugHost = _extractBugHost(proxy);
    final category = _matchDomainOrName(bugHost, name, server, proxy);
    final classified = ClassifiedCarrierNode(
      proxyName: name,
      proxyType: type,
      category: category,
      bugHost: bugHost,
    );
    nodes.add(classified);
    grouped.putIfAbsent(category, () => []).add(classified);
  }

  return ProfileCarrierPlanSummary(
    nodes: List.unmodifiable(nodes),
    byCategory: {
      for (final entry in grouped.entries)
        entry.key: List.unmodifiable(entry.value),
    },
  );
}

({List<ClassifiedCarrierNode> primary, List<ClassifiedCarrierNode> fallback})
listCandidateCarrierNodes({
  required ProfileCarrierPlanSummary summary,
  required Iterable<String> activePlanIds,
  required Set<String> availableGroupProxyNames,
}) {
  if (summary.isEmpty || availableGroupProxyNames.isEmpty) {
    return (primary: const [], fallback: const []);
  }
  final activeIds = activePlanIds.toSet();
  final eligible = summary.nodes
      .where((n) => availableGroupProxyNames.contains(n.proxyName))
      .toList();
  if (eligible.isEmpty) {
    return (primary: const [], fallback: const []);
  }
  final generic = eligible
      .where((n) => n.category == CarrierPlanCategory.genericZeroDong)
      .toList();
  if (activeIds.isNotEmpty) {
    final exact = eligible
        .where((n) => activeIds.contains(n.category.id))
        .toList();
    if (exact.isNotEmpty) {
      return (primary: exact, fallback: generic);
    }
  }
  return (primary: generic, fallback: const []);
}

ClassifiedCarrierNode? pickBestMatchingCarrierNode({
  required ProfileCarrierPlanSummary summary,
  required Iterable<String> activePlanIds,
  required Set<String> availableGroupProxyNames,
  Map<String, int?> delaysByProxyName = const {},
}) {
  final candidates = listCandidateCarrierNodes(
    summary: summary,
    activePlanIds: activePlanIds,
    availableGroupProxyNames: availableGroupProxyNames,
  );
  if (candidates.primary.isEmpty && candidates.fallback.isEmpty) return null;

  ClassifiedCarrierNode? pickFastestAlive(List<ClassifiedCarrierNode> list) {
    ClassifiedCarrierNode? bestTimed;
    int? bestMs;
    for (final node in list) {
      final ms = delaysByProxyName[node.proxyName];
      if (ms != null && ms > 0 && (bestMs == null || ms < bestMs)) {
        bestMs = ms;
        bestTimed = node;
      }
    }
    return bestTimed;
  }

  ClassifiedCarrierNode? pickFirstUntested(List<ClassifiedCarrierNode> list) {
    for (final node in list) {
      if (!delaysByProxyName.containsKey(node.proxyName) ||
          delaysByProxyName[node.proxyName] == null) {
        return node;
      }
    }
    return null;
  }

  final alivePrimary = pickFastestAlive(candidates.primary);
  if (alivePrimary != null) return alivePrimary;

  final untestedPrimary = pickFirstUntested(candidates.primary);
  if (untestedPrimary != null) return untestedPrimary;

  final aliveFallback = pickFastestAlive(candidates.fallback);
  if (aliveFallback != null) return aliveFallback;

  final untestedFallback = pickFirstUntested(candidates.fallback);
  if (untestedFallback != null) return untestedFallback;

  if (candidates.primary.isNotEmpty) return candidates.primary.first;
  if (candidates.fallback.isNotEmpty) return candidates.fallback.first;
  return null;
}
