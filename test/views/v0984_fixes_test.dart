import 'package:fl_clash/bootstrap.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/widgets/profile_detail.dart';
import 'package:fl_clash/views/dashboard/widgets/quick_control.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _MockApp extends Mock implements App {}

BankPrivacyStatus _bankStatus({
  required bool isBankSafe,
  required int exposedCount,
}) {
  return BankPrivacyStatus(
    supported: true,
    sdkInt: 34,
    hasWriteSecureSettings: true,
    developerOptionsEnabled: exposedCount > 0,
    usbDebuggingEnabled: exposedCount > 0,
    wirelessDebuggingEnabled: false,
    exposedCount: exposedCount,
    isBankSafe: isBankSafe,
    debugOnlyHidden: false,
    stealthMode: 'off',
    stealthActive: false,
    grantCommand: '',
    adbGrantCommand: '',
  );
}

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  test(
    'ensureQuickControlDashboardCard inserts once after outboundMode',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(appSettingProvider.notifier)
          .update(
            (s) => s.copyWith(
              dashboardWidgets: const [
                DashboardWidget.currentOutbound,
                DashboardWidget.networkSpeed,
                DashboardWidget.outboundMode,
                DashboardWidget.profiles,
              ],
            ),
          );

      await ensureQuickControlDashboardCard(container);
      expect(container.read(appSettingProvider).dashboardWidgets, const [
        DashboardWidget.currentOutbound,
        DashboardWidget.networkSpeed,
        DashboardWidget.outboundMode,
        DashboardWidget.quickControl,
        DashboardWidget.profiles,
      ]);

      // Removing afterwards must NOT be undone by a subsequent launch.
      container
          .read(appSettingProvider.notifier)
          .update(
            (s) => s.copyWith(
              dashboardWidgets: const [
                DashboardWidget.currentOutbound,
                DashboardWidget.networkSpeed,
                DashboardWidget.outboundMode,
                DashboardWidget.profiles,
              ],
            ),
          );

      await ensureQuickControlDashboardCard(container);
      expect(
        container.read(appSettingProvider).dashboardWidgets,
        isNot(contains(DashboardWidget.quickControl)),
      );
    },
  );

  testWidgets('QuickControlCard shows live Android hotspot and bank status', (
    tester,
  ) async {
    final mockApp = _MockApp();
    when(() => mockApp.getShizukuTetherStatus()).thenAnswer(
      (_) async => const ShizukuTetherStatus(
        state: ShizukuState.active,
        active: true,
        wifiHotspotActive: true,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        shizukuInstalled: false,
        rootAvailable: false,
        adbPaired: true,
        adbHelperRunning: true,
        adbDaemonAlive: true,
        adbTcpMode: true,
        adbTcpPort: 5555,
        adbTcpActivePort: 5555,
        usbDebuggingEnabled: true,
        oem: 'standard',
        sdkInt: 34,
        batteryUnrestricted: true,
        upstreamStatus: 'ok',
        upstreamIface: 'tun0',
        sessionStartedAtMs: 0,
        serverNowMs: 0,
        shizukuVersion: null,
        connectedClients: [
          TetherConnectedClient(
            ip: '192.168.43.10',
            mac: 'aa:bb:cc:dd:ee:01',
            hostname: 'Phone',
          ),
          TetherConnectedClient(
            ip: '192.168.43.11',
            mac: 'aa:bb:cc:dd:ee:02',
            hostname: 'Tablet',
          ),
        ],
        connectedClientCount: 2,
        strictKillSwitch: false,
        clientBlockingSupported: true,
        todayHotspotBytes: 0,
        blockedClients: [],
        dailyClientHistory: [],
        automationConfig: HotspotAutomationConfig(),
      ),
    );
    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => _bankStatus(isBankSafe: false, exposedCount: 2));

    final container = ProviderContainer(
      overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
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
            child: QuickControlCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l = AppLocalizations.of(
      tester.element(find.byType(QuickControlCard)),
    );
    expect(find.text('${l.running} · 2'), findsOneWidget);
    expect(find.text(l.bankPrivacyStatusExposed(2)), findsOneWidget);

    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => _bankStatus(isBankSafe: true, exposedCount: 0));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('en'),
          child: SheetProvider(
            type: SheetType.bottomSheet,
            child: QuickControlCard(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l.bankPrivacyStatusSafe), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ProfileDetailSheet inspects inactive profile by id without runtime stats',
    (tester) async {
      const activeProfile = Profile(
        id: 1,
        label: 'Active Profile',
        autoUpdateDuration: Duration.zero,
      );
      const inactiveProfile = Profile(
        id: 2,
        label: 'Inactive Backup',
        autoUpdateDuration: Duration.zero,
      );

      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(
            () => TestProfiles(const [activeProfile, inactiveProfile]),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(currentProfileIdProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: ProfileDetailSheet(profileId: 2),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(ProfileDetailSheet)),
      );
      expect(find.text('Inactive Backup'), findsOneWidget);
      expect(find.text('Active Profile'), findsNothing);
      expect(find.byTooltip(l.runtimeConfig), findsNothing);
      expect(find.text(l.proxyGroup), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DashboardView exposes 1-tap network optimize action', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(390, 844);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('en'),
          child: SheetProvider(
            type: SheetType.bottomSheet,
            child: DashboardView(platform: SupportPlatform.Android),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final l = AppLocalizations.of(tester.element(find.byType(DashboardView)));
    expect(find.byTooltip(l.networkOptimizeTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
