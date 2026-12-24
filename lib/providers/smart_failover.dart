import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'action.dart';
import 'app.dart';
import 'config.dart';
import 'core.dart';
import 'database.dart';
import 'mobile_features.dart';
import 'state.dart';

export 'subscription_insights.dart'
    show
        classifyCarrierPlanTag,
        detectStalledProxyInConnections,
        fallbackFailoverProbeUrl,
        isPushNotificationMetadata,
        normalizeFailoverProbeUrl,
        orderFailoverCandidatesByAffinity,
        shouldSwitchForDegradedPing;

typedef FailoverDelayProbe =
    Future<int> Function(String proxyName, String testUrl);
typedef FailoverProxySwitcher =
    Future<void> Function(String groupName, String proxyName);

enum SmartFailoverOutcome {
  disabled,
  monitoring,
  busy,
  cooldown,
  noCandidates,
  currentHealthy,
  noHealthyCandidate,
  aborted,
  switched,
}

@immutable
class SmartFailoverState {
  const SmartFailoverState({
    this.consecutiveStallTicks = 0,
    this.isProbing = false,
    this.lastSwitchAt,
    this.lastSwitchedGroup,
    this.lastSwitchedFrom,
    this.lastSwitchedTo,
    this.switchCount = 0,
  });

  final int consecutiveStallTicks;
  final bool isProbing;
  final DateTime? lastSwitchAt;
  final String? lastSwitchedGroup;
  final String? lastSwitchedFrom;
  final String? lastSwitchedTo;
  final int switchCount;

