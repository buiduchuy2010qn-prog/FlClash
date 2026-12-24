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
  Duration confirmDelay = Duration.zero,
  int stallThreshold = 3,
  List<Group>? groups,
  Map<String, String> selectedMap = const {'Proxy': 'Node-A'},
  Mode mode = Mode.rule,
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
          confirmDelay: confirmDelay,
          enablePeriodicTimer: false,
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

  final profile = _profile(1, selectedMap: selectedMap);
  container.read(profilesProvider.notifier).put(profile);
  container.read(currentProfileIdProvider.notifier).value = profile.id;
  container.read(groupsProvider.notifier).value = groups ?? _selectorGroups();
  if (mode != Mode.rule) {
    container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(mode: mode));
  }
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
    expect(harness.probed, ['Node-A', 'Node-A', 'Node-B', 'Node-C']);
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

  test('double-confirmation avoids false failover on transient drop', () async {
    var nodeACalls = 0;
    final harness = await _createHarness(
      delayProbe: (name, _) async {
        if (name == 'Node-A') {
          nodeACalls++;
          return nodeACalls == 1 ? -1 : 95;
        }
        return 40;
      },
    );

    final outcome = await harness.controller.probeAndFailoverIfStalled();
    expect(outcome, SmartFailoverOutcome.currentHealthy);
    expect(harness.probed, ['Node-A', 'Node-A']);
    expect(harness.switched, isEmpty);
  });

  test(
    'degraded ping switches only when candidate is <650ms and >=300ms faster',
    () async {
      final delays = {'Node-A': 1400, 'Node-B': 720, 'Node-C': 680};
      final harness = await _createHarness(
        delayProbe: (name, _) async => delays[name] ?? -1,
      );

      expect(
        await harness.controller.probeAndFailoverIfStalled(),
        SmartFailoverOutcome.currentHealthy,
      );
      expect(harness.switched, isEmpty);

      delays['Node-C'] = 420;
      expect(
        await harness.controller.probeAndFailoverIfStalled(),
        SmartFailoverOutcome.switched,
      );
      expect(harness.switched, [('Proxy', 'Node-C')]);
    },
  );

  test('3-minute quarantine penalizes failed node by +1500ms', () async {
    final delays = {'Node-A': -1, 'Node-B': 180, 'Node-C': 220};
    final harness = await _createHarness(
      cooldown: Duration.zero,
      delayProbe: (name, _) async => delays[name] ?? -1,
    );

    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.switched,
    );
    expect(harness.switched.last, ('Proxy', 'Node-B'));

    delays['Node-A'] = 50;
    delays['Node-B'] = -1;
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.switched,
    );
    expect(harness.switched.last, ('Proxy', 'Node-C'));

    harness.advanceClock(const Duration(minutes: 4));
    delays['Node-C'] = -1;
    delays['Node-B'] = 300;
    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.switched,
    );
    expect(harness.switched.last, ('Proxy', 'Node-A'));
  });

  test(
    'filters dummy info banners, preserves carrier affinity, and early-exits wave 1',
    () async {
      const group = Group(
        name: 'Proxy',
        type: GroupType.Selector,
        now: 'SG-TikTok-01',
        all: [
          Proxy(name: 'Hạn sử dụng: 2026-12-31', type: 'Trojan'),
          Proxy(name: 'Traffic còn lại: 90GB', type: 'Trojan'),
          Proxy(name: 'SG-TikTok-01', type: 'Trojan'),
          Proxy(name: 'US-Standard-01', type: 'Trojan'),
          Proxy(name: 'VN-LQ-01', type: 'Trojan'),
          Proxy(name: 'SG-TikTok-02', type: 'Trojan'),
          Proxy(name: 'JP-Standard-02', type: 'Trojan'),
          Proxy(name: 'HK-Standard-03', type: 'Trojan'),
        ],
      );
      final delays = {
        'SG-TikTok-01': -1,
        'SG-TikTok-02': 95,
        'VN-LQ-01': 110,
        'US-Standard-01': 80,
        'JP-Standard-02': 50,
        'HK-Standard-03': 40,
      };
      final harness = await _createHarness(
        groups: [group],
        selectedMap: const {'Proxy': 'SG-TikTok-01'},
        delayProbe: (name, _) async => delays[name] ?? -1,
      );

      expect(
        await harness.controller.probeAndFailoverIfStalled(),
        SmartFailoverOutcome.switched,
      );
      expect(harness.probed, isNot(contains('Hạn sử dụng: 2026-12-31')));
      expect(harness.probed, isNot(contains('Traffic còn lại: 90GB')));
      expect(harness.probed, isNot(contains('HK-Standard-03')));
      expect(harness.switched.last, ('Proxy', 'SG-TikTok-02'));
    },
  );

  test('Mode.global priority aligns mirrored selector groups', () async {
    const groups = [
      Group(
        name: 'GLOBAL',
        type: GroupType.Selector,
        now: 'Node-A',
        all: [
          Proxy(name: 'DIRECT', type: 'Direct'),
          Proxy(name: 'Node-A', type: 'Trojan'),
          Proxy(name: 'Node-B', type: 'Trojan'),
        ],
      ),
      Group(
        name: 'Proxy',
        type: GroupType.Selector,
        now: 'Node-A',
        all: [
          Proxy(name: 'Node-A', type: 'Trojan'),
          Proxy(name: 'Node-B', type: 'Trojan'),
        ],
      ),
    ];
    final harness = await _createHarness(
      groups: groups,
      mode: Mode.global,
      selectedMap: const {'GLOBAL': 'Node-A', 'Proxy': 'Node-A'},
      delayProbe: (name, _) async => name == 'Node-A' ? -1 : 75,
    );

    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.switched,
    );
    expect(harness.switched, [('GLOBAL', 'Node-B'), ('Proxy', 'Node-B')]);
  });

  test('external background selection sync clears cooldown and unquarantines '
      'selected node on resume', () async {
    final delays = {'Node-A': -1, 'Node-B': 90, 'Node-C': 120};
    final harness = await _createHarness(
      cooldown: const Duration(seconds: 45),
      delayProbe: (name, _) async => delays[name] ?? -1,
    );

    expect(
      await harness.controller.probeAndFailoverIfStalled(),
      SmartFailoverOutcome.switched,
    );
    expect(harness.switched.last, ('Proxy', 'Node-B'));

    // App goes to background and native failover switches to Node-A after it recovers.
    harness.container.read(appVisibleProvider.notifier).value = false;
    final current = harness.container.read(currentProfileProvider)!;
    harness.container
        .read(profilesProvider.notifier)
        .put(current.copyWith(selectedMap: const {'Proxy': 'Node-A'}));
    harness.container.read(groupsProvider.notifier).value = _selectorGroups(
      now: 'Node-A',
    );

    // App resumes within the original 45s cooldown window; Node-A stalls again.
    harness.advanceClock(const Duration(seconds: 10));
    harness.container.read(appVisibleProvider.notifier).value = true;
    delays['Node-A'] = -1;
    delays['Node-B'] = 70;

    final outcome = await harness.controller.probeAndFailoverIfStalled();
    expect(outcome, SmartFailoverOutcome.switched);
    expect(harness.switched.last, ('Proxy', 'Node-B'));
  });

  test(
    'helper rules: affinity tags, probe URLs, and push-safe stall detection',
    () {
      expect(classifyCarrierPlanTag('Vina-TikTok-01'), 'tiktok');
      expect(classifyCarrierPlanTag('VN-LienQuan-02'), 'lienquan');
      expect(classifyCarrierPlanTag('MyTV-01'), 'mytv');
      expect(classifyCarrierPlanTag('VN-Standard-01'), isEmpty);

      final tiers = orderFailoverCandidatesByAffinity(const [
        'US-Std',
        'VN-LQ-1',
        'SG-TikTok-2',
        'JP-YouTube-1',
      ], 'SG-TikTok-1');
      expect(tiers, [
        ['SG-TikTok-2'],
        ['VN-LQ-1', 'JP-YouTube-1'],
        ['US-Std'],
      ]);

      expect(
        normalizeFailoverProbeUrl('http://www.gstatic.com/generate_204'),
        'https://www.gstatic.com/generate_204',
      );
      expect(
        fallbackFailoverProbeUrl('https://www.gstatic.com/generate_204'),
        'https://cp.cloudflare.com/generate_204',
      );
      expect(
        fallbackFailoverProbeUrl('https://cp.cloudflare.com/generate_204'),
        'https://www.gstatic.com/generate_204',
      );

      final now = DateTime(2026, 12, 11, 12, 0, 30);
      final pushOnly = [
        TrackerInfo(
          id: 1,
          upload: 1200,
          download: 0,
          start: now.subtract(const Duration(seconds: 25)),
          metadata: const Metadata(
            host: 'mtalk.google.com',
            destinationPort: '5228',
          ),
          chains: const ['Node-A', 'Proxy'],
          rule: 'MATCH',
          rulePayload: '',
        ),
      ];
      expect(
        detectStalledProxyInConnections(
          pushOnly,
          activeLeaf: 'Node-A',
          now: now,
        ),
        isFalse,
      );

      final stalledHttps = [
        ...pushOnly,
        TrackerInfo(
          id: 2,
          upload: 2048,
          download: 0,
          start: now.subtract(const Duration(seconds: 20)),
          metadata: const Metadata(
            host: 'api.example.com',
            destinationPort: '443',
          ),
          chains: const ['Node-A', 'Proxy'],
          rule: 'MATCH',
          rulePayload: '',
        ),
        TrackerInfo(
          id: 3,
          upload: 1024,
          download: 0,
          start: now.subtract(const Duration(seconds: 20)),
          metadata: const Metadata(
            host: 'cdn.example.com',
            destinationPort: '443',
          ),
          chains: const ['Node-A', 'Proxy'],
          rule: 'MATCH',
          rulePayload: '',
        ),
      ];
      expect(
        detectStalledProxyInConnections(
          stalledHttps,
          activeLeaf: 'Node-A',
          now: now,
        ),
        isTrue,
      );
    },
  );

  test(
    'runTimeProvider ticking every second while VPN runs does not reset stall counter or abort probes',
    () async {
      late final _FailoverHarness harness;
      harness = await _createHarness(
        enableFailover: true,
        stallThreshold: 3,
        delayProbe: (name, _) async {
          // Simulate 1s foreground runtime tick occurring mid-probe.
          final cur = harness.container.read(runTimeProvider) ?? 0;
          harness.container.read(runTimeProvider.notifier).value = cur + 1000;
          if (name == 'Node-A') return -1;
          if (name == 'Node-B') return 95;
          return 220;
        },
      );

      // 3 consecutive stall ticks interleaved with 1s runTimeProvider updates.
      harness.container.read(runTimeProvider.notifier).value = 2000;
      expect(
        await harness.controller.recordTrafficTick(
          const Traffic(up: 512, down: 0),
          activeConnections: 2,
        ),
        SmartFailoverOutcome.monitoring,
      );
      harness.container.read(runTimeProvider.notifier).value = 3000;
      expect(
        await harness.controller.recordTrafficTick(
          const Traffic(up: 512, down: 0),
          activeConnections: 2,
        ),
        SmartFailoverOutcome.monitoring,
      );
      harness.container.read(runTimeProvider.notifier).value = 4000;
      final outcome = await harness.controller.recordTrafficTick(
        const Traffic(up: 512, down: 0),
        activeConnections: 2,
      );

      expect(outcome, SmartFailoverOutcome.switched);
      expect(harness.switched, contains(('Proxy', 'Node-B')));
    },
  );
}
