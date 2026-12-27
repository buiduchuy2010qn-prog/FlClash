import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';
import 'package:yaml/yaml.dart' as yaml_pkg;

import 'action.dart';
import 'app.dart';
import 'config.dart';
import 'core.dart';
import 'mobile_features.dart';
import 'state.dart';

typedef ActiveProxyTarget = ({String proxyName, String testUrl});
typedef SmartProxyYamlLoader = Future<String> Function(Profile profile);
typedef SmartProxyCarrierProber = Future<CarrierPlanProbeResult> Function();
typedef SmartProxyDelayTester =
    Future<void> Function(List<Proxy> proxies, String? testUrl);
typedef SmartProxySwitcher =
    Future<void> Function(String groupName, String proxyName);
typedef SmartProxyFastestSelector =
    Future<void> Function(String groupName, {bool automatic});

const _networkTransitionDebounce = Duration(milliseconds: 900);
const _wifiSavedSlowThresholdMs = 1200;

final activeProxyTargetProvider = Provider<ActiveProxyTarget?>((ref) {
  final groups = ref.watch(visibleGroupsStateProvider).value;
  if (groups.isEmpty) return null;
  final allGroups = ref.watch(groupsProvider);
  final selectedMap = ref.watch(selectedMapProvider);
  final mode = ref.watch(
    patchClashConfigProvider.select((state) => state.mode),
  );
  final defaultTestUrl = ref.watch(
    patchClashConfigProvider.select((state) => state.testUrl),
  );
  final primary =
      resolvePrimarySelectorGroup(
        visible: groups,
        allGroups: allGroups,
        selectedMap: selectedMap,
        preferGlobal: mode == Mode.global,
      ) ??
      groups.first;
  final selected = primary.getCurrentSelectedName(
    selectedMap[primary.name] ?? '',
  );
  if (selected.isEmpty) return null;
  final real = computeRealSelectedProxyState(
    selected,
    groups: allGroups,
    selectedMap: selectedMap,
  );
  if (real.proxyName.isEmpty) return null;
  final testUrl = real.testUrl.takeFirstValid([
    primary.testUrl,
    defaultTestUrl,
  ]);
  return (proxyName: real.proxyName, testUrl: testUrl);
});

@immutable
class SmartProxyState {
  const SmartProxyState({
    this.isSwitching = false,
    this.lastNetworkWifi,
    this.lastSwitchedGroup,
    this.lastSwitchedProxy,
    this.switchCount = 0,
  });

  final bool isSwitching;
  final bool? lastNetworkWifi;
  final String? lastSwitchedGroup;
  final String? lastSwitchedProxy;
  final int switchCount;

  SmartProxyState copyWith({
    bool? isSwitching,
    bool? lastNetworkWifi,
    String? lastSwitchedGroup,
    String? lastSwitchedProxy,
    int? switchCount,
  }) {
    return SmartProxyState(
      isSwitching: isSwitching ?? this.isSwitching,
      lastNetworkWifi: lastNetworkWifi ?? this.lastNetworkWifi,
      lastSwitchedGroup: lastSwitchedGroup ?? this.lastSwitchedGroup,
      lastSwitchedProxy: lastSwitchedProxy ?? this.lastSwitchedProxy,
      switchCount: switchCount ?? this.switchCount,
    );
  }
}

class SmartProxyController extends Notifier<SmartProxyState> {
  SmartProxyController({
    SmartProxyYamlLoader? yamlLoader,
    SmartProxyCarrierProber? carrierProber,
    SmartProxyDelayTester? delayTester,
    SmartProxySwitcher? proxySwitcher,
    SmartProxyFastestSelector? fastestSelector,
    Duration debounceDelay = _networkTransitionDebounce,
    bool? isAndroidOverride,
  }) : _yamlLoader = yamlLoader,
       _carrierProber = carrierProber,
       _delayTester = delayTester,
       _proxySwitcher = proxySwitcher,
       _fastestSelector = fastestSelector,
       _debounceDelay = debounceDelay,
       _isAndroidOverride = isAndroidOverride;

