import 'package:fl_clash/features/smart_hub/carrier_plan_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

Future<void> _pumpSheet(
  WidgetTester tester, {
  required Widget child,
  EdgeInsets padding = const EdgeInsets.only(top: 24, bottom: 16),
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [profilesProvider.overrideWith(TestProfiles.new)],
  );
  addTearDown(container.dispose);
  globalState.container = container;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(padding: padding),
        child: TestApp(
          child: SheetProvider(type: SheetType.bottomSheet, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'CarrierPlanSheet uses inner Scaffold Builder insets without duplicate title',
    (tester) async {
      await _pumpSheet(tester, child: const CarrierPlanSheet());

      final listFinder = find.byType(ListView);
      expect(listFinder, findsOneWidget);
      final listView = tester.widget<ListView>(listFinder);
      final resolvedPadding = (listView.padding as EdgeInsetsGeometry).resolve(
        TextDirection.ltr,
      );
      final bodyContext = tester.element(listFinder);
      expect(resolvedPadding.top, bodyContext.contentTopPadding);
      expect(resolvedPadding.top, greaterThanOrEqualTo(sheetAppBarHeight));
      expect(resolvedPadding.bottom, 20 + bodyContext.bottomInset);

      final l10n = AppLocalizations.of(bodyContext);
      expect(find.text(l10n.carrierProbeTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TetherHubSheet uses inner Scaffold Builder insets and scrolls cleanly',
    (tester) async {
      await _pumpSheet(tester, child: const TetherHubSheet());

      final listFinder = find.byType(ListView);
      expect(listFinder, findsOneWidget);
      final listView = tester.widget<ListView>(listFinder);
      final resolvedPadding = (listView.padding as EdgeInsetsGeometry).resolve(
        TextDirection.ltr,
      );
      final bodyContext = tester.element(listFinder);
      expect(resolvedPadding.top, bodyContext.sectionsTopPadding);
      expect(resolvedPadding.bottom, 20 + bodyContext.bottomInset);
      expect(resolvedPadding.left, greaterThanOrEqualTo(16));
      expect(resolvedPadding.right, greaterThanOrEqualTo(16));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
