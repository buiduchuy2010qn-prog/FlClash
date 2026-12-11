import 'dart:convert';

import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';

enum DeviceMetaSource { header, payload, liveGroup, portal }

@immutable
class SubscriptionDeviceMeta {
  const SubscriptionDeviceMeta({
    this.onlineDevices,
    this.deviceLimit,
    this.portalUrl,
    this.planName,
    this.resetDay,
    this.source = DeviceMetaSource.header,
    this.updatedAt,
  });

  final int? onlineDevices;
  final int? deviceLimit;
  final String? portalUrl;
  final String? planName;
  final int? resetDay;
  final DeviceMetaSource source;
  final DateTime? updatedAt;

  bool get hasCounts => onlineDevices != null || deviceLimit != null;

  bool get isOverLimit =>
      onlineDevices != null &&
      deviceLimit != null &&
      deviceLimit! > 0 &&
      onlineDevices! > deviceLimit!;

  bool get isAtLimit =>
      onlineDevices != null &&
      deviceLimit != null &&
      deviceLimit! > 0 &&
      onlineDevices! >= deviceLimit!;

  String? get badgeLabel {
    if (onlineDevices != null && deviceLimit != null) {
      return '$onlineDevices/$deviceLimit';
    }
    if (deviceLimit != null) {
      return '/$deviceLimit';
    }
    if (onlineDevices != null) {
      return '$onlineDevices';
    }
    return null;
  }

  SubscriptionDeviceMeta withPortalUrl(String? nextPortalUrl) {
    final normalized = _normalizePortalUrl(nextPortalUrl);
    if (normalized == null || normalized == portalUrl) {
      return this;
    }
    return SubscriptionDeviceMeta(
      onlineDevices: onlineDevices,
      deviceLimit: deviceLimit,
      portalUrl: normalized,
      planName: planName,
      resetDay: resetDay,
      source: source,
      updatedAt: updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    if (onlineDevices != null) 'onlineDevices': onlineDevices,
    if (deviceLimit != null) 'deviceLimit': deviceLimit,
    if (portalUrl != null) 'portalUrl': portalUrl,
    if (planName != null) 'planName': planName,
    if (resetDay != null) 'resetDay': resetDay,
    'source': source.name,
    if (updatedAt != null) 'updatedAt': updatedAt!.millisecondsSinceEpoch,
  };

  static SubscriptionDeviceMeta? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final online = (raw['onlineDevices'] as num?)?.toInt();
    final limit = (raw['deviceLimit'] as num?)?.toInt();
    final portal = _normalizePortalUrl(raw['portalUrl']?.toString());
    final rawPlan = raw['planName']?.toString().trim();
    final planName = (rawPlan != null && rawPlan.isNotEmpty) ? rawPlan : null;
    final resetDay = (raw['resetDay'] as num?)?.toInt();
    if (online == null && limit == null && portal == null && planName == null) {
      return null;
    }
    final sourceName = raw['source']?.toString();
    final source =
        DeviceMetaSource.values
            .where((v) => v.name == sourceName)
            .firstOrNull ??
        DeviceMetaSource.header;
    final updatedMs = (raw['updatedAt'] as num?)?.toInt();
    return SubscriptionDeviceMeta(
      onlineDevices: online,
      deviceLimit: limit,
      portalUrl: portal,
      planName: planName,
      resetDay: resetDay,
      source: source,
      updatedAt: updatedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedMs)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SubscriptionDeviceMeta &&
            other.onlineDevices == onlineDevices &&
            other.deviceLimit == deviceLimit &&
            other.portalUrl == portalUrl &&
            other.planName == planName &&
            other.resetDay == resetDay &&
            other.source == source &&
            other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    onlineDevices,
    deviceLimit,
    portalUrl,
    planName,
    resetDay,
    source,
    updatedAt,
  );
}

@immutable
class SubscriptionInsightsLedger {
  const SubscriptionInsightsLedger({this.entries = const {}});

  final Map<int, SubscriptionDeviceMeta> entries;

  SubscriptionDeviceMeta? operator [](int profileId) => entries[profileId];

  SubscriptionInsightsLedger withEntry(
    int profileId,
    SubscriptionDeviceMeta meta,
  ) {
    final updated = Map<int, SubscriptionDeviceMeta>.from(entries)
      ..[profileId] = meta;
    return SubscriptionInsightsLedger(entries: Map.unmodifiable(updated));
  }

