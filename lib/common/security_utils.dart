import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fl_clash/common/portal_sync.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart' show immutable;

const maskedSensitiveValue = '*****';

String maskIfHidden(String value, {required bool hideIp}) =>
    hideIp ? maskedSensitiveValue : value;

Map<String, String> parseCloudflareTrace(String body) {
  final result = <String, String>{};
  for (final rawLine in body.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final eq = line.indexOf('=');
    if (eq <= 0) continue;
    final key = line.substring(0, eq).trim();
    final value = line.substring(eq + 1).trim();
    if (key.isNotEmpty) {
      result[key] = value;
    }
  }
  return result;
}

const _essentialBypassExactPackages = <String>{
  'vn.gov.etax.etaxmobile',
  'com.vnid',
  'com.bhxhapp',
  'com.VCB',
  'com.mbmobile',
  'vn.com.techcombank.bb.app',
  'com.vnpay.bidv',
  'com.vietinbank.ipay',
  'mobile.acb.com.vn',
  'com.vnpay.vpbankonline',
  'com.tpb.mb.gprsandroid',
  'com.sacombank.ewallet',
  'com.sacombank.mbanking',
  'vn.shb.mbanking',
  'com.vnpay.hdbank',
  'com.ocb.omniextra',
  'com.ocb.omni',
  'com.vnpay.Agribank3g',
  'vn.cake.bank',
  'xyz.be.cake',
  'io.lifestyle.timo',
  'com.mservice.momotransfer',
  'vn.zalopay.app',
  'vn.com.vng.zalopay',
  'vn.vnpay.wallet',
  'com.vnptit.vnptpay',
  'com.bplus.vtpay',
  'com.MSB.mbank',
  'com.msb.digibank.retail',
  'ops.namabank.com.vn',
  'com.seabank.mbanking',
  'com.lpbank.lv24h',
  'vn.com.lpbank.digibank',
  'com.vib.myvib2',
  'com.vib.myvib',
  'com.shopee.sz',
  'com.beeasy.toppay',
  'com.shinhan.global.vn.bank',
  'vn.banvietbank.digimi',
  'com.pvcombank.pvconnect',
  'com.pvcombank.retail',
  'com.vetc.customer',
  'com.viettel.etc.epass',
  'com.wooribank.smart.vn',
  'com.uob.mightyvn',
  'com.kienlongbank.klbplus',
  'com.abbank.abditizen',
  'vn.abbank.retail',
  'com.bacabank.mobile',
  'vn.com.eximbank.edigi',
  'vn.com.ncb.izimobile',
  'vn.bankhub.mobile',
};

const _essentialBypassPrefixes = <String>['vn.gov.', 'gov.vn.', 'com.vnpay.'];

bool isEssentialBypassPackage(String packageName) {
  if (_essentialBypassExactPackages.contains(packageName)) {
    return true;
  }
  return _essentialBypassPrefixes.any(packageName.startsWith);
}

int countBypassedEssentialApps(
  AccessControlProps current,
  Iterable<String> installedPackageNames,
) {
  if (!current.enable) return 0;
  final matched = installedPackageNames.where(isEssentialBypassPackage).toSet();
  if (matched.isEmpty) return 0;
  if (current.mode == AccessControlMode.acceptSelected) {
    final accepted = current.acceptList.toSet();
    return matched.where((pkg) => !accepted.contains(pkg)).length;
  }
  final rejected = current.rejectList.toSet();
  return matched.where(rejected.contains).length;
}

({AccessControlProps props, int matchedCount}) applyEssentialAppsBypass(
  AccessControlProps current,
  Iterable<String> installedPackageNames,
) {
  final matched = installedPackageNames.where(isEssentialBypassPackage).toSet();
  if (matched.isEmpty) {
    return (props: current, matchedCount: 0);
  }
  if (current.enable && current.mode == AccessControlMode.acceptSelected) {
    final nextAccept = [
      for (final pkg in current.acceptList)
        if (!matched.contains(pkg)) pkg,
    ];
    return (
      props: current.copyWith(acceptList: nextAccept),
      matchedCount: matched.length,
    );
  }
  final nextReject = <String>{...current.rejectList, ...matched}.toList();
  return (
    props: current.copyWith(
      enable: true,
      mode: AccessControlMode.rejectSelected,
      rejectList: nextReject,
    ),
    matchedCount: matched.length,
  );
}

