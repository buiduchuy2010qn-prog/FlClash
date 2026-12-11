import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/action.dart' show CarrierPlanProbeResult;
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:fl_clash/providers/trusted_profile_security.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

export 'package:fl_clash/providers/daily_traffic.dart'
    show currentQuotaForecastProvider;
export 'package:fl_clash/providers/portal_sync.dart'
    show
        PortalAccountsNotifier,
        SubscriptionInsightsNotifier,
        portalAccountsProvider,
        subscriptionInsightsProvider;

final effectiveProfileDeviceMetaProvider =
    Provider.family<SubscriptionDeviceMeta?, int>((ref, profileId) {
      final stored = ref.watch(
        subscriptionInsightsProvider.select((s) => s[profileId]),
      );
      if (stored != null && stored.hasCounts) {
        return stored;
      }
      final currentId = ref.watch(currentProfileIdProvider);
      if (currentId != profileId) {
        return stored;
      }
      final groups = ref.watch(groupsProvider);
      if (groups.isEmpty) {
        return stored;
      }
      final names = <String>[
        for (final group in groups)
          for (final proxy in group.all) proxy.name,
      ];
      final fromLive = parseDeviceMetaFromNodeNames(
        names,
        source: DeviceMetaSource.liveGroup,
      );
      if (fromLive == null) {
        return stored;
      }
      return fromLive.withPortalUrl(stored?.portalUrl);
    });

class LastCarrierProbeNotifier extends Notifier<CarrierPlanProbeResult?> {
  @override
  CarrierPlanProbeResult? build() => null;

  CarrierPlanProbeResult? get value => state;

  set value(CarrierPlanProbeResult? next) => state = next;

  void setResult(CarrierPlanProbeResult? next) => state = next;

  void clear() => state = null;
}

final lastCarrierProbeProvider =
    NotifierProvider<LastCarrierProbeNotifier, CarrierPlanProbeResult?>(
      LastCarrierProbeNotifier.new,
    );

// ---- Shared SmartFailover / ProxiesAction / SmartProxy pure helpers ----

const failoverBuiltinOutbounds = {
  'DIRECT',
  'REJECT',
  'REJECT-DROP',
  'PASS',
  'COMPATIBLE',
};
const failoverSlowDelayMs = 1200;
const failoverFastEnoughMs = 650;
const failoverDegradedImproveMs = 300;
const failoverFastCandidateMs = 350;
const failoverQuarantineTtl = Duration(minutes: 3);
const failoverQuarantinePenaltyMs = 1500;
const failoverPrimaryFallbackUrl = 'https://cp.cloudflare.com/generate_204';
const failoverSecondaryFallbackUrl = 'https://www.gstatic.com/generate_204';

const _stalledZeroDownAge = Duration(seconds: 8);
const _stalledZeroDownMinUpload = 256;
const _stalledThrottledAge = Duration(seconds: 12);
const _stalledThrottledMinUpload = 1024;
const _stalledMaxTotalDownload = 2048;
const _stalledUploadMaxBytes = 64 * 1024;
const _stalledHealthyDownBytes = 8 * 1024;

const _pushPorts = {2197, 5222, 5223, 5228, 5229, 5230};
const _pushExactHosts = {
  'mtalk.google.com',
  'mtalk4.google.com',
  'mtalk-staging.google.com',
  'mtalk-dev.google.com',
  'fcm.googleapis.com',
  'push.apple.com',
  'courier-push-apple.com.akadns.net',
  'push.samsungosp.com',
  'spp.samsung.com',
  'edge-mqtt.facebook.com',
  'mqtt.c10r.facebook.com',
  'push.zaloapp.com',
  'onesignal.com',
};
const _pushHostSuffixes = [
  '.mtalk.google.com',
  '-mtalk.google.com',
  '.push.apple.com',
  '.push-apple.com.akadns.net',
  '.push.samsungosp.com',
  '.spp.samsung.com',
  '.mqtt-mini.facebook.com',
  '.mqtt.facebook.com',
  '.push.zaloapp.com',
  '.onesignal.com',
];