  SubscriptionInsightsLedger withoutEntry(int profileId) {
    if (!entries.containsKey(profileId)) return this;
    final updated = Map<int, SubscriptionDeviceMeta>.from(entries)
      ..remove(profileId);
    return SubscriptionInsightsLedger(entries: Map.unmodifiable(updated));
  }

  String encode() {
    return json.encode({
      'v': 1,
      'entries': {
        for (final entry in entries.entries)
          entry.key.toString(): entry.value.toJson(),
      },
    });
  }

  static SubscriptionInsightsLedger decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const SubscriptionInsightsLedger();
    }
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return const SubscriptionInsightsLedger();
      final rawEntries = decoded['entries'];
      if (rawEntries is! Map) return const SubscriptionInsightsLedger();
      final parsed = <int, SubscriptionDeviceMeta>{};
      for (final entry in rawEntries.entries) {
        final id = int.tryParse(entry.key?.toString() ?? '');
        if (id == null) continue;
        final meta = SubscriptionDeviceMeta.fromJson(entry.value);
        if (meta != null) {
          parsed[id] = meta;
        }
      }
      return SubscriptionInsightsLedger(entries: Map.unmodifiable(parsed));
    } catch (_) {
      return const SubscriptionInsightsLedger();
    }
  }
}

String? _normalizePortalUrl(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  return uri.toString();
}

final _deviceKeywordPattern = RegExp(
  r'device|thiết\s*bị|thiet\s*bi|online|active\s*ip|alive|ip\s*limit|giới\s*hạn|gioi\s*han|设备|在线|端末|기기|устройств',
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

String? derivePortalOrigin(String? rawUrl) {
  final trimmed = rawUrl?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return null;
  final hasExplicitPort =
      uri.hasPort &&
      !((scheme == 'http' && uri.port == 80) ||
          (scheme == 'https' && uri.port == 443));
  return '$scheme://${uri.host}${hasExplicitPort ? ':${uri.port}' : ''}';
}

class PortalAuthExpiredException implements Exception {
  const PortalAuthExpiredException();
}

@immutable
class PortalAccountBinding {
  const PortalAccountBinding({
    required this.origin,
    required this.email,
    required this.authToken,
    this.lastSyncedAt,
    this.authExpired = false,
  });

  final String origin;
  final String email;
  final String authToken;
  final DateTime? lastSyncedAt;
  final bool authExpired;

  PortalAccountBinding copyWith({
    String? origin,
    String? email,
    String? authToken,
    DateTime? lastSyncedAt,
    bool? authExpired,
  }) {
    return PortalAccountBinding(
      origin: origin ?? this.origin,
      email: email ?? this.email,
      authToken: authToken ?? this.authToken,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      authExpired: authExpired ?? this.authExpired,
    );
  }

  Map<String, Object?> toJson() => {
    'origin': origin,
    'email': email,
    'authToken': authToken,
    if (lastSyncedAt != null)
      'lastSyncedAt': lastSyncedAt!.millisecondsSinceEpoch,
    if (authExpired) 'authExpired': true,
  };

  static PortalAccountBinding? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final origin = derivePortalOrigin(raw['origin']?.toString());
    final email = raw['email']?.toString().trim() ?? '';
    final token = raw['authToken']?.toString().trim() ?? '';
    if (origin == null || email.isEmpty || token.isEmpty) {
      return null;
    }
    final syncedMs = (raw['lastSyncedAt'] as num?)?.toInt();
    return PortalAccountBinding(
      origin: origin,
      email: email,
      authToken: token,
      lastSyncedAt: syncedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(syncedMs)
          : null,
      authExpired: raw['authExpired'] == true,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PortalAccountBinding &&
            other.origin == origin &&
            other.email == email &&
            other.authToken == authToken &&
            other.lastSyncedAt == lastSyncedAt &&
            other.authExpired == authExpired;
  }

  @override
  int get hashCode =>
      Object.hash(origin, email, authToken, lastSyncedAt, authExpired);
}

@immutable
class PortalAccountsLedger {
  const PortalAccountsLedger({this.entries = const {}});

  final Map<int, PortalAccountBinding> entries;

  PortalAccountBinding? operator [](int profileId) => entries[profileId];

  PortalAccountsLedger withEntry(int profileId, PortalAccountBinding binding) {
    final updated = Map<int, PortalAccountBinding>.from(entries)
      ..[profileId] = binding;
    return PortalAccountsLedger(entries: Map.unmodifiable(updated));
  }

  PortalAccountsLedger withoutEntry(int profileId) {
    if (!entries.containsKey(profileId)) return this;
    final updated = Map<int, PortalAccountBinding>.from(entries)
      ..remove(profileId);
    return PortalAccountsLedger(entries: Map.unmodifiable(updated));
  }

  String encode() {
    return json.encode({
      'v': 1,
      'entries': {
        for (final entry in entries.entries)
          entry.key.toString(): entry.value.toJson(),
      },
    });
  }

  static PortalAccountsLedger decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const PortalAccountsLedger();
    }
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return const PortalAccountsLedger();
      final rawEntries = decoded['entries'];
      if (rawEntries is! Map) return const PortalAccountsLedger();
      final parsed = <int, PortalAccountBinding>{};
      for (final entry in rawEntries.entries) {
        final id = int.tryParse(entry.key?.toString() ?? '');
        if (id == null) continue;
        final binding = PortalAccountBinding.fromJson(entry.value);
        if (binding != null) {
          parsed[id] = binding;
        }
      }
      return PortalAccountsLedger(entries: Map.unmodifiable(parsed));
    } catch (_) {
      return const PortalAccountsLedger();
    }
  }
}

