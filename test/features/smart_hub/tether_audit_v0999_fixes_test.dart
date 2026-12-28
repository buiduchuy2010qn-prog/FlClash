import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/hotspot_qr_sheet.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_actions.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_prerequisites_section.dart';
import 'package:fl_clash/features/smart_hub/tether_proxy_config_section.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/quick_control.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

class _MockApp extends Mock implements App {}

class _RecordingSetupAction extends SetupAction {
  int startCount = 0;
  int applyCount = 0;

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    if (running) startCount++;
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCount++;
    return true;
  }
}

void _stubAndroidApp(
  _MockApp mockApp, {
  required ShizukuTetherStatus Function() getStatus,
  required String Function() getGatewayIp,
  required bool Function() hasLocalNetPerm,
  bool Function()? isVpnReady,
  bool rootActive = false,
}) {
  when(
    () => mockApp.getShizukuTetherStatus(),
  ).thenAnswer((_) async => getStatus());
  when(
    () => mockApp.getBankPrivacyStatus(),
  ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
  when(
    () => mockApp.getHotspotLanGatewayIp(),
  ).thenAnswer((_) async => getGatewayIp());
  when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => rootActive);
  when(
    () => mockApp.getAdbPairingStatus(),
  ).thenAnswer((_) async => const {'supported': true, 'paired': true});
  when(() => mockApp.hasRootAccess()).thenAnswer((_) async => false);
  when(() => mockApp.requestTetherRootAccess()).thenAnswer((_) async => false);
  when(
    () => mockApp.isVpnReadyForTether(),
  ).thenAnswer((_) async => isVpnReady?.call() ?? true);
  when(
    () => mockApp.hasLocalNetworkPermission(),
  ).thenAnswer((_) async => hasLocalNetPerm());
  when(
    () => mockApp.requestLocalNetworkPermission(
      userInitiated: any(named: 'userInitiated'),
    ),
  ).thenAnswer((_) async => false);
  when(() => mockApp.openAppSettings()).thenAnswer((_) async => true);
  when(
    () => mockApp.setPreferredShareMode(any()),
  ).thenAnswer((_) async => true);
  when(
    () => mockApp.syncAutoShareOnVpn(
      autoShareOnVpn: any(named: 'autoShareOnVpn'),
      includeUsb: any(named: 'includeUsb'),
    ),
  ).thenAnswer((_) async => getStatus());
  when(
    () => mockApp.setWaitHotspotMode(
      enabled: any(named: 'enabled'),
      mode: any(named: 'mode'),
    ),
  ).thenAnswer((inv) async {
    final enabled = inv.namedArguments[#enabled] as bool;
    final mode = inv.namedArguments[#mode] as String;
    final current = getStatus();
    return ShizukuTetherStatus(
      state: current.state,
      active: false,
      wifiHotspotActive: current.wifiHotspotActive,
      autoShareOnVpn: current.autoShareOnVpn,
      includeUsb: current.includeUsb,
      lastError: '',
      privilegeMode: current.privilegeMode,
      adbPaired: current.adbPaired,
      adbConnected: current.adbConnected,
      adbDaemonAlive: current.adbDaemonAlive,
      sdkInt: current.sdkInt,
      waitHotspotArmed: enabled && mode.isNotEmpty,
      waitHotspotMode: enabled ? mode : '',
      waitHotspotState: enabled && mode.isNotEmpty ? 'waiting' : 'off',
    );
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.setTetherPreferredShareMode(null);
  });

  test(
    'Unified ADB readiness: paired-only is never 4/4 or connected, yet remains reconnectable',
    () {
      final l = lookupAppLocalizations(const Locale('en'));
      const pairedOnly = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: true,
        adbDaemonAlive: false,
        adbConnected: false,
        adbTcpActivePort: 0,
        sdkInt: 34,
      );

      expect(isAdbBackendConnected(pairedOnly), isFalse);
      expect(isShizukuBackendReady(pairedOnly), isFalse);
      expect(
        isPrivilegedHotspotBackendReady(pairedOnly, hasRoot: false),
        isFalse,
      );
      expect(isAdbPairedButDisconnected(pairedOnly), isTrue);
      expect(resolveActivePrivilegeTier(pairedOnly), ActivePrivilegeTier.basic);

      final access = resolveTetherModeAccess(
        TetherShareMode.autoTesttun,
        status: pairedOnly,
        hasRoot: false,
      );
      expect(access.isReady, isFalse);
      expect(access.isAdbReady, isFalse);
      expect(access.isShizukuReady, isFalse);

      final reqs = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.autoTesttun,
        status: pairedOnly,
        access: access,
        hasRoot: false,
        isVpnRunning: true,
      );
      expect(reqs.metCount, 3);
      expect(reqs.totalCount, 4);
      expect(reqs.allMet, isFalse);
      expect(reqs.canEnable, isTrue);
      final privItem = reqs.items.firstWhere(
        (item) => item.id == TetherRequirementId.privilege,
      );
      expect(privItem.met, isFalse);
      expect(privItem.blocking, isFalse);
      expect(privItem.subtitle, l.adbPairedReconnectStatus);
    },
  );

  testWidgets(
    'Paired-only ADB locks SoftAP config, shows 3/4, yet still allows toggle reconnect',
    (tester) async {
      final mockApp = _MockApp();
      const pairedOnly = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: true,
        adbDaemonAlive: false,
        adbConnected: false,
        sdkInt: 34,
      );
      _stubAndroidApp(
        mockApp,
        getStatus: () => pairedOnly,
        getGatewayIp: () => '',
        hasLocalNetPerm: () => true,
      );

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                loadLanAddresses: () async => const [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text(l.tetherReqSectionTitle(3, 4)), findsOneWidget);
      expect(find.text(l.tetherSoftApConfigDesc), findsNothing);
      expect(find.text(l.tetherLockedFeatureNeedPriv), findsWidgets);

      // SoftAP stays locked when ADB is only paired, not connected.
      await tester.tap(find.text(l.tetherSoftApConfigTitle));
      await tester.pumpAndSettle();
      expect(find.byType(HotspotQrSheet), findsNothing);

      // Tapping main hotspot toggle still triggers auto-reconnect on native,
      // yet UI must stay 3/4 and keep Start Hotspot / SoftAP locked while disconnected.
      await tester.tap(find.text(l.tetherHotspotToggle));
      await tester.pumpAndSettle();
      verify(
        () => mockApp.setWaitHotspotMode(enabled: true, mode: 'auto_testtun'),
      ).called(1);
      expect(find.text(l.tetherReqSectionTitle(3, 4)), findsOneWidget);
      expect(find.text(l.tetherWaitHotspotWaitingDesc), findsNothing);
      expect(find.text(l.tetherStartSystemHotspotNowTitle), findsNothing);
      expect(find.text(l.adbPairedReconnectStatus), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'QuickControlCard uses unified ADB readiness for paired-only and unconfigured states',
    (tester) async {
      final mockApp = _MockApp();
      var currentStatus = const ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: true,
        adbDaemonAlive: false,
        adbConnected: false,
        sdkInt: 34,
      );
      _stubAndroidApp(
        mockApp,
        getStatus: () => currentStatus,
        getGatewayIp: () => '',
        hasLocalNetPerm: () => true,
      );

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
      expect(find.text(l.adbPairedReconnectStatus), findsOneWidget);

      currentStatus = const ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: false,
        adbDaemonAlive: false,
        adbConnected: false,
        sdkInt: 34,
      );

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

      expect(find.text(l.quickControlHotspotNeedSetup), findsOneWidget);
    },
  );

  testWidgets(
    'Proxy LAN hides copy/QR on Android 17 LAN revocation and live QR updates on network switch & revocation',
    (tester) async {
      final mockApp = _MockApp();
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 37,
      );
      var currentIps = <String>['192.168.43.1'];
      var localNetGranted = true;
      _stubAndroidApp(
        mockApp,
        getStatus: () => api37Status,
        getGatewayIp: () => '',
        hasLocalNetPerm: () => localNetGranted,
      );

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                initialMode: TetherShareMode.proxyLan,
                loadLanAddresses: () async => currentIps,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text('http://192.168.43.1:7890'), findsOneWidget);
      expect(find.text(l.tetherShowQrButton), findsOneWidget);

      // Network switches while hub is open -> 3s poll refreshes LAN IP.
      currentIps = <String>['192.168.50.9'];
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('http://192.168.50.9:7890'), findsOneWidget);
      expect(find.text('http://192.168.43.1:7890'), findsNothing);

      // Open live LAN Proxy QR sheet.
      await tester.tap(find.text(l.tetherShowQrButton));
      await tester.pumpAndSettle();
      expect(find.byType(HotspotQrSheet), findsOneWidget);
      expect(find.byType(QrCodeView), findsOneWidget);
      expect(find.text('http://192.168.50.9:7890'), findsWidgets);

      // Switch Wi-Fi while QR sheet is open -> live QR updates to new IP.
      currentIps = <String>['192.168.88.7'];
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text('http://192.168.88.7:7890'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text('http://192.168.50.9:7890'),
        ),
        findsNothing,
      );

      // Revoke Android 17 Local Network permission while QR sheet is open ->
      // QR and Copy buttons vanish immediately and unavailable card appears.
      localNetGranted = false;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.byType(QrCodeView),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text(l.tetherCopyEndpoint),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text(l.tetherReqLocalNetTitle),
        ),
        findsOneWidget,
      );

      // Close QR sheet and confirm TetherProxyConfigSection also hides Copy/QR.
      Navigator.of(tester.element(find.byType(HotspotQrSheet))).pop();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(TetherProxyConfigSection),
          matching: find.text(l.tetherShowQrButton),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(TetherProxyConfigSection),
          matching: find.text(l.tetherProxyHttpUrl),
        ),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  test(
    'waitForVpnReadyForTether bounds unresponsive and slow Android plugin calls within timeout',
    () async {
      // Case 1: Hung plugin call never completes -> bounded by .timeout().
      final hungPlugin = _MockApp();
      when(
        () => hungPlugin.isVpnReadyForTether(),
      ).thenAnswer((_) => Completer<bool>().future);

      final sw = Stopwatch()..start();
      final hungResult = await waitForVpnReadyForTether(
        plugin: hungPlugin,
        isVpnStarted: () => true,
        isCancelled: () => false,
        timeout: const Duration(milliseconds: 120),
        pollInterval: const Duration(milliseconds: 50),
      );
      sw.stop();
      expect(hungResult, isFalse);
      expect(sw.elapsedMilliseconds, lessThan(1000));

      // Case 2: Slow plugin taking 3s per call -> must not exceed 8s budget.
      final slowPlugin = _MockApp();
      var virtualNow = DateTime(2026, 12, 27, 12, 0, 0);
      var callCount = 0;
      when(() => slowPlugin.isVpnReadyForTether()).thenAnswer((_) async {
        callCount++;
        virtualNow = virtualNow.add(const Duration(seconds: 3));
        return false;
      });

      final slowResult = await waitForVpnReadyForTether(
        plugin: slowPlugin,
        isVpnStarted: () => true,
        isCancelled: () => false,
        timeout: const Duration(seconds: 8),
        pollInterval: const Duration(milliseconds: 250),
        now: () => virtualNow,
        delay: (step) async {
          virtualNow = virtualNow.add(step);
        },
      );
      expect(slowResult, isFalse);
      expect(callCount, lessThanOrEqualTo(3));

      // Case 3: True arriving after timeout elapsed must be rejected.
      final latePlugin = _MockApp();
      var lateNow = DateTime(2026, 12, 27, 12, 0, 0);
      when(() => latePlugin.isVpnReadyForTether()).thenAnswer((_) async {
        lateNow = lateNow.add(const Duration(seconds: 9));
        return true;
      });
      final lateResult = await waitForVpnReadyForTether(
        plugin: latePlugin,
        isVpnStarted: () => true,
        isCancelled: () => false,
        timeout: const Duration(seconds: 8),
        now: () => lateNow,
      );
      expect(lateResult, isFalse);
    },
  );

  testWidgets(
    'Standalone HotspotQrSheet follows live VPN, LAN, IP, and Android 17 permission gates',
    (tester) async {
      final mockApp = _MockApp();
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 37,
      );
      var ips = <String>['192.168.10.2'];
      var localNetGranted = true;
      final firstPerm = Completer<bool>();
      var permCalls = 0;
      _stubAndroidApp(
        mockApp,
        getStatus: () => api37Status,
        getGatewayIp: () => '',
        hasLocalNetPerm: () => localNetGranted,
      );
      when(() => mockApp.hasLocalNetworkPermission()).thenAnswer((_) {
        permCalls++;
        return permCalls == 1
            ? firstPerm.future
            : Future.value(localNetGranted);
      });

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: HotspotQrSheet(
                host: '192.168.10.2',
                port: 7890,
                loadLanAddresses: () async => ips,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final l = AppLocalizations.of(
        tester.element(find.byType(HotspotQrSheet)),
      );
      expect(find.byType(QrCodeView), findsNothing);
      expect(find.text(l.tetherCopyEndpoint), findsNothing);

      firstPerm.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsOneWidget);
      expect(find.text('http://192.168.10.2:7890'), findsOneWidget);

      ips = <String>['192.168.77.5'];
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('http://192.168.77.5:7890'), findsOneWidget);
      expect(find.text('http://192.168.10.2:7890'), findsNothing);

      // Stopping VPN hides standalone QR.
      container.read(runTimeProvider.notifier).value = null;
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsNothing);

      container.read(runTimeProvider.notifier).value = 1;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsOneWidget);

      localNetGranted = false;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsNothing);
      expect(find.text(l.tetherReqLocalNetTitle), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'VPN stop mid-toggle cancels Proxy LAN without enabling allowLan or applying profile',
    (tester) async {
      final mockApp = _MockApp();
      final setup = _RecordingSetupAction();
      const api34Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 34,
      );
      final vpnProbe = Completer<bool>();
      var probeCount = 0;
      _stubAndroidApp(
        mockApp,
        getStatus: () => api34Status,
        getGatewayIp: () => '192.168.42.1',
        hasLocalNetPerm: () => true,
      );
      when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) {
        probeCount++;
        return probeCount == 1 ? Future.value(true) : vpnProbe.future;
      });

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          mobileAppPluginProvider.overrideWithValue(mockApp),
          setupActionProvider.overrideWith(() => setup),
        ],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                initialMode: TetherShareMode.proxyLan,
                loadLanAddresses: () async => const ['192.168.42.1'],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      vpnProbe.complete(true);
      await tester.pumpAndSettle();

      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applyCount, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Denied LAN stays fail-closed when plugin returns unsupported (sdkInt=0)',
    (tester) async {
      final mockApp = _MockApp();
      final setup = _RecordingSetupAction();
      var currentStatus = const ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 37,
      );
      const permGranted = false;
      _stubAndroidApp(
        mockApp,
        getStatus: () => currentStatus,
        getGatewayIp: () => '192.168.42.1',
        hasLocalNetPerm: () => permGranted,
      );

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          mobileAppPluginProvider.overrideWithValue(mockApp),
          setupActionProvider.overrideWith(() => setup),
        ],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                initialMode: TetherShareMode.proxyLan,
                loadLanAddresses: () async => const ['192.168.42.1'],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      currentStatus = const ShizukuTetherStatus.unsupported();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text(l.tetherShowQrButton), findsNothing);
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applyCount, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Selected gateway IP persists across 3s refresh; losing IPs hides QR; disabling LAN shows LAN-off message',
    (tester) async {
      final mockApp = _MockApp();
      const api34Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 34,
      );
      var gateway = '192.168.42.1';
      var dartIps = <String>['192.168.1.17'];
      _stubAndroidApp(
        mockApp,
        getStatus: () => api34Status,
        getGatewayIp: () => gateway,
        hasLocalNetPerm: () => true,
      );

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container.read(localIpProvider.notifier).value = '192.168.1.17';
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                initialMode: TetherShareMode.proxyLan,
                loadLanAddresses: () async => dartIps,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      await tester.ensureVisible(find.text(l.tetherInterfaceIpLabel));
      await tester.tap(find.text(l.tetherInterfaceIpLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('192.168.42.1').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l.tetherShowQrButton));
      await tester.tap(find.text(l.tetherShowQrButton));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text('http://192.168.42.1:7890'),
        ),
        findsOneWidget,
      );

      // Losing both gateway and Dart IPs clears stale localIpProvider fallback.
      gateway = '';
      dartIps = const [];
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.byType(QrCodeView),
        ),
        findsNothing,
      );

      // Turning off allowLan while VPN runs shows LAN-off copy, not VPN-off.
      gateway = '192.168.42.1';
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: false));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text(l.tetherStatusLanOff),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(HotspotQrSheet),
          matching: find.text(l.tetherProxyNeedsVpnBadge),
        ),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'QuickControlCard withholds green Proxy LAN when LAN permission is denied or VPN is not ready',
    (tester) async {
      final mockApp = _MockApp();
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 37,
      );
      var permGranted = false;
      var vpnReady = true;
      _stubAndroidApp(
        mockApp,
        getStatus: () => api37Status,
        getGatewayIp: () => '',
        hasLocalNetPerm: () => permGranted,
        isVpnReady: () => vpnReady,
      );

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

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
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsNothing);

      // Permission granted but VPN not ready -> still must not show green ON.
      permGranted = true;
      vpnReady = false;
      container.read(appVisibleProvider.notifier).value = false;
      await tester.pump();
      container.read(appVisibleProvider.notifier).value = true;
      await tester.pumpAndSettle();
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsNothing);

      // Both ready -> shows green Proxy LAN ON.
      vpnReady = true;
      container.read(appVisibleProvider.notifier).value = false;
      await tester.pump();
      container.read(appVisibleProvider.notifier).value = true;
      await tester.pumpAndSettle();
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsOneWidget);
    },
  );

  testWidgets(
    'Pending Android 17 permission & hung VPN probe never leak QR, and desktop queues IP refresh',
    (tester) async {
      final mockApp = _MockApp();
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 37,
      );
      final pendingPerm = Completer<bool>();
      _stubAndroidApp(
        mockApp,
        getStatus: () => api37Status,
        getGatewayIp: () => '192.168.42.1',
        hasLocalNetPerm: () => false,
      );
      when(
        () => mockApp.hasLocalNetworkPermission(),
      ).thenAnswer((_) => pendingPerm.future);
      when(
        () => mockApp.isVpnReadyForTether(),
      ).thenAnswer((_) => Completer<bool>().future);

      tester.view
        ..physicalSize = const Size(420, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                initialMode: TetherShareMode.proxyLan,
                loadLanAddresses: () async => const ['192.168.42.1'],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final l = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      expect(find.text(l.tetherShowQrButton), findsNothing);
      expect(find.text(l.tetherProxyHttpUrl), findsNothing);
      pendingPerm.complete(false);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text(l.tetherShowQrButton), findsNothing);

      // Desktop mode queues a second IP load when localIpProvider changes mid-load.
      final secondLoad = Completer<List<String>>();
      var loadCalls = 0;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: false,
                loadLanAddresses: () {
                  loadCalls++;
                  if (loadCalls == 1) return Future.value(['192.168.1.10']);
                  if (loadCalls == 2) return secondLoad.future;
                  return Future.value(['192.168.5.19']);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      container.read(localIpProvider.notifier).value = '192.168.2.20';
      await tester.pump();
      container.read(localIpProvider.notifier).value = '192.168.5.19';
      await tester.pump();
      secondLoad.complete(['192.168.2.20']);
      await tester.pumpAndSettle();

      expect(loadCalls, 3);
      expect(find.text('192.168.5.19'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );
}
