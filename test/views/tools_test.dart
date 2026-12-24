import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets(
    'ToolsView does not invoke navigation item builders until an item is opened',
    (tester) async {
      var builds = 0;
      final item = NavigationItem(
        glyph: AppGlyphs.logs,
        label: PageLabel.logs,
        modes: const [NavigationItemMode.more],
        builder: (_) {
          builds++;
          return const Text('lazy-tool-target');
        },
      );
      final container = ProviderContainer(
        overrides: [
          moreToolsSelectorStateProvider.overrideWithValue(
            MoreToolsSelectorState(navigationItems: [item]),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      container.read(viewSizeProvider.notifier).value = const Size(420, 840);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pump();

      expect(builds, 0);
      expect(find.text('Logs'), findsNothing);

      final expertToggle = find.text('Expert mode');
      await tester.scrollUntilVisible(
        expertToggle,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(expertToggle),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(expertToggle);
      await tester.pumpAndSettle();

      final logs = find.text('Logs');
      await tester.scrollUntilVisible(
        logs,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(logs), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(logs);
      await tester.pumpAndSettle();

      expect(builds, 1);
      expect(find.text('lazy-tool-target'), findsOneWidget);
    },
  );

  testWidgets(
    'ToolsView shows Hub sections and hides Expert entries by default',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          moreToolsSelectorStateProvider.overrideWithValue(
            const MoreToolsSelectorState(navigationItems: []),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      container.read(viewSizeProvider.notifier).value = const Size(420, 1400);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pump();

      expect(find.text('Hub'), findsOneWidget);
      expect(find.text('Network & Optimization'), findsOneWidget);
      expect(find.text('Network & Anti-DPI'), findsOneWidget);
      expect(find.text('Network Doctor'), findsOneWidget);
      expect(find.text('Traffic usage'), findsOneWidget);
      expect(find.text('Sharing & System Privileges'), findsOneWidget);
      expect(find.text('VPN Hotspot (ADB / Shizuku)'), findsOneWidget);
      expect(find.text('Protection & Settings'), findsOneWidget);
      expect(find.text('Privacy & Safety'), findsOneWidget);
      expect(find.text('Expert mode'), findsOneWidget);
      expect(find.text('Core & Advanced'), findsNothing);
    },
  );
}