const _carrierPlanTagRules = <({String tag, List<String> keywords})>[
  (tag: 'tiktok', keywords: ['tiktok', 'bytedance', 'byteoversea']),
  (
    tag: 'lienquan',
    keywords: [
      'lien quan',
      'lienquan',
      'liên quân',
      '-lq-',
      '_lq_',
      ' lq ',
      'kgvn',
      'garena',
      'garenanow',
    ],
  ),
  (tag: 'youtube', keywords: ['youtube', 'youtu.be', 'googlevideo']),
  (tag: 'facebook', keywords: ['facebook', 'fb.com', 'fbcdn', 'instagram']),
  (tag: 'zalo', keywords: ['zalo', 'zadn']),
  (tag: 'tv360', keywords: ['tv360']),
  (tag: 'mytv', keywords: ['mytv']),
  (tag: 'vieon', keywords: ['vieon', 'cliptv']),
  (tag: 'fptplay', keywords: ['fptplay', 'fpt play']),
  (tag: 'spotify', keywords: ['spotify', 'scdn.co']),
  (tag: 'netflix', keywords: ['netflix', 'fast.com', 'nflx']),
  (
    tag: 'zero_dong',
    keywords: [
      '0đ',
      '0d',
      'nền',
      'nen ',
      'klvtlt',
      'kll',
      'khong luu luong',
      'viettel',
      'vtl',
      'vina',
      'vnpt',
      'vnp',
      'mobi',
      'mbf',
      'wintel',
      'reddi',
      'itel',
      'itelecom',
      'saymee',
      'mylocal',
      'vnsky',
      'vietnamobile',
      'gmobile',
      'bug host',
    ],
  ),
];

String classifyCarrierPlanTag(String name) {
  final lower = name.trim().toLowerCase();
  if (lower.isEmpty) return '';
  for (final rule in _carrierPlanTagRules) {
    if (rule.keywords.any(lower.contains)) return rule.tag;
  }
  return '';
}

List<List<String>> orderFailoverCandidatesByAffinity(
  List<String> candidates,
  String currentPick,
) {
  final currentTag = classifyCarrierPlanTag(currentPick);
  if (currentTag.isEmpty) return [candidates];
  final samePlan = <String>[];
  final otherZeroRated = <String>[];
  final standard = <String>[];
  for (final name in candidates) {
    final tag = classifyCarrierPlanTag(name);
    if (tag == currentTag) {
      samePlan.add(name);
    } else if (tag.isNotEmpty) {
      otherZeroRated.add(name);
    } else {
      standard.add(name);
    }
  }
  return [samePlan, otherZeroRated, standard];
}

String normalizeFailoverProbeUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return failoverSecondaryFallbackUrl;
  if (trimmed.startsWith('http://')) {
    return 'https://${trimmed.substring(7)}';
  }
  return trimmed;
}

String fallbackFailoverProbeUrl(String primaryUrl) {
  final lower = primaryUrl.trim().toLowerCase();
  if (lower.contains('cloudflare.com')) {
    return failoverSecondaryFallbackUrl;
  }
  return failoverPrimaryFallbackUrl;
}

bool shouldSwitchForDegradedPing(
  int confirmedDelay,
  int bestRawDelay, {
  required bool stalledSuspected,
}) {
  if (stalledSuspected || confirmedDelay <= 0) return true;
  if (confirmedDelay < failoverSlowDelayMs) return false;
  return bestRawDelay > 0 &&
      bestRawDelay < failoverFastEnoughMs &&
      bestRawDelay + failoverDegradedImproveMs <= confirmedDelay;
}

bool isPushNotificationMetadata(Metadata meta) {
  final port = int.tryParse(meta.destinationPort.trim());
  if (port != null && _pushPorts.contains(port)) return true;
  final host = meta.host.trim().toLowerCase().replaceAll(RegExp(r'\.+$'), '');
  if (host.isEmpty) return false;
  if (_pushExactHosts.contains(host)) return true;
  return _pushHostSuffixes.any(host.endsWith);
}

bool detectStalledProxyInConnections(
  Iterable<TrackerInfo> connections, {
  required String activeLeaf,
  DateTime? now,
}) {
  if (activeLeaf.isEmpty || failoverBuiltinOutbounds.contains(activeLeaf)) {
    return false;
  }
  final refNow = now ?? DateTime.now();
  var zeroDown = 0;
  var throttled = 0;
  var healthyDown = 0;
  var totalDown = 0;
  for (final conn in connections) {
    if (!conn.isActive || conn.chains.isEmpty) continue;
    if (isPushNotificationMetadata(conn.metadata)) continue;
    final leaf = conn.chains.first.trim();
    if (leaf != activeLeaf) continue;
    final age = refNow.difference(conn.start);
    final up = conn.upload;
    final down = conn.download;
    if (down >= _stalledHealthyDownBytes) healthyDown++;
    if (up < _stalledUploadMaxBytes) {
      if (age >= _stalledZeroDownAge &&
          up >= _stalledZeroDownMinUpload &&
          down == 0) {
        zeroDown++;
      }
      if (age >= _stalledThrottledAge && up >= _stalledThrottledMinUpload) {
        throttled++;
        totalDown += down;
      }
    }
  }
  if (healthyDown > 0) return false;
  return zeroDown >= 2 ||
      (throttled >= 3 && totalDown < _stalledMaxTotalDownload);
}