@immutable
class PortalSubscribeSnapshot {
  const PortalSubscribeSnapshot({
    required this.deviceMeta,
    this.subscriptionInfo,
    this.subscribeUrl,
    this.email,
  });

  final SubscriptionDeviceMeta deviceMeta;
  final SubscriptionInfo? subscriptionInfo;
  final String? subscribeUrl;
  final String? email;
}

@immutable
class PortalActiveSession {
  const PortalActiveSession({
    required this.id,
    required this.ip,
    required this.ua,
    this.loginAt,
  });

  final String id;
  final String ip;
  final String ua;
  final DateTime? loginAt;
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

int? _parseNonNegInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw >= 0 ? raw : null;
  if (raw is num) {
    if (!raw.isFinite || raw < 0) return null;
    return raw.truncate();
  }
  final s = raw.toString().trim();
  if (s.isEmpty) return null;
  final parsed = int.tryParse(s);
  if (parsed != null) return parsed >= 0 ? parsed : null;
  final dec = double.tryParse(s);
  if (dec != null && dec.isFinite && dec >= 0) return dec.truncate();
  return null;
}

String? parsePortalLoginToken(Object? raw) {
  if (raw is! Map) return null;
  final inner = raw['data'] is Map ? raw['data'] as Map : raw;
  final authData = inner['auth_data']?.toString().trim();
  if (authData != null && authData.isNotEmpty) return authData;
  final token = inner['token']?.toString().trim();
  if (token != null && token.isNotEmpty) return token;
  return null;
}