  final SmartProxyYamlLoader? _yamlLoader;
  final SmartProxyCarrierProber? _carrierProber;
  final SmartProxyDelayTester? _delayTester;
  final SmartProxySwitcher? _proxySwitcher;
  final SmartProxyFastestSelector? _fastestSelector;
  final Duration _debounceDelay;
  final bool? _isAndroidOverride;

  final Map<String, String> _savedWifiSelectionByGroup = {};
  var _transitionSeq = 0;
  var _activeSwitchCount = 0;
  Timer? _debounceTimer;

  bool get _isAndroid => _isAndroidOverride ?? system.isAndroid;

  @override
  SmartProxyState build() {
    _savedWifiSelectionByGroup.clear();
    _transitionSeq = 0;
    _activeSwitchCount = 0;
    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
    });
    ref.listen(currentProfileIdProvider, (prev, next) {
      if (prev != next) {
        _savedWifiSelectionByGroup.clear();
      }
    });
    return const SmartProxyState();
  }

  void scheduleNetworkTransition({required bool isWifi}) {
    final seq = ++_transitionSeq;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDelay, () {
      _debounceTimer = null;
      if (!ref.mounted || seq != _transitionSeq) return;
      unawaited(handleNetworkTransition(isWifi: isWifi, skipDebounce: true));
    });
  }

  bool _isTransitionValid(int seq, int profileId) {
    return ref.mounted &&
        seq == _transitionSeq &&
        ref.read(isStartProvider) &&
        ref.read(coreStatusProvider) == CoreStatus.connected &&
        ref.read(autoSwitchNodeByNetworkProvider) &&
        ref.read(currentProfileProvider)?.id == profileId;
  }

  Future<String?> handleNetworkTransition({
    required bool isWifi,
    bool skipDebounce = false,
  }) async {
    if (!_isAndroid || !ref.read(isStartProvider)) {
      return null;
    }
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      return null;
    }
    final seq = ++_transitionSeq;
    if (!skipDebounce && _debounceDelay > Duration.zero) {
      await Future<void>.delayed(_debounceDelay);
      if (!ref.mounted || seq != _transitionSeq) {
        return null;
      }
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        return null;
      }
    }
    final enabled = await ref
        .read(autoSwitchNodeByNetworkProvider.notifier)
        .ensureHydrated();
    if (!enabled || !ref.mounted || seq != _transitionSeq) {
      return null;
    }
    final primary = _resolvePrimarySelectorGroup();
    final profile = ref.read(currentProfileProvider);
    if (primary == null || profile == null || primary.all.isEmpty) {
      return null;
    }

    final profileId = profile.id;
    _activeSwitchCount++;
    state = state.copyWith(isSwitching: true, lastNetworkWifi: isWifi);
    try {
      final rawYaml = await _loadProfileYaml(profile, primary: primary);
      if (!_isTransitionValid(seq, profileId)) return null;
      var summary = await compute(classifyProfileCarrierNodesTask, rawYaml);
      if (!_isTransitionValid(seq, profileId)) return null;
      if (summary.nodes.isEmpty && primary.all.isNotEmpty) {
        final fallbackYaml = _encodeGroupProxiesYaml(primary);
        summary = await compute(classifyProfileCarrierNodesTask, fallbackYaml);
        if (!_isTransitionValid(seq, profileId)) return null;
      }
      if (summary.carrierPlanCount == 0) return null;
      return isWifi
          ? await _switchForWifi(seq, profileId, primary, summary)
          : await _switchForCellular(seq, profileId, primary, summary);
    } finally {
      _activeSwitchCount = (_activeSwitchCount - 1).clamp(0, 1 << 30);
      if (ref.mounted && _activeSwitchCount == 0 && state.isSwitching) {
        state = state.copyWith(isSwitching: false);
      }
    }
  }

  Future<String?> _switchForCellular(
    int seq,
    int profileId,
    Group primary,
    ProfileCarrierPlanSummary summary,
  ) async {
    final carrierPlanNames = _carrierPlanProxyNames(summary);
    final currentName = _currentSelectedName(primary);
    if (currentName.isNotEmpty && !carrierPlanNames.contains(currentName)) {
      _savedWifiSelectionByGroup[primary.name] = currentName;
    }
    final probe = await _probeCarrierPlans();
    if (!_isTransitionValid(seq, profileId)) return null;
    ref.read(lastCarrierProbeProvider.notifier).value = probe;

    final available = primary.all.map((p) => p.name).toSet();
    final activeIds = probe.reachablePlans.map((p) => p.id).toList();
    final candidates = listCandidateCarrierNodes(
      summary: summary,
      activePlanIds: activeIds,
      availableGroupProxyNames: available,
      activeCarrier: probe.effectiveCarrierFamily,
      http80Open: probe.http80Open,
    );
    final byName = {for (final p in primary.all) p.name: p};
    final orderedNodes = [
      ...candidates.primary.take(10),
      if (candidates.primary.isEmpty) ...candidates.fallback.take(8),
    ];
    final probeBatch = [
      for (final node in orderedNodes) ?byName[node.proxyName],
    ];
    if (probeBatch.isNotEmpty) {
      await _delayTest(probeBatch, primary.testUrl);
      if (!_isTransitionValid(seq, profileId)) return null;
    }
    var delays = _delaysForGroup(primary);
    var best = pickBestMatchingCarrierNode(
      summary: summary,
      activePlanIds: activeIds,
      availableGroupProxyNames: available,
      delaysByProxyName: delays,
      activeCarrier: probe.effectiveCarrierFamily,
      http80Open: probe.http80Open,
      allowTimedOutFallback: false,
      testedOnly: true,
    );
    if (best == null &&
        candidates.primary.isNotEmpty &&
        candidates.fallback.isNotEmpty) {
      final fallbackBatch = [
        for (final node in candidates.fallback.take(8)) ?byName[node.proxyName],
      ];
      if (fallbackBatch.isNotEmpty) {
        await _delayTest(fallbackBatch, primary.testUrl);
        if (!_isTransitionValid(seq, profileId)) return null;
        delays = _delaysForGroup(primary);
        best = pickBestMatchingCarrierNode(
          summary: summary,
          activePlanIds: activeIds,
          availableGroupProxyNames: available,
          delaysByProxyName: delays,
          activeCarrier: probe.effectiveCarrierFamily,
          http80Open: probe.http80Open,
          allowTimedOutFallback: false,
          testedOnly: true,
        );
      }
    }
    if (best == null || best.proxyName == currentName) {
      return null;
    }
    final picked = await _commitSwitch(
      seq,
      profileId,
      primary.name,
      best.proxyName,
      isWifi: false,
    );
    if (picked != null) {
      final delayMs = delays[picked];
      _showSwitchBanner(isWifi: false, node: picked, delayMs: delayMs);
    }
    return picked;
  }

  Future<String?> _switchForWifi(
    int seq,
    int profileId,
    Group primary,
    ProfileCarrierPlanSummary summary,
  ) async {
    final carrierPlanNames = _carrierPlanProxyNames(summary);
    final currentName = _currentSelectedName(primary);
    final available = primary.all.map((p) => p.name).toSet();
    final byName = {for (final p in primary.all) p.name: p};
    final saved = _savedWifiSelectionByGroup[primary.name];
    if (saved != null && available.contains(saved) && saved != currentName) {
      final savedProxy = byName[saved];
      if (savedProxy != null) {
        await _delayTest([savedProxy], primary.testUrl);
        if (!_isTransitionValid(seq, profileId)) return null;
        final delay = _delaysForGroup(primary)[saved];
        final explicitlyBad =
            delay != null && (delay < 0 || delay >= _wifiSavedSlowThresholdMs);
        if (!explicitlyBad) {
          _savedWifiSelectionByGroup.remove(primary.name);
          final picked = await _commitSwitch(
            seq,
            profileId,
            primary.name,
            saved,
            isWifi: true,
          );
          if (picked != null) {
            _showSwitchBanner(isWifi: true, node: picked, delayMs: delay);
          }
          return picked;
        }
      }
      _savedWifiSelectionByGroup.remove(primary.name);
      await _selectFastest(primary.name, automatic: true);
      if (!ref.mounted || seq != _transitionSeq) return null;
      return _recordWifiFastestSwitch(primary.name, currentName);
    }
    if (carrierPlanNames.contains(currentName)) {
      await _selectFastest(primary.name, automatic: true);
      if (!ref.mounted || seq != _transitionSeq) return null;
      final fastest = _recordWifiFastestSwitch(primary.name, currentName);
      if (fastest != null) {
        return fastest;
      }
      final standard = summary.byCategory[CarrierPlanCategory.standard]
          ?.firstWhereOrNull((node) => available.contains(node.proxyName));
      if (standard != null && standard.proxyName != currentName) {
        final picked = await _commitSwitch(
          seq,
          profileId,
          primary.name,
          standard.proxyName,
          isWifi: true,
        );
        if (picked != null) {
          final delayMs = _delaysForGroup(primary)[picked];
          _showSwitchBanner(isWifi: true, node: picked, delayMs: delayMs);
        }
        return picked;
      }
    }
    return null;
  }

  String? _recordWifiFastestSwitch(String groupName, String currentName) {
    final updated = ref.read(groupsProvider).getGroup(groupName);
    final afterName = updated == null ? '' : _currentSelectedName(updated);
    if (updated == null || afterName.isEmpty || afterName == currentName) {
      return null;
    }
    final delayMs = _delaysForGroup(updated)[afterName];
    state = state.copyWith(
      lastNetworkWifi: true,
      lastSwitchedGroup: groupName,
      lastSwitchedProxy: afterName,
      switchCount: state.switchCount + 1,
    );
    _showSwitchBanner(isWifi: true, node: afterName, delayMs: delayMs);
    return afterName;
  }

  void _showSwitchBanner({
    required bool isWifi,
    required String node,
    required int? delayMs,
  }) {
    if (delayMs == null || delayMs <= 0) return;
    try {
      final label = '${delayMs}ms';
      final message = isWifi
          ? currentAppLocalizations.networkAutoSwitchedWifiTip(node, label)
          : currentAppLocalizations.networkAutoSwitched4gTip(node, label);
      dialogs.showBanner(message, level: BannerLevel.info);
    } catch (_) {}
  }

  Future<String?> _commitSwitch(
    int seq,
    int profileId,
    String groupName,
    String proxyName, {
    required bool isWifi,
  }) async {
    if (!_isTransitionValid(seq, profileId)) return null;
    await _switchProxy(groupName, proxyName);
    if (!ref.mounted || seq != _transitionSeq) return null;
    final updatedGroup = ref.read(groupsProvider).getGroup(groupName);
    if (updatedGroup == null ||
        _currentSelectedName(updatedGroup) != proxyName) {
      return null;
    }
    state = state.copyWith(
      lastNetworkWifi: isWifi,
      lastSwitchedGroup: groupName,
      lastSwitchedProxy: proxyName,
      switchCount: state.switchCount + 1,
    );
    return proxyName;
  }

  Set<String> _carrierPlanProxyNames(ProfileCarrierPlanSummary summary) => {
    for (final entry in summary.byCategory.entries)
      if (entry.key.isCarrierPlan)
        for (final node in entry.value) node.proxyName,
  };

  String _currentSelectedName(Group group) {
    final selectedMap = ref.read(selectedMapProvider);
    return group.getCurrentSelectedName(selectedMap[group.name] ?? '');
  }

  Group? _resolvePrimarySelectorGroup() => resolvePrimarySelectorGroup(
    visible: ref.read(visibleGroupsStateProvider).value,
    allGroups: ref.read(groupsProvider),
    selectedMap: ref.read(selectedMapProvider),
    preferGlobal: ref.read(patchClashConfigProvider).mode == Mode.global,
    allowNonSelectorFallback: false,
  );

  Map<String, int?> _delaysForGroup(Group group) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    final result = <String, int?>{};
    for (final proxy in group.all) {
      final delay = computeProxyDelayState(
        proxyName: proxy.name,
        testUrl: testUrl,
        groups: groups,
        selectedMap: selectedMap,
        delayMap: delayMap,
      ).delay;
      if (delay != 0) {
        result[proxy.name] = delay;
      }
    }
    return result;
  }

  String _encodeGroupProxiesYaml(Group group) => yaml.encode({
    'proxies': [
      for (final p in group.all)
        if (p.name.isNotEmpty && p.type.isNotEmpty)
          {'name': p.name, 'type': p.type},
    ],
  });

  String _mergeProviderGroupProxiesYaml(String rawText, Group? primary) {
    if (primary == null || primary.all.isEmpty) return rawText;
    if (rawText.trim().isEmpty) return _encodeGroupProxiesYaml(primary);
    if (!rawText.contains('proxy-providers')) return rawText;
    try {
      final parsed = yaml_pkg.loadYaml(rawText);
      if (parsed is! Map) return _encodeGroupProxiesYaml(primary);
      final rawProxies = parsed['proxies'];
      final existing = <Object?>[if (rawProxies is List) ...rawProxies];
      final seen = <String>{
        for (final item in existing)
          if (item is Map && item['name'] != null)
            item['name'].toString().trim(),
      };
      var added = false;
      for (final p in primary.all) {
        if (p.name.isNotEmpty && p.type.isNotEmpty && seen.add(p.name)) {
          existing.add({'name': p.name, 'type': p.type});
          added = true;
        }
      }
      if (!added) return rawText;
      return yaml.encode({'proxies': existing});
    } catch (_) {
      return rawText;
    }
  }

  Future<String> _loadProfileYaml(Profile profile, {Group? primary}) async {
    if (_yamlLoader case final custom?) {
      final loaded = await custom(profile);
      return _mergeProviderGroupProxiesYaml(loaded, primary);
    }
    if (profile.type == ProfileType.custom) {
      final (proxies, rules) = await (
        database.customProxiesDao.query().get(),
        database.rulesDao.queryProfileRules(profile.id).get(),
      ).wait;
      return yaml.encode({
        'proxies': [for (final p in proxies) p.definition],
        'rules': [for (final r in rules) r.rawValue],
      });
    }
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists()) {
      return primary == null ? '' : _encodeGroupProxiesYaml(primary);
    }
    if (await file.length() > 4 * 1024 * 1024) {
      return primary == null ? '' : _encodeGroupProxiesYaml(primary);
    }
    final text = await file.readAsString();
    final effective =
        (profile.ageSecretKey.isNotEmpty &&
            text.startsWith('age-encryption.org/'))
        ? await _decodeAgeProfileYaml(profile.id)
        : text;
    return _mergeProviderGroupProxiesYaml(effective, primary);
  }

  Future<String> _decodeAgeProfileYaml(int profileId) async {
    try {
      final decoded = await ref.read(coreHandlerProvider).readConfig(profileId);
      return yaml.encode(decoded);
    } catch (_) {
      return '';
    }
  }

  Future<CarrierPlanProbeResult> _probeCarrierPlans() {
    if (_carrierProber case final custom?) {
      return custom();
    }
    return ref.read(systemActionProvider.notifier).probeCarrierPlans();
  }

  Future<void> _delayTest(List<Proxy> proxies, String? testUrl) {
    if (_delayTester case final custom?) {
      return custom(proxies, testUrl);
    }
    final actions = ref.read(proxiesActionProvider.notifier);
    return actions.probeDelayOnly(proxies, testUrl);
  }

  Future<void> _switchProxy(String groupName, String proxyName) {
    if (_proxySwitcher case final custom?) {
      return custom(groupName, proxyName);
    }
    return ref
        .read(proxiesActionProvider.notifier)
        .changeProxy(groupName: groupName, proxyName: proxyName);
  }

  Future<void> _selectFastest(String groupName, {bool automatic = true}) {
    if (_fastestSelector case final custom?) {
      return custom(groupName, automatic: automatic);
    }
    return ref
        .read(proxiesActionProvider.notifier)
        .selectFastestProxy(groupName, automatic: automatic);
  }
}

final smartProxyControllerProvider =
    NotifierProvider<SmartProxyController, SmartProxyState>(
      SmartProxyController.new,
    );
