import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_clash/common/portal_sync.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart' show immutable;

export 'package:fl_clash/common/daily_traffic_store.dart'
    show QuotaBurnStatus, QuotaForecast, forecastSubscriptionQuota;
export 'package:fl_clash/common/portal_sync.dart'
    show
        DeviceMetaSource,
        SubscriptionDeviceMeta,
        SubscriptionInsightsLedger,
        derivePortalOrigin;

const _onlineInfoKeys = {
  'alive_ip',
  'alive',
  'online',
  'online_devices',
  'active_devices',
  'devices',
  'current_devices',
  'used_devices',
  'online_count',
  'device_online',
};

const _limitInfoKeys = {
  'device_limit',
  'max_devices',
  'limit_devices',
  'max_device',
  'devices_limit',
  'limit_ip',
  'ip_limit',
};

const _onlineHeaders = [
  'x-alive-ip',
  'alive-ip',
  'x-online-devices',
  'online-devices',
  'x-active-devices',
  'active-devices',
  'x-device-online',
];

const _limitHeaders = [
  'x-device-limit',
  'device-limit',
  'subscription-device-limit',
  'x-max-devices',
  'max-devices',
  'x-ip-limit',
  'ip-limit',
];

const _portalHeaders = ['profile-web-page-url', 'support-url'];

const _maxPayloadInspectBytes = 2 * 1024 * 1024;

final _deviceKeywordPattern = RegExp(
  r'device|thiết\s*bị|thiet\s*bi|online|active\s*ip|alive|ip\s*limit|'
  r'giới\s*hạn|gioi\s*han|设备|在线|端末|기기|устройств',
  caseSensitive: false,
);

final _ratioPattern = RegExp(
  r'(?<!/)\b(\d{1,3})\s*/\s*(\d{1,3})\b(?!\s*/\s*\d)',
);

final _limitHintPattern = RegExp(
  r'limit|max|giới\s*hạn|gioi\s*han|限制|上限',
  caseSensitive: false,
);

final _onlineHintPattern = RegExp(
  r'online|active|alive|đang\s*dùng|dang\s*dung|在线',
  caseSensitive: false,
);

final _standaloneCountPattern = RegExp(
  r'(?<![.\d/])(\d{1,3})(?![\d./]|\s*(?:gb|mb|tb|kb|%|ms|d\b))',
  caseSensitive: false,
);

final _yamlNamePattern = RegExp(
  r'''(?:^|[{,\s])name\s*:\s*(?:'([^'\r\n]+)'|"([^"\r\n]+)"|([^,}\]\r\n]+))''',
  multiLine: true,
);

String? _normalizePortalUrl(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  return uri.toString();
}

int? _parseCount(String? raw, {required int min, int max = 999}) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final parsed = int.tryParse(trimmed);
  if (parsed != null) {
    return parsed >= min && parsed <= max ? parsed : null;
  }
  final decimal = double.tryParse(trimmed);
  if (decimal == null || !decimal.isFinite) return null;
  final truncated = decimal.truncate();
  return truncated >= min && truncated <= max ? truncated : null;
}

Map<String, String> _flattenHeaders(Map<String, List<String>> headers) {
  final result = <String, String>{};
  for (final entry in headers.entries) {
    final key = entry.key.trim().toLowerCase();
    if (key.isEmpty || entry.value.isEmpty) continue;
    final first = entry.value.firstWhere(
      (item) => item.trim().isNotEmpty,
      orElse: () => '',
    );
    if (first.isNotEmpty) {
      result[key] = first.trim();
    }
  }
  return result;
}

String? _decodeUriComponentSafe(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  try {
    return Uri.decodeComponent(trimmed).trim();
  } catch (_) {
    return trimmed;
  }
}

String? _tryDecodeBase64Text(String text) {
  final compact = text.replaceAll(RegExp(r'\s+'), '');
  if (compact.length < 12) return null;
  final padded = compact.padRight((compact.length + 3) & ~3, '=');
  final normalized = padded.replaceAll('-', '+').replaceAll('_', '/');
  try {
    final decoded = utf8.decode(
      base64.decode(normalized),
      allowMalformed: true,
    );
    return decoded.contains('://') || decoded.contains('proxies:')
        ? decoded
        : null;
  } catch (_) {
    return null;
  }
}