({AccessControlProps props, int removedCount}) removeEssentialAppsBypass(
  AccessControlProps current,
  Iterable<String> installedPackageNames,
) {
  if (!current.enable) {
    return (props: current, removedCount: 0);
  }
  if (current.mode == AccessControlMode.acceptSelected) {
    final matched = installedPackageNames
        .where(isEssentialBypassPackage)
        .toSet();
    final existing = current.acceptList.toSet();
    final missing = matched.where((pkg) => !existing.contains(pkg)).toList();
    if (missing.isEmpty) {
      return (props: current, removedCount: 0);
    }
    return (
      props: current.copyWith(acceptList: [...current.acceptList, ...missing]),
      removedCount: missing.length,
    );
  }
  final nextReject = <String>[];
  var removed = 0;
  for (final pkg in current.rejectList) {
    if (isEssentialBypassPackage(pkg)) {
      removed++;
    } else {
      nextReject.add(pkg);
    }
  }
  if (removed == 0) {
    return (props: current, removedCount: 0);
  }
  return (
    props: current.copyWith(
      enable: nextReject.isNotEmpty,
      rejectList: nextReject,
    ),
    removedCount: removed,
  );
}

enum SubscriptionAlertKind {
  expiredOrExhausted,
  deviceLimitExceeded,
  lowQuota,
  expiringSoon,
}

@immutable
class SubscriptionAlert {
  const SubscriptionAlert({
    required this.kind,
    this.remainingPercent,
    this.daysLeft,
    this.hoursLeft,
    this.onlineDevices,
    this.deviceLimit,
  });

  final SubscriptionAlertKind kind;
  final int? remainingPercent;
  final int? daysLeft;
  final int? hoursLeft;
  final int? onlineDevices;
  final int? deviceLimit;
}

