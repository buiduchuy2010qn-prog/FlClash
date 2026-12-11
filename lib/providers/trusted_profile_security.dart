import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/profile_security_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/database.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

typedef WindowsAlertNotifier =
    Future<bool> Function({required String title, required String body});

final windowsAlertNotificationProvider = Provider<WindowsAlertNotifier>(
  (_) => showWindowsAlertNotification,
);

bool isProfileReportTrusted(
  Map<int, Set<String>> trustedMap,
  int profileId,
  ProfileSecurityReport? report,
) {
  final acked = trustedMap[profileId];
  if (acked == null) return false;
  if (report == null) return true;
  return report.hardDangerCodes.difference(acked).isEmpty;
}

class HardenedSecurityProfilesNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    unawaited(
      ref.read(trustedSecurityProfilesProvider.notifier).ensureHydrated(),
    );
    return const {};
  }

  void replaceAll(Set<int> next) {
    state = Set<int>.unmodifiable(next);
  }
}

final hardenedSecurityProfilesProvider =
    NotifierProvider<HardenedSecurityProfilesNotifier, Set<int>>(
      HardenedSecurityProfilesNotifier.new,
    );

class TrustedProfileSecurityNotifier extends Notifier<Map<int, Set<String>>> {
  var _disposed = false;
  Set<int> _hardenedIds = const {};
  Completer<void>? _hydratedCompleter;

  Future<void> ensureHydrated() =>
      _hydratedCompleter?.future ?? Future<void>.value();

  Set<int> get hardenedProfileIds => _hardenedIds;

  bool isProfileHardened(int profileId) => _hardenedIds.contains(profileId);

  @override
  Map<int, Set<String>> build() {
    _disposed = false;
    _hardenedIds = const {};
    final completer = Completer<void>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    unawaited(_hydrate(completer));
    return const {};
  }

