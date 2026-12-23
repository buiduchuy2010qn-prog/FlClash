import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/widgets.dart';
import 'package:fl_clash/views/usage/usage_live.dart';
import 'package:fl_clash/views/usage/usage_recording_sheet.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/misc.dart' show Override;

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

const _appChannel = MethodChannel('$packageName/app');

Future<ProviderContainer> _pumpWidget(
  WidgetTester tester, {
  required Widget child,
  Size size = const Size(412, 900),
  double textScale = 1,
  List<Profile> profiles = const [],
  List<Override> overrides = const [],
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(() => TestProfiles(profiles)),
      packageIconSourceProvider.overrideWithValue(null),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = size;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(type: SheetType.bottomSheet, child: child),
      ),
    ),
  );
  await tester.pump();
  return container;
}

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, null);
  });

  testWidgets('TrafficRecordingSheet shows both tiers', (tester) async {
    await _pumpWidget(tester, child: const TrafficRecordingSheet());
    await tester.pump();

    expect(find.text('Tier 1 · Lightweight daily totals'), findsNWidgets(2));
    expect(find.text('Tier 2 · Deep SQLite analytics'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('UsageLivePanel lists tracked apps and toggles sort', (
    tester,
  ) async {
    final container = await _pumpWidget(
      tester,
      child: const Scaffold(
        title: 'Traffic',
        body: UsageLivePanel(header: SizedBox.shrink()),
      ),
    );
    container.read(requestsProvider.notifier).addRequests([
      TrackerInfo(
        id: 7,
        upload: 2048,
        download: 8192,
        uploadSpeed: 512,
        downloadSpeed: 1024,
        start: DateTime.now(),
        metadata: const Metadata(process: 'chrome.exe'),
        chains: const ['PROXY'],
        rule: 'MATCH',
        rulePayload: '',
      ),
    ]);
    container
        .read(appTrafficLedgerProvider.notifier)
        .ingestConnections(container.read(requestsProvider).list);
    await tester.pump();

    expect(find.text('Google Chrome'), findsOneWidget);
    await tester.tap(find.text('Reset session usage'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('DailyTrafficCard fits desktop standard, compact, and 1.4x', (
    tester,
  ) async {
    List<String> clipped() => [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      ))
        if (paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
            paragraph.size.height + 0.5)
          paragraph.text.toPlainText(),
    ];

    for (final (density, baseHeight, scale) in const [
      (DashboardDensity.standard, 176.0, 1.0),
      (DashboardDensity.compact, 152.0, 1.0),
      (DashboardDensity.standard, 176.0, 1.4),
      (DashboardDensity.compact, 152.0, 1.4),
    ]) {
      await _pumpWidget(
        tester,
        size: const Size(480, 520),
        textScale: scale,
        child: Scaffold(
          title: 'Dashboard',
          body: Center(
            child: DashboardDensityScope(
              density: density,
              scale: scale,
              child: SizedBox(
                width: 280,
                height: baseHeight * scale,
                child: const DailyTrafficCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(clipped(), isEmpty, reason: '$density x$scale');
      expect(tester.takeException(), isNull);
    }

    await _pumpWidget(
      tester,
      child: const Scaffold(
        title: 'Dashboard',
        body: Padding(
          padding: EdgeInsets.all(16),
          child: DashboardDensityScope(
            density: DashboardDensity.mobile,
            scale: 1,
            child: DailyTrafficCard(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('7 days'), findsOneWidget);
    await tester.tap(find.text('7 days'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuickControlCard fits desktop standard, compact, and 1.4x', (
    tester,
  ) async {
    List<String> clipped() => [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      ))
        if (paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
            paragraph.size.height + 0.5)
          paragraph.text.toPlainText(),
    ];

    for (final (density, baseHeight, scale) in const [
      (DashboardDensity.standard, 176.0, 1.0),
      (DashboardDensity.compact, 152.0, 1.0),
      (DashboardDensity.standard, 176.0, 1.4),
      (DashboardDensity.compact, 152.0, 1.4),
    ]) {
      await _pumpWidget(
        tester,
        size: const Size(480, 520),
        textScale: scale,
        child: Scaffold(
          title: 'Dashboard',
          body: Center(
            child: DashboardDensityScope(
              density: density,
              scale: scale,
              child: SizedBox(
                width: 280,
                height: baseHeight * scale,
                child: const QuickControlCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(clipped(), isEmpty, reason: '$density x$scale');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('QuickControlCard shows quick tiles cleanly on mobile', (
    tester,
  ) async {
    await _pumpWidget(
      tester,
      child: const Scaffold(
        title: 'Dashboard',
        body: Padding(
          padding: EdgeInsets.all(16),
          child: DashboardDensityScope(
            density: DashboardDensity.mobile,
            scale: 1,
            child: QuickControlCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quick controls'), findsOneWidget);
    expect(find.text('Network & DPI'), findsOneWidget);
    expect(find.text('Hotspot & LAN'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });
}