Iterable<String> _extractCandidateNodeNames(List<int> payloadBytes) {
  if (payloadBytes.isEmpty || payloadBytes.length > _maxPayloadInspectBytes) {
    return const [];
  }
  var text = utf8.decode(payloadBytes, allowMalformed: true);
  if (!text.contains('proxies:') && !text.contains('://')) {
    final decoded = _tryDecodeBase64Text(text);
    if (decoded != null) {
      text = decoded;
    }
  }
  final names = <String>[];
  for (final match in _yamlNamePattern.allMatches(text)) {
    final value = (match.group(1) ?? match.group(2) ?? match.group(3) ?? '')
        .trim();
    if (value.isNotEmpty) {
      names.add(value);
    }
  }
  for (final rawLine in LineSplitter.split(text)) {
    final line = rawLine.trim();
    final schemeIdx = line.indexOf('://');
    if (schemeIdx <= 0) continue;
    final hashIdx = line.indexOf('#', schemeIdx + 3);
    if (hashIdx == -1 || hashIdx + 1 >= line.length) continue;
    final decoded = _decodeUriComponentSafe(line.substring(hashIdx + 1));
    if (decoded != null && decoded.isNotEmpty) {
      names.add(decoded);
    }
  }
  return names;
}

SubscriptionDeviceMeta? parseDeviceMetaFromNodeNames(
  Iterable<String> names, {
  DateTime? now,
  DeviceMetaSource source = DeviceMetaSource.payload,
}) {
  int? onlineDevices;
  int? deviceLimit;

  for (final rawName in names) {
    final name = rawName.trim();
    if (name.isEmpty || !_deviceKeywordPattern.hasMatch(name)) {
      continue;
    }
    final ratio = _ratioPattern.firstMatch(name);
    if (ratio != null) {
      final online = _parseCount(ratio.group(1), min: 0);
      final limit = _parseCount(ratio.group(2), min: 1);
      if (online != null && limit != null) {
        onlineDevices ??= online;
        deviceLimit ??= limit;
        break;
      }
    }
    final standalone = _standaloneCountPattern.firstMatch(name);
    if (standalone != null) {
      if (deviceLimit == null && _limitHintPattern.hasMatch(name)) {
        final limit = _parseCount(standalone.group(1), min: 1);
        if (limit != null) {
          deviceLimit = limit;
          continue;
        }
      }
      if (onlineDevices == null && _onlineHintPattern.hasMatch(name)) {
        final online = _parseCount(standalone.group(1), min: 0);
        if (online != null) {
          onlineDevices = online;
        }
      }
    }
  }

  if (onlineDevices == null && deviceLimit == null) {
    return null;
  }
  return SubscriptionDeviceMeta(
    onlineDevices: onlineDevices,
    deviceLimit: deviceLimit,
    source: source,
    updatedAt: now ?? DateTime.now(),
  );
}

