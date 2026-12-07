import 'package:fl_clash/common/version_gate.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/carrier_plan_sheet.dart';
import 'package:fl_clash/features/smart_hub/daily_traffic_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_client_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_qr_sheet.dart';
import 'package:fl_clash/features/smart_hub/portal_account_sheet.dart';
import 'package:fl_clash/features/smart_hub/smart_hub_sheet.dart';
import 'package:fl_clash/features/smart_hub/speedtest_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/version_gate_overlay.dart';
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

BuildContext _expectSliverSheetInsets(
  WidgetTester tester, {
  required bool usesSectionsTop,
}) {
  final scrollFinder = find.byType(CustomScrollView);
  expect(scrollFinder, findsOneWidget);
  final sliverPaddingFinder = find.byType(SliverPadding);
  expect(sliverPaddingFinder, findsOneWidget);
  final sliverPadding = tester.widget<SliverPadding>(sliverPaddingFinder);
  final resolvedPadding = sliverPadding.padding.resolve(TextDirection.ltr);
  final bodyContext = tester.element(scrollFinder);
  expect(
    resolvedPadding.top,
    usesSectionsTop
        ? bodyContext.sectionsTopPadding
        : bodyContext.contentTopPadding,
  );
  if (!usesSectionsTop) {
    expect(resolvedPadding.top, greaterThanOrEqualTo(sheetAppBarHeight));
  }
  expect(resolvedPadding.bottom, 20 + bodyContext.bottomInset);
  expect(resolvedPadding.left, greaterThanOrEqualTo(16));
  expect(resolvedPadding.right, greaterThanOrEqualTo(16));
  return bodyContext;
}

class _BlockedVersionGateNotifier extends VersionGateNotifier {
  _BlockedVersionGateNotifier(this._policy);

  final VersionGatePolicy _policy;

  @override
  VersionGateState build() => VersionGateState(policy: _policy, blocked: true);
}

void main() {
  testWidgets(
    'CarrierPlanSheet uses inner Scaffold Builder sliver insets without duplicate title',
    (tester) async {
      await _pumpSheet(tester, child: const CarrierPlanSheet());

      final bodyContext = _expectSliverSheetInsets(
        tester,
        usesSectionsTop: false,
      );

      final l10n = AppLocalizations.of(bodyContext);
      expect(find.text(l10n.carrierProbeTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TetherHubSheet uses inner Scaffold Builder sliver insets and scrolls cleanly',
    (tester) async {
      await _pumpSheet(tester, child: const TetherHubSheet());

      _expectSliverSheetInsets(tester, usesSectionsTop: true);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HotspotClientLimitSheet and HotspotClientHistorySheet honor sliver insets',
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
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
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
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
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
    'HotspotQrSheet, HotspotAutomationSheet, AdbDiagnosticSheet, and SpeedtestSheet honor sliver insets',
    (tester) async {
      await _pumpSheet(tester, child: const HotspotQrSheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
      expect(tester.takeException(), isNull);

      await _pumpSheet(
        tester,
        child: HotspotAutomationSheet(
          initialConfig: const HotspotAutomationConfig(),
          onStatusUpdated: (_) {},
        ),
      );
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const AdbDiagnosticSheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const SpeedtestSheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: true);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SmartHubSheet honors inner Builder sliver insets and puts Diagnostics before Modes',
    (tester) async {
      await _pumpSheet(tester, child: const SmartHubSheet());
      final bodyContext = _expectSliverSheetInsets(
        tester,
        usesSectionsTop: false,
      );
      final l10n = AppLocalizations.of(bodyContext);
      final diagnosticsFinder = find.text(l10n.smartDiagnosticsSection);
      final modesFinder = find.text(l10n.smartModesSection);
      expect(diagnosticsFinder, findsOneWidget);
      await tester.scrollUntilVisible(
        modesFinder,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(modesFinder, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DailyTrafficSheet, PortalAccountSheet, and BankPrivacySheet honor sliver insets and form semantics',
    (tester) async {
      await _pumpSheet(tester, child: const DailyTrafficSheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: false);
      final rangeButtons = find.byType(ConnectedButton);
      expect(rangeButtons, findsNWidgets(3));
      expect(
        tester.getSize(rangeButtons.first).height,
        greaterThanOrEqualTo(44),
      );
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const PortalAccountSheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: false);
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pumpSheet(tester, child: const BankPrivacySheet());
      _expectSliverSheetInsets(tester, usesSectionsTop: false);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'VersionGateOverlay isolates background semantics and exposes fallback download button',
    (tester) async {
      final policy = VersionGatePolicy(
        minVersionCode: 9999999999,
        latestVersion: '0.9.63',
        downloadUrl: '',
        message: 'Mandatory update required',
        fetchedAt: DateTime(2026, 12, 7),
      );
      final container = ProviderContainer(
        overrides: [
          versionGateProvider.overrideWith(
            () => _BlockedVersionGateNotifier(policy),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            child: VersionGateOverlay(child: Text('Hidden Background Content')),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ExcludeSemantics), findsWidgets);
      expect(find.byType(AbsorbPointer), findsWidgets);
      expect(find.byType(FocusScope), findsWidgets);
      expect(find.text('Mandatory update required'), findsOneWidget);
      expect(find.text('v0.9.63'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