Group? resolvePrimarySelectorGroup({
  required List<Group> visible,
  required List<Group> allGroups,
  required Map<String, String> selectedMap,
  bool preferGlobal = false,
  bool allowNonSelectorFallback = false,
}) {
  if (allGroups.isEmpty) return null;
  Group? seed;
  if (preferGlobal) {
    final global = allGroups.getGroup(GroupName.GLOBAL.name);
    if (global != null && global.type == GroupType.Selector) {
      seed = global;
    }
  }
  seed ??=
      visible.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
      (allowNonSelectorFallback ? visible.firstOrNull : null) ??
      allGroups.firstWhereOrNull((g) => g.type == GroupType.Selector);
  if (seed == null) return null;
  var current = allGroups.getGroup(seed.name) ?? seed;
  final visited = <String>{current.name};
  for (var i = 0; i < 8; i++) {
    final pick = current.getCurrentSelectedName(
      selectedMap[current.name] ?? '',
    );
    if (pick.isEmpty || visited.contains(pick)) break;
    final next = allGroups.getGroup(pick);
    if (next == null || next.type != GroupType.Selector) break;
    visited.add(pick);
    current = next;
  }
  return current;
}

List<Proxy> filterFastestProxyCandidates(Group group, List<Group> allGroups) {
  final groupNames = {for (final g in allGroups) g.name};
  final nonBuiltin = [
    for (final proxy in group.all)
      if (!failoverBuiltinOutbounds.contains(proxy.name.toUpperCase())) proxy,
  ];
  final leafOnly = [
    for (final proxy in nonBuiltin)
      if (!groupNames.contains(proxy.name)) proxy,
  ];
  final nonBanner = [
    for (final proxy in leafOnly)
      if (!isDummyInfoProxyName(proxy.name)) proxy,
  ];
  if (nonBanner.isNotEmpty) return nonBanner;
  if (leafOnly.isNotEmpty) return leafOnly;
  return nonBuiltin.isNotEmpty ? nonBuiltin : group.all;
}

bool shouldAcceptAutoSwitchDelay({
  required int currentDelay,
  required int candidateDelay,
  required bool manualHeal,
}) {
  if (candidateDelay <= 0) return false;
  if (manualHeal) {
    return currentDelay <= 0 || candidateDelay + 150 <= currentDelay;
  }
  if (currentDelay >= failoverSlowDelayMs) {
    return candidateDelay < failoverFastEnoughMs &&
        candidateDelay + failoverDegradedImproveMs <= currentDelay;
  }
  return currentDelay <= 0 || candidateDelay + 100 < currentDelay;
}

({List<Proxy> clean, List<Proxy> quarantined, List<Proxy> self})
partitionFastestCandidates({
  required List<Proxy> candidates,
  required String currentLookupName,
  required bool Function(String name) isQuarantined,
}) {
  final clean = <Proxy>[];
  final quarantined = <Proxy>[];
  final self = <Proxy>[];
  for (final c in candidates) {
    if (c.name == currentLookupName) {
      self.add(c);
    } else if (isQuarantined(c.name)) {
      quarantined.add(c);
    } else {
      clean.add(c);
    }
  }
  return (clean: clean, quarantined: quarantined, self: self);
}

Future<List<Proxy>> probeFastestPools({
  required List<Proxy> clean,
  required List<Proxy> quarantined,
  required List<Proxy> self,
  required int batchSize,
  required bool Function() isMounted,
  required Future<void> Function(List<Proxy> batch) delayTest,
  required int Function(String proxyName) delayOf,
}) async {
  final probed = <Proxy>[];
  Future<bool> runPool(List<Proxy> pool) async {
    var alive = false;
    for (var i = 0; i < pool.length; i += batchSize) {
      final batch = pool.sublist(i, (i + batchSize).clamp(0, pool.length));
      await delayTest(batch);
      if (!isMounted()) return alive;
      probed.addAll(batch);
      var hitFast = false;
      for (final c in batch) {
        final d = delayOf(c.name);
        if (d > 0) {
          alive = true;
          if (d < failoverFastCandidateMs) hitFast = true;
        }
      }
      if (hitFast) break;
    }
    return alive;
  }

  if (!await runPool(clean) &&
      !await runPool(quarantined) &&
      clean.isEmpty &&
      quarantined.isEmpty) {
    await runPool(self);
  }
  return probed;
}

({Proxy proxy, int delay})? pickBestProbedProxy({
  required List<Proxy> probed,
  required int Function(String proxyName) delayOf,
  required bool automatic,
  required bool Function(String proxyName) isQuarantined,
}) {
  Proxy? best;
  var bestScore = 1 << 30;
  var bestDelay = 1 << 30;
  for (final c in probed) {
    final d = delayOf(c.name);
    if (d <= 0) continue;
    final score =
        d +
        (automatic && isQuarantined(c.name) ? failoverQuarantinePenaltyMs : 0);
    if (score < bestScore || (score == bestScore && d < bestDelay)) {
      bestScore = score;
      bestDelay = d;
      best = c;
    }
  }
  return best == null ? null : (proxy: best, delay: bestDelay);
}