SubscriptionDeviceMeta? parseSubscriptionDeviceMeta({
  Map<String, List<String>> headers = const {},
  String? userinfoHeader,
  List<int>? payloadBytes,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final flatHeaders = _flattenHeaders(headers);
  final userinfo = userinfoHeader ?? flatHeaders['subscription-userinfo'];

  int? onlineDevices;
  int? deviceLimit;
  var source = DeviceMetaSource.header;

  if (userinfo != null && userinfo.trim().isNotEmpty) {
    for (final field in userinfo.split(';')) {
      final sep = field.indexOf('=');
      if (sep <= 0) continue;
      final key = field.substring(0, sep).trim().toLowerCase();
      final val = field.substring(sep + 1).trim();
      if (onlineDevices == null && _onlineInfoKeys.contains(key)) {
        onlineDevices = _parseCount(val, min: 0);
      } else if (deviceLimit == null && _limitInfoKeys.contains(key)) {
        deviceLimit = _parseCount(val, min: 1);
      }
    }
  }

  for (final key in _onlineHeaders) {
    if (onlineDevices != null) break;
    onlineDevices = _parseCount(flatHeaders[key], min: 0);
  }
  for (final key in _limitHeaders) {
    if (deviceLimit != null) break;
    deviceLimit = _parseCount(flatHeaders[key], min: 1);
  }

  String? portalUrl;
  for (final key in _portalHeaders) {
    portalUrl = _normalizePortalUrl(flatHeaders[key]);
    if (portalUrl != null) break;
  }

  final hadHeaderCounts = onlineDevices != null || deviceLimit != null;
  if ((onlineDevices == null || deviceLimit == null) &&
      payloadBytes != null &&
      payloadBytes.isNotEmpty) {
    final fromPayload = parseDeviceMetaFromNodeNames(
      _extractCandidateNodeNames(payloadBytes),
      now: refNow,
      source: DeviceMetaSource.payload,
    );
    if (fromPayload != null) {
      onlineDevices ??= fromPayload.onlineDevices;
      deviceLimit ??= fromPayload.deviceLimit;
      if (!hadHeaderCounts && (onlineDevices != null || deviceLimit != null)) {
        source = DeviceMetaSource.payload;
      }
    }
  }

  if (onlineDevices == null && deviceLimit == null && portalUrl == null) {
    return null;
  }
  return SubscriptionDeviceMeta(
    onlineDevices: onlineDevices,
    deviceLimit: deviceLimit,
    portalUrl: portalUrl,
    source: source,
    updatedAt: refNow,
  );
}

@immutable
class TopConsumerEntry {
  const TopConsumerEntry({
    required this.label,
    required this.outbound,
    required this.totalBytes,
    required this.activeStreams,
  });

  final String label;
  final String outbound;
  final int totalBytes;
  final int activeStreams;
}

@immutable
class SessionFootprint {
  const SessionFootprint({
    this.totalConnections = 0,
    this.proxiedConnections = 0,
    this.activeProxyNodes = const [],
    this.stalledConnections = 0,
    this.topConsumers = const [],
  });

  final int totalConnections;
  final int proxiedConnections;
  final List<String> activeProxyNodes;
  final int stalledConnections;
  final List<TopConsumerEntry> topConsumers;

  int get activeNodeCount => activeProxyNodes.length;

  bool get isSingleNodeSafe => activeNodeCount <= 1;
}

const _footprintBuiltinOutbounds = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};

SessionFootprint analyzeSessionFootprint(
  List<TrackerInfo> connections, {
  DateTime? now,
}) {
  if (connections.isEmpty) {
    return const SessionFootprint();
  }
  final refNow = now ?? DateTime.now();
  final activeNodes = <String>{};
  var proxiedConnections = 0;
  var stalledConnections = 0;
  final consumerTotals =
      <String, ({String outbound, int totalBytes, int activeStreams})>{};

  for (final conn in connections) {
    final leaf = conn.chains.firstOrNull?.trim() ?? '';
    if (leaf.isNotEmpty && !_footprintBuiltinOutbounds.contains(leaf)) {
      activeNodes.add(leaf);
      proxiedConnections++;
    }
    if (refNow.difference(conn.start) >= const Duration(seconds: 15) &&
        conn.upload >= 512 &&
        conn.download == 0) {
      stalledConnections++;
    }
    final process = conn.metadata.process.trim();
    final host = conn.metadata.host.trim();
    final destIp = conn.metadata.destinationIP.trim();
    final key = process.isNotEmpty
        ? process
        : (host.isNotEmpty ? host : destIp);
    if (key.isEmpty) continue;
    final bytes =
        math.max<int>(0, conn.upload) + math.max<int>(0, conn.download);
    final prev = consumerTotals[key];
    if (prev == null) {
      consumerTotals[key] = (
        outbound: leaf,
        totalBytes: bytes,
        activeStreams: 1,
      );
    } else {
      consumerTotals[key] = (
        outbound: prev.outbound.isNotEmpty ? prev.outbound : leaf,
        totalBytes: prev.totalBytes + bytes,
        activeStreams: prev.activeStreams + 1,
      );
    }
  }

  final sortedNodes = activeNodes.toList()..sort();
  final consumers =
      [
        for (final entry in consumerTotals.entries)
          TopConsumerEntry(
            label: entry.key,
            outbound: entry.value.outbound,
            totalBytes: entry.value.totalBytes,
            activeStreams: entry.value.activeStreams,
          ),
      ]..sort((a, b) {
        final cmp = b.totalBytes.compareTo(a.totalBytes);
        return cmp != 0 ? cmp : b.activeStreams.compareTo(a.activeStreams);
      });

  return SessionFootprint(
    totalConnections: connections.length,
    proxiedConnections: proxiedConnections,
    activeProxyNodes: List.unmodifiable(sortedNodes),
    stalledConnections: stalledConnections,
    topConsumers: List.unmodifiable(consumers.take(3)),
  );
}

