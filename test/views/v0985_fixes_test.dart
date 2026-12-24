import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/network_doctor_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/privacy_safety_sheet.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/widgets/quick_control.dart';
import 'package:fl_clash/views/proxies/proxy_settings_sheet.dart';
import 'package:fl_clash/views/usage/usage_recording_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';

class _WindowsOnlyReleaseAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.endsWith('/releases')) {
      final page = options.uri.queryParameters['page'] ?? '1';
      if (page == '1') {
        final payload = [
          {
            'tag_name': 'v0.9.85',
            'prerelease': false,
            'draft': false,
            'assets': [
              {'name': 'FlClash-0.9.85-android-arm64.apk'},
            ],
          },
        ];
        return ResponseBody.fromString(
          json.encode(payload),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      return ResponseBody.fromString(
        '[]',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString('', 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
  });

  test('ensureQuickControlDashboardCard persists config immediately', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container
        .read(appSettingProvider.notifier)
        .update(
          (s) => s.copyWith(
            dashboardWidgets: const [
              DashboardWidget.currentOutbound,
              DashboardWidget.outboundMode,
            ],
          ),
        );

    await ensureQuickControlDashboardCard(container);
    final persisted = await preferences.getConfig();
    expect(persisted, isNotNull);
    expect(
      persisted!.appSettingProps.dashboardWidgets,
      contains(DashboardWidget.quickControl),
    );
  });

  test(
    'SmartHubBackupCodec compatible restore preserves absent local keys',
    () async {
      await preferences.setCustomSniOverride('keep.example.com');
      await preferences.setCustomDecoySni('decoy.example.com');
      await preferences.setDecoyMethod('swap');
      await preferences.setDecoyTtl(9);
      await preferences.setSpeedBoostPreset(true);
      await preferences.setOptimize4gPreset(false);

      await SmartHubBackupCodec.restoreExtras(const {
        'v': 2,
        'adBlockShield': true,
      }, isOverride: false);

      expect(await preferences.getAdBlockShield(), isTrue);
      expect(await preferences.getCustomSniOverride(), 'keep.example.com');
      expect(await preferences.getCustomDecoySni(), 'decoy.example.com');
      expect(await preferences.getDecoyMethod(), 'swap');
      expect(await preferences.getDecoyTtl(), 9);
      expect(await preferences.getSpeedBoostPreset(), isTrue);
    },
  );

  test(
    'newestOfAllReleases returns null instead of FormatException when no platform asset matches',
    () async {
      final req = Request();
      req.dio.httpClientAdapter = _WindowsOnlyReleaseAdapter();
      final result = await req.newestOfAllReleases(os: ReleaseOs.windows);
      expect(result, isNull);
    },
  );

  test(
    'SingleDeviceGuard and Optimize4gPreset preserve each other on disable',
    () async {
      final container = ProviderContainer()..listen(configProvider, (_, _) {});
      addTearDown(container.dispose);

      final opt4g = container.read(optimize4gPresetProvider.notifier);
      final guard = container.read(singleDeviceGuardProvider.notifier);

      await opt4g.enablePreset();
      await guard.enableGuard();
      expect(container.read(optimize4gPresetProvider), isTrue);
      expect(container.read(singleDeviceGuardProvider), isTrue);
      expect(container.read(appSettingProvider).closeConnections, isTrue);

      // Disabling 4G must keep SingleDeviceGuard lockdown active.
      await opt4g.disablePresetAndRestore();
      expect(container.read(optimize4gPresetProvider), isFalse);
      expect(container.read(singleDeviceGuardProvider), isTrue);
      expect(container.read(appSettingProvider).closeConnections, isTrue);

      // Re-enable 4G, then disable Guard: 4G settings stay enforced.
      await opt4g.enablePreset();
      await guard.disableGuard();
      expect(container.read(singleDeviceGuardProvider), isFalse);
      expect(container.read(optimize4gPresetProvider), isTrue);
      expect(container.read(patchClashConfigProvider).ipv6, isFalse);
    },
  );

  testWidgets(
    'all 5 sheet bodies clear the translucent sheet header without overlap',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final sheets = <String, Widget>{
        'NetworkOptimizeSheet': const NetworkOptimizeSheet(),
        'NetworkDoctorSheet': const NetworkDoctorSheet(),
        'PrivacySafetySheet': const PrivacySafetySheet(),
        'ProxySettingsSheet': const ProxySettingsSheet(),
        'TrafficRecordingSheet': const TrafficRecordingSheet(),
      };

      for (final entry in sheets.entries) {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        globalState.container = container;
        container.read(viewSizeProvider.notifier).value = const Size(390, 844);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: TestApp(
              locale: const Locale('en'),
              child: SheetProvider(
                type: SheetType.bottomSheet,
                child: entry.value,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sliverPaddings = find.byType(SliverPadding);
        final listViews = find.byType(ListView);
        final EdgeInsetsGeometry rawPadding;
        if (sliverPaddings.evaluate().isNotEmpty) {
          rawPadding = tester
              .widget<SliverPadding>(sliverPaddings.first)
              .padding;
        } else {
          rawPadding = tester.widget<ListView>(listViews.first).padding!;
        }
        final resolved = rawPadding.resolve(TextDirection.ltr);
        expect(
          resolved.top,
          greaterThanOrEqualTo(56),
          reason: '${entry.key} must clear the floating sheet header',
        );
        expect(tester.takeException(), isNull, reason: entry.key);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('TrafficRecordingSheet shows quota forecast rate with unit', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        currentQuotaForecastProvider.overrideWithValue(
          const QuotaForecast(
            remainingBytes: 10 * 1024 * 1024 * 1024,
            avgDailyBytes: 1536 * 1024 * 1024,
            estimatedDaysLeft: 6,
            dailyBudgetBytes: 1024 * 1024 * 1024,
            daysUntilExpiry: 10,
            status: QuotaBurnStatus.comfortable,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('en'),
          child: SheetProvider(
            type: SheetType.bottomSheet,
            child: TrafficRecordingSheet(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('GB/d'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'QuickControlCard does not overflow in Android desktop/landscape dense grid',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      tester.view
        ..physicalSize = const Size(720, 480)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(720, 480);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: Center(
              child: SizedBox(
                width: 310,
                height: 152,
                child: QuickControlCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );
}
