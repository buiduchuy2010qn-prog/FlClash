import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/speedtest_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

class _TestGroups extends Groups {
  _TestGroups(this.initial);

  final List<Group> initial;

  @override
  List<Group> build() => initial;
}

class _TestProxiesAction extends ProxiesAction {
  _TestProxiesAction({required this.selected});

  String selected;
  final changes = <(String, String)>[];

  @override
  Future<bool> changeProxy({
    required String groupName,
    required String proxyName,
    int? profileId,
  }) async {
    changes.add((groupName, proxyName));
    selected = proxyName;
    return true;
  }

  @override
  String currentSelectedName(String groupName) => selected;

  @override
  Future<void> updateGroups() async {}

  @override
  void updateGroupsDebounce([Duration? duration]) {}

  @override
  void cancelDelayTests() {}
}

Group _selectorGroup() => const Group(
  type: GroupType.Selector,
  name: 'Proxy',
  now: 'NodeA',
  all: [
    Proxy(name: 'NodeA', type: 'Shadowsocks'),
    Proxy(name: 'NodeB', type: 'Shadowsocks'),
    Proxy(name: 'NodeC', type: 'Shadowsocks'),
  ],
);

void main() {
  testWidgets(
    'aborts multi-node speedtest and skips restore after profile switch',
    (tester) async {
      final measureGate = Completer<ActiveSpeedtestResult>();
      var calls = 0;
      final action = _TestProxiesAction(selected: 'NodeA');
      final container = ProviderContainer(
        overrides: [
          groupsProvider.overrideWith(() => _TestGroups([_selectorGroup()])),
          selectedMapProvider.overrideWithValue(const {'Proxy': 'NodeA'}),
          proxiesActionProvider.overrideWith(() => action),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.listen(currentProfileIdProvider, (_, _) {});
      container.read(runTimeProvider.notifier).value = 1;
      container.read(currentProfileIdProvider.notifier).value = 1;
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(mixedPort: 7890);
      container.read(delayDataSourceProvider.notifier).value = {
        defaultTestUrl: {'NodeA': 40, 'NodeB': 60, 'NodeC': 80},
      };

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: SpeedtestSheet(
              speedtestRunner: ({required mixedPort}) async {
                calls++;
                if (calls == 1) {
                  return const ActiveSpeedtestResult(
                    bytesDownloaded: 1024 * 1024,
                    mbps: 10,
                    ttfbMs: 40,
                    endpoint: 'https://speed.example/test',
                  );
                }
                return measureGate.future;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(currentAppLocalizations.speedtestRun));
      await tester.pump();
      await tester.pump();

      // Blocked on NodeB where activeNode != originalSelected (NodeA).
      expect(action.changes, [('Proxy', 'NodeB')]);
      container.read(currentProfileIdProvider.notifier).value = 2;
      measureGate.complete(
        const ActiveSpeedtestResult(
          bytesDownloaded: 1024 * 1024,
          mbps: 12,
          ttfbMs: 50,
          endpoint: 'https://speed.example/test',
        ),
      );
      await tester.pumpAndSettle();

      expect(action.changes, [('Proxy', 'NodeB')]);
      expect(action.selected, 'NodeB');
    },
  );

  testWidgets(
    'manual switch invalidates active run so finally never restores old node',
    (tester) async {
      final measureGate = Completer<ActiveSpeedtestResult>();
      var calls = 0;
      final action = _TestProxiesAction(selected: 'NodeA');
      final container = ProviderContainer(
        overrides: [
          groupsProvider.overrideWith(() => _TestGroups([_selectorGroup()])),
          selectedMapProvider.overrideWithValue(const {'Proxy': 'NodeA'}),
          proxiesActionProvider.overrideWith(() => action),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.listen(currentProfileIdProvider, (_, _) {});
      container.read(runTimeProvider.notifier).value = 1;
      container.read(currentProfileIdProvider.notifier).value = 1;
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(mixedPort: 7890);
      container.read(delayDataSourceProvider.notifier).value = {
        defaultTestUrl: {'NodeA': 40, 'NodeB': 60, 'NodeC': 80},
      };

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: SpeedtestSheet(
              speedtestRunner: ({required mixedPort}) async {
                calls++;
                if (calls == 1) {
                  return const ActiveSpeedtestResult(
                    bytesDownloaded: 1024 * 1024,
                    mbps: 10,
                    ttfbMs: 40,
                    endpoint: 'https://speed.example/test',
                  );
                }
                if (calls == 2) {
                  return const ActiveSpeedtestResult(
                    bytesDownloaded: 1024 * 1024,
                    mbps: 25,
                    ttfbMs: 55,
                    endpoint: 'https://speed.example/test',
                  );
                }
                return measureGate.future;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(currentAppLocalizations.speedtestRun));
      await tester.pump();
      await tester.pump();

      // Blocked on NodeC; NodeB finished with ok=true and != currentSelected (NodeA).
      expect(action.changes, [('Proxy', 'NodeB'), ('Proxy', 'NodeC')]);
      final switchBtn = find.text(
        currentAppLocalizations.speedtestSwitchAction,
      );
      expect(switchBtn, findsOneWidget);
      await tester.tap(switchBtn);
      await tester.pump();

      measureGate.complete(
        const ActiveSpeedtestResult(
          bytesDownloaded: 1024 * 1024,
          mbps: 5,
          ttfbMs: 90,
          endpoint: 'https://speed.example/test',
        ),
      );
      await tester.pumpAndSettle();

      expect(action.changes.last, ('Proxy', 'NodeB'));
      expect(action.selected, 'NodeB');
    },
  );
}