bool isEncryptedDnsUrl(String raw) {
  final lower = raw.trim().toLowerCase();
  return lower.startsWith('https://') ||
      lower.startsWith('tls://') ||
      lower.startsWith('quic://') ||
      lower.startsWith('h3://') ||
      lower.startsWith('doh://') ||
      lower.startsWith('dot://') ||
      lower.startsWith('doq://');
}

bool isEncryptedDnsConfig(Dns dns) {
  if (!dns.enable) return false;
  return dns.nameserver.any(isEncryptedDnsUrl) ||
      dns.fallback.any(isEncryptedDnsUrl);
}

Dns resolveEffectiveDns({
  required ProfileOverrides overrides,
  Map<String, dynamic>? profileDns,
}) {
  var rawDns = profileDns != null
      ? Map<String, dynamic>.from(profileDns)
      : <String, dynamic>{};
  final rawEnable = rawDns['enable'];
  final isEnableDns =
      rawEnable == true ||
      (rawEnable is String && rawEnable.trim().toLowerCase() == 'true');
  if (!isEnableDns) {
    rawDns = mergeDnsOverride(
      rawDns,
      baselineDns.overrideJson(baselineDnsOverrideKeys),
    );
  }
  rawDns = mergeDnsOverride(
    rawDns,
    overrides.dns.overrideJson(overrides.dnsOverrideKeys),
  );
  return Dns.safeDnsFromJson(rawDns);
}

enum HealthGrade { excellent, stable, attention, stopped }

@immutable
class ConnectionHealthReport {
  const ConnectionHealthReport({
    required this.score,
    required this.grade,
    required this.encryptedDns,
    required this.singleNodeSafe,
    required this.ipv6Safe,
  });

  final int score;
  final HealthGrade grade;
  final bool encryptedDns;
  final bool singleNodeSafe;
  final bool ipv6Safe;
}

ConnectionHealthReport evaluateConnectionHealth({
  required bool isRunning,
  required bool suspended,
  required int? activeDelayMs,
  required Dns dns,
  required bool ipv6Enabled,
  required bool isMobile,
  required SessionFootprint? footprint,
}) {
  final encryptedDns = isEncryptedDnsConfig(dns);
  final singleNodeSafe = footprint == null || footprint.isSingleNodeSafe;
  final ipv6Safe = !isMobile || !ipv6Enabled;

  if (!isRunning) {
    return ConnectionHealthReport(
      score: 0,
      grade: HealthGrade.stopped,
      encryptedDns: encryptedDns,
      singleNodeSafe: singleNodeSafe,
      ipv6Safe: ipv6Safe,
    );
  }

  var score = suspended ? 10 : 30;
  if (activeDelayMs == null) {
    score += 15;
  } else if (activeDelayMs <= 0) {
    score += 0;
  } else if (activeDelayMs < 180) {
    score += 25;
  } else if (activeDelayMs < 450) {
    score += 18;
  } else if (activeDelayMs < 1200) {
    score += 10;
  } else {
    score += 4;
  }
  if (singleNodeSafe) score += 20;
  if (encryptedDns) score += 15;
  if (ipv6Safe) score += 10;

  final clamped = score.clamp(0, 100);
  final grade = clamped >= 85
      ? HealthGrade.excellent
      : clamped >= 60
      ? HealthGrade.stable
      : HealthGrade.attention;

  return ConnectionHealthReport(
    score: clamped,
    grade: grade,
    encryptedDns: encryptedDns,
    singleNodeSafe: singleNodeSafe,
    ipv6Safe: ipv6Safe,
  );
}
