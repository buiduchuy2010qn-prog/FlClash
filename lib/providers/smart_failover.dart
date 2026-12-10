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

const _builtinOutbounds = {
  'DIRECT',
  'REJECT',
  'REJECT-DROP',
  'PASS',
  'COMPATIBLE',
};
const _maxCandidateProbes = 10;

class SmartFailoverController extends Notifier<SmartFailoverState> {
  SmartFailoverController({
    DateTime Function()? now,
    Duration cooldown = const Duration(seconds: 45),
    int stallTickThreshold = 3,
    FailoverDelayProbe? delayProbe,
    FailoverProxySwitcher? proxySwitcher,
  }) : _now = now ?? DateTime.now,
       _cooldown = cooldown,
       _stallTickThreshold = stallTickThreshold < 1 ? 1 : stallTickThreshold,
       _delayProbe = delayProbe,
       _proxySwitcher = proxySwitcher;

  final DateTime Function() _now;
  final Duration _cooldown;
  final int _stallTickThreshold;
  final FailoverDelayProbe? _delayProbe;
  final FailoverProxySwitcher? _proxySwitcher;

  var _disposed = false;
  var _probing = false;
  var _applyingFailoverSwitch = false;
  var _consecutiveStallTicks = 0;
  var _routeEpoch = 0;
  var _manualSelectionSeq = 0;
  DateTime? _lastSwitchAt;

  @visibleForTesting
  int get routeEpoch => _routeEpoch;

  @visibleForTesting
  int get manualSelectionSeq => _manualSelectionSeq;

  @override
  SmartFailoverState build() {
    _disposed = false;
    _probing = false;
    _applyingFailoverSwitch = false;
    _consecutiveStallTicks = 0;
    _routeEpoch = 0;
    _manualSelectionSeq = 0;
    _lastSwitchAt = null;
    ref.onDispose(() {
      _disposed = true;
    });
    ref.listen(runTimeProvider, (prev, next) {
      if (prev != next) {
        _routeEpoch++;
        _resetStallCounter();
      }
    });
    ref.listen(currentProfileIdProvider, (prev, next) {
      if (prev != next) {
        _routeEpoch++;
        _resetStallCounter();
      }
    });
    ref.listen(patchClashConfigProvider.select((state) => state.mode), (
      prev,
      next,
    ) {
      if (prev != next) {
        _routeEpoch++;
        _resetStallCounter();
      }
    });
    ref.listen(autoFailoverProvider, (_, next) {
      if (!next) {
        _resetStallCounter();
      }
    });
    ref.listen(profilesProvider, (prev, next) {
      if (_applyingFailoverSwitch) {
        return;
      }
      final id = ref.read(currentProfileIdProvider);
      if (id == null) {
        return;
      }
      final prevMap = prev?.getProfile(id)?.selectedMap;
      final nextMap = next.getProfile(id)?.selectedMap;
      if (!const MapEquality<String, String>().equals(prevMap, nextMap)) {
        _manualSelectionSeq++;
        _resetStallCounter();
      }
    });
    ref.listen(trafficsProvider, (_, next) {
      final latest = next.list.lastOrNull;
      if (latest == null) {
        return;
      }
      final openCount = ref.read(requestsProvider).activeCount;
      unawaited(recordTrafficTick(latest, activeConnections: openCount));
    });
    return const SmartFailoverState();
  }

  void _resetStallCounter() {
    _consecutiveStallTicks = 0;
    if (!_disposed && ref.mounted && state.consecutiveStallTicks != 0) {
      state = state.copyWith(consecutiveStallTicks: 0);
    }
  }

  Future<SmartFailoverOutcome> recordTrafficTick(
    Traffic traffic, {
    int? activeConnections,
  }) async {
    if (_disposed || !ref.mounted) {
      return SmartFailoverOutcome.disabled;
    }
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

  Future<SmartFailoverOutcome> probeAndFailoverIfStalled() async {
    if (_disposed || !ref.mounted) {
      return SmartFailoverOutcome.disabled;
    }
    if (!ref.read(autoFailoverProvider) || !ref.read(isStartProvider)) {
      _resetStallCounter();
      return SmartFailoverOutcome.disabled;
    }
    if (_probing) {
      return SmartFailoverOutcome.busy;
    }
    if (_inCooldown()) {
      return SmartFailoverOutcome.cooldown;
    }
    final resolved = _resolveTargetGroupAndCandidates();
    if (resolved == null) {
      return SmartFailoverOutcome.noCandidates;
    }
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
        testUrl: resolved.testUrl,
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
  }) async {
    final currentDelay = await _probeDelay(snapshot.currentPick, testUrl);
    if (!_canCommitSwitch(snapshot)) {
      return SmartFailoverOutcome.aborted;
    }
    if (currentDelay > 0) {
      _resetStallCounter();
      return SmartFailoverOutcome.currentHealthy;
    }
    final backups = [
      for (final proxy in candidates)
        if (proxy.name != snapshot.currentPick) proxy,
    ].take(_maxCandidateProbes);
    String? bestName;
    int? bestDelay;
    for (final proxy in backups) {
      final delay = await _probeDelay(proxy.name, testUrl);
      if (!_canCommitSwitch(snapshot)) {
        return SmartFailoverOutcome.aborted;
      }
      if (delay > 0 && (bestDelay == null || delay < bestDelay)) {
        bestDelay = delay;
        bestName = proxy.name;
      }
    }
    if (bestName == null) {
      _resetStallCounter();
      return SmartFailoverOutcome.noHealthyCandidate;
    }
    if (!_canCommitSwitch(snapshot)) {
      return SmartFailoverOutcome.aborted;
    }
    return _commitSwitch(snapshot: snapshot, nextProxy: bestName);
  }

