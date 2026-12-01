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
  fptplay('fptplay'),
  spotify('spotify'),
  netflix('netflix'),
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
    this.carrierFamily = '',
    this.isPlainWsHttp = false,
  });

  final String proxyName;
  final String proxyType;
  final CarrierPlanCategory category;
  final String bugHost;
  final String carrierFamily;
  final bool isPlainWsHttp;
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
  r'(0đ|0d|nền|nen\s*4g|klvtlt|kll|khong\s*luu\s*luong|viettel|vtl|vina|vnpt|vnp|mobi|mbf|wintel|reddi|itel|itelecom|mylocal|saymee|vnsky|vietnamobile|gmobile|free\s*4g|bug\s*host|\blocal\b)',
  caseSensitive: false,
);

final _vtlWordRegex = RegExp(r'\bvtl\b', caseSensitive: false);
final _vnpWordRegex = RegExp(r'\bvnp\b', caseSensitive: false);
final _mbfWordRegex = RegExp(r'\bmbf\b', caseSensitive: false);
final _vnmWordRegex = RegExp(r'\bvnm\b', caseSensitive: false);
final _fptWordRegex = RegExp(r'\bfpt\b', caseSensitive: false);
final _localWordRegex = RegExp(
  r'(?:^|[^a-z])(my)?local(?:[^a-z]|$)',
  caseSensitive: false,
);
final _mobiWordRegex = RegExp(
  r'(?:^|[^a-z])mobi(?:fone)?(?:$|[^a-z])',
  caseSensitive: false,
);
final _itelWordRegex = RegExp(
  r'(?:^|[^a-z])itel(?:ecom)?(?:$|[^a-z])',
  caseSensitive: false,
);

String normalizeCarrierFamily(String carrier) {
  final s = carrier.trim().toLowerCase();
  if (s.isEmpty) return '';
  if (s.contains('vietnamobile') || _vnmWordRegex.hasMatch(s)) {
    return 'vietnamobile';
  }
  if (s.contains('viettel') || _vtlWordRegex.hasMatch(s)) {
    return 'viettel';
  }
  if (s.contains('vinaphone') ||
      s.contains('vina') ||
      s.contains('vnpt') ||
      s.contains('wintel') ||
      s.contains('reddi') ||
      _itelWordRegex.hasMatch(s) ||
      _vnpWordRegex.hasMatch(s)) {
    return 'vinaphone';
  }
  if (s.contains('mobifone') ||
      _mobiWordRegex.hasMatch(s) ||
      s.contains('mylocal') ||
      s.contains('saymee') ||
      s.contains('vnsky') ||
      _fptWordRegex.hasMatch(s) ||
      _mbfWordRegex.hasMatch(s) ||
      _localWordRegex.hasMatch(s)) {
    return 'mobifone';
  }
  if (s.contains('gmobile') || s.contains('beeline')) {
    return 'gmobile';
  }
  return '';
}

String _detectNodeCarrierFamily(String name, String bugHost) {
  final combined = '$bugHost $name'.toLowerCase();
  final matched = <String>{};
  if (combined.contains('viettel') ||
      combined.contains('tv360') ||
      _vtlWordRegex.hasMatch(combined)) {
    matched.add('viettel');
  }
  if (combined.contains('vinaphone') ||
      combined.contains('vina') ||
      combined.contains('vnpt') ||
      combined.contains('klvtlt') ||
      combined.contains('wintel') ||
      combined.contains('reddi') ||
      _itelWordRegex.hasMatch(combined) ||
      combined.contains('mytv') ||
      _vnpWordRegex.hasMatch(combined)) {
    matched.add('vinaphone');
  }
  if (combined.contains('mobifone') ||
      _mobiWordRegex.hasMatch(combined) ||
      combined.contains('mylocal') ||
      combined.contains('saymee') ||
      combined.contains('vnsky') ||
      combined.contains('cliptv') ||
      combined.contains('vieon') ||
      _mbfWordRegex.hasMatch(combined) ||
      _localWordRegex.hasMatch(combined)) {
    matched.add('mobifone');
  }
  if (combined.contains('vietnamobile') || _vnmWordRegex.hasMatch(combined)) {
    matched.add('vietnamobile');
  }
  if (combined.contains('gmobile') || combined.contains('beeline')) {
    matched.add('gmobile');
  }
  return matched.length == 1 ? matched.first : '';
}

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
  if (combined.contains('fptplay')) {
    return CarrierPlanCategory.fptplay;
  }
  if (combined.contains('spotify') || h.contains('scdn.co')) {
    return CarrierPlanCategory.spotify;
  }
  if (combined.contains('netflix') ||
      h.contains('nflxvideo') ||
      h.contains('fast.com')) {
    return CarrierPlanCategory.netflix;
  }

  final isWsTunnel = _isPlainWsHttp(proxy);
  final hasDifferentSni =
      bugHost.isNotEmpty && server.isNotEmpty && bugHost != server;
  if (isWsTunnel || hasDifferentSni || _zeroDongHintRegex.hasMatch(name)) {
    return CarrierPlanCategory.genericZeroDong;
  }
  return CarrierPlanCategory.standard;
}

