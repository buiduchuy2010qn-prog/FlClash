import 'package:fl_clash/common/android_4g_config_optimizer.dart';

const _upgradeableGroupTypes = <String>{'url-test', 'fallback'};

const _dummyServerHosts = <String>{
  '127.0.0.1',
  '0.0.0.0',
  'localhost',
  '::1',
  '::',
};

class SmartGroupUpgradeResult {
  const SmartGroupUpgradeResult({
    required this.config,
    required this.upgradedCount,
    required this.strippedDummyCount,
  });

  factory SmartGroupUpgradeResult.unchanged(Map<String, dynamic> config) =>
      SmartGroupUpgradeResult(
        config: config,
        upgradedCount: 0,
        strippedDummyCount: 0,
      );

  final Map<String, dynamic> config;
  final int upgradedCount;
  final int strippedDummyCount;

  bool get changed => upgradedCount > 0 || strippedDummyCount > 0;
}

bool _isDummyProxyEntry(Map<Object?, Object?> item) {
  final name = item['name']?.toString() ?? '';
  if (isDummyInfoProxyName(name)) return true;
  final server = (item['server']?.toString() ?? '').trim().toLowerCase();
  if (_dummyServerHosts.contains(server) ||
      server.endsWith('.invalid') ||
      server.endsWith('.local')) {
    return true;
  }
  return false;
}

Set<String> _collectDummyProxyNames(Map<String, dynamic> config) {
  final names = <String>{};
  final rawProxies = config['proxies'];
  if (rawProxies is! List) return names;
  for (final item in rawProxies) {
    if (item is Map && _isDummyProxyEntry(item)) {
      final name = item['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) names.add(name);
    }
  }
  return names;
}

/// Upgrades `url-test` and `fallback` proxy groups to Concord's native `smart`
/// group (with staggered parallel racing and per-site health memory), while
/// stripping dummy subscription info banner nodes from upgraded groups.
///
/// Strictly disabled when [singleDeviceGuard] is enabled to preserve strict
/// single-node session isolation.
SmartGroupUpgradeResult upgradeProxyGroupsToSmart(
  Map<String, dynamic> rawConfig, {
  required bool enabled,
  required bool singleDeviceGuard,
}) {
  if (!enabled || singleDeviceGuard) {
    return SmartGroupUpgradeResult.unchanged(rawConfig);
  }
  final rawGroups = rawConfig['proxy-groups'];
  if (rawGroups is! List || rawGroups.isEmpty) {
    return SmartGroupUpgradeResult.unchanged(rawConfig);
  }
  final dummyNames = _collectDummyProxyNames(rawConfig);
  var upgraded = 0;
  var strippedDummy = 0;
  final nextGroups = <Object?>[];

  for (final entry in rawGroups) {
    if (entry is! Map) {
      nextGroups.add(entry);
      continue;
    }
    final type = (entry['type']?.toString() ?? '').trim().toLowerCase();
    if (!_upgradeableGroupTypes.contains(type)) {
      nextGroups.add(entry);
      continue;
    }
    final group = <String, Object?>{
      for (final kv in entry.entries) kv.key.toString(): kv.value,
    };
    final rawMembers = group['proxies'];
    final rawUse = group['use'];
    final hasProviders = rawUse is List && rawUse.isNotEmpty;
    var realMemberCount = 0;
    var removedHere = 0;

    if (rawMembers is List && rawMembers.isNotEmpty) {
      final filtered = <Object?>[];
      for (final member in rawMembers) {
        final name = member.toString().trim();
        if (dummyNames.contains(name) || isDummyInfoProxyName(name)) {
          removedHere++;
          continue;
        }
        filtered.add(member);
      }
      if (filtered.isEmpty && !hasProviders) {
        nextGroups.add(entry);
        continue;
      }
      realMemberCount = filtered.length;
      if (removedHere > 0) {
        if (filtered.isEmpty) {
          group.remove('proxies');
        } else {
          group['proxies'] = filtered;
        }
      }
    }

    if (realMemberCount < 2 && !hasProviders) {
      nextGroups.add(entry);
      continue;
    }

    strippedDummy += removedHere;
    group['type'] = 'smart';
    upgraded++;
    nextGroups.add(group);
  }

  if (upgraded == 0 && strippedDummy == 0) {
    return SmartGroupUpgradeResult.unchanged(rawConfig);
  }
  final nextConfig = Map<String, dynamic>.from(rawConfig)
    ..['proxy-groups'] = nextGroups;
  return SmartGroupUpgradeResult(
    config: nextConfig,
    upgradedCount: upgraded,
    strippedDummyCount: strippedDummy,
  );
}
