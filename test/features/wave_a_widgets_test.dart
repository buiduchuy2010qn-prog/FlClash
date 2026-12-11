import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/widgets.dart';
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
const _grantCmd =
    'pm grant $packageName android.permission.WRITE_SECURE_SETTINGS';
const _adbGrantCmd = 'adb shell $_grantCmd';

Map<String, Object?> _bankStatusMap({required bool hidden}) {
  return <String, Object?>{
    'supported': true,
    'sdkInt': 34,
    'hasWriteSecureSettings': true,
    'developerOptionsEnabled': true,
    'usbDebuggingEnabled': !hidden,
    'wirelessDebuggingEnabled': false,
    'exposedCount': hidden ? 0 : 1,
    'isBankSafe': hidden,
    'debugOnlyHidden': hidden,
    'stealthMode': 'debug_only',
    'stealthActive': hidden,
    'grantCommand': _grantCmd,
    'adbGrantCommand': _adbGrantCmd,
  };
}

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

  testWidgets('DailyTrafficSheet shows stats and range buttons', (
    tester,
  ) async {
    final container = await _pumpWidget(
      tester,
      child: const DailyTrafficSheet(),
    );
    await tester.pump();

    container.read(dailyTrafficProvider.notifier)
      ..resetSessionBaseline()
      ..recordTotalSample(up: 1024 * 1024, down: 3 * 1024 * 1024);
    await tester.pump();

    expect(find.text('Daily traffic'), findsOneWidget);
    expect(find.text('7D'), findsOneWidget);
    expect(find.text('14D'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);
    expect(find.text('Period Total'), findsOneWidget);

    await tester.tap(find.text('14D'));
    await tester.pump();
    expect(find.text('30-Day Forecast'), findsOneWidget);

    container.read(dailyTrafficProvider.notifier).discardPendingSave();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('AppTrafficSheet lists tracked apps and sort modes', (
    tester,
  ) async {
    final container = await _pumpWidget(tester, child: const AppTrafficSheet());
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

    expect(find.text('App Network Usage'), findsOneWidget);
    expect(find.text('Google Chrome'), findsOneWidget);
    expect(find.byType(GroupedSectionItem), findsNWidgets(2));
    expect(find.text('Live Speed'), findsOneWidget);
    expect(find.text('Total Data'), findsOneWidget);

    await tester.tap(find.text('Total Data'));
    await tester.pump();
    await tester.tap(find.byTooltip('Reset session usage'));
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

  testWidgets('CarrierBankCard fits desktop standard, compact, and 1.4x', (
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
                child: const CarrierBankCard(),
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

  testWidgets('CarrierBankCard shows data plan and bank toggle', (
    tester,
  ) async {
    var hidden = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          switch (call.method) {
            case 'getBankPrivacyStatus':
              return _bankStatusMap(hidden: hidden);
            case 'enableBankPrivacy':
              hidden = true;
              return <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'grantCommand': _grantCmd,
                'adbGrantCommand': _adbGrantCmd,
                'message': 'Debugging hidden',
                'error': '',
                'status': _bankStatusMap(hidden: true),
              };
            case 'disableBankPrivacy':
              hidden = false;
              return <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'grantCommand': _grantCmd,
                'adbGrantCommand': _adbGrantCmd,
                'message': 'Debugging restored',
                'error': '',
                'status': _bankStatusMap(hidden: false),
              };
            case 'probeCarrierPlans':
              return <String, Object?>{
                'ok': true,
                'carrierName': 'VinaPhone',
                'state': 'zero_rated_detected',
                'hasGeneralData': false,
                'dnsWorks': true,
                'http80Open': true,
                'reachablePlans': [
                  {'id': 'tiktok', 'protocol': 'TLS 443', 'latencyMs': 42},
                ],
              };
            default:
              return null;
          }
        });

    const gib = 1024 * 1024 * 1024;
    final expire =
        DateTime.now().add(const Duration(days: 15)).millisecondsSinceEpoch ~/
        1000;
    final profile = Profile.normal(label: 'Main Plan').copyWith(
      subscriptionInfo: SubscriptionInfo(
        total: 100 * gib,
        download: 20 * gib,
        expire: expire,
      ),
    );

    await _pumpWidget(
      tester,
      profiles: [profile],
      overrides: [
        mobileAppPluginProvider.overrideWithValue(App()),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
      ],
      child: const Scaffold(
        title: 'Dashboard',
        body: Padding(
          padding: EdgeInsets.all(16),
          child: DashboardDensityScope(
            density: DashboardDensity.mobile,
            scale: 1,
            child: CarrierBankCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4G Zero-Rated & Bank Shield'), findsOneWidget);
    expect(find.text('VinaPhone'), findsOneWidget);
    expect(find.text('Hide Debugging (Bank)'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(hidden, isTrue);
    expect(find.text('Safe to Open Banking Apps'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });
}
