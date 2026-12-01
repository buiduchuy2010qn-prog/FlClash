import 'package:fl_clash/features/smart_hub/carrier_plan_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_client_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_qr_sheet.dart';
import 'package:fl_clash/features/smart_hub/speedtest_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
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

  testWidgets(
    'HotspotClientLimitSheet and HotspotClientHistorySheet honor insets',
    (tester) async {
      const sampleClient = TetherConnectedClient(
        ip: '192.168.43.15',
        mac: 'aa:bb:cc:dd:ee:01',
        hostname: 'iPhone-Test',
        onlineSeconds: 930,
        rxBytes: 120 * 1024 * 1024,
        txBytes: 30 * 1024 * 1024,
        timeLimitMinutes: 60,
        dataLimitMb: 500,
      );
      await _pumpSheet(
        tester,
        child: HotspotClientLimitSheet(
          client: sampleClient,
          clientBlockingSupported: true,
          onStatusUpdated: (_) {},
        ),
      );
      final limitList = find.byType(ListView);
      expect(limitList, findsOneWidget);
      final limitView = tester.widget<ListView>(limitList);
      final limitPadding = (limitView.padding as EdgeInsetsGeometry).resolve(
        TextDirection.ltr,
      );
      final limitContext = tester.element(limitList);
      expect(limitPadding.top, limitContext.sectionsTopPadding);
      expect(limitPadding.bottom, 20 + limitContext.bottomInset);
      expect(find.text('iPhone-Test'), findsWidgets);
      expect(tester.takeException(), isNull);

      const sampleStatus = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        dailyClientHistory: [
          TetherDailyHistoryDay(
            dayKey: '2026-11-30',
            deviceCount: 1,
            totalBytes: 150 * 1024 * 1024,
            totalOnlineSeconds: 930,
            devices: [sampleClient],
          ),
        ],
      );
      await _pumpSheet(
        tester,
        child: HotspotClientHistorySheet(
          initialStatus: sampleStatus,
          onStatusUpdated: (_) {},
        ),
      );
      final historyList = find.byType(ListView);
      expect(historyList, findsOneWidget);
      final historyView = tester.widget<ListView>(historyList);
      final historyPadding = (historyView.padding as EdgeInsetsGeometry)
          .resolve(TextDirection.ltr);
      final historyContext = tester.element(historyList);
      expect(historyPadding.top, historyContext.sectionsTopPadding);
      expect(historyPadding.bottom, 20 + historyContext.bottomInset);
      expect(formatHotspotDuration(930), '15p');
      expect(formatHotspotLiveDuration(0), '0s');
      expect(formatHotspotLiveDuration(45), '45s');
      expect(formatHotspotLiveDuration(65), '1p 05s');
      expect(formatHotspotLiveDuration(3723), '1h 02p 03s');
      expect(formatHotspotSessionClock(0), '00:00');
      expect(formatHotspotSessionClock(45), '00:45');
      expect(formatHotspotSessionClock(258), '04:18');
      expect(formatHotspotSessionClock(3723), '1:02:03');
      expect(formatHotspotBytes(150 * 1024 * 1024), '150 MB');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HotspotQrSheet, HotspotAutomationSheet, AdbDiagnosticSheet, and SpeedtestSheet honor insets',
    (tester) async {
      await _pumpSheet(tester, child: const HotspotQrSheet());
      final qrList = find.byType(ListView);
      expect(qrList, findsOneWidget);
      final qrPadding =
          (tester.widget<ListView>(qrList).padding as EdgeInsetsGeometry)
              .resolve(TextDirection.ltr);
      final qrContext = tester.element(qrList);
      expect(qrPadding.top, qrContext.sectionsTopPadding);
      expect(qrPadding.bottom, 20 + qrContext.bottomInset);
      expect(tester.takeException(), isNull);

      await _pumpSheet(
        tester,
        child: HotspotAutomationSheet(
          initialConfig: const HotspotAutomationConfig(),
          onStatusUpdated: (_) {},
        ),
      );
      final autoList = find.byType(ListView);
      expect(autoList, findsOneWidget);
      final autoPadding =
          (tester.widget<ListView>(autoList).padding as EdgeInsetsGeometry)
              .resolve(TextDirection.ltr);
      final autoContext = tester.element(autoList);
      expect(autoPadding.top, autoContext.sectionsTopPadding);
      expect(autoPadding.bottom, 20 + autoContext.bottomInset);
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const AdbDiagnosticSheet());
      final adbList = find.byType(ListView);
      expect(adbList, findsOneWidget);
      final adbPadding =
          (tester.widget<ListView>(adbList).padding as EdgeInsetsGeometry)
              .resolve(TextDirection.ltr);
      final adbContext = tester.element(adbList);
      expect(adbPadding.top, adbContext.sectionsTopPadding);
      expect(adbPadding.bottom, 20 + adbContext.bottomInset);
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const SpeedtestSheet());
      final speedList = find.byType(ListView);
      expect(speedList, findsOneWidget);
      final speedPadding =
          (tester.widget<ListView>(speedList).padding as EdgeInsetsGeometry)
              .resolve(TextDirection.ltr);
      final speedContext = tester.element(speedList);
      expect(speedPadding.top, speedContext.sectionsTopPadding);
      expect(speedPadding.bottom, 20 + speedContext.bottomInset);
      expect(tester.takeException(), isNull);
    },
  );
}