bool _isPlainWsHttp(Map<String, Object?> proxy) {
  final network = _strVal(proxy['network']).toLowerCase();
  final tls = _boolVal(proxy['tls']);
  final hasReality =
      proxy['reality-opts'] is Map && (proxy['reality-opts'] as Map).isNotEmpty;
  return !tls &&
      !hasReality &&
      (network == 'ws' || network == 'httpupgrade' || network == 'http');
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
    final carrierFamily = _detectNodeCarrierFamily(name, bugHost);
    final classified = ClassifiedCarrierNode(
      proxyName: name,
      proxyType: type,
      category: category,
      bugHost: bugHost,
      carrierFamily: carrierFamily,
      isPlainWsHttp: _isPlainWsHttp(proxy),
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

List<ClassifiedCarrierNode> _mergeUniqueNodes(
  Iterable<ClassifiedCarrierNode> primary,
  Iterable<ClassifiedCarrierNode> secondary,
) {
  final seen = <String>{};
  final merged = <ClassifiedCarrierNode>[];
  for (final node in primary) {
    if (seen.add(node.proxyName)) merged.add(node);
  }
  for (final node in secondary) {
    if (seen.add(node.proxyName)) merged.add(node);
  }
  return merged;
}

({List<ClassifiedCarrierNode> primary, List<ClassifiedCarrierNode> fallback})
listCandidateCarrierNodes({
  required ProfileCarrierPlanSummary summary,
  required Iterable<String> activePlanIds,
  required Set<String> availableGroupProxyNames,
  String activeCarrier = '',
  bool http80Open = false,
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
  final targetFamily = normalizeCarrierFamily(activeCarrier);
  final plainWsHttp = http80Open
      ? eligible.where((n) => n.isPlainWsHttp).toList()
      : const <ClassifiedCarrierNode>[];
  final generic = eligible
      .where((n) => n.category == CarrierPlanCategory.genericZeroDong)
      .toList();
  final genericPool = http80Open
      ? _mergeUniqueNodes(plainWsHttp, generic)
      : generic;

  List<ClassifiedCarrierNode> matchingOrNeutral(
    List<ClassifiedCarrierNode> items,
  ) {
    if (targetFamily.isEmpty) return items;
    final exactMatch = <ClassifiedCarrierNode>[];
    final neutral = <ClassifiedCarrierNode>[];
    for (final node in items) {
      if (node.carrierFamily == targetFamily) {
        exactMatch.add(node);
      } else if (node.carrierFamily.isEmpty) {
        neutral.add(node);
      }
    }
    return [...exactMatch, ...neutral];
  }

  List<ClassifiedCarrierNode> crossCarrierOnly(
    List<ClassifiedCarrierNode> items,
  ) {
    if (targetFamily.isEmpty) return const [];
    return items
        .where(
          (node) =>
              node.carrierFamily.isNotEmpty &&
              node.carrierFamily != targetFamily,
        )
        .toList();
  }

  final genericPreferred = matchingOrNeutral(genericPool);
  final genericCross = crossCarrierOnly(genericPool);

  if (activeIds.isNotEmpty) {
    final exactPlan = eligible
        .where((n) => activeIds.contains(n.category.id))
        .toList();
    if (exactPlan.isNotEmpty) {
      final exactPreferred = matchingOrNeutral(exactPlan);
      final exactCross = crossCarrierOnly(exactPlan);
      if (exactPreferred.isNotEmpty) {
        return (
          primary: exactPreferred,
          fallback: [...genericPreferred, ...exactCross, ...genericCross],
        );
      }
      if (genericPreferred.isNotEmpty) {
        return (
          primary: genericPreferred,
          fallback: [...exactCross, ...genericCross],
        );
      }
      return (primary: exactCross, fallback: genericCross);
    }
  }
  return (primary: genericPreferred, fallback: genericCross);
}

ClassifiedCarrierNode? pickBestMatchingCarrierNode({
  required ProfileCarrierPlanSummary summary,
  required Iterable<String> activePlanIds,
  required Set<String> availableGroupProxyNames,
  Map<String, int?> delaysByProxyName = const {},
  String activeCarrier = '',
  bool http80Open = false,
}) {
  final candidates = listCandidateCarrierNodes(
    summary: summary,
    activePlanIds: activePlanIds,
    availableGroupProxyNames: availableGroupProxyNames,
    activeCarrier: activeCarrier,
    http80Open: http80Open,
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