  SmartFailoverState copyWith({
    int? consecutiveStallTicks,
    bool? isProbing,
    DateTime? lastSwitchAt,
    String? lastSwitchedGroup,
    String? lastSwitchedFrom,
    String? lastSwitchedTo,
    int? switchCount,
  }) {
    return SmartFailoverState(
      consecutiveStallTicks:
          consecutiveStallTicks ?? this.consecutiveStallTicks,
      isProbing: isProbing ?? this.isProbing,
      lastSwitchAt: lastSwitchAt ?? this.lastSwitchAt,
      lastSwitchedGroup: lastSwitchedGroup ?? this.lastSwitchedGroup,
      lastSwitchedFrom: lastSwitchedFrom ?? this.lastSwitchedFrom,
      lastSwitchedTo: lastSwitchedTo ?? this.lastSwitchedTo,
      switchCount: switchCount ?? this.switchCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SmartFailoverState &&
      other.consecutiveStallTicks == consecutiveStallTicks &&
      other.isProbing == isProbing &&
      other.lastSwitchAt == lastSwitchAt &&
      other.lastSwitchedGroup == lastSwitchedGroup &&
      other.lastSwitchedFrom == lastSwitchedFrom &&
      other.lastSwitchedTo == lastSwitchedTo &&
      other.switchCount == switchCount;

  @override
  int get hashCode => Object.hash(
    consecutiveStallTicks,
    isProbing,
    lastSwitchAt,
    lastSwitchedGroup,
    lastSwitchedFrom,
    lastSwitchedTo,
    switchCount,
  );
}

typedef _FailoverSnapshot = ({
  String groupName,
  String currentPick,
  int routeEpoch,
  int manualSelectionSeq,
});

const _tickInterval = Duration(seconds: 15);
const _periodicProbeInterval = Duration(seconds: 180);
const _suspectProbeInterval = Duration(seconds: 60);
const _defaultSwitchCooldown = Duration(seconds: 20);
const _defaultConfirmDelay = Duration(milliseconds: 500);
const _defaultStartupCheckDelay = Duration(milliseconds: 800);
const _probeTimeoutMs = 4000;
const _probeBatchSize = 4;

class SmartFailoverController extends Notifier<SmartFailoverState> {
  SmartFailoverController({
    DateTime Function()? now,
    Duration cooldown = _defaultSwitchCooldown,
    Duration confirmDelay = _defaultConfirmDelay,
    Duration startupCheckDelay = _defaultStartupCheckDelay,
    int stallTickThreshold = 3,
    bool enablePeriodicTimer = true,
    FailoverDelayProbe? delayProbe,
    FailoverProxySwitcher? proxySwitcher,
  }) : _now = now ?? DateTime.now,
       _cooldown = cooldown,
       _confirmDelay = confirmDelay,
       _startupCheckDelay = startupCheckDelay,
       _stallTickThreshold = stallTickThreshold < 1 ? 1 : stallTickThreshold,
       _enablePeriodicTimer = enablePeriodicTimer,
       _delayProbe = delayProbe,
       _proxySwitcher = proxySwitcher;

  final DateTime Function() _now;
  final Duration _cooldown;
  final Duration _confirmDelay;
  final Duration _startupCheckDelay;
  final int _stallTickThreshold;
  final bool _enablePeriodicTimer;
  final FailoverDelayProbe? _delayProbe;
  final FailoverProxySwitcher? _proxySwitcher;

  var _disposed = false;
  var _probing = false;
  var _applyingFailoverSwitch = false;
  var _consecutiveStallTicks = 0;
  var _routeEpoch = 0;
  var _manualSelectionSeq = 0;
  DateTime? _lastSwitchAt;
  DateTime? _lastPeriodicProbeAt;
  Timer? _periodicTimer;
  Timer? _startupCheckTimer;
  final Map<String, DateTime> _quarantinedUntil = {};

  @visibleForTesting
  int get routeEpoch => _routeEpoch;

  @visibleForTesting
  int get manualSelectionSeq => _manualSelectionSeq;

  @visibleForTesting
  bool isQuarantined(String name) => _isQuarantined(name, _now());

  @visibleForTesting
  void quarantineNode(String name) => _quarantine(name, _now());

  @override
  SmartFailoverState build() {
    _resetInternalState();
    ref.onDispose(_disposeTimers);
    _registerListeners();
    _syncPeriodicTimer();
    return const SmartFailoverState();
  }

  void _resetInternalState() {
    _disposed = false;
    _probing = false;
    _applyingFailoverSwitch = false;
    _consecutiveStallTicks = 0;
    _routeEpoch = 0;
    _manualSelectionSeq = 0;
    _lastSwitchAt = null;
    _lastPeriodicProbeAt = null;
    _quarantinedUntil.clear();
  }

  void _disposeTimers() {
    _disposed = true;
    _periodicTimer?.cancel();
    _periodicTimer = null;
    _startupCheckTimer?.cancel();
    _startupCheckTimer = null;
  }

  void _registerListeners() {
    ref.listen(runTimeProvider.select((state) => state != null), (prev, next) {
      if (prev == next) return;
      _routeEpoch++;
      _resetStallCounter();
      _syncPeriodicTimer();
      if (next) _scheduleStartupCheck();
    });
    ref.listen(currentProfileIdProvider, (prev, next) {
      if (prev == next) return;
      _routeEpoch++;
      _resetStallCounter();
      _quarantinedUntil.clear();
      _scheduleStartupCheck();
    });
    ref.listen(patchClashConfigProvider.select((state) => state.mode), (
      prev,
      next,
    ) {
      if (prev == next) return;
      _routeEpoch++;
      _resetStallCounter();
      _scheduleStartupCheck();
    });
    ref.listen(autoFailoverProvider, (_, next) {
      if (!next) _resetStallCounter();
      _syncPeriodicTimer();
    });
    ref.listen(appVisibleProvider, (prev, next) {
      if (prev == next) return;
      _syncPeriodicTimer();
      if (!next) {
        _startupCheckTimer?.cancel();
        _startupCheckTimer = null;
        _resetStallCounter();
      } else if (ref.read(isStartProvider)) {
        _lastPeriodicProbeAt = null;
        _scheduleStartupCheck();
      }
    });
    ref.listen(trafficsProvider, (_, next) {
      if (!_shouldRunDartMonitor() || _probing || _inCooldown()) return;
      final latest = next.list.lastOrNull;
      if (latest != null) {
        unawaited(recordTrafficTick(latest));
      }
    });
    ref.listen(profilesProvider, (prev, next) {
      if (_applyingFailoverSwitch) return;
      final id = ref.read(currentProfileIdProvider);
      if (id == null) return;
      final prevMap = prev?.getProfile(id)?.selectedMap;
      final nextMap = next.getProfile(id)?.selectedMap;
      if (!const MapEquality<String, String>().equals(prevMap, nextMap)) {
        _manualSelectionSeq++;
        _resetStallCounter();
        if (nextMap != null) {
          for (final proxy in nextMap.values) {
            _quarantinedUntil.remove(proxy);
          }
        }
        if (!ref.read(appVisibleProvider)) {
          _lastSwitchAt = null;
          _lastPeriodicProbeAt = null;
        }
      }
    });
  }

  bool _shouldRunDartMonitor() {
    if (!_enablePeriodicTimer || _disposed || !ref.mounted) return false;
    if (!ref.read(isStartProvider) || !ref.read(autoFailoverProvider)) {
      return false;
    }
    // On Android background, native BackgroundSmartFailoverModule takes over.
    if (system.isAndroid && !ref.read(appVisibleProvider)) return false;
    return true;
  }

  void _syncPeriodicTimer() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
    if (!_shouldRunDartMonitor()) return;
    _periodicTimer = Timer.periodic(_tickInterval, (_) {
      unawaited(_onPeriodicTick());
    });
  }

  void _scheduleStartupCheck() {
    _startupCheckTimer?.cancel();
    _startupCheckTimer = null;
    if (!_shouldRunDartMonitor()) return;
    _startupCheckTimer = Timer(_startupCheckDelay, () {
      unawaited(probeAndFailoverIfStalled());
    });
  }

  Future<void> _onPeriodicTick() async {
    if (!_shouldRunDartMonitor() || _probing || _inCooldown()) return;
    final resolved = _resolveTargetGroupAndCandidates();
    if (resolved == null) return;
    final now = _now();
    final lastProbe = _lastPeriodicProbeAt;
    final periodicDue =
        lastProbe == null ||
        now.difference(lastProbe) >= _periodicProbeInterval;
    final suspectDue =
        lastProbe == null || now.difference(lastProbe) >= _suspectProbeInterval;
    final stalled = detectStalledProxyInConnections(
      ref.read(requestsProvider).list,
      activeLeaf: resolved.currentPick,
      now: now,
    );
    if (!periodicDue && !(stalled && suspectDue)) return;
    _lastPeriodicProbeAt = now;
    await probeAndFailoverIfStalled(stalledSuspected: stalled);
  }

  void _resetStallCounter() {
    _consecutiveStallTicks = 0;
    if (!_disposed && ref.mounted && state.consecutiveStallTicks != 0) {
      state = state.copyWith(consecutiveStallTicks: 0);
    }
  }

  void _quarantine(String name, DateTime now) {
    if (name.isEmpty) return;
    _quarantinedUntil.removeWhere((_, until) => !now.isBefore(until));
    _quarantinedUntil[name] = now.add(failoverQuarantineTtl);
  }

  bool _isQuarantined(String name, DateTime now) {
    _quarantinedUntil.removeWhere((_, until) => !now.isBefore(until));
    final until = _quarantinedUntil[name];
    return until != null && now.isBefore(until);
  }

  Future<SmartFailoverOutcome> recordTrafficTick(
    Traffic traffic, {
    int? activeConnections,
  }) async {
    if (_disposed || !ref.mounted) return SmartFailoverOutcome.disabled;
    if (!ref.read(autoFailoverProvider) || !ref.read(isStartProvider)) {
      _resetStallCounter();
      return SmartFailoverOutcome.disabled;
    }
    if (traffic.down > 0) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    final open = activeConnections ?? ref.read(requestsProvider).activeCount;
    if (traffic.up <= 0 && open <= 0) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    _consecutiveStallTicks++;
    state = state.copyWith(consecutiveStallTicks: _consecutiveStallTicks);
    if (_consecutiveStallTicks < _stallTickThreshold) {
      return SmartFailoverOutcome.monitoring;
    }
    return probeAndFailoverIfStalled();
  }

  Future<SmartFailoverOutcome> probeAndFailoverIfStalled({
    bool stalledSuspected = false,
  }) async {
    if (_disposed || !ref.mounted) return SmartFailoverOutcome.disabled;
    if (!ref.read(autoFailoverProvider) || !ref.read(isStartProvider)) {
      _resetStallCounter();
      return SmartFailoverOutcome.disabled;
    }
    if (_probing) return SmartFailoverOutcome.busy;
    if (_inCooldown()) return SmartFailoverOutcome.cooldown;
    final resolved = _resolveTargetGroupAndCandidates();
    if (resolved == null) return SmartFailoverOutcome.noCandidates;
    final snapshot = (
      groupName: resolved.group.name,
      currentPick: resolved.currentPick,
      routeEpoch: _routeEpoch,
      manualSelectionSeq: _manualSelectionSeq,
    );
    _probing = true;
    state = state.copyWith(isProbing: true);
    try {
      return await _runProbeAndMaybeSwitch(
        snapshot: snapshot,
        candidates: resolved.candidates,
        testUrl: normalizeFailoverProbeUrl(resolved.testUrl),
        stalledSuspected: stalledSuspected,
      );
    } finally {
      _probing = false;
      if (!_disposed && ref.mounted && state.isProbing) {
        state = state.copyWith(isProbing: false);
      }
    }
  }

  Future<SmartFailoverOutcome> _runProbeAndMaybeSwitch({
    required _FailoverSnapshot snapshot,
    required List<Proxy> candidates,
    required String testUrl,
    required bool stalledSuspected,
  }) async {
    final firstDelay = await _probeDelay(snapshot.currentPick, testUrl);
    if (!_canCommitSwitch(snapshot)) return SmartFailoverOutcome.aborted;
    if (firstDelay > 0 &&
        firstDelay < failoverSlowDelayMs &&
        !stalledSuspected) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    if (_confirmDelay > Duration.zero) {
      await Future<void>.delayed(_confirmDelay);
    }
    if (!_canCommitSwitch(snapshot)) return SmartFailoverOutcome.aborted;
    final confirmedDelay = await _probeDelay(snapshot.currentPick, testUrl);
    if (!_canCommitSwitch(snapshot)) return SmartFailoverOutcome.aborted;
    if (confirmedDelay > 0 &&
        confirmedDelay < failoverSlowDelayMs &&
        !stalledSuspected) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    if (confirmedDelay <= 0 || stalledSuspected) {
      _quarantine(snapshot.currentPick, _now());
    }
    final picked = await _selectBestCandidate(
      snapshot: snapshot,
      candidates: candidates,
      testUrl: testUrl,
    );
    if (!_canCommitSwitch(snapshot)) return SmartFailoverOutcome.aborted;
    if (picked == null) {
      _resetStallCounter();
      return SmartFailoverOutcome.noHealthyCandidate;
    }
    if (!shouldSwitchForDegradedPing(
      confirmedDelay,
      picked.delay,
      stalledSuspected: stalledSuspected,
    )) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    return _commitSwitch(
      snapshot: snapshot,
      nextProxy: picked.name,
      testUrl: testUrl,
    );
  }

  Future<({String name, int delay})?> _selectBestCandidate({
    required _FailoverSnapshot snapshot,
    required List<Proxy> candidates,
    required String testUrl,
  }) async {
    final now = _now();
    final names = [
      for (final proxy in candidates)
        if (proxy.name != snapshot.currentPick) proxy.name,
    ];
    final tiers = orderFailoverCandidatesByAffinity(
      names,
      snapshot.currentPick,
    );
    final quarantinedByTier = <List<String>>[];
    for (final tier in tiers) {
      final clean = <String>[];
      final quarantined = <String>[];
      for (final name in tier) {
        (_isQuarantined(name, now) ? quarantined : clean).add(name);
      }
      quarantinedByTier.add(quarantined);
      final hit = await _probePoolInWaves(
        pool: clean,
        snapshot: snapshot,
        testUrl: testUrl,
        quarantined: false,
      );
      if (hit != null || !_canCommitSwitch(snapshot)) return hit;
    }
    for (final quarantined in quarantinedByTier) {
      final hit = await _probePoolInWaves(
        pool: quarantined,
        snapshot: snapshot,
        testUrl: testUrl,
        quarantined: true,
      );
      if (hit != null || !_canCommitSwitch(snapshot)) return hit;
    }
    return null;
  }

  Future<({String name, int delay})?> _probePoolInWaves({
    required List<String> pool,
    required _FailoverSnapshot snapshot,
    required String testUrl,
    required bool quarantined,
  }) async {
    if (pool.isEmpty) return null;
    String? bestName;
    var bestScore = 1 << 30;
    var bestRaw = 1 << 30;
    for (var start = 0; start < pool.length; start += _probeBatchSize) {
      if (!_canCommitSwitch(snapshot)) return null;
      final end = (start + _probeBatchSize).clamp(0, pool.length);
      final wave = pool.sublist(start, end);
      final results = await Future.wait([
        for (final name in wave) _probeDelay(name, testUrl),
      ]);
      if (!_canCommitSwitch(snapshot)) return null;
      String? waveFastName;
      var waveFastDelay = 1 << 30;
      for (var i = 0; i < wave.length; i++) {
        final name = wave[i];
        final delay = results[i];
        if (delay <= 0) {
          _quarantine(name, _now());
          continue;
        }
        if (delay < failoverFastCandidateMs && delay < waveFastDelay) {
          waveFastDelay = delay;
          waveFastName = name;
        }
        final score = delay + (quarantined ? failoverQuarantinePenaltyMs : 0);
        if (score < bestScore || (score == bestScore && delay < bestRaw)) {
          bestScore = score;
          bestRaw = delay;
          bestName = name;
        }
      }
      if (waveFastName != null) {
        return (name: waveFastName, delay: waveFastDelay);
      }
    }
    return bestName == null ? null : (name: bestName, delay: bestRaw);
  }

  Future<SmartFailoverOutcome> _commitSwitch({
    required _FailoverSnapshot snapshot,
    required String nextProxy,
    required String testUrl,
  }) async {
    _applyingFailoverSwitch = true;
    try {
      await _switchProxy(snapshot.groupName, nextProxy);
    } catch (error) {
      commonPrint.log(
        'smart failover switch failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return SmartFailoverOutcome.aborted;
    } finally {
      _applyingFailoverSwitch = false;
    }
    if (_disposed || !ref.mounted) return SmartFailoverOutcome.aborted;
    if (_currentPickForGroup(snapshot.groupName) != nextProxy) {
      return SmartFailoverOutcome.aborted;
    }
    await _alignMirroredGroups(
      switchedGroupName: snapshot.groupName,
      deadLeaf: snapshot.currentPick,
      nextLeaf: nextProxy,
      testUrl: testUrl,
    );
    final switchedAt = _now();
    _lastSwitchAt = switchedAt;
    _consecutiveStallTicks = 0;
    state = state.copyWith(
      consecutiveStallTicks: 0,
      lastSwitchAt: switchedAt,
      lastSwitchedGroup: snapshot.groupName,
      lastSwitchedFrom: snapshot.currentPick,
      lastSwitchedTo: nextProxy,
      switchCount: state.switchCount + 1,
    );
    return SmartFailoverOutcome.switched;
  }

  Future<void> _alignMirroredGroups({
    required String switchedGroupName,
    required String deadLeaf,
    required String nextLeaf,
    required String testUrl,
  }) async {
    if (_disposed || !ref.mounted) return;
    final allGroups = ref.read(groupsProvider);
    final groupNames = {for (final g in allGroups) g.name};
    final targets = switchedGroupName == GroupName.GLOBAL.name
        ? [
            for (final g in allGroups)
              if (g.name != switchedGroupName &&
                  g.type == GroupType.Selector &&
                  g.hidden != true &&
                  g.all.any((p) => p.name == nextLeaf))
                g,
          ]
        : [
            if (allGroups.getGroup(GroupName.GLOBAL.name) case final g?
                when g.type == GroupType.Selector &&
                    g.all.any((p) => p.name == nextLeaf))
              g,
          ];
    for (final target in targets) {
      if (_disposed || !ref.mounted) return;
      final current = _currentPickForGroup(target.name);
      if (current == nextLeaf ||
          failoverBuiltinOutbounds.contains(current.toUpperCase()) ||
          groupNames.contains(current)) {
        continue;
      }
      var shouldReplace =
          current.isEmpty ||
          current == deadLeaf ||
          _isQuarantined(current, _now());
      if (!shouldReplace) {
        final delay = await _probeDelay(current, testUrl);
        if (delay <= 0) {
          _quarantine(current, _now());
          shouldReplace = true;
        }
      }
      if (!shouldReplace || _disposed || !ref.mounted) continue;
      _applyingFailoverSwitch = true;
      try {
        await _switchProxy(target.name, nextLeaf);
      } catch (_) {
      } finally {
        _applyingFailoverSwitch = false;
      }
    }
  }

  bool _inCooldown() {
    final last = _lastSwitchAt;
    return last != null && _now().difference(last) < _cooldown;
  }

  bool _canCommitSwitch(_FailoverSnapshot snapshot) {
    if (_disposed || !ref.mounted) return false;
    if (!ref.read(autoFailoverProvider) || !ref.read(isStartProvider)) {
      return false;
    }
    if (system.isAndroid && !ref.read(appVisibleProvider)) {
      return false;
    }
    if (ref.read(patchClashConfigProvider.select((s) => s.mode)) ==
        Mode.direct) {
      return false;
    }
    if (_routeEpoch != snapshot.routeEpoch ||
        _manualSelectionSeq != snapshot.manualSelectionSeq) {
      return false;
    }
    if (_inCooldown()) return false;
    return _currentPickForGroup(snapshot.groupName) == snapshot.currentPick;
  }

  String _currentPickForGroup(String groupName) {
    final group = ref.read(groupsProvider).getGroup(groupName);
    if (group == null) return '';
    final selectedMap = ref.read(selectedMapProvider);
    return group.getCurrentSelectedName(selectedMap[groupName] ?? '');
  }

  ({Group group, String currentPick, List<Proxy> candidates, String testUrl})?
  _resolveTargetGroupAndCandidates() {
    final mode = ref.read(patchClashConfigProvider.select((s) => s.mode));
    if (mode == Mode.direct) return null;
    final allGroups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final current = resolvePrimarySelectorGroup(
      visible: ref.read(visibleGroupsStateProvider).value,
      allGroups: allGroups,
      selectedMap: selectedMap,
      preferGlobal: mode == Mode.global,
    );
    if (current == null || current.type != GroupType.Selector) return null;
    final groupNames = {for (final g in allGroups) g.name};
    final candidates = [
      for (final proxy in current.all)
        if (!failoverBuiltinOutbounds.contains(proxy.name.toUpperCase()) &&
            !groupNames.contains(proxy.name) &&
            !isDummyInfoProxyName(proxy.name))
          proxy,
    ];
    if (candidates.length < 2) return null;
    final currentPick = current.getCurrentSelectedName(
      selectedMap[current.name] ?? '',
    );
    if (currentPick.isEmpty ||
        !candidates.any((proxy) => proxy.name == currentPick)) {
      return null;
    }
    return (
      group: current,
      currentPick: currentPick,
      candidates: candidates,
      testUrl: ref.read(realTestUrlProvider(current.testUrl)),
    );
  }

  Future<int> _probeDelay(String proxyName, String testUrl) async {
    try {
      if (_delayProbe case final custom?) {
        return await custom(proxyName, testUrl);
      }
      final api = ref.read(coreHandlerProvider).api;
      final primary = await api.testDelay(
        proxyName,
        url: testUrl,
        timeout: _probeTimeoutMs,
        expected: expectedStatusForTestUrl(testUrl) ?? '204',
      );
      if (primary.value > 0) return primary.value;
      final fallbackUrl = fallbackFailoverProbeUrl(testUrl);
      if (fallbackUrl == testUrl) return primary.value;
      final retry = await api.testDelay(
        proxyName,
        url: fallbackUrl,
        timeout: _probeTimeoutMs,
        expected: '204',
      );
      return retry.value;
    } catch (_) {
      return delayTimedOutValue;
    }
  }

  Future<void> _switchProxy(String groupName, String proxyName) {
    if (_proxySwitcher case final custom?) {
      return custom(groupName, proxyName);
    }
    return ref
        .read(proxiesActionProvider.notifier)
        .changeProxy(groupName: groupName, proxyName: proxyName);
  }
}

final smartFailoverControllerProvider =
    NotifierProvider<SmartFailoverController, SmartFailoverState>(
      SmartFailoverController.new,
    );