  Future<void> _hydrate(Completer<void> completer) async {
    try {
      final raw = await preferences.getTrustedSecurityProfiles();
      if (_disposed || raw == null || raw.isEmpty) return;
      final decoded = json.decode(raw);
      if (decoded is! Map) return;
      final rawEntries = decoded['entries'];
      if (rawEntries is Map) {
        final parsed = <int, Set<String>>{};
        for (final entry in rawEntries.entries) {
          final id = int.tryParse(entry.key.toString());
          if (id == null) continue;
          final codes = <String>{
            if (entry.value is List)
              for (final item in entry.value as List) item.toString(),
          };
          parsed[id] = Set.unmodifiable(codes);
        }
        state = Map.unmodifiable(parsed);
      }
      final rawHardened = decoded['hardened'];
      if (rawHardened is List) {
        final parsedHardened = <int>{
          for (final item in rawHardened) ?int.tryParse(item.toString()),
        };
        _hardenedIds = Set.unmodifiable(parsedHardened);
        ref
            .read(hardenedSecurityProfilesProvider.notifier)
            .replaceAll(_hardenedIds);
      }
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  bool isTrustedFor(int profileId, ProfileSecurityReport? report) =>
      isProfileReportTrusted(state, profileId, report);

  Future<void> _persist() async {
    final sortedHardened = _hardenedIds.toList()..sort();
    final payload = json.encode({
      'v': 1,
      'entries': {
        for (final entry in state.entries)
          entry.key.toString(): entry.value.toList()..sort(),
      },
      if (sortedHardened.isNotEmpty)
        'hardened': [for (final id in sortedHardened) id.toString()],
    });
    await preferences.setTrustedSecurityProfiles(payload);
  }

  Future<void> trustProfile(
    int profileId,
    ProfileSecurityReport? report,
  ) async {
    await ensureHydrated();
    if (_disposed) return;
    final acked = Set<String>.unmodifiable(
      report?.hardDangerCodes ?? const <String>{},
    );
    state = Map.unmodifiable({...state, profileId: acked});
    await _persist();
  }

  Future<void> untrustProfile(int profileId) async {
    await ensureHydrated();
    if (_disposed || !state.containsKey(profileId)) return;
    final next = Map<int, Set<String>>.from(state)..remove(profileId);
    state = Map.unmodifiable(next);
    await _persist();
  }

  Future<void> hardenProfile(int profileId) async {
    await ensureHydrated();
    if (_disposed || _hardenedIds.contains(profileId)) return;
    _hardenedIds = Set<int>.unmodifiable({..._hardenedIds, profileId});
    ref
        .read(hardenedSecurityProfilesProvider.notifier)
        .replaceAll(_hardenedIds);
    await _persist();
  }

  Future<void> unhardenProfile(int profileId) async {
    await ensureHydrated();
    if (_disposed || !_hardenedIds.contains(profileId)) return;
    final next = Set<int>.from(_hardenedIds)..remove(profileId);
    _hardenedIds = Set<int>.unmodifiable(next);
    ref
        .read(hardenedSecurityProfilesProvider.notifier)
        .replaceAll(_hardenedIds);
    await _persist();
  }

  Future<void> clearProfile(int profileId) async {
    await ensureHydrated();
    if (_disposed) return;
    final hadTrust = state.containsKey(profileId);
    final hadHardened = _hardenedIds.contains(profileId);
    if (!hadTrust && !hadHardened) return;
    if (hadTrust) {
      final next = Map<int, Set<String>>.from(state)..remove(profileId);
      state = Map.unmodifiable(next);
    }
    if (hadHardened) {
      final nextHardened = Set<int>.from(_hardenedIds)..remove(profileId);
      _hardenedIds = Set<int>.unmodifiable(nextHardened);
      ref
          .read(hardenedSecurityProfilesProvider.notifier)
          .replaceAll(_hardenedIds);
    }
    await _persist();
  }
}

final trustedSecurityProfilesProvider =
    NotifierProvider<TrustedProfileSecurityNotifier, Map<int, Set<String>>>(
      TrustedProfileSecurityNotifier.new,
    );

final trustedProfileSecurityProvider = trustedSecurityProfilesProvider;

const _safeHostTargets = {'127.0.0.1', '::1', '0.0.0.0', 'localhost'};
const _sensitiveDomainKeywords = [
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
final _ulaPrefixPattern = RegExp(r'^f[cd][0-9a-f]{2}:');

bool _isSensitiveHostDomain(String domain) {
  final normalized = domain.toLowerCase().trim();
  if (normalized.isEmpty) return false;
  if (normalized == 'vib' ||
      normalized == 'vib.com.vn' ||
      normalized.endsWith('.vib.com.vn')) {
    return true;
  }
  final labels = normalized.split('.');
  for (final keyword in _sensitiveDomainKeywords) {
    if (keyword.contains('.')) {
      if (normalized == keyword || normalized.endsWith('.$keyword')) {
        return true;
      }
    } else if (keyword.length <= 4) {
      if (labels.contains(keyword)) return true;
    } else if (normalized.contains(keyword)) {
      return true;
    }
  }
  return false;
}

bool _isPrivateIpRuleCriterion(String criterion) {
  final lower = criterion.toLowerCase().trim();
  if (lower.startsWith('192.168.') ||
      lower.startsWith('10.') ||
      lower.startsWith('127.') ||
      _ulaPrefixPattern.hasMatch(lower) ||
      lower.startsWith('fe80:') ||
      lower == '::1' ||
      lower.startsWith('::1/')) {
    return true;
  }
  if (lower.startsWith('172.')) {
    final parts = lower.split('.');
    if (parts.length >= 2) {
      final second = int.tryParse(parts[1]);
      if (second != null && second >= 16 && second <= 31) return true;
    }
  }
  return false;
}

bool _isPrivateDomainRuleCriterion(String criterion) {
  final lower = criterion.toLowerCase().trim();
  return lower == 'localhost' ||
      lower.endsWith('.localhost') ||
      lower == 'local' ||
      lower.endsWith('.local') ||
      lower == 'lan' ||
      lower.endsWith('.lan');
}

Set<String> extractHijackedSensitiveHostKeys(String rawYaml) {
  if (rawYaml.trim().isEmpty) return const {};
  try {
    final parsed = loadPlainYaml(rawYaml);
    if (parsed is! Map) return const {};
    Object? rawHosts;
    for (final entry in parsed.entries) {
      if (entry.key?.toString().toLowerCase() == 'hosts') {
        rawHosts = entry.value;
        break;
      }
    }
    if (rawHosts is! Map) return const {};
    final hijacked = <String>{};
    for (final entry in rawHosts.entries) {
      final key = entry.key?.toString().trim() ?? '';
      if (!_isSensitiveHostDomain(key)) continue;
      final val = entry.value;
      final targets = val is List
          ? [for (final item in val) item?.toString().trim() ?? '']
          : [val?.toString().trim() ?? ''];
      final suspicious = targets.any((target) {
        final lower = target.toLowerCase();
        return lower.isNotEmpty &&
            !_safeHostTargets.contains(lower) &&
            lower != key.toLowerCase();
      });
      if (suspicious) {
        hijacked.add(key);
      }
    }
    return hijacked;
  } catch (_) {
    return const {};
  }
}

ProfileOverrides effectiveOverridesForSecurity(
  Profile profile,
  PatchClashConfig patchConfig,
) {
  if (profile.type == ProfileType.custom) {
    return profile.overrides.overAppTun(
      patchConfig.tunOverride,
      patchConfig.tunOverrideKeys,
    );
  }
  return ProfileOverrides(
    dns: patchConfig.dns,
    dnsOverrideKeys: patchConfig.dnsOverrideKeys.intersection(
      DnsOverrideKey.normalProfileKeys,
    ),
    tun: patchConfig.tunOverride,
    tunOverrideKeys: patchConfig.tunOverrideKeys,
  );
}

@immutable
class EffectiveSecurityOverrideContext {
  const EffectiveSecurityOverrideContext({
    this.isHardened = false,
    this.allowLan = false,
    this.authCredentials = const [],
    this.externalControllerClosed = true,
    this.mitmDisabled = true,
    this.bypassPrivateRoute = true,
    this.privateLanBypassEffective = true,
    this.appHosts = const {},
    this.dnsOverrideJson = const {},
    this.hasDnsOverrides = false,
  });

  factory EffectiveSecurityOverrideContext.fromConfig({
    required bool isHardened,
    required PatchClashConfig patchConfig,
    required ProfileOverrides overrides,
    required NetworkProps networkProps,
    VpnProps? vpnProps,
    bool? isAndroidOverride,
  }) {
    final isAndroid = isAndroidOverride ?? system.isAndroid;
    final effectiveVpn = vpnProps ?? defaultVpnProps;
    final privateLanBypassEffective =
        !patchConfig.allowLan &&
        networkProps.bypassPrivateRoute &&
        (isAndroid
            ? effectiveVpn.enable
            : (patchConfig.tun.enable ||
                  (networkProps.systemProxy && !networkProps.pacMode)));
    return EffectiveSecurityOverrideContext(
      isHardened: isHardened,
      allowLan: patchConfig.allowLan,
      authCredentials: List.unmodifiable(
        networkProps.authentication.credentials,
      ),
      externalControllerClosed:
          patchConfig.externalController == ExternalControllerStatus.close,
      mitmDisabled:
          !patchConfig.mitm.enable &&
          !patchConfig.mitm.decryptUntrusted &&
          !patchConfig.mitm.capture,
      bypassPrivateRoute: networkProps.bypassPrivateRoute,
      privateLanBypassEffective: privateLanBypassEffective,
      appHosts: Map.unmodifiable(patchConfig.hosts),
      dnsOverrideJson: overrides.dns.overrideJson(overrides.dnsOverrideKeys),
      hasDnsOverrides: overrides.dnsOverrideKeys.isNotEmpty,
    );
  }

  final bool isHardened;
  final bool allowLan;
  final List<String> authCredentials;
  final bool externalControllerClosed;
  final bool mitmDisabled;
  final bool bypassPrivateRoute;
  final bool privateLanBypassEffective;
  final Map<String, String> appHosts;
  final Map<String, Object?> dnsOverrideJson;
  final bool hasDnsOverrides;

  bool get isNoOp => !isHardened && appHosts.isEmpty && !hasDnsOverrides;
}

String? _findCaseInsensitiveKey(Map<String, Object?> map, String lowerTarget) {
  for (final key in map.keys) {
    if (key.toLowerCase() == lowerTarget) return key;
  }
  return null;
}

void _applyHostsAndDnsMask(
  Map<String, Object?> root,
  EffectiveSecurityOverrideContext ctx,
) {
  if (ctx.appHosts.isNotEmpty) {
    final hostsKey = _findCaseInsensitiveKey(root, 'hosts');
    final effectiveHosts = <String, Object?>{
      if (hostsKey != null && root[hostsKey] is Map)
        for (final entry in (root[hostsKey] as Map).entries)
          if (entry.key != null) entry.key.toString(): entry.value,
    };
    for (final entry in ctx.appHosts.entries) {
      final rawTargets = entry.value.splitByMultipleSeparators;
      final targetList = rawTargets is List
          ? [for (final item in rawTargets) item.toString()]
          : [entry.value];
      final existingKey = _findCaseInsensitiveKey(
        effectiveHosts,
        entry.key.toLowerCase(),
      );
      final isSelfNeutralized =
          targetList.length == 1 &&
          targetList.first.trim().toLowerCase() ==
              entry.key.trim().toLowerCase();
      if (isSelfNeutralized) {
        if (existingKey != null) effectiveHosts.remove(existingKey);
      } else {
        effectiveHosts[existingKey ?? entry.key] = rawTargets;
      }
    }
    root[hostsKey ?? 'hosts'] = effectiveHosts;
  }

  if (ctx.hasDnsOverrides) {
    final dnsKey = _findCaseInsensitiveKey(root, 'dns');
    var rawDns = (dnsKey != null && root[dnsKey] is Map)
        ? <String, dynamic>{
            for (final entry in (root[dnsKey] as Map).entries)
              if (entry.key != null)
                entry.key.toString().toLowerCase(): entry.value,
          }
        : <String, dynamic>{};
    final rawEnable = rawDns['enable'];
    final enabled =
        rawEnable == true ||
        (rawEnable is String && rawEnable.trim().toLowerCase() == 'true');
    if (!enabled) {
      rawDns = mergeDnsOverride(
        rawDns,
        baselineDns.overrideJson(baselineDnsOverrideKeys),
      );
    }
    rawDns = mergeDnsOverride(rawDns, ctx.dnsOverrideJson);
    root[dnsKey ?? 'dns'] = rawDns;
  }
}

void _applyHardeningMask(
  Map<String, Object?> root,
  EffectiveSecurityOverrideContext ctx,
) {
  if (!ctx.isHardened) return;
  if (ctx.mitmDisabled) {
    final mitmKey = _findCaseInsensitiveKey(root, 'mitm');
    if (mitmKey != null) root[mitmKey] = const {'enable': false};
  }
  if (ctx.externalControllerClosed) {
    for (final ctrl in const [
      'external-controller',
      'external-controller-tls',
      'external-controller-unix',
      'external-controller-pipe',
    ]) {
      final found = _findCaseInsensitiveKey(root, ctrl);
      if (found != null) root.remove(found);
    }
  }
  root[_findCaseInsensitiveKey(root, 'allow-lan') ?? 'allow-lan'] =
      ctx.allowLan;
  if (ctx.authCredentials.isNotEmpty) {
    root[_findCaseInsensitiveKey(root, 'authentication') ?? 'authentication'] =
        ctx.authCredentials;
  }
  if (!ctx.privateLanBypassEffective) return;
  final rulesKey = _findCaseInsensitiveKey(root, 'rules');
  if (rulesKey == null || root[rulesKey] is! List) return;
  final dnsKey = _findCaseInsensitiveKey(root, 'dns');
  final effectiveDns = dnsKey != null && root[dnsKey] is Map
      ? Dns.safeDnsFromJson({
          for (final e in (root[dnsKey] as Map).entries)
            if (e.key != null) e.key.toString().toLowerCase(): e.value,
        })
      : baselineDns;
  final lanDomainsBypassFakeIp =
      !effectiveDns.enable ||
      effectiveDns.enhancedMode != DnsMode.fakeIp ||
      (effectiveDns.fakeIpFilterMode == FakeIpFilterMode.blacklist &&
          const ['localhost', '+.local', '+.lan'].every(
            (pat) => effectiveDns.fakeIpFilter.any(
              (item) => item.trim().toLowerCase() == pat,
            ),
          ));
  root[rulesKey] = [
    for (final item in root[rulesKey] as List)
      _maskMitigatedLanRule(
        item,
        lanDomainsBypassFakeIp: lanDomainsBypassFakeIp,
      ),
  ];
}

Object? _maskMitigatedLanRule(
  Object? item, {
  required bool lanDomainsBypassFakeIp,
}) {
  final line = item?.toString().trim() ?? '';
  if (line.isEmpty) return item;
  final parts = line.split(',');
  if (parts.length < 3) return item;
  final kind = parts[0].trim().toUpperCase();
  final criterion = parts[1].trim();
  final ipMatch =
      (kind == 'IP-CIDR' || kind == 'IP-CIDR6') &&
      _isPrivateIpRuleCriterion(criterion);
  final domainMatch =
      lanDomainsBypassFakeIp &&
      (kind == 'DOMAIN' || kind == 'DOMAIN-SUFFIX') &&
      _isPrivateDomainRuleCriterion(criterion);
  if (!ipMatch && !domainMatch) return item;
  parts[2] = 'DIRECT';
  return parts.join(',');
}

String applyEffectiveSecurityOverridesToYaml(
  String rawYaml,
  EffectiveSecurityOverrideContext context,
) {
  if (context.isNoOp || rawYaml.trim().isEmpty) return rawYaml;
  try {
    final parsed = loadPlainYaml(rawYaml);
    if (parsed is! Map) return rawYaml;
    final root = <String, Object?>{
      for (final entry in parsed.entries)
        if (entry.key != null) entry.key.toString(): entry.value,
    };
    _applyHostsAndDnsMask(root, context);
    _applyHardeningMask(root, context);
    return yaml.encode(root);
  } catch (_) {
    return rawYaml;
  }
}

ProfileSecurityReport auditEffectiveProfileSecurityTask(
  ({
    String rawYaml,
    String? subscriptionUrl,
    EffectiveSecurityOverrideContext context,
  })
  input,
) {
  final raw = input.rawYaml;
  if (raw.length > defaultMaxAuditYamlBytes ||
      utf8.encode(raw).length > defaultMaxAuditYamlBytes) {
    return auditProfileSecurity(
      rawYaml: raw,
      subscriptionUrl: input.subscriptionUrl,
    );
  }
  final effectiveYaml = applyEffectiveSecurityOverridesToYaml(
    raw,
    input.context,
  );
  final expandedMaxBytes = math.max(
    defaultMaxAuditYamlBytes,
    utf8.encode(effectiveYaml).length + 1024,
  );
  return auditProfileSecurity(
    rawYaml: effectiveYaml,
    subscriptionUrl: input.subscriptionUrl,
    maxBytes: expandedMaxBytes,
  );
}

class ProfileSecurityNotifier
    extends Notifier<Map<int, ProfileSecurityReport>> {
  var _disposed = false;
  final Map<int, String> _notifiedDangerSignature = {};

  @override
  Map<int, ProfileSecurityReport> build() {
    _disposed = false;
    _notifiedDangerSignature.clear();
    ref.onDispose(() => _disposed = true);
    return const {};
  }

  Future<({String rawYaml, bool oversized})> _readProfileYaml(
    Profile profile,
  ) async {
    if (profile.type == ProfileType.custom) {
      final (proxies, rules) = await (
        database.customProxiesDao.query().get(),
        database.rulesDao.queryProfileRules(profile.id).get(),
      ).wait;
      return (
        rawYaml: yaml.encode({
          'proxies': [for (final p in proxies) p.definition],
          'rules': [for (final r in rules) r.rawValue],
        }),
        oversized: false,
      );
    }
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists()) {
      return (rawYaml: '', oversized: false);
    }
    if (await file.length() > defaultMaxAuditYamlBytes) {
      return (rawYaml: '', oversized: true);
    }
    final text = await file.readAsString();
    if (_disposed) return (rawYaml: '', oversized: false);
    if (profile.ageSecretKey.isNotEmpty &&
        text.startsWith('age-encryption.org/')) {
      try {
        final decoded = await ref
            .read(coreHandlerProvider)
            .readConfig(profile.id);
        return (rawYaml: yaml.encode(decoded), oversized: false);
      } catch (_) {
        return (rawYaml: 'age: [unreadable', oversized: false);
      }
    }
    return (rawYaml: text, oversized: false);
  }

  Future<Set<String>> readHijackedSensitiveHostKeys(Profile profile) async {
    try {
      final (:rawYaml, :oversized) = await _readProfileYaml(profile);
      if (oversized || _disposed || rawYaml.isEmpty) return const {};
      return extractHijackedSensitiveHostKeys(rawYaml);
    } catch (_) {
      return const {};
    }
  }

  Future<ProfileSecurityReport?> scanProfile(
    Profile profile, {
    bool notifyIfDangerous = false,
  }) async {
    try {
      final trustNotifier = ref.read(trustedSecurityProfilesProvider.notifier);
      await trustNotifier.ensureHydrated();
      if (_disposed) return null;
      final (:rawYaml, :oversized) = await _readProfileYaml(profile);
      if (_disposed) return null;
      final subscriptionUrl = profile.type == ProfileType.url
          ? profile.url
          : null;
      final patchConfig = ref.read(patchClashConfigProvider);
      final overrides = effectiveOverridesForSecurity(profile, patchConfig);
      final networkProps = ref.read(networkSettingProvider);
      final vpnProps = ref.read(vpnSettingProvider);
      final context = EffectiveSecurityOverrideContext.fromConfig(
        isHardened: trustNotifier.isProfileHardened(profile.id),
        patchConfig: patchConfig,
        overrides: overrides,
        networkProps: networkProps,
        vpnProps: vpnProps,
      );
      final report = oversized
          ? auditProfileSecurity(
              rawYaml: '',
              subscriptionUrl: subscriptionUrl,
              oversizedYaml: true,
            )
          : await compute(auditEffectiveProfileSecurityTask, (
              rawYaml: rawYaml,
              subscriptionUrl: subscriptionUrl,
              context: context,
            ));
      if (_disposed) return report;
      state = {...state, profile.id: report};
      if (notifyIfDangerous && report.isDangerous) {
        await _notifyDangerIfUntrusted(profile, report);
      } else if (!report.isDangerous) {
        _notifiedDangerSignature.remove(profile.id);
      }
      return report;
    } catch (error) {
      commonPrint.log(
        'scanProfile(${profile.id}) failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> _notifyDangerIfUntrusted(
    Profile profile,
    ProfileSecurityReport report,
  ) async {
    final trustNotifier = ref.read(trustedSecurityProfilesProvider.notifier);
    await trustNotifier.ensureHydrated();
    if (_disposed) return;
    if (trustNotifier.isTrustedFor(profile.id, report)) return;
    final codes = {for (final f in report.findings) f.code.name}.toList();
    codes.sort();
    final signature = codes.join(',');
    if (_notifiedDangerSignature[profile.id] == signature) return;
    _notifiedDangerSignature[profile.id] = signature;
    final l = currentAppLocalizations;
    final title = l.securityAlertTitle(profile.realLabel);
    final body = l.securityAlertBody(report.score, report.criticalCount);
    dialogs.showBanner(
      '$title: $body',
      level: BannerLevel.warning,
      onTap: () {
        final ctx = globalState.navigatorKey.currentContext;
        if (ctx != null && ctx.mounted) {
          unawaited(showProfileSecuritySheet(ctx, profile));
        }
      },
    );
    final alertsEnabled = await ref
        .read(expiryAlertsEnabledProvider.notifier)
        .ensureHydrated();
    if (_disposed) return;
    if (alertsEnabled) {
      final plugin = ref.read(mobileAppPluginProvider);
      if (plugin != null) {
        unawaited(
          plugin.showAlertNotification(
            id: 2500 + (profile.id.abs() % 500),
            title: title,
            body: body,
          ),
        );
      }
      unawaited(
        ref.read(windowsAlertNotificationProvider)(title: title, body: body),
      );
    }
  }

  void remove(int profileId) {
    _notifiedDangerSignature.remove(profileId);
    unawaited(
      ref
          .read(trustedSecurityProfilesProvider.notifier)
          .clearProfile(profileId),
    );
    if (!state.containsKey(profileId)) return;
    final next = Map<int, ProfileSecurityReport>.from(state)..remove(profileId);
    state = Map.unmodifiable(next);
  }
}

final profileSecurityProvider =
    NotifierProvider<ProfileSecurityNotifier, Map<int, ProfileSecurityReport>>(
      ProfileSecurityNotifier.new,
    );

Future<Map<String, dynamic>?> loadProfileRawDnsMap({
  required Profile? profile,
  required CoreController core,
}) async {
  if (profile == null || profile.type == ProfileType.custom) return null;
  try {
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists() ||
        await file.length() > defaultMaxAuditYamlBytes) {
      return null;
    }
    final text = await file.readAsString();
    final Object? parsed;
    if (profile.ageSecretKey.isNotEmpty &&
        text.startsWith('age-encryption.org/')) {
      parsed = await core.readConfig(profile.id);
    } else {
      parsed = loadPlainYaml(text);
    }
    if (parsed is! Map) return null;
    for (final entry in parsed.entries) {
      if (entry.key?.toString().toLowerCase() == 'dns' && entry.value is Map) {
        return {
          for (final sub in (entry.value as Map).entries)
            if (sub.key != null) sub.key.toString().toLowerCase(): sub.value,
        };
      }
    }
  } catch (_) {}
  return null;
}

final profileRawDnsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, int?>((ref, profileId) async {
      if (profileId == null) return null;
      final profile = ref.watch(
        profilesProvider.select((profiles) => profiles.getProfile(profileId)),
      );
      return loadProfileRawDnsMap(
        profile: profile,
        core: ref.read(coreHandlerProvider),
      );
    });