String? parsePortalErrorMessage(Object? raw) {
  if (raw is! Map) return null;
  final errors = raw['errors'];
  if (errors is Map) {
    for (final entry in errors.entries) {
      final val = entry.value;
      if (val is List) {
        for (final item in val) {
          final text = item?.toString().trim();
          if (text != null && text.isNotEmpty) return text;
        }
      } else {
        final text = val?.toString().trim();
        if (text != null && text.isNotEmpty) return text;
      }
    }
  }
  for (final key in const ['message', 'error', 'msg']) {
    final value = raw[key]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}

PortalSubscribeSnapshot? parsePortalSubscribeResponse(
  Object? raw, {
  required String origin,
  DateTime? now,
}) {
  if (raw is! Map) return null;
  final data = raw['data'] is Map ? raw['data'] as Map : raw;
  final plan = data['plan'] is Map ? data['plan'] as Map : null;
  var onlineDevices = _firstCount(data, const [
    'alive_ip',
    'online_devices',
    'active_devices',
    'online_count',
    'online',
    'alive',
  ], min: 0);
  final deviceLimit = _firstDeviceLimit(data, plan);
  if (onlineDevices == null &&
      deviceLimit != null &&
      data.containsKey('alive_ip') &&
      data['alive_ip'] == null) {
    onlineDevices = 0;
  }
  final rawPlanName = (plan?['name'] ?? data['plan_name'])?.toString().trim();
  final planName = (rawPlanName != null && rawPlanName.isNotEmpty)
      ? rawPlanName
      : null;
  final resetDay = _parseCount(data['reset_day']?.toString(), min: 0, max: 31);
  final upload = _parseNonNegInt(data['u']) ?? 0;
  final download = _parseNonNegInt(data['d']) ?? 0;
  final total = _parseNonNegInt(data['transfer_enable']) ?? 0;
  final expire = _parseNonNegInt(data['expired_at']) ?? 0;
  final subInfo = (total > 0 || expire > 0)
      ? SubscriptionInfo(
          upload: upload,
          download: download,
          total: total,
          expire: expire,
        )
      : null;
  final subscribeUrl = _normalizePortalUrl(data['subscribe_url']?.toString());
  final rawEmail = data['email']?.toString().trim();
  final email = (rawEmail != null && rawEmail.isNotEmpty) ? rawEmail : null;
  if (onlineDevices == null &&
      deviceLimit == null &&
      planName == null &&
      subInfo == null &&
      subscribeUrl == null &&
      email == null) {
    return null;
  }
  return PortalSubscribeSnapshot(
    deviceMeta: SubscriptionDeviceMeta(
      onlineDevices: onlineDevices,
      deviceLimit: deviceLimit,
      portalUrl: derivePortalOrigin(origin),
      planName: planName,
      resetDay: resetDay,
      source: DeviceMetaSource.portal,
      updatedAt: now ?? DateTime.now(),
    ),
    subscriptionInfo: subInfo,
    subscribeUrl: subscribeUrl,
    email: email,
  );
}

int? _firstCount(Map data, List<String> keys, {required int min}) {
  for (final key in keys) {
    final candidate = _parseCount(data[key]?.toString(), min: min);
    if (candidate != null) return candidate;
  }
  return null;
}

int? _firstDeviceLimit(Map data, Map? plan) {
  for (final rawVal in [
    data['device_limit'],
    plan?['device_limit'],
    data['max_devices'],
    data['limit_ip'],
    plan?['limit_ip'],
  ]) {
    final candidate = _parseCount(rawVal?.toString(), min: 1);
    if (candidate != null) return candidate;
  }
  return null;
}

DateTime? _parseSessionTime(Object? raw) {
  if (raw == null) return null;
  if (raw is num) {
    final secs = raw.toInt();
    if (secs <= 0) return null;
    final millis = secs > 1000000000000 ? secs : secs * 1000;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
  final text = raw.toString().trim();
  if (text.isEmpty) return null;
  final numVal = num.tryParse(text);
  if (numVal != null) {
    final secs = numVal.toInt();
    if (secs <= 0) return null;
    final millis = secs > 1000000000000 ? secs : secs * 1000;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
  return DateTime.tryParse(text);
}

List<PortalActiveSession> parsePortalActiveSessionsResponse(Object? payload) {
  final root = payload is Map ? payload['data'] ?? payload : payload;
  final sessions = <PortalActiveSession>[];

  void addEntry(String fallbackId, Map raw) {
    final ip = (raw['ip'] ?? raw['address'] ?? '').toString().trim();
    final ua = (raw['ua'] ?? raw['user_agent'] ?? '').toString().trim();
    final id = (raw['id'] ?? fallbackId).toString().trim();
    final loginAt = _parseSessionTime(raw['login_at'] ?? raw['updated_at']);
    if (ip.isEmpty && ua.isEmpty && id.isEmpty) return;
    sessions.add(
      PortalActiveSession(
        id: id.isEmpty ? fallbackId : id,
        ip: ip.isEmpty ? '-' : ip,
        ua: ua.isEmpty ? '-' : ua,
        loginAt: loginAt,
      ),
    );
  }

  if (root is Map) {
    for (final entry in root.entries) {
      if (entry.value is Map) {
        addEntry(entry.key.toString(), entry.value as Map);
      }
    }
  } else if (root is List) {
    for (var i = 0; i < root.length; i++) {
      final item = root[i];
      if (item is Map) {
        addEntry('${i + 1}', item);
      }
    }
  }
  sessions.sort((a, b) {
    final ta = a.loginAt?.millisecondsSinceEpoch ?? 0;
    final tb = b.loginAt?.millisecondsSinceEpoch ?? 0;
    return tb.compareTo(ta);
  });
  return sessions;
}