Proxy? resolveActiveLeafProxy({
  required Group primary,
  required List<Group> groups,
  required Map<String, String> selectedMap,
}) {
  final activeName = primary.getCurrentSelectedName(
    selectedMap[primary.name] ?? '',
  );
  final real = computeRealSelectedProxyState(
    activeName,
    groups: groups,
    selectedMap: selectedMap,
  );
  final targetName = real.proxyName.isNotEmpty ? real.proxyName : activeName;
  final leaf =
      primary.all.firstWhereOrNull((p) => p.name == targetName) ??
      groups.expand((g) => g.all).firstWhereOrNull((p) => p.name == targetName);
  if (leaf == null ||
      failoverBuiltinOutbounds.contains(leaf.name.toUpperCase())) {
    return null;
  }
  return leaf;
}

String resolveCurrentLeafName({
  required Group group,
  required List<Group> groups,
  required Map<String, String> selectedMap,
}) {
  final currentName = group.getCurrentSelectedName(
    selectedMap[group.name] ?? '',
  );
  final real = computeRealSelectedProxyState(
    currentName,
    groups: groups,
    selectedMap: selectedMap,
  );
  return real.proxyName.isNotEmpty ? real.proxyName : currentName;
}

Future<List<Proxy>> probeFastestProxyCandidates({
  required Group group,
  required List<Group> allGroups,
  required Map<String, String> selectedMap,
  required List<Proxy> candidates,
  required bool automatic,
  required bool manualHeal,
  required bool autoFailoverEnabled,
  required bool Function() isMounted,
  required bool Function(String proxyName) isQuarantined,
  required Future<void> Function(List<Proxy> batch) delayTest,
  required int Function(String proxyName) delayOf,
}) async {
  if (!automatic && !manualHeal) {
    await delayTest(candidates);
    return candidates;
  }
  final lookup = resolveCurrentLeafName(
    group: group,
    groups: allGroups,
    selectedMap: selectedMap,
  );
  final parts = partitionFastestCandidates(
    candidates: candidates,
    currentLookupName: lookup,
    isQuarantined: isQuarantined,
  );
  return probeFastestPools(
    clean: parts.clean,
    quarantined: parts.quarantined,
    self: parts.self,
    batchSize: (manualHeal || autoFailoverEnabled) ? 4 : 1,
    isMounted: isMounted,
    delayTest: delayTest,
    delayOf: delayOf,
  );
}

const _subAlertCooldown = Duration(hours: 12);

Future<void> dispatchSubscriptionHealthAlert(Ref ref, Profile profile) async {
  final alertsEnabled = await ref
      .read(expiryAlertsEnabledProvider.notifier)
      .ensureHydrated();
  if (!ref.mounted) return;
  final deviceMeta = ref.read(subscriptionInsightsProvider)[profile.id];
  final alert = evaluateSubscriptionAlert(
    profile.subscriptionInfo,
    deviceMeta: deviceMeta,
  );
  if (alert == null) return;
  final storedLedger = await preferences.getLastSubAlertLedger();
  if (!shouldDispatchSubscriptionAlert(
    storedLedger,
    profile.id,
    alert,
    cooldown: _subAlertCooldown,
  )) {
    return;
  }
  await preferences.setLastSubAlertLedger(
    recordDispatchedSubscriptionAlert(storedLedger, profile.id, alert),
  );
  if (!ref.mounted) return;
  final l = currentAppLocalizations;
  final message = switch (alert.kind) {
    SubscriptionAlertKind.expiredOrExhausted => l.subExpiredOrExhaustedWarning,
    SubscriptionAlertKind.deviceLimitExceeded =>
      l.subDeviceLimitExceededWarning(
        alert.onlineDevices ?? 0,
        alert.deviceLimit ?? 0,
      ),
    SubscriptionAlertKind.lowQuota => l.subQuotaLowWarning(
      alert.remainingPercent ?? 0,
    ),
    SubscriptionAlertKind.expiringSoon =>
      alert.hoursLeft != null
          ? l.subExpiringHoursWarning(alert.hoursLeft!)
          : l.subExpiringSoonWarning(alert.daysLeft ?? 0),
  };
  dialogs.showBanner(message, level: BannerLevel.warning);
  if (!alertsEnabled) return;
  final title = l.subAlertNotificationTitle(profile.realLabel);
  final plugin = ref.read(mobileAppPluginProvider);
  if (plugin != null) {
    unawaited(
      plugin.showAlertNotification(
        id: 2000 + (profile.id.abs() % 500),
        title: title,
        body: message,
      ),
    );
  }
  if (system.isWindows) {
    unawaited(
      ref.read(windowsAlertNotificationProvider)(title: title, body: message),
    );
  }
}