  Future<SmartFailoverOutcome> _commitSwitch({
    required _FailoverSnapshot snapshot,
    required String nextProxy,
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
    if (_disposed || !ref.mounted) {
      return SmartFailoverOutcome.aborted;
    }
    if (_currentPickForGroup(snapshot.groupName) != nextProxy) {
      return SmartFailoverOutcome.aborted;
    }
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

  bool _inCooldown() {
    final last = _lastSwitchAt;
    if (last == null) {
      return false;
    }
    return _now().difference(last) < _cooldown;
  }

  bool _canCommitSwitch(_FailoverSnapshot snapshot) {
    if (_disposed || !ref.mounted) {
      return false;
    }
    if (!ref.read(autoFailoverProvider)) {
      return false;
    }
    if (!ref.read(isStartProvider)) {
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
    if (_inCooldown()) {
      return false;
    }
    return _currentPickForGroup(snapshot.groupName) == snapshot.currentPick;
  }

  String _currentPickForGroup(String groupName) {
    final group = ref.read(groupsProvider).getGroup(groupName);
    if (group == null) {
      return '';
    }
    final selectedMap = ref.read(selectedMapProvider);
    return group.getCurrentSelectedName(selectedMap[groupName] ?? '');
  }

  ({Group group, String currentPick, List<Proxy> candidates, String testUrl})?
  _resolveTargetGroupAndCandidates() {
    if (ref.read(patchClashConfigProvider.select((s) => s.mode)) ==
        Mode.direct) {
      return null;
    }
    final allGroups = ref.read(groupsProvider);
    if (allGroups.isEmpty) {
      return null;
    }
    final visible = ref.read(visibleGroupsStateProvider).value;
    final selectedMap = ref.read(selectedMapProvider);
    final seed =
        visible.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        allGroups.firstWhereOrNull((g) => g.type == GroupType.Selector);
    if (seed == null) {
      return null;
    }
    var current = allGroups.getGroup(seed.name) ?? seed;
    final visited = <String>{current.name};
    for (var i = 0; i < 8; i++) {
      final pick = current.getCurrentSelectedName(
        selectedMap[current.name] ?? '',
      );
      if (pick.isEmpty || visited.contains(pick)) {
        break;
      }
      final next = allGroups.getGroup(pick);
      if (next == null || next.type != GroupType.Selector) {
        break;
      }
      visited.add(pick);
      current = next;
    }
    if (current.type != GroupType.Selector) {
      return null;
    }
    final groupNames = {for (final g in allGroups) g.name};
    final candidates = [
      for (final proxy in current.all)
        if (!_builtinOutbounds.contains(proxy.name.toUpperCase()) &&
            !groupNames.contains(proxy.name))
          proxy,
    ];
    if (candidates.length < 2) {
      return null;
    }
    final currentPick = current.getCurrentSelectedName(
      selectedMap[current.name] ?? '',
    );
    if (currentPick.isEmpty ||
        !candidates.any((proxy) => proxy.name == currentPick)) {
      return null;
    }
    final testUrl = ref.read(realTestUrlProvider(current.testUrl));
    return (
      group: current,
      currentPick: currentPick,
      candidates: candidates,
      testUrl: testUrl,
    );
  }

  Future<int> _probeDelay(String proxyName, String testUrl) async {
    try {
      if (_delayProbe case final custom?) {
        return await custom(proxyName, testUrl);
      }
      final timeout = ref.read(appSettingProvider).delayTestTimeout;
      final result = await ref
          .read(coreHandlerProvider)
          .api
          .testDelay(
            proxyName,
            url: testUrl,
            timeout: timeout,
            expected: expectedStatusForTestUrl(testUrl),
          );
      return result.value;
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
