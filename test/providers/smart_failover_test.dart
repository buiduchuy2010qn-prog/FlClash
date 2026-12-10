import 'dart:async';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

Profile _profile(int id, {Map<String, String> selectedMap = const {}}) =>
    Profile(
      id: id,
      type: ProfileType.url,
      label: 'Profile $id',
      url: 'https://panel.example.com/sub/$id',
      selectedMap: selectedMap,
      autoUpdateDuration: Duration.zero,
    );

List<Group> _selectorGroups({String now = 'Node-A'}) => [
  Group(
    name: 'Proxy',
    type: GroupType.Selector,
    now: now,
    all: const [
      Proxy(name: 'DIRECT', type: 'Direct'),
      Proxy(name: 'REJECT', type: 'Reject'),
      Proxy(name: 'SubGroup', type: 'Selector'),
      Proxy(name: 'Node-A', type: 'Trojan'),
      Proxy(name: 'Node-B', type: 'Trojan'),
      Proxy(name: 'Node-C', type: 'Trojan'),
    ],
  ),
  const Group(
    name: 'SubGroup',
    type: GroupType.Selector,
    now: 'Sub-1',
    all: [Proxy(name: 'Sub-1', type: 'Trojan')],
  ),
];

class _FailoverHarness {
  _FailoverHarness({
    required this.container,
    required this.switched,
    required this.probed,
    required this.advanceClock,
  });

  final ProviderContainer container;
  final List<(String, String)> switched;
  final List<String> probed;
  final void Function(Duration delta) advanceClock;

  SmartFailoverController get controller =>
      container.read(smartFailoverControllerProvider.notifier);

  SmartFailoverState get state =>
      container.read(smartFailoverControllerProvider);
}

Future<_FailoverHarness> _createHarness({
  required FailoverDelayProbe delayProbe,
  FailoverProxySwitcher? customSwitcher,
  bool startVpn = true,
  bool enableFailover = true,
  bool autoDispose = true,
  Duration cooldown = const Duration(seconds: 45),
  int stallThreshold = 3,
}) async {
  var clock = DateTime(2026, 12, 10, 12);
  final switched = <(String, String)>[];
  final probed = <String>[];

  late final ProviderContainer container;
  container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(TestProfiles.new),
      smartFailoverControllerProvider.overrideWith(
        () => SmartFailoverController(
          now: () => clock,
          cooldown: cooldown,
          stallTickThreshold: stallThreshold,
          delayProbe: (name, url) {
            probed.add(name);
            return delayProbe(name, url);
          },
          proxySwitcher: (group, proxy) async {
            switched.add((group, proxy));
            if (customSwitcher != null) {
              await customSwitcher(group, proxy);
              return;
            }
            final current = container.read(currentProfileProvider);
            if (current != null) {
              final nextMap = Map<String, String>.from(current.selectedMap)
                ..[group] = proxy;
              container
                  .read(profilesProvider.notifier)
                  .put(current.copyWith(selectedMap: nextMap));
            }
          },
        ),
      ),
    ],
  );
  container.listen(configProvider, (_, _) {});
  container.listen(smartFailoverControllerProvider, (_, _) {});
  if (autoDispose) {
    addTearDown(container.dispose);
  }

  final profile = _profile(1, selectedMap: const {'Proxy': 'Node-A'});
  container.read(profilesProvider.notifier).put(profile);
  container.read(currentProfileIdProvider.notifier).value = profile.id;
  container.read(groupsProvider.notifier).value = _selectorGroups();
  if (startVpn) {
    container.read(runTimeProvider.notifier).value = 1000;
  }
  await container.read(autoFailoverProvider.notifier).ensureHydrated();
  if (enableFailover) {
    container.read(autoFailoverProvider.notifier).setEnabled(true);
  }
  return _FailoverHarness(
    container: container,
    switched: switched,
    probed: probed,
    advanceClock: (delta) => clock = clock.add(delta),
  );
}

