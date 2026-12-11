import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

const _generate204Url = 'https://www.gstatic.com/generate_204';

Future<DelayResult> _anyDelayCall(MockCoreApi api) => api.testDelay(
  any(),
  url: any(named: 'url'),
  timeout: any(named: 'timeout'),
  expected: any(named: 'expected'),
  abort: any(named: 'abort'),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CoreMocks mocks;

  setUpAll(() {
    loadAppLocalizations(const Locale('en'));
  });

  setUp(() async {
    await mockPreferences();
    mocks = coreMocks();
  });

  group('expectedStatusForTestUrl', () {
    test('returns 204 for generate_204 endpoints and null otherwise', () {
      expect(
        expectedStatusForTestUrl('https://www.gstatic.com/generate_204'),
        '204',
      );
      expect(
        expectedStatusForTestUrl('http://cp.cloudflare.com/generate_204?v=1'),
        '204',
      );
      expect(expectedStatusForTestUrl('https://example.com/health'), isNull);
      expect(expectedStatusForTestUrl('   '), isNull);
    });
  });

  group('TaskPool live concurrency resize', () {
    test('raising concurrency wakes queued tasks and lowering caps', () async {
      final pool = TaskPool(2);
      final gates = List.generate(5, (_) => Completer<void>());
      var active = 0;
      var peak = 0;
      final started = <int>[];

      final futures = <Future<void>>[];
      for (var i = 0; i < 5; i++) {
        final index = i;
        futures.add(
          pool.run(() async {
            started.add(index);
            active++;
            if (active > peak) peak = active;
            await gates[index].future;
            active--;
          }),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(started, [0, 1]);
      expect(peak, 2);

      pool.concurrency = 4;
      await Future<void>.delayed(Duration.zero);
      expect(started, [0, 1, 2, 3]);
      expect(peak, 4);

      pool.concurrency = 1;
      gates[0].complete();
      gates[1].complete();
      await Future<void>.delayed(Duration.zero);
      // 2 tasks are still active (2 & 3), above new limit 1, so task 4 waits.
      expect(started, [0, 1, 2, 3]);

      gates[2].complete();
      gates[3].complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, [0, 1, 2, 3, 4]);

      gates[4].complete();
      await Future.wait(futures);
      expect(active, 0);
    });
  });

  group('ProxiesAction Wave C ping accuracy', () {
    ProviderContainer buildContainer({int? concurrencyOverride}) {
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          profilesProvider.overrideWith(() => TestProfiles(const [])),
          if (concurrencyOverride != null)
            delayTestConcurrencyProvider.overrideWithValue(concurrencyOverride),
        ],
      );
      addTearDown(container.dispose);
      container.read(initProvider.notifier).value = true;
      container.read(runTimeProvider.notifier).value = 1;
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(testUrl: _generate204Url);
      return container;
    }

    test('caps concurrent probes using delayTestConcurrencyProvider', () async {
      final container = buildContainer(concurrencyOverride: 4);
      final completers = <Completer<DelayResult>>[];
      var active = 0;
      var maxActive = 0;
      final recordedExpected = <String?>[];

      when(() => _anyDelayCall(mocks.api)).thenAnswer((invocation) {
        recordedExpected.add(invocation.namedArguments[#expected] as String?);
        final completer = Completer<DelayResult>();
        completers.add(completer);
        active++;
        if (active > maxActive) maxActive = active;
        unawaited(
          completer.future.whenComplete(() {
            active--;
          }),
        );
        return completer.future;
      });

      final proxies = List.generate(
        8,
        (i) => Proxy(name: 'Node-$i', type: 'ss'),
      );
      final done = container
          .read(proxiesActionProvider.notifier)
          .delayTest(proxies, _generate204Url);

      await Future<void>.delayed(Duration.zero);
      expect(maxActive, 4);
      expect(completers, hasLength(4));

      for (var i = 0; i < 4; i++) {
        completers[i].complete(
          DelayResult(name: 'Node-$i', url: _generate204Url, value: 42 + i),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(maxActive, 4);
      expect(completers, hasLength(8));

      for (var i = 4; i < 8; i++) {
        completers[i].complete(
          DelayResult(name: 'Node-$i', url: _generate204Url, value: 50 + i),
        );
      }
      await done;

      expect(maxActive, 4);
      expect(recordedExpected, everyElement('204'));
    });

    test('clears stale green ping on non-unavailable probe failure', () async {
      final container = buildContainer();
      final actions = container.read(proxiesActionProvider.notifier);
      const proxy = Proxy(name: 'SG-01', type: 'vmess');

      actions.setDelay(
        const Delay(name: 'SG-01', url: _generate204Url, value: 38),
      );
      expect(
        container.read(delayDataSourceProvider)[_generate204Url]?['SG-01'],
        38,
      );

      when(() => _anyDelayCall(mocks.api)).thenAnswer(
        (_) => Future<DelayResult>.error(
          const CoreMethodException(code: 'timeout', message: 'timed out'),
        ),
      );

      await actions.delayTest(const [proxy], _generate204Url);
      expect(
        container.read(delayDataSourceProvider)[_generate204Url]?['SG-01'],
        delayTimedOutValue,
      );
    });

    test('auto-sorts proxies by delay when autoSortAfterDelayTest and restores '
        'previous sortType on toggle-off', () async {
      final container = buildContainer();
      container
          .read(proxiesStyleSettingProvider.notifier)
          .update((state) => state.copyWith(sortType: ProxiesSortType.name));
      await container
          .read(autoSortAfterDelayTestProvider.notifier)
          .ensureHydrated();
      container.read(autoSortAfterDelayTestProvider.notifier).value = true;
      expect(
        container.read(proxiesStyleSettingProvider).sortType,
        ProxiesSortType.name,
      );

      when(() => _anyDelayCall(mocks.api)).thenAnswer((invocation) async {
        final name = invocation.positionalArguments[0] as String;
        final url = invocation.namedArguments[#url] as String;
        return DelayResult(name: name, url: url, value: 25);
      });

      await container.read(proxiesActionProvider.notifier).delayTest(const [
        Proxy(name: 'JP-01', type: 'ss'),
      ], _generate204Url);

      expect(
        container.read(proxiesStyleSettingProvider).sortType,
        ProxiesSortType.delay,
      );

      container.read(autoSortAfterDelayTestProvider.notifier).value = false;
      expect(
        container.read(proxiesStyleSettingProvider).sortType,
        ProxiesSortType.name,
      );
    });

    test('ProxiesAction initial auto-ping measures active leaf without '
        'competing failover node switch', () async {
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          profilesProvider.overrideWith(() => TestProfiles(const [])),
          autoPingOnStartProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      container.read(initProvider.notifier).value = true;
      container.read(runTimeProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(testUrl: _generate204Url);
      final profile = Profile.normal(
        label: 'Primary',
      ).copyWith(selectedMap: const {'Proxy': 'Node-A'});
      container.read(profilesProvider.notifier).put(profile);
      container.read(currentProfileIdProvider.notifier).value = profile.id;
      container.read(proxiesActionProvider);

      final probed = <String>[];
      when(() => _anyDelayCall(mocks.api)).thenAnswer((invocation) async {
        final name = invocation.positionalArguments[0] as String;
        probed.add(name);
        return DelayResult(name: name, url: _generate204Url, value: 0);
      });

      container.read(groupsProvider.notifier).value = const [
        Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: 'Node-A',
          testUrl: _generate204Url,
          all: [
            Proxy(name: 'Node-A', type: 'ss'),
            Proxy(name: 'Node-B', type: 'ss'),
          ],
        ),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 700));

      expect(probed, ['Node-A']);
      verifyNever(() => mocks.api.selectProxy(any(), any()));
    });

    test('SmartFailover sends expected 204 for generate_204', () async {
      final container = buildContainer();
      container.listen(configProvider, (_, _) {});
      container.listen(smartFailoverControllerProvider, (_, _) {});
      final base = Profile.normal(label: 'Primary');
      final profile = base.copyWith(selectedMap: const {'Proxy': 'Node-A'});
      container.read(profilesProvider.notifier).put(profile);
      container.read(currentProfileIdProvider.notifier).value = profile.id;
      await container.read(autoFailoverProvider.notifier).ensureHydrated();
      container.read(autoFailoverProvider.notifier).value = true;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(groupsProvider.notifier).value = [
        const Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: 'Node-A',
          testUrl: _generate204Url,
          all: [
            Proxy(name: 'Node-A', type: 'ss'),
            Proxy(name: 'Node-B', type: 'ss'),
          ],
        ),
      ];

      final seenExpected = <String?>[];
      when(() => _anyDelayCall(mocks.api)).thenAnswer((invocation) async {
        final name = invocation.positionalArguments[0] as String;
        final url = invocation.namedArguments[#url] as String;
        seenExpected.add(invocation.namedArguments[#expected] as String?);
        return DelayResult(
          name: name,
          url: url,
          value: name == 'Node-A' ? 0 : 40,
        );
      });
      when(
        () => mocks.api.selectProxy(any(), any()),
      ).thenAnswer((_) async => (changed: true, seq: 1));
      when(() => mocks.api.resetNetwork()).thenAnswer((_) async {});
      when(() => mocks.api.closeConnections()).thenAnswer((_) async {});

      final outcome = await container
          .read(smartFailoverControllerProvider.notifier)
          .probeAndFailoverIfStalled();

      expect(outcome, SmartFailoverOutcome.switched);
      expect(seenExpected, isNotEmpty);
      expect(seenExpected, everyElement('204'));
    });
  });
}
