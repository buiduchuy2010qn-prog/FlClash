import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_prerequisites_section.dart';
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

class _StubSetupAction extends SetupAction {
  var startCalls = 0;
  var applyCalls = 0;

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
    return true;
  }
}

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
    BankPrivacyStatus bankPrivacy = const BankPrivacyStatus.unsupported(),
    _StubSetupAction? setupAction,
    bool vpnRunning = false,
  }) async {
    when(
      () => mockApp.getShizukuTetherStatus(),
    ).thenAnswer((_) async => status);
    when(
      () => mockApp.getBankPrivacyStatus(),
    ).thenAnswer((_) async => bankPrivacy);
    when(
      () => mockApp.getHotspotLanGatewayIp(),
    ).thenAnswer((_) async => '192.168.43.1');
    when(() => mockApp.isRootHotspotActive()).thenAnswer((_) async => false);
    when(
      () => mockApp.getAdbPairingStatus(),
    ).thenAnswer((_) async => const {'supported': true, 'paired': false});
    when(() => mockApp.hasRootAccess()).thenAnswer((_) async => false);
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
    when(
      () => mockApp.setWaitHotspotMode(
        enabled: any(named: 'enabled'),
        mode: any(named: 'mode'),
      ),
    ).thenAnswer((inv) async {
      final enabled = inv.namedArguments[#enabled] as bool;
      final mode = inv.namedArguments[#mode] as String;
      return ShizukuTetherStatus(
        state: status.state,
        active: false,
        wifiHotspotActive: status.wifiHotspotActive,
        autoShareOnVpn: status.autoShareOnVpn,
        includeUsb: status.includeUsb,
        lastError: '',
        privilegeMode: status.privilegeMode,
        rootAvailable: status.rootAvailable,
        adbDaemonAlive: status.adbDaemonAlive,
        adbTcpActivePort: status.adbTcpActivePort,
        sdkInt: status.sdkInt,
        waitHotspotArmed: enabled && mode.isNotEmpty,
        waitHotspotMode: enabled ? mode : '',
        waitHotspotState: enabled && mode.isNotEmpty ? 'waiting' : 'off',
      );
    });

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
              loadLanAddresses: () async => const ['192.168.43.1'],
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

  test(
    'evaluateTetherModePrerequisites enforces blocking conditions per mode',
    () {
      final l = lookupAppLocalizations(const Locale('en'));

      const adbReady = ShizukuTetherStatus(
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
      final adbAccess = resolveTetherModeAccess(
        TetherShareMode.autoTesttun,
        status: adbReady,
        hasRoot: false,
      );

      final adbNoVpn = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.autoTesttun,
        status: adbReady,
        access: adbAccess,
        hasRoot: false,
        isVpnRunning: false,
      );
      expect(adbNoVpn.canEnable, isFalse);
      expect(adbNoVpn.firstBlocker?.id, TetherRequirementId.vpnRunning);
      expect(adbNoVpn.metCount, 3);
      expect(adbNoVpn.totalCount, 4);

      const bankHiding = BankPrivacyStatus(
        supported: true,
        sdkInt: 34,
        hasWriteSecureSettings: true,
        developerOptionsEnabled: false,
        usbDebuggingEnabled: false,
        wirelessDebuggingEnabled: false,
        exposedCount: 0,
        isBankSafe: true,
        debugOnlyHidden: true,
        stealthMode: 'debug_only',
        activeStealthMode: 'debug_only',
        stealthActive: true,
        grantCommand: defaultBankGrantCommand,
        adbGrantCommand: defaultBankAdbGrantCommand,
      );
      final adbBankBlocked = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.autoTesttun,
        status: adbReady,
        access: adbAccess,
        hasRoot: false,
        isVpnRunning: true,
        bankPrivacy: bankHiding,
      );
      expect(adbBankBlocked.canEnable, isFalse);
      expect(adbBankBlocked.firstBlocker?.id, TetherRequirementId.bankPrivacy);

      final adbAllMet = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.autoTesttun,
        status: adbReady,
        access: adbAccess,
        hasRoot: false,
        isVpnRunning: true,
      );
      expect(adbAllMet.canEnable, isTrue);
      expect(adbAllMet.allMet, isTrue);

      final rootAccess = resolveTetherModeAccess(
        TetherShareMode.rootIptables,
        status: adbReady,
        hasRoot: false,
      );
      final rootMissing = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.rootIptables,
        status: adbReady,
        access: rootAccess,
        hasRoot: false,
        isVpnRunning: true,
      );
      expect(rootMissing.canEnable, isFalse);
      expect(rootMissing.firstBlocker?.id, TetherRequirementId.rootAccess);

      final proxyAccess = resolveTetherModeAccess(
        TetherShareMode.proxyLan,
        status: adbReady,
        hasRoot: false,
      );
      final proxyChecks = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.proxyLan,
        status: adbReady,
        access: proxyAccess,
        hasRoot: false,
        isVpnRunning: false,
      );
      expect(proxyChecks.canEnable, isTrue);
      expect(proxyChecks.allMet, isFalse);
    },
  );

  testWidgets(
    'TetherHubSheet blocks ADB toggle when VPN is off, triggers VPN start, and enables once ready',
    (tester) async {
      final mockApp = _MockApp();
      final setupAction = _StubSetupAction();
      const adbReadyStatus = ShizukuTetherStatus(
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
      final (container, l) = await pumpHub(
        tester,
        mockApp: mockApp,
        status: adbReadyStatus,
        setupAction: setupAction,
        vpnRunning: false,
      );

      expect(find.text(l.tetherReqSectionTitle(3, 4)), findsOneWidget);
      expect(
        find.text('${l.tetherReqBlockedPrefix}: ${l.tetherReqVpnTitle}'),
        findsOneWidget,
      );

      await tester.tap(find.text(l.tetherHotspotToggle));
      await tester.pumpAndSettle();

      verifyNever(
        () =>
            mockApp.setWaitHotspotMode(enabled: true, mode: any(named: 'mode')),
      );
      expect(setupAction.startCalls, 1);
      expect(container.read(isStartProvider), isTrue);

      await tester.tap(find.text(l.tetherHotspotToggle));
      await tester.pumpAndSettle();

      verify(
        () => mockApp.setWaitHotspotMode(enabled: true, mode: 'auto_testtun'),
      ).called(1);
      expect(find.text(l.tetherBadgeWaiting), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Selecting Proxy LAN disarms armed ADB Wait Mode and clears autoShareOnVpn',
    (tester) async {
      final mockApp = _MockApp();
      const armedAdbStatus = ShizukuTetherStatus(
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
      final (container, l) = await pumpHub(
        tester,
        mockApp: mockApp,
        status: armedAdbStatus,
        vpnRunning: true,
      );
      container.read(autoShareOnVpnProvider.notifier).value = true;
      await tester.pumpAndSettle();

      expect(find.text(l.tetherBadgeWaiting), findsOneWidget);

      await tester.tap(find.text(l.tetherModeProxyTitle));
      await tester.pumpAndSettle();

      verify(
        () => mockApp.setWaitHotspotMode(enabled: false, mode: ''),
      ).called(1);
      expect(container.read(autoShareOnVpnProvider), isFalse);
      expect(
        container.read(tetherPreferredShareModeProvider),
        TetherShareMode.proxyLan.name,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'QuickControlCard displays accurate Proxy LAN, Wait Mode, and Setup states',
    (tester) async {
      final mockApp = _MockApp();
      when(() => mockApp.getShizukuTetherStatus()).thenAnswer(
        (_) async => const ShizukuTetherStatus(
          state: ShizukuState.ready,
          active: false,
          wifiHotspotActive: false,
          autoShareOnVpn: false,
          includeUsb: false,
          lastError: '',
          privilegeMode: 'root',
          rootAvailable: true,
          sdkInt: 34,
          waitHotspotArmed: true,
          waitHotspotMode: 'root_iptables',
          waitHotspotState: 'waiting',
        ),
      );
      when(
        () => mockApp.getBankPrivacyStatus(),
      ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
      when(() => mockApp.isVpnReadyForTether()).thenAnswer((_) async => true);
      when(
        () => mockApp.syncAutoShareOnVpn(
          autoShareOnVpn: any(named: 'autoShareOnVpn'),
          includeUsb: any(named: 'includeUsb'),
        ),
      ).thenAnswer((_) async => const ShizukuTetherStatus.unsupported());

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
      expect(find.text(l.quickControlHotspotWaiting('Root')), findsOneWidget);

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
      container.read(tetherPreferredShareModeProvider.notifier).value =
          TetherShareMode.proxyLan.name;
      container
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      container.read(runTimeProvider.notifier).value = 1;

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

      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsOneWidget);
    },
  );

  test(
    'rootAvailable without rootGranted blocks Root and explicit preferredMode wins',
    () {
      final l = lookupAppLocalizations(const Locale('en'));
      const ungrantedRoot = ShizukuTetherStatus(
        state: ShizukuState.notInstalled,
        active: false,
        wifiHotspotActive: false,
        autoShareOnVpn: false,
        includeUsb: false,
        lastError: '',
        rootAvailable: true,
        rootGranted: false,
        sdkInt: 34,
      );
      expect(ungrantedRoot.effectiveRootGranted, isFalse);
      final rootAccess = resolveTetherModeAccess(
        TetherShareMode.rootIptables,
        status: ungrantedRoot,
        hasRoot: ungrantedRoot.effectiveRootGranted,
      );
      final reqs = evaluateTetherModePrerequisites(
        l,
        mode: TetherShareMode.rootIptables,
        status: ungrantedRoot,
        access: rootAccess,
        hasRoot: ungrantedRoot.effectiveRootGranted,
        isVpnRunning: true,
      );
      expect(reqs.canEnable, isFalse);
      expect(reqs.firstBlocker?.id, TetherRequirementId.rootAccess);
      expect(
        resolveDefaultTetherShareMode(
          hasRoot: true,
          sdkInt: 34,
          testtunActive: true,
          rootIptablesActive: false,
          preferredMode: TetherShareMode.proxyLan,
        ),
        TetherShareMode.proxyLan,
      );
    },
  );
}