void main() {
  setUp(() async {
    await mockPreferences();
  });

  test('defaults OFF and requires opt-in with VPN running', () async {
    final harness = await _createHarness(
      enableFailover: false,
      delayProbe: (_, _) async => -1,
    );

    expect(harness.container.read(autoFailoverProvider), isFalse);
    final offOutcome = await harness.controller.recordTrafficTick(
      const Traffic(up: 512, down: 0),
      activeConnections: 2,
    );
    expect(offOutcome, SmartFailoverOutcome.disabled);

    harness.container.read(autoFailoverProvider.notifier).setEnabled(true);
    harness.container.read(runTimeProvider.notifier).value = null;
    final stoppedOutcome = await harness.controller.recordTrafficTick(
      const Traffic(up: 512, down: 0),
      activeConnections: 2,
    );
    expect(stoppedOutcome, SmartFailoverOutcome.disabled);
    expect(harness.probed, isEmpty);
    expect(harness.switched, isEmpty);
  });

  test('ignores idle ticks, resets on downlink, switches to fastest backup, '
      'and enforces cooldown', () async {
    final delays = {'Node-A': -1, 'Node-B': 180, 'Node-C': 65};
    final harness = await _createHarness(
      delayProbe: (name, _) async => delays[name] ?? -1,
    );

    expect(
      await harness.controller.recordTrafficTick(
        const Traffic(up: 0, down: 0),
        activeConnections: 0,
      ),
      SmartFailoverOutcome.currentHealthy,
    );
    expect(
      await harness.controller.recordTrafficTick(
        const Traffic(up: 256, down: 0),
        activeConnections: 1,
      ),
      SmartFailoverOutcome.monitoring,
    );
    expect(harness.state.consecutiveStallTicks, 1);

    expect(
      await harness.controller.recordTrafficTick(
        const Traffic(up: 256, down: 1024),
        activeConnections: 1,
      ),
      SmartFailoverOutcome.currentHealthy,
    );
    expect(harness.state.consecutiveStallTicks, 0);

    expect(
      await harness.controller.recordTrafficTick(
        const Traffic(up: 256, down: 0),
        activeConnections: 1,
      ),
      SmartFailoverOutcome.monitoring,
    );
    expect(
      await harness.controller.recordTrafficTick(
        const Traffic(up: 256, down: 0),
        activeConnections: 1,
      ),
      SmartFailoverOutcome.monitoring,
    );
    final outcome = await harness.controller.recordTrafficTick(
      const Traffic(up: 256, down: 0),
      activeConnections: 1,
    );

    expect(outcome, SmartFailoverOutcome.switched);
    expect(harness.probed, ['Node-A', 'Node-B', 'Node-C']);
    expect(harness.switched, [('Proxy', 'Node-C')]);
    expect(harness.state.lastSwitchedFrom, 'Node-A');
    expect(harness.state.lastSwitchedTo, 'Node-C');
    expect(harness.state.switchCount, 1);

    harness.advanceClock(const Duration(seconds: 20));
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.cooldown,
    );

    harness.advanceClock(const Duration(seconds: 30));
    delays['Node-C'] = 42;
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.currentHealthy,
    );
    expect(harness.switched.length, 1);
  });

  test('aborts in-flight probe when user changes selection manually', () async {
    final gate = Completer<int>();
    final harness = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) {
        if (name == 'Node-A') return gate.future;
        return Future.value(40);
      },
    );

    final pending = harness.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.busy,
    );

    final current = harness.container.read(currentProfileProvider)!;
    harness.container
        .read(profilesProvider.notifier)
        .put(current.copyWith(selectedMap: const {'Proxy': 'Node-B'}));
    harness.container
        .read(profilesProvider.notifier)
        .put(current.copyWith(selectedMap: const {'Proxy': 'Node-A'}));

    gate.complete(-1);
    expect(await pending, SmartFailoverOutcome.aborted);
    expect(harness.switched, isEmpty);
  });

  test('aborts probe on VPN restart or failover toggle OFF', () async {
    final restartGate = Completer<int>();
    final harness = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) {
        if (name == 'Node-A') return restartGate.future;
        return Future.value(35);
      },
    );

    final pendingRestart = harness.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    harness.container.read(runTimeProvider.notifier).value = null;
    harness.container.read(runTimeProvider.notifier).value = 2000;
    restartGate.complete(-1);

    expect(await pendingRestart, SmartFailoverOutcome.aborted);
    expect(harness.switched, isEmpty);

    final disableGate = Completer<int>();
    final harness2 = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) {
        if (name == 'Node-A') return disableGate.future;
        return Future.value(35);
      },
    );
    final pendingDisable = harness2.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    harness2.container.read(autoFailoverProvider.notifier).setEnabled(false);
    disableGate.complete(-1);

    expect(await pendingDisable, SmartFailoverOutcome.aborted);
    expect(harness2.switched, isEmpty);
  });

  test('aborts in-flight probe when active profile changes', () async {
    final gate = Completer<int>();
    final harness = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) {
        if (name == 'Node-A') return gate.future;
        return Future.value(30);
      },
    );

    final profile2 = _profile(2, selectedMap: const {'Proxy': 'Node-A'});
    harness.container.read(profilesProvider.notifier).put(profile2);

    final pending = harness.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    harness.container.read(currentProfileIdProvider.notifier).value =
        profile2.id;
    gate.complete(-1);

    expect(await pending, SmartFailoverOutcome.aborted);
    expect(harness.switched, isEmpty);
  });

  test('aborts without cooldown when switcher rolls back selection', () async {
    final harness = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) async => name == 'Node-A' ? -1 : 45,
      customSwitcher: (_, _) async {},
    );

    final outcome = await harness.controller.probeAndFailoverIfStalled();
    expect(outcome, SmartFailoverOutcome.aborted);
    expect(harness.state.switchCount, 0);
    expect(harness.state.lastSwitchAt, isNull);

    final retryOutcome = await harness.controller.probeAndFailoverIfStalled();
    expect(retryOutcome, SmartFailoverOutcome.aborted);
    expect(harness.switched.length, 2);
  });

  test('skips failover in Mode.direct and aborts on mode switch', () async {
    final harness = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) async => name == 'Node-A' ? -1 : 35,
    );
    harness.container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(mode: Mode.direct));
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.noCandidates,
    );
    expect(harness.probed, isEmpty);

    harness.container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(mode: Mode.rule));
    final gate = Completer<int>();
    final harness2 = await _createHarness(
      stallThreshold: 1,
      delayProbe: (name, _) {
        if (name == 'Node-A') return gate.future;
        return Future.value(35);
      },
    );
    final pending = harness2.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    harness2.container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(mode: Mode.direct));
    gate.complete(-1);

    expect(await pending, SmartFailoverOutcome.aborted);
    expect(harness2.switched, isEmpty);
  });

  test('aborts cleanly if container is disposed during probe', () async {
    final gate = Completer<int>();
    final harness = await _createHarness(
      stallThreshold: 1,
      autoDispose: false,
      delayProbe: (name, _) {
        if (name == 'Node-A') return gate.future;
        return Future.value(35);
      },
    );

    final pending = harness.controller.probeAndFailoverIfStalled();
    await Future<void>.delayed(Duration.zero);
    harness.container.dispose();
    gate.complete(-1);

    expect(await pending, SmartFailoverOutcome.aborted);
    expect(harness.switched, isEmpty);
  });
}
