import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_adb_pairing_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hotspot_hero_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_actions.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_mode_selector.dart';
import 'package:fl_clash/features/smart_hub/tether_permission_guide.dart';
import 'package:fl_clash/features/smart_hub/tether_prerequisites_section.dart';
import 'package:fl_clash/features/smart_hub/tether_proxy_config_section.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/manager/vpn_manager.dart';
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

class _StubSetupAction extends SetupAction {
  var startCalls = 0;
  var applyCalls = 0;
  var nextApplyResult = true;

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    startCalls++;
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCalls++;
    return nextApplyResult;
  }
}

void _stubCommonApp(
  _MockApp mockApp, {
  required ShizukuTetherStatus status,
  String gatewayIp = '',
  bool vpnReady = true,
  bool localNetGranted = true,
}) {
  when(() => mockApp.getShizukuTetherStatus()).thenAnswer((_) async => status);
  when(
    () => mockApp.getBankPrivacyStatus(),
  ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
  when(
    () => mockApp.getHotspotLanGatewayIp(),
  ).thenAnswer((_) async => gatewayIp);
  when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
  when(
    () => mockApp.getAdbPairingStatus(),
  ).thenAnswer((_) async => const {'supported': true, 'paired': false});
  when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => vpnReady);
  when(
    () => mockApp.hasLocalNetworkPermission(),
  ).thenAnswer((_) async => localNetGranted);
  when(
    () => mockApp.requestLocalNetworkPermission(
      userInitiated: any(named: 'userInitiated'),
    ),
  ).thenAnswer((_) async => localNetGranted);
  when(() => mockApp.openAppSettings()).thenAnswer((_) async => true);
  when(
    () => mockApp.setPreferredShareMode(any()),
  ).thenAnswer((_) async => true);
  when(() => mockApp.requestTetherRootAccess()).thenAnswer((_) async => false);
  when(
    () => mockApp.syncAutoShareOnVpn(
      autoShareOnVpn: any(named: 'autoShareOnVpn'),
      includeUsb: any(named: 'includeUsb'),
    ),
  ).thenAnswer((_) async => status);
}

