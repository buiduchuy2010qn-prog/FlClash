import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _FailingApplySetupAction extends SetupAction {
  var applyCalls = 0;

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCalls++;
    return false;
  }
}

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

  group('ProxiesAction profile isolation and stale selection races', () {
    test(
      'changeProxy failure after profile switch rolls back only origin profile',
      () async {
        const profileA = Profile(
          id: 1,
          label: 'A',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'A-Old'},
        );
        const profileB = Profile(
          id: 2,
          label: 'B',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'B-Keep'},
        );
        final completer = Completer<({bool changed, int seq})>();
        when(
          () => mocks.api.selectProxy('Proxy', 'A-New'),
        ).thenAnswer((_) => completer.future);

        final container = ProviderContainer(
          overrides: [
            coreHandlerProvider.overrideWithValue(mocks.controller),
            profilesProvider.overrideWith(
              () => TestProfiles([profileA, profileB]),
            ),
            currentProfileIdProvider.overrideWithBuild((_, _) => 1),
          ],
        );
        addTearDown(container.dispose);

        final future = container
            .read(proxiesActionProvider.notifier)
            .changeProxy(groupName: 'Proxy', proxyName: 'A-New');
        container.read(currentProfileIdProvider.notifier).value = 2;

        completer.completeError(StateError('core rejected'));
        expect(await future, isFalse);

        final profiles = container.read(profilesProvider);
        expect(profiles.getProfile(1)?.selectedMap['Proxy'], 'A-Old');
        expect(profiles.getProfile(2)?.selectedMap['Proxy'], 'B-Keep');
      },
    );

    test(
      'debounced selection does not overwrite profile B after switching',
      () async {
        const profileA = Profile(
          id: 1,
          label: 'A',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'A-Old'},
        );
        const profileB = Profile(
          id: 2,
          label: 'B',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'B-Keep'},
        );
        when(
          () => mocks.api.selectProxy(any(), any()),
        ).thenAnswer((_) async => (changed: true, seq: 1));
        when(mocks.api.resetNetwork).thenAnswer((_) async {});
        when(mocks.api.closeConnections).thenAnswer((_) async {});

        final container = ProviderContainer(
          overrides: [
            coreHandlerProvider.overrideWithValue(mocks.controller),
            profilesProvider.overrideWith(
              () => TestProfiles([profileA, profileB]),
            ),
            currentProfileIdProvider.overrideWithBuild((_, _) => 1),
          ],
        );
        addTearDown(() {
          debouncer.cancel(FunctionTag.updateGroups);
          container.dispose();
        });

        final action = container.read(proxiesActionProvider.notifier);
        action.changeProxyDebounce('Proxy', 'A-New');
        container.read(currentProfileIdProvider.notifier).value = 2;
        action.changeProxyDebounce('Proxy', 'B-New');

        debouncer.flush((FunctionTag.changeProxy, 1, 'Proxy'));
        debouncer.flush((FunctionTag.changeProxy, 2, 'Proxy'));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        final profiles = container.read(profilesProvider);
        expect(profiles.getProfile(1)?.selectedMap['Proxy'], 'A-Old');
        expect(profiles.getProfile(2)?.selectedMap['Proxy'], 'B-New');
        verify(() => mocks.api.selectProxy('Proxy', 'B-New')).called(1);
        verifyNever(() => mocks.api.selectProxy('Proxy', 'A-New'));
      },
    );

    test(
      'stale earlier failure does not overwrite newer successful selection',
      () async {
        const profile = Profile(
          id: 1,
          label: 'Primary',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'Node-0'},
        );
        final first = Completer<({bool changed, int seq})>();
        final second = Completer<({bool changed, int seq})>();
        when(
          () => mocks.api.selectProxy('Proxy', 'Node-1'),
        ).thenAnswer((_) => first.future);
        when(
          () => mocks.api.selectProxy('Proxy', 'Node-2'),
        ).thenAnswer((_) => second.future);
        when(mocks.api.resetNetwork).thenAnswer((_) async {});
        when(mocks.api.closeConnections).thenAnswer((_) async {});

        final container = ProviderContainer(
          overrides: [
            coreHandlerProvider.overrideWithValue(mocks.controller),
            profilesProvider.overrideWith(() => TestProfiles([profile])),
            currentProfileIdProvider.overrideWithBuild((_, _) => 1),
          ],
        );
        addTearDown(container.dispose);

        final action = container.read(proxiesActionProvider.notifier);
        final req1 = action.changeProxy(
          groupName: 'Proxy',
          proxyName: 'Node-1',
        );
        final req2 = action.changeProxy(
          groupName: 'Proxy',
          proxyName: 'Node-2',
        );

        second.complete((changed: true, seq: 2));
        expect(await req2, isTrue);
        expect(
          container.read(currentProfileProvider)?.selectedMap['Proxy'],
          'Node-2',
        );

        first.completeError(StateError('slow timeout'));
        expect(await req1, isFalse);
        expect(
          container.read(currentProfileProvider)?.selectedMap['Proxy'],
          'Node-2',
        );
      },
    );

    test(
      'selectFastestProxy does not announce success when changeProxy fails',
      () async {
        const testUrl = 'http://delay.test';
        const profile = Profile(
          id: 1,
          label: 'Primary',
          autoUpdateDuration: Duration.zero,
          selectedMap: {'Proxy': 'Slow'},
        );
        when(
          () => mocks.api.testDelay(
            any(),
            url: any(named: 'url'),
            timeout: any(named: 'timeout'),
            expected: any(named: 'expected'),
            abort: any(named: 'abort'),
          ),
        ).thenAnswer((inv) async {
          final name = inv.positionalArguments[0] as String;
          return DelayResult(
            name: name,
            url: testUrl,
            value: name == 'Fast' ? 40 : 300,
          );
        });
        when(
          () => mocks.api.selectProxy('Proxy', 'Fast'),
        ).thenThrow(StateError('select failed'));

        final container = ProviderContainer(
          overrides: [
            coreHandlerProvider.overrideWithValue(mocks.controller),
            profilesProvider.overrideWith(() => TestProfiles([profile])),
            currentProfileIdProvider.overrideWithBuild((_, _) => 1),
          ],
        );
        addTearDown(container.dispose);
        container.read(patchClashConfigProvider.notifier).value =
            const PatchClashConfig(testUrl: testUrl);
        container.read(groupsProvider.notifier).value = const [
          Group(
            type: GroupType.Selector,
            name: 'Proxy',
            now: 'Slow',
            all: [
              Proxy(name: 'Slow', type: 'vless'),
              Proxy(name: 'Fast', type: 'vless'),
            ],
          ),
        ];

        final banners = <String>[];
        final prevPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) => banners.add(message ?? '');
        addTearDown(() => debugPrint = prevPrint);

        await container
            .read(proxiesActionProvider.notifier)
            .selectFastestProxy('Proxy');

        expect(
          container.read(currentProfileProvider)?.selectedMap['Proxy'],
          'Slow',
        );
        expect(
          banners.any((line) => line.contains('Fast') && line.contains('40ms')),
          isFalse,
        );
      },
    );
  });

  group('DailyTrafficNotifier and CommonAction baseline integrity', () {
    test(
      'toggling recording off then on skips offline delta (110 B not 610 B)',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(dailyTrafficProvider.notifier);
        await pumpEventQueue();
        final day = DateTime(2026, 12, 25, 12);

        notifier.resetSessionBaseline();
        notifier.recordTotalSample(up: 0, down: 100, now: day);
        expect(container.read(dailyTrafficProvider).today(now: day).down, 100);

        container.read(dailyTrafficEnabledProvider.notifier).value = false;
        notifier.recordTotalSample(up: 0, down: 600, now: day);
        expect(container.read(dailyTrafficProvider).today(now: day).down, 100);

        container.read(dailyTrafficEnabledProvider.notifier).value = true;
        notifier.recordTotalSample(up: 0, down: 610, now: day);
        expect(container.read(dailyTrafficProvider).today(now: day).down, 110);
        notifier.discardPendingSave();
      },
    );

    test(
      'switching onlyStatisticsProxy re-anchors without double-counting',
      () async {
        final firstStream = StreamController<TrafficSample>.broadcast();
        final secondStream = StreamController<TrafficSample>.broadcast();
        addTearDown(() async {
          await firstStream.close();
          await secondStream.close();
        });
        when(
          () => mocks.api.watchTraffic(
            intervalMs: any(named: 'intervalMs'),
            onlyProxy: false,
            changesOnly: any(named: 'changesOnly'),
          ),
        ).thenAnswer((_) => firstStream.stream);
        when(
          () => mocks.api.watchTraffic(
            intervalMs: any(named: 'intervalMs'),
            onlyProxy: true,
            changesOnly: any(named: 'changesOnly'),
          ),
        ).thenAnswer((_) => secondStream.stream);

        final container = ProviderContainer(
          overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
        );
        addTearDown(container.dispose);

        container.read(commonActionProvider);
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.connected;
        final daily = container.read(dailyTrafficProvider.notifier);
        await pumpEventQueue();
        daily.resetSessionBaseline();

        container
            .read(commonActionProvider.notifier)
            .setTrafficFeed(TrafficFeed.everySecond);
        firstStream.add(
          const TrafficSample(up: 0, down: 1000, totalUp: 0, totalDown: 1000),
        );
        await pumpEventQueue();
        expect(container.read(dailyTrafficProvider).today().down, 1000);

        container
            .read(appSettingProvider.notifier)
            .update((s) => s.copyWith(onlyStatisticsProxy: true));
        secondStream.add(
          const TrafficSample(up: 0, down: 0, totalUp: 0, totalDown: 800),
        );
        await pumpEventQueue();
        expect(container.read(dailyTrafficProvider).today().down, 1000);

        secondStream.add(
          const TrafficSample(up: 0, down: 50, totalUp: 0, totalDown: 850),
        );
        await pumpEventQueue();
        expect(container.read(dailyTrafficProvider).today().down, 1050);
        daily.discardPendingSave();
      },
    );

    test('late sample from cancelled feed after stop is ignored', () async {
      final lateController = StreamController<TrafficSample>(sync: true);
      addTearDown(lateController.close);
      when(
        () => mocks.api.watchTraffic(
          intervalMs: any(named: 'intervalMs'),
          onlyProxy: any(named: 'onlyProxy'),
          changesOnly: any(named: 'changesOnly'),
        ),
      ).thenAnswer((_) => lateController.stream);

      final container = ProviderContainer(
        overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
      );
      addTearDown(container.dispose);

      final common = container.read(commonActionProvider.notifier);
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      final daily = container.read(dailyTrafficProvider.notifier);
      await pumpEventQueue();
      daily.resetSessionBaseline();

      common.setTrafficFeed(TrafficFeed.everySecond);
      lateController.add(
        const TrafficSample(up: 0, down: 1000, totalUp: 0, totalDown: 1000),
      );
      await pumpEventQueue();
      expect(container.read(dailyTrafficProvider).today().down, 1000);

      common.setTrafficFeed(TrafficFeed.off);
      daily.resetSessionBaseline();
      if (lateController.hasListener) {
        lateController.add(
          const TrafficSample(up: 0, down: 0, totalUp: 0, totalDown: 1000),
        );
      }
      await pumpEventQueue();
      expect(container.read(dailyTrafficProvider).today().down, 1000);
      daily.discardPendingSave();
    });
  });

  group('Smart Hub applyProfile failure guard', () {
    testWidgets('AdBlock toggle reverts when applyProfile fails', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeSetup = _FailingApplySetupAction();
      final container = ProviderContainer(
        overrides: [setupActionProvider.overrideWith(() => fakeSetup)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: NetworkOptimizeSheet(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(adBlockShieldProvider), isFalse);
      final l = currentAppLocalizations;
      final row = find.text(l.adBlockShieldTitle).last;
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(fakeSetup.applyCalls, 1);
      expect(container.read(adBlockShieldProvider), isFalse);
    });
  });
}