SubscriptionAlert? evaluateSubscriptionAlert(
  SubscriptionInfo? info, {
  SubscriptionDeviceMeta? deviceMeta,
  int expiringSoonDays = 5,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  if (info != null && (info.total > 0 || info.expire > 0)) {
    final expireDate = info.expireDate;
    if (expireDate != null && !expireDate.isAfter(refNow)) {
      return const SubscriptionAlert(
        kind: SubscriptionAlertKind.expiredOrExhausted,
      );
    }
    final used = info.upload + info.download;
    if (info.total > 0 && used >= info.total) {
      return const SubscriptionAlert(
        kind: SubscriptionAlertKind.expiredOrExhausted,
      );
    }
  }
  if (deviceMeta != null && deviceMeta.isOverLimit) {
    return SubscriptionAlert(
      kind: SubscriptionAlertKind.deviceLimitExceeded,
      onlineDevices: deviceMeta.onlineDevices,
      deviceLimit: deviceMeta.deviceLimit,
    );
  }
  if (info == null || (info.total <= 0 && info.expire <= 0)) {
    return null;
  }
  final expireDate = info.expireDate;
  final used = info.upload + info.download;
  if (info.total > 0) {
    final usedRatio = used / info.total;
    if (usedRatio >= 0.90) {
      final remainingPercent = ((1.0 - usedRatio) * 100).round().clamp(1, 10);
      return SubscriptionAlert(
        kind: SubscriptionAlertKind.lowQuota,
        remainingPercent: remainingPercent,
      );
    }
  }
  if (expireDate != null && expiringSoonDays >= 1) {
    final diff = expireDate.difference(refNow);
    if (diff <= Duration(days: expiringSoonDays)) {
      final daysLeft = (diff.inHours / 24).ceil().clamp(1, expiringSoonDays);
      final hoursLeft = diff.inHours < 24 ? math.max(1, diff.inHours) : null;
      return SubscriptionAlert(
        kind: SubscriptionAlertKind.expiringSoon,
        daysLeft: daysLeft,
        hoursLeft: hoursLeft,
      );
    }
  }
  return null;
}

String _alertBucketKey(SubscriptionAlert alert) {
  return switch (alert.kind) {
    SubscriptionAlertKind.expiringSoon => 'expiringSoon:${alert.daysLeft ?? 0}',
    SubscriptionAlertKind.lowQuota => 'lowQuota:${alert.remainingPercent ?? 0}',
    SubscriptionAlertKind.deviceLimitExceeded => 'deviceLimitExceeded',
    SubscriptionAlertKind.expiredOrExhausted => 'expiredOrExhausted',
  };
}

int _alertPriority(SubscriptionAlertKind kind) {
  return switch (kind) {
    SubscriptionAlertKind.lowQuota => 1,
    SubscriptionAlertKind.expiringSoon => 2,
    SubscriptionAlertKind.deviceLimitExceeded => 3,
    SubscriptionAlertKind.expiredOrExhausted => 4,
  };
}

bool shouldDispatchSubscriptionAlert(
  String? encodedLedger,
  int profileId,
  SubscriptionAlert alert, {
  Duration cooldown = const Duration(hours: 12),
  DateTime? now,
}) {
  if (encodedLedger == null || encodedLedger.trim().isEmpty) {
    return true;
  }
  try {
    final decoded = json.decode(encodedLedger);
    if (decoded is! Map) return true;
    final raw = decoded[profileId.toString()];
    if (raw is! Map) return true;
    final prevKindName = raw['kind']?.toString();
    final prevBucket = raw['bucket']?.toString();
    final prevMs = (raw['at'] as num?)?.toInt();
    if (prevKindName == null || prevMs == null) return true;
    final prevKind = SubscriptionAlertKind.values
        .where((v) => v.name == prevKindName)
        .firstOrNull;
    if (prevKind == null ||
        _alertPriority(alert.kind) > _alertPriority(prevKind)) {
      return true;
    }
    if (alert.kind == SubscriptionAlertKind.expiringSoon &&
        (alert.daysLeft ?? 99) <= 1 &&
        prevBucket != _alertBucketKey(alert)) {
      return true;
    }
    final refNow = now ?? DateTime.now();
    final elapsed = refNow.millisecondsSinceEpoch - prevMs;
    if (elapsed >= cooldown.inMilliseconds) {
      return true;
    }
    return prevBucket != _alertBucketKey(alert) &&
        elapsed >= const Duration(hours: 6).inMilliseconds;
  } catch (_) {
    return true;
  }
}

String recordDispatchedSubscriptionAlert(
  String? encodedLedger,
  int profileId,
  SubscriptionAlert alert, {
  DateTime? now,
}) {
  final map = <String, Object?>{};
  if (encodedLedger != null && encodedLedger.trim().isNotEmpty) {
    try {
      final decoded = json.decode(encodedLedger);
      if (decoded is Map) {
        for (final entry in decoded.entries) {
          if (entry.key != null) {
            map[entry.key.toString()] = entry.value;
          }
        }
      }
    } catch (_) {}
  }
  final refNow = now ?? DateTime.now();
  map[profileId.toString()] = {
    'kind': alert.kind.name,
    'bucket': _alertBucketKey(alert),
    'at': refNow.millisecondsSinceEpoch,
  };
  return json.encode(map);
}

String _normalizeRawShareAuthority(String rawLine) {
  final schemeEnd = rawLine.indexOf('://');
  if (schemeEnd < 0) return rawLine;
  final rest = rawLine.substring(schemeEnd + 3);
  final atIdx = rest.indexOf('@');
  if (atIdx < 0) return rawLine;
  final qIdx = rest.indexOf(RegExp('[?#]'));
  if (qIdx >= 0 && atIdx >= qIdx) return rawLine;
  final userInfo = rest.substring(0, atIdx).replaceAll('/', '%2F');
  return '${rawLine.substring(0, schemeEnd + 3)}$userInfo${rest.substring(atIdx)}';
}

String _restoreBase64Plus(String val) =>
    val.contains(' ') && !val.contains('://') ? val.replaceAll(' ', '+') : val;

String _firstQueryParam(Map<String, String> query, List<String> keys) {
  for (final key in keys) {
    final lower = key.toLowerCase();
    for (final entry in query.entries) {
      if (entry.key.toLowerCase() == lower && entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
  }
  return '';
}

(String, String) splitWireGuardAddresses(String raw) {
  var ipv4 = '';
  var ipv6 = '';
  for (final part in raw.split(',')) {
    final addr = part.trim();
    if (addr.isEmpty) continue;
    if (addr.contains(':')) {
      if (ipv6.isEmpty) ipv6 = addr;
    } else if (ipv4.isEmpty) {
      ipv4 = addr;
    }
  }
  return (ipv4, ipv6);
}

List<int>? _parseWireGuardReserved(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return null;
  final stripped = cleaned.replaceAll('[', '').replaceAll(']', '');
  if (stripped.contains(',')) {
    final parts = stripped.split(',');
    if (parts.length != 3) return null;
    final out = <int>[];
    for (final part in parts) {
      final val = int.tryParse(part.trim());
      if (val == null || val < 0 || val > 255) return null;
      out.add(val);
    }
    return out;
  }
  final decoded = decodeCompatBase64(cleaned);
  return decoded != null && decoded.length == 3
      ? [decoded[0], decoded[1], decoded[2]]
      : null;
}

Uint8List? decodeCompatBase64(String raw) {
  final cleaned = raw
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('-', '+')
      .replaceAll('_', '/')
      .replaceAll(RegExp(r'=+$'), '');
  if (cleaned.isEmpty || cleaned.length % 4 == 1) return null;
  final padded = cleaned.padRight((cleaned.length + 3) ~/ 4 * 4, '=');
  try {
    return base64.decode(padded);
  } catch (_) {
    return null;
  }
}

(String, int)? splitCompatHostPort(String endpoint) {
  final trimmed = endpoint.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('[')) {
    final end = trimmed.indexOf(']:');
    if (end <= 1) return null;
    final port = int.tryParse(trimmed.substring(end + 2));
    if (port == null || port < 1 || port > 65535) return null;
    return (trimmed.substring(1, end), port);
  }
  final colon = trimmed.lastIndexOf(':');
  if (colon <= 0) return null;
  final port = int.tryParse(trimmed.substring(colon + 1));
  if (port == null || port < 1 || port > 65535) return null;
  return (trimmed.substring(0, colon), port);
}

List<Map<String, dynamic>> parseWireGuardShareLink(String rawLine) {
  final uri = Uri.tryParse(_normalizeRawShareAuthority(rawLine));
  if (uri == null || uri.host.isEmpty) return const [];
  final port = uri.hasPort ? uri.port : 51820;
  if (port < 1 || port > 65535) return const [];
  final query = uri.queryParameters;
  var privateKey = uri.userInfo.split(':').first.trim();
  if (privateKey.isNotEmpty) {
    privateKey = Uri.decodeComponent(privateKey);
  } else {
    privateKey = _firstQueryParam(query, const [
      'privatekey',
      'private-key',
      'secretkey',
    ]);
  }
  privateKey = _restoreBase64Plus(privateKey);
  final publicKey = _restoreBase64Plus(
    _firstQueryParam(query, const ['publickey', 'public-key', 'pk']),
  );
  if (privateKey.isEmpty || publicKey.isEmpty) return const [];
  final fragment = Uri.decodeComponent(uri.fragment).trim();
  final proxy = <String, dynamic>{
    'name': fragment.isNotEmpty ? fragment : 'wireguard-${uri.host}',
    'type': 'wireguard',
    'server': uri.host,
    'port': port,
    'private-key': privateKey,
    'public-key': publicKey,
    'udp': true,
    'remote-dns-resolve': true,
  };
  final psk = _restoreBase64Plus(
    _firstQueryParam(query, const ['presharedkey', 'pre-shared-key', 'psk']),
  );
  if (psk.isNotEmpty) proxy['pre-shared-key'] = psk;
  final (ipv4, ipv6) = splitWireGuardAddresses(
    _firstQueryParam(query, const ['address', 'ip']),
  );
  if (ipv4.isNotEmpty) proxy['ip'] = ipv4;
  if (ipv6.isNotEmpty) proxy['ipv6'] = ipv6;
  final mtu = int.tryParse(_firstQueryParam(query, const ['mtu']));
  if (mtu != null && mtu > 0) proxy['mtu'] = mtu;
  final reserved = _parseWireGuardReserved(
    _firstQueryParam(query, const ['reserved']),
  );
  if (reserved != null) proxy['reserved'] = reserved;
  return [proxy];
}

List<Map<String, dynamic>> parseSocks4ShareLink(String rawLine) {
  final uri = Uri.tryParse(rawLine);
  if (uri == null || uri.host.isEmpty) return const [];
  final port = uri.hasPort ? uri.port : 1080;
  if (port < 1 || port > 65535) return const [];
  final fragment = Uri.decodeComponent(uri.fragment).trim();
  final proxy = <String, dynamic>{
    'name': fragment.isNotEmpty ? fragment : 'socks-${uri.host}:$port',
    'type': 'socks5',
    'server': uri.host,
    'port': port,
    'udp': false,
  };
  if (uri.userInfo.isNotEmpty) {
    final parts = uri.userInfo.split(':');
    if (parts.first.isNotEmpty) {
      proxy['username'] = Uri.decodeComponent(parts.first);
    }
    if (parts.length > 1 && parts[1].isNotEmpty) {
      proxy['password'] = Uri.decodeComponent(parts.sublist(1).join(':'));
    }
  }
  return [proxy];
}

List<Map<String, dynamic>> parseWireGuardConf(String content) {
  var section = '';
  var privateKey = '';
  var ipv4 = '';
  var ipv6 = '';
  var rawReserved = '';
  var mtu = 0;
  final peers = <Map<String, String>>[];
  for (final raw in content.split('\n')) {
    var line = raw.trim();
    if (!line.startsWith('[')) {
      final comment = line.indexOf(RegExp('[#;]'));
      if (comment >= 0) line = line.substring(0, comment).trim();
    }
    if (line.isEmpty) continue;
    if (line.startsWith('[') && line.endsWith(']')) {
      section = line.substring(1, line.length - 1).trim().toLowerCase();
      if (section == 'peer') peers.add(<String, String>{});
      continue;
    }
    final eq = line.indexOf('=');
    if (eq <= 0) continue;
    final key = line.substring(0, eq).trim().toLowerCase();
    final val = line.substring(eq + 1).trim();
    if (section == 'interface') {
      if (key == 'privatekey') privateKey = val;
      if (key == 'address') (ipv4, ipv6) = splitWireGuardAddresses(val);
      if (key == 'mtu') mtu = int.tryParse(val) ?? mtu;
      if (key == 'reserved') rawReserved = val;
    } else if (section == 'peer' && peers.isNotEmpty) {
      peers.last[key] = val;
    }
  }
  if (privateKey.isEmpty || peers.isEmpty) return const [];
  final reserved = _parseWireGuardReserved(rawReserved);
  final proxies = <Map<String, dynamic>>[];
  for (var i = 0; i < peers.length; i++) {
    final peer = peers[i];
    final pub = peer['publickey'] ?? '';
    final endpoint = splitCompatHostPort(peer['endpoint'] ?? '');
    if (pub.isEmpty || endpoint == null) continue;
    final proxy = <String, dynamic>{
      'name': peers.length > 1 ? 'WireGuard-${i + 1}' : 'WireGuard',
      'type': 'wireguard',
      'server': endpoint.$1,
      'port': endpoint.$2,
      'private-key': privateKey,
      'public-key': pub,
      'udp': true,
      'remote-dns-resolve': true,
    };
    final psk = peer['presharedkey'] ?? '';
    if (psk.isNotEmpty) proxy['pre-shared-key'] = psk;
    if (ipv4.isNotEmpty) proxy['ip'] = ipv4;
    if (ipv6.isNotEmpty) proxy['ipv6'] = ipv6;
    if (mtu > 0) proxy['mtu'] = mtu;
    final keepalive = int.tryParse(peer['persistentkeepalive'] ?? '');
    if (keepalive != null && keepalive > 0) {
      proxy['persistent-keepalive'] = keepalive;
    }
    if (reserved != null) proxy['reserved'] = reserved;
    proxies.add(proxy);
  }
  return proxies;
}