Future<(ProviderContainer, AppLocalizations)> _pumpHub(
  WidgetTester tester, {
  required _MockApp mockApp,
  required List<String> Function() addresses,
  _StubSetupAction? setupAction,
  TetherShareMode? initialMode,
  bool allowLan = false,
  bool vpnRunning = false,
}) async {
  tester.view
    ..physicalSize = const Size(420, 2600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      mobileAppPluginProvider.overrideWithValue(mockApp),
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(420, 2600);
  if (allowLan) {
    container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(allowLan: true));
  }
  if (vpnRunning) {
    container.read(runTimeProvider.notifier).value = 1;
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(
          type: SheetType.bottomSheet,
          child: TetherHubSheet(
            showAndroidControls: true,
            initialMode: initialMode,
            loadLanAddresses: () async => addresses(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final l = AppLocalizations.of(tester.element(find.byType(CustomScrollView)));
  return (container, l);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.setTetherPreferredShareMode(null);
    resetSharingSheetMountStateForTest();
  });

  test(
    'A01/FC-01/FC-02/#8: empty IPs leave host empty and savedRoot never flashes active',
    () {
      final l = lookupAppLocalizations(const Locale('en'));
      const hotspotOnly = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: true,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        rootAvailable: true,
        rootGranted: false,
        sdkInt: 34,
      );
      final data = resolveTetherAndroidHubViewData(
        status: hotspotOnly,
        hasRootBase: false,
        liveRootActive: null,
        savedRoot: true,
        preferredRaw: TetherShareMode.proxyLan.name,
        selectedShareMode: TetherShareMode.proxyLan,
        lanGatewayIp: '',
        localIp: null,
        addresses: const [],
        selectedAddress: null,
        allowLan: true,
        isVpnRunning: true,
        mixedPort: 7890,
        hideIp: false,
      );
      expect(data.hasDetectedProxyAddress, isFalse);
      expect(data.host, isEmpty);
      expect(data.rootShare, isFalse);
      expect(
        resolveActivePrivilegeTier(hotspotOnly),
        ActivePrivilegeTier.basic,
      );
      final reqs = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.proxyLan,
        status: hotspotOnly,
        access: data.modeAccess,
        hasRoot: data.hasRoot,
        isVpnRunning: true,
        hasDetectedProxyAddress: false,
      );
      final lanItem = reqs.items.firstWhere(
        (i) => i.id == TetherRequirementId.lanOrHotspot,
      );
      expect(lanItem.met, isFalse);
    },
  );

  testWidgets(
    'A01 & A02 (FC-01/FC-02): waits for LAN IP, hides Copy/QR and 192.168.43.1 until IP arrives',
    (tester) async {
      final mockApp = _MockApp();
      var currentIps = <String>[];
      const status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: true,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 34,
        vpnReady: true,
      );
      _stubCommonApp(mockApp, status: status, gatewayIp: '', vpnReady: true);
      final (_, l) = await _pumpHub(
        tester,
        mockApp: mockApp,
        initialMode: TetherShareMode.proxyLan,
        allowLan: true,
        vpnRunning: true,
        addresses: () => currentIps,
      );

      expect(find.text('192.168.43.1'), findsNothing);
      expect(find.text(l.tetherStatusWaitingLanIp), findsAtLeastNWidgets(1));
      expect(find.text(l.tetherBadgeActive), findsNothing);
      expect(find.text(l.tetherProxyHttpUrl), findsNothing);
      expect(find.text(l.tetherShowQrButton), findsNothing);
      expect(
        find.textContaining(l.tetherProxyWaitIpGuideHint),
        findsAtLeastNWidgets(1),
      );

      currentIps = const ['192.168.55.1'];
      await tester.tap(find.byTooltip(l.appTrafficRefresh));
      await tester.pumpAndSettle();

      expect(find.text(l.tetherBadgeActive), findsOneWidget);
      expect(find.text(l.tetherProxyHttpUrl), findsOneWidget);
      expect(find.text(l.tetherShowQrButton), findsOneWidget);
      expect(find.text('http://192.168.55.1:7890'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'A03 (FC-04): runTime != null while isVpnReadyForTether == false blocks Proxy LAN',
    (tester) async {
      final mockApp = _MockApp();
      final setupAction = _StubSetupAction();
      const status = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: true,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 34,
        vpnReady: false,
      );
      _stubCommonApp(
        mockApp,
        status: status,
        gatewayIp: '192.168.43.1',
        vpnReady: false,
      );
      final (container, l) = await _pumpHub(
        tester,
        mockApp: mockApp,
        setupAction: setupAction,
        initialMode: TetherShareMode.proxyLan,
        allowLan: false,
        vpnRunning: true,
        addresses: () => const ['192.168.43.1'],
      );

      expect(find.text(l.tetherBadgeActive), findsNothing);
      final ready = await prepareAndroidProxyLanToggle(
        plugin: mockApp,
        l: l,
        sdkInt: 34,
        lanPermissionDenied: false,
        onFixLocalNetwork: () async {},
        onMarkLanDenied: () {},
        ensureVpnStarted: () async => true,
        isVpnStarted: () => true,
        isCancelled: () => false,
        onVpnReady: (_) {},
        persistProxyLanPreference: () {},
        disarmConflictingModes: () async {},
        vpnReadyTimeout: const Duration(milliseconds: 20),
        vpnReadyPollInterval: const Duration(milliseconds: 10),
        delay: (_) async {},
      );
      expect(ready, isFalse);
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);

      // Verify waitForVpnReadyForTether succeeds once native flips to true.
      var polls = 0;
      when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async {
        polls++;
        return polls >= 2;
      });
      final becameReady = await waitForVpnReadyForTether(
        plugin: mockApp,
        isVpnStarted: () => true,
        isCancelled: () => false,
        timeout: const Duration(milliseconds: 50),
        pollInterval: const Duration(milliseconds: 10),
        delay: (_) async {},
      );
      expect(becameReady, isTrue);
      expect(polls, 2);

      // Verify explicit status.vpnReady == false overrides runningVpnEnable == true.
      final vpnData = buildTetherAndroidHubData(
        status: status,
        hasRootBase: false,
        liveRootActive: false,
        savedRoot: false,
        preferredRaw: TetherShareMode.proxyLan.name,
        selectedShareMode: TetherShareMode.proxyLan,
        lanGatewayIp: '192.168.43.1',
        localIp: null,
        addresses: const ['192.168.43.1'],
        selectedAddress: null,
        allowLan: true,
        isVpnRunning: true,
        isAndroidWithPlugin: true,
        vpnReadyConfirmed: null,
        runningVpnEnable: true,
        mixedPort: 7890,
        hideIp: false,
        lanPermissionDenied: false,
      );
      expect(vpnData.isVpnRunning, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  test(
    'A04 (FC-03): executeAllowLanToggle rolls back on applyProfile failure',
    () async {
      final l = lookupAppLocalizations(const Locale('en'));
      var allowLan = false;
      String? capturedError;
      await executeAllowLanToggle(
        l: l,
        enable: true,
        isAndroidMode: true,
        previousAllowLan: false,
        prepareAndroid: () async => true,
        setAllowLan: (v) => allowLan = v,
        isConfigMounted: () => true,
        applyProfile: () async => false,
        startDesktopVpn: () async {},
        isVpnUpAfterApply: () => true,
        mixedPort: () => 7890,
        isMounted: () => true,
        onApplyError: (m) => capturedError = m,
        onRefreshAndroid: () {},
      );
      expect(allowLan, isFalse);
      expect(capturedError, l.tetherAllowLanApplyError);
    },
  );

  testWidgets(
    'A05 (FC-05): VpnManager fails closed on duplicate start, sdkInt 0, and API 37 denial',
    (tester) async {
      final mockApp = _MockApp();
      final gate = Completer<ShizukuTetherStatus>();
      var statusCalls = 0;
      var rootCalls = 0;
      when(() => mockApp.getShizukuTetherStatus()).thenAnswer((_) {
        statusCalls++;
        return gate.future;
      });
      when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => true);
      when(
        () => mockApp.hasLocalNetworkPermission(),
      ).thenAnswer((_) async => false);
      when(() => mockApp.setRootHotspotShare(true)).thenAnswer((_) async {
        rootCalls++;
        return true;
      });
      when(
        () => mockApp.syncAutoShareOnVpn(
          autoShareOnVpn: any(named: 'autoShareOnVpn'),
          includeUsb: any(named: 'includeUsb'),
        ),
      ).thenAnswer((_) async => const ShizukuTetherStatus.unsupported());

      await preferences.setAutoShareOnVpn(true);
      await preferences.setRootHotspotShare(true);
      await preferences.setTetherPreferredShareMode('rootIptables');
      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(mockApp)],
      );
      addTearDown(container.dispose);
      globalState.container = container;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: VpnManager(child: SizedBox.shrink())),
        ),
      );
      container.read(runTimeProvider.notifier).value = 1;
      container.read(runningVpnOptionsProvider.notifier).value = container
          .read(vpnOptionsProvider)
          .value;
      await tester.pump();
      // Mode switched mid-await before status returns -> must abort root start.
      container.read(tetherPreferredShareModeProvider.notifier).value =
          'proxyLan';
      gate.complete(
        const ShizukuTetherStatus(
          state: ShizukuState.ready,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: true,
          includeUsb: false,
          lastError: '',
          rootGranted: true,
          sdkInt: 37,
        ),
      );
      await tester.pumpAndSettle();
      expect(statusCalls, 1);
      expect(rootCalls, 0);
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);

      // First verify sdkInt == 0 fails closed (no Root start, no allowLan).
      when(() => mockApp.getShizukuTetherStatus()).thenAnswer(
        (_) async => const ShizukuTetherStatus(
          state: ShizukuState.notInstalled,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: true,
          includeUsb: false,
          lastError: '',
          rootGranted: true,
          sdkInt: 0,
        ),
      );
      container.read(tetherPreferredShareModeProvider.notifier).value =
          'rootIptables';
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      container.read(runTimeProvider.notifier).value = 2;
      await tester.pumpAndSettle();
      expect(rootCalls, 0);
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);

      // Next verify API 37 denied Local Network permission fails closed.
      when(() => mockApp.getShizukuTetherStatus()).thenAnswer(
        (_) async => const ShizukuTetherStatus(
          state: ShizukuState.notInstalled,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: true,
          includeUsb: false,
          lastError: '',
          sdkInt: 37,
        ),
      );
      container.read(tetherPreferredShareModeProvider.notifier).value =
          'proxyLan';
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      container.read(runTimeProvider.notifier).value = 3;
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
    },
  );

  test(
    'A09/#15: executeWaitHotspotModeToggle syncs preferredMode first, rolls back on !armed, and rejects empty lastError',
    () async {
      final mockApp = _MockApp();
      final order = <String>[];
      const failStatus = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        sdkInt: 34,
        waitHotspotArmed: false,
      );
      when(() => mockApp.setPreferredShareMode(any())).thenAnswer((inv) async {
        order.add('preferred:${inv.positionalArguments.single}');
        return true;
      });
      when(
        () => mockApp.setWaitHotspotMode(
          enabled: any(named: 'enabled'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async {
        order.add('wait');
        return failStatus;
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final l = lookupAppLocalizations(const Locale('en'));
      var persisted = 0;
      final outcome = await executeWaitHotspotModeToggle(
        plugin: mockApp,
        actions: container.read(systemActionProvider.notifier),
        l: l,
        mode: TetherShareMode.rootIptables,
        enable: true,
        persistPreferredMode: () => persisted++,
        isMounted: () => true,
      );
      expect(order, ['preferred:rootIptables', 'wait', 'preferred:']);
      expect(persisted, 0);
      expect(outcome?.armedOk, isFalse);
      expect(outcome?.errorMessage, l.tetherWaitHotspotArmFailedTip);
    },
  );

  testWidgets(
    'A09: switching armed ADB Wait Mode to Proxy LAN disarms & persists across reopen',
    (tester) async {
      final mockApp = _MockApp();
      const armedAdb = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: true,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbDaemonAlive: true,
        adbTcpActivePort: 5555,
        sdkInt: 34,
        waitHotspotArmed: true,
        waitHotspotMode: 'auto_testtun',
        waitHotspotState: 'waiting',
      );
      const disarmed = ShizukuTetherStatus(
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
      );
      _stubCommonApp(mockApp, status: armedAdb, gatewayIp: '192.168.43.1');
      when(
        () => mockApp.setWaitHotspotMode(enabled: false, mode: ''),
      ).thenAnswer((_) async => disarmed);
      final (container, l) = await _pumpHub(
        tester,
        mockApp: mockApp,
        vpnRunning: true,
        addresses: () => const ['192.168.43.1'],
      );

      await tester.tap(find.text(l.tetherModeProxyTitle));
      await tester.pumpAndSettle();
      verify(
        () => mockApp.setWaitHotspotMode(enabled: false, mode: ''),
      ).called(1);
      verify(
        () => mockApp.setPreferredShareMode(TetherShareMode.proxyLan.name),
      ).called(1);
      expect(
        container.read(tetherPreferredShareModeProvider),
        TetherShareMode.proxyLan.name,
      );

      // Reopen sheet -> Proxy LAN stays selected from persisted preference.
      when(
        () => mockApp.getShizukuTetherStatus(),
      ).thenAnswer((_) async => disarmed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: const Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: TetherHubSheet(
                showAndroidControls: true,
                loadLanAddresses: () async => const ['192.168.43.1'],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.tetherProxyToggleTitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  test(
    'FC-07/FC-08/#14: API 37 Local Network prerequisite, Settings fallback, and sheet guard',
    () async {
      final mockApp = _MockApp();
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: true,
        adbConnected: false,
        sdkInt: 37,
      );
      expect(api37Status.effectiveAdbConnected, isFalse);
      _stubCommonApp(mockApp, status: api37Status, localNetGranted: false);

      final l = lookupAppLocalizations(const Locale('en'));
      final api37Reqs = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.proxyLan,
        status: api37Status,
        access: resolveTetherModeAccess(
          TetherShareMode.proxyLan,
          status: api37Status,
          hasRoot: false,
          lanPermissionDenied: true,
        ),
        hasRoot: false,
        isVpnRunning: true,
        lanPermissionDenied: true,
      );
      expect(
        api37Reqs.items.any((i) => i.id == TetherRequirementId.localNetwork),
        isTrue,
      );
      expect(api37Reqs.firstBlocker?.id, TetherRequirementId.localNetwork);

      final granted = await handleLocalNetworkFix(
        plugin: mockApp,
        l: l,
        isMounted: () => true,
      );
      expect(granted, isFalse);
      verify(
        () => mockApp.requestLocalNetworkPermission(userInitiated: true),
      ).called(1);
      verify(() => mockApp.openAppSettings()).called(1);

      beginSharingSheetMount();
      expect(canOpenSharingSheet(), isFalse);
      endSharingSheetMount();
      expect(canOpenSharingSheet(), isTrue);
    },
  );

  testWidgets(
    'FC-06/FC-07/#16: paired label, API 37 badge, Android 10 hero, and hidden empty Copy/QR',
    (tester) async {
      const api37Status = ShizukuTetherStatus(
        state: ShizukuState.ready,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        privilegeMode: 'adb',
        adbPaired: true,
        adbConnected: false,
        sdkInt: 37,
      );
      final l = lookupAppLocalizations(const Locale('en'));
      final codeCtrl = TextEditingController();
      final hostCtrl = TextEditingController();
      final portCtrl = TextEditingController();
      final extraSec = ValueNotifier<int>(0);
      addTearDown(codeCtrl.dispose);
      addTearDown(hostCtrl.dispose);
      addTearDown(portCtrl.dispose);
      addTearDown(extraSec.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: TestApp(
            locale: const Locale('en'),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TetherModeSelectorSection(
                    status: api37Status,
                    selectedMode: TetherShareMode.proxyLan,
                    hasRoot: false,
                    rootIptablesActive: false,
                    allowLan: false,
                    isVpnRunning: false,
                    hasDetectedProxyAddress: false,
                    lanPermissionDenied: true,
                    onSelectMode: (_) {},
                  ),
                  TetherAdbPairingSection(
                    status: api37Status,
                    pairingStatus: const AdbPairingStatus.unsupported(),
                    pairing: false,
                    showManualPair: false,
                    pairFeedback: null,
                    codeController: codeCtrl,
                    hostController: hostCtrl,
                    portController: portCtrl,
                    onTogglePairingNotification: () {},
                    onOpenWirelessDebugging: () {},
                    onToggleTcpMode: (_) {},
                    onOpenDeveloperOptions: () {},
                    onToggleManualPair: (_) {},
                    onSubmitManualPair: () {},
                  ),
                  TetherHotspotHeroSection(
                    status: const ShizukuTetherStatus(
                      state: ShizukuState.notInstalled,
                      active: false,
                      wifiHotspotActive: false,
                      autoShareOnVpn: false,
                      includeUsb: false,
                      lastError: '',
                      sdkInt: 29,
                      waitHotspotArmed: true,
                      waitHotspotMode: 'root_iptables',
                      waitHotspotState: 'waiting',
                    ),
                    shareMode: TetherShareMode.rootIptables,
                    modeAccess: const TetherModeAccess(
                      readiness: TetherModeReadiness.ready,
                      isRootReady: true,
                    ),
                    hasRoot: true,
                    rootIptablesActive: false,
                    allowLan: false,
                    isVpnRunning: true,
                    proxyHost: '',
                    mixedPort: 7890,
                    hideIp: false,
                    toggling: false,
                    pendingActive: null,
                    autoShare: false,
                    includeUsb: false,
                    liveExtraSeconds: extraSec,
                    onToggleHotspot: (_) {},
                    onStartSystemHotspotNow: () {},
                    onRequestModePermission:
                        ({bool requiresAndroid11 = false}) {},
                    onToggleAutoShare: (_) {},
                    onToggleIncludeUsb: (_) {},
                    onToggleKillSwitch: (_) {},
                    onOpenHotspotQr: () {},
                    onOpenSystemTethering: () {},
                    onOpenAutomation: () {},
                  ),
                  TetherContextualGuideCard(
                    shareMode: TetherShareMode.autoTesttun,
                    status: api37Status,
                    pairingStatus: const AdbPairingStatus.unsupported(),
                    hasRoot: false,
                    checkingRoot: false,
                    proxyHost: '',
                    mixedPort: 7890,
                    hideIp: false,
                    onSelectMode: (_) {},
                    onPairingStatusChanged: (_) {},
                    onRefreshStatus: () async {},
                    onToggleTcpMode: (_) {},
                    onRequestShizukuPermission: () {},
                    onOpenShizukuApp: () {},
                    onCheckRoot: () {},
                    onOpenFullPermissions: () {},
                    onOpenSystemTethering: () {},
                  ),
                  TetherProxyConfigSection(
                    allowLan: true,
                    isVpnRunning: true,
                    hasDetectedAddress: false,
                    applyError: null,
                    addresses: const [],
                    activeHost: '',
                    mixedPort: 7890,
                    hideIp: false,
                    bankPrivacy: null,
                    onSelectAddress: (_) {},
                    onOpenProxyQr: () {},
                    onOpenSystemTethering: () {},
                    onHideDebugNow: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l.tetherBadgeNeedLocalNet), findsOneWidget);
      expect(find.text(l.adbPairedReconnectStatus), findsNWidgets(3));
      expect(find.text(l.tetherStartSystemHotspotNowTitle), findsNothing);
      expect(find.text(l.tetherProxyHttpUrl), findsNothing);
      expect(find.text(l.tetherShowQrButton), findsNothing);
    },
  );
}
