import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

class _MockApp extends Mock implements App {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.setTetherPreferredShareMode(null);
  });

  Future<(ProviderContainer, AppLocalizations)> pumpHub(
    WidgetTester tester, {
    required _MockApp mockApp,
    required ShizukuTetherStatus status,
    List<String> addresses = const ['192.168.43.1', '192.168.1.50'],
  }) async {
    when(
      () => mockApp.getShizukuTetherStatus(),
    ).thenAnswer((_) async => status);
    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
    when(
      () => mockApp.getHotspotLanGatewayIp(),
    ).thenAnswer((_) async => '192.168.43.1');
    when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
    when(
      () => mockApp.getAdbPairingStatus(),
    ).thenAnswer((_) async => const {'supported': true, 'paired': false});
    when(() => mockApp.hasRootAccess()).thenAnswer((_) async => false);
    when(
      () => mockApp.requestTetherRootAccess(),
    ).thenAnswer((_) async => false);
    when(
      () => mockApp.setPreferredShareMode(any()),
    ).thenAnswer((_) async => true);
    when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => true);
    when(
      () => mockApp.hasLocalNetworkPermission(),
    ).thenAnswer((_) async => true);
    when(
      () => mockApp.syncAutoShareOnVpn(
        autoShareOnVpn: any(named: 'autoShareOnVpn'),
        includeUsb: any(named: 'includeUsb'),
      ),
    ).thenAnswer((_) async => status);

    tester.view
      ..physicalSize = const Size(420, 2200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
    );
    container.listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = const Size(420, 2200);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          locale: const Locale('en'),
          child: SheetProvider(
            type: SheetType.bottomSheet,
            child: TetherHubSheet(
              showAndroidControls: true,
              loadLanAddresses: () async => addresses,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );
    return (container, l);
  }

  testWidgets(
    'unprivileged device shows all 3 modes, dims locked ones & opens Root guide on tap',
    (tester) async {
      final mockApp = _MockApp();
      final (_, l) = await pumpHub(
        tester,
        mockApp: mockApp,
        status: const ShizukuTetherStatus(
          state: ShizukuState.notInstalled,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: false,
          includeUsb: false,
          lastError: '',
          sdkInt: 34,
        ),
      );

      // Block 1: all 3 modes visible even without Root/ADB.
      expect(find.text(l.tetherModeWifiTransparentTitle), findsOneWidget);
      expect(find.text(l.tetherModeWifiRootTitle), findsOneWidget);
      expect(find.text(l.tetherModeProxyTitle), findsOneWidget);
      expect(find.text(l.tetherBadgeNeedAdb), findsOneWidget);
      expect(find.text(l.tetherBadgeNeedRoot), findsOneWidget);
      expect(find.text(l.tetherBadgeAlwaysReady), findsOneWidget);

      // Block 2 default (ADB): inline 3-step guide shown immediately.
      expect(find.text(l.tetherGuideAdbLockedTitle), findsOneWidget);

      // Tap dimmed Root mode -> shows inline Root guide + Request Root button.
      await tester.tap(find.text(l.tetherModeWifiRootTitle));
      await tester.pumpAndSettle();
      expect(find.text(l.tetherGuideRootLockedTitle), findsOneWidget);
      expect(find.text(l.tetherGuideRootRequestBtn), findsOneWidget);

      await tester.tap(find.text(l.tetherGuideRootRequestBtn));
      await tester.pumpAndSettle();
      verify(() => mockApp.requestTetherRootAccess()).called(1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets('ADB TCP 5555 ready collapses ADB guide into green ready badge', (
    tester,
  ) async {
    final mockApp = _MockApp();
    final (_, l) = await pumpHub(
      tester,
      mockApp: mockApp,
      status: const ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbDaemonAlive: true,
        adbTcpActivePort: 5555,
        sdkInt: 34,
      ),
    );

    expect(
      find.text(l.tetherGuideAdbReadyBadge('ADB TCP 5555')),
      findsOneWidget,
    );
    expect(find.text(l.tetherGuideAdbLockedTitle), findsNothing);
    expect(find.text(l.tetherSoftApConfigTitle), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets(
    'Proxy LAN mode shows platform guide, port, auth & interface picker with no duplicates',
    (tester) async {
      final mockApp = _MockApp();
      final (_, l) = await pumpHub(
        tester,
        mockApp: mockApp,
        status: const ShizukuTetherStatus(
          state: ShizukuState.notInstalled,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: false,
          includeUsb: false,
          lastError: '',
          sdkInt: 34,
        ),
      );

      await tester.tap(find.text(l.tetherModeProxyTitle));
      await tester.pumpAndSettle();

      expect(find.text(l.tetherProxyGuideTitle), findsAtLeastNWidgets(1));
      expect(find.text(l.tetherProxyToggleTitle), findsOneWidget);
      expect(find.text(l.tetherProxyConfigTitle), findsOneWidget);
      expect(find.text(l.tetherInterfaceIpLabel), findsOneWidget);
      expect(find.text(l.port), findsOneWidget);
      expect(find.text(l.authentication), findsOneWidget);
      // No legacy duplicate bottom bank-proxy section.
      expect(find.text(l.tetherBankProxySection), findsNothing);

      // Verify hideIp masks auth password and VPN-off warning appears when allowLan is on while VPN is off.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Proxy LAN masks password under hideIp, shows VPN-off warning when stopped, and Android refresh reloads LAN IPs',
    (tester) async {
      final mockApp = _MockApp();
      var addressLoads = 0;
      when(() => mockApp.getShizukuTetherStatus()).thenAnswer(
        (_) async => const ShizukuTetherStatus(
          state: ShizukuState.notInstalled,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: false,
          includeUsb: false,
          lastError: '',
          sdkInt: 34,
        ),
      );
      when(
        () => mockApp.getBankPrivacyStatus(),
      ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
      when(
        () => mockApp.getHotspotLanGatewayIp(),
      ).thenAnswer((_) async => '192.168.43.1');
      when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
      when(
        () => mockApp.getAdbPairingStatus(),
      ).thenAnswer((_) async => const {'supported': true, 'paired': false});
      when(() => mockApp.hasRootAccess()).thenAnswer((_) async => false);
      when(
        () => mockApp.requestTetherRootAccess(),
      ).thenAnswer((_) async => false);
      when(
        () => mockApp.setPreferredShareMode(any()),
      ).thenAnswer((_) async => true);
      when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => true);
      when(
        () => mockApp.hasLocalNetworkPermission(),
      ).thenAnswer((_) async => true);
      when(
        () => mockApp.syncAutoShareOnVpn(
          autoShareOnVpn: any(named: 'autoShareOnVpn'),
          includeUsb: any(named: 'includeUsb'),
        ),
      ).thenAnswer((_) async => const ShizukuTetherStatus.unsupported());

      tester.view
        ..physicalSize = const Size(420, 2200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2200);
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true));
      container
          .read(networkSettingProvider.notifier)
          .update(
            (s) => s.copyWith.authentication(
              enable: true,
              username: 'lanuser',
              password: 'topsecretpassword',
            ),
          );
      container
          .read(appSettingProvider.notifier)
          .update((s) => s.copyWith(hideIp: true));

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                loadLanAddresses: () async {
                  addressLoads++;
                  return const ['192.168.43.1'];
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );

      // Block 1 shows paused warning badge (NOT Active) while VPN is off.
      expect(find.text(l.tetherProxyNeedsVpnBadge), findsOneWidget);
      expect(find.text(l.tetherBadgeActive), findsNothing);

      await tester.tap(find.text(l.tetherModeProxyTitle));
      await tester.pumpAndSettle();

      // Raw plaintext password must NOT be rendered when hideIp == true.
      expect(find.text('topsecretpassword'), findsNothing);
      expect(find.text('••••••'), findsOneWidget);
      expect(find.text(l.tetherProxyStartVpnNow), findsOneWidget);

      // Android Refresh button triggers BOTH status refresh and address reload.
      final beforeLoads = addressLoads;
      await tester.tap(find.byTooltip(l.appTrafficRefresh));
      await tester.pumpAndSettle();
      expect(addressLoads, greaterThan(beforeLoads));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );
}
