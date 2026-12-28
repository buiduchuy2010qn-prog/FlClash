import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_actions.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_mode_selector.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/manager/vpn_manager.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/quick_control.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../../helpers/test_app.dart';

class _MockApp extends Mock implements App {}

class _RecordingSetup extends SetupAction {
  int starts = 0;
  int applies = 0;
  Completer<bool>? applyGate;

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    if (running) starts++;
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applies++;
    return applyGate?.future ?? Future.value(true);
  }
}

ShizukuTetherStatus _status({
  int sdkInt = 37,
  bool vpnReady = true,
  bool adbConnected = false,
}) => ShizukuTetherStatus(
  state: adbConnected ? ShizukuState.ready : ShizukuState.notInstalled,
  privilegeMode: adbConnected ? 'adb' : '',
  adbPaired: adbConnected,
  adbConnected: adbConnected,
  active: false,
  wifiHotspotActive: false,
  autoShareOnVpn: false,
  includeUsb: false,
  lastError: '',
  sdkInt: sdkInt,
  vpnReady: vpnReady,
);

void _stubBase(
  _MockApp app, {
  required ShizukuTetherStatus Function() getStatus,
  required String Function() getGateway,
  required bool Function() getPerm,
  required bool Function() getVpnReady,
}) {
  when(() => app.getShizukuTetherStatus()).thenAnswer((_) async => getStatus());
  when(
    () => app.getBankPrivacyStatus(),
  ).thenAnswer((_) async => const BankPrivacyStatus.unsupported());
  when(
    () => app.getHotspotLanGatewayIp(),
  ).thenAnswer((_) async => getGateway());
  when(() => app.isRootHotspotActive()).thenAnswer((_) async => false);
  when(
    () => app.getAdbPairingStatus(),
  ).thenAnswer((_) async => const {'supported': true, 'paired': true});
  when(() => app.isVpnReadyForTether()).thenAnswer((_) async => getVpnReady());
  when(
    () => app.hasLocalNetworkPermission(),
  ).thenAnswer((_) async => getPerm());
  when(
    () => app.requestLocalNetworkPermission(
      userInitiated: any(named: 'userInitiated'),
    ),
  ).thenAnswer((_) async => false);
  when(() => app.openAppSettings()).thenAnswer((_) async => true);
  when(() => app.setPreferredShareMode(any())).thenAnswer((_) async => true);
  when(
    () => app.syncAutoShareOnVpn(
      autoShareOnVpn: any(named: 'autoShareOnVpn'),
      includeUsb: any(named: 'includeUsb'),
    ),
  ).thenAnswer((_) async => getStatus());
}

ProviderContainer _createContainer(_MockApp app, _RecordingSetup? setup) {
  final c = ProviderContainer(
    overrides: [
      mobileAppPluginProvider.overrideWithValue(app),
      if (setup != null) setupActionProvider.overrideWith(() => setup),
    ],
  );
  c.listen(configProvider, (_, _) {});
  globalState.container = c;
  c.read(viewSizeProvider.notifier).value = const Size(420, 2600);
  c.read(initProvider.notifier).value = true;
  c.read(coreStatusProvider.notifier).value = CoreStatus.connected;
  c.read(vpnSettingProvider.notifier).update((s) => s.copyWith(enable: true));
  c.read(runTimeProvider.notifier).value = 1;
  return c;
}

Future<void> _mount(
  WidgetTester tester,
  ProviderContainer c,
  Widget child,
) async {
  tester.view
    ..physicalSize = const Size(420, 2600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(type: SheetType.bottomSheet, child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 6));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.setTetherPreferredShareMode(null);
    await preferences.setAutoShareOnVpn(false);
  });

  testWidgets(
    'P1.1: cancelling during setPreferredShareMode keeps old mode and blocks auto-LAN on next VPN start',
    (tester) async {
      await preferences.setAutoShareOnVpn(true);
      await preferences.setTetherPreferredShareMode('autoTesttun');
      final app = _MockApp();
      final setup = _RecordingSetup();
      _stubBase(
        app,
        getStatus: () => _status(),
        getGateway: () => '192.168.42.1',
        getPerm: () => true,
        getVpnReady: () => true,
      );
      final saveGate = Completer<bool>();
      when(
        () => app.setPreferredShareMode('proxyLan'),
      ).thenAnswer((_) => saveGate.future);

      final c = _createContainer(app, setup);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'autoTesttun';
      c.read(autoShareOnVpnProvider.notifier).value = true;
      final showHub = ValueNotifier(true);
      addTearDown(showHub.dispose);

      await _mount(
        tester,
        c,
        VpnManager(
          child: ValueListenableBuilder<bool>(
            valueListenable: showHub,
            builder: (_, visible, _) => visible
                ? TetherHubSheet(
                    showAndroidControls: true,
                    initialMode: TetherShareMode.proxyLan,
                    loadLanAddresses: () async => const ['192.168.42.1'],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      );

      final l = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      c.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      saveGate.complete(true);
      await tester.pumpAndSettle();

      showHub.value = false;
      await tester.pumpAndSettle();
      expect(c.read(tetherPreferredShareModeProvider), 'autoTesttun');
      expect(await preferences.getTetherPreferredShareMode(), 'autoTesttun');
      expect(c.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applies, 0);

      c.read(runTimeProvider.notifier).value = 2;
      await tester.pumpAndSettle();
      expect(c.read(patchClashConfigProvider).allowLan, isFalse);
      await _close(tester);
    },
  );

  testWidgets(
    'P1.2: revoking LAN perm or entering VPN Standby during in-flight toggle aborts allowLan',
    (tester) async {
      final app = _MockApp();
      final setup = _RecordingSetup();
      var perm = true;
      var vpnReady = true;
      _stubBase(
        app,
        getStatus: () => _status(vpnReady: vpnReady),
        getGateway: () => '192.168.42.1',
        getPerm: () => perm,
        getVpnReady: () => vpnReady,
      );
      final saveGate = Completer<bool>();
      when(
        () => app.setPreferredShareMode(any()),
      ).thenAnswer((_) => saveGate.future);

      final c = _createContainer(app, setup);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'proxyLan';

      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );

      final l = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();

      c.read(appVisibleProvider.notifier).shown = false;
      await tester.pump();
      perm = false;
      c.read(appVisibleProvider.notifier).shown = true;
      await tester.pump();
      await tester.pump();

      saveGate.complete(true);
      await tester.pumpAndSettle();
      expect(c.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applies, 0);

      // Re-grant perm, then drop VPN to Standby while saving mode.
      perm = true;
      final saveGate2 = Completer<bool>();
      when(
        () => app.setPreferredShareMode(any()),
      ).thenAnswer((_) => saveGate2.future);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      vpnReady = false;
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      saveGate2.complete(true);
      await tester.pumpAndSettle();

      expect(c.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applies, 0);
      await _close(tester);
    },
  );

  testWidgets(
    'P1.3 & R47: cancelling while LAN perm check is pending skips VPN start and permission prompt',
    (tester) async {
      final app = _MockApp();
      final setup = _RecordingSetup();
      _stubBase(
        app,
        getStatus: () => _status(),
        getGateway: () => '192.168.42.1',
        getPerm: () => true,
        getVpnReady: () => true,
      );
      var reqCount = 0;
      var settingsCount = 0;
      when(
        () => app.requestLocalNetworkPermission(
          userInitiated: any(named: 'userInitiated'),
        ),
      ).thenAnswer((_) async {
        reqCount++;
        return false;
      });
      when(() => app.openAppSettings()).thenAnswer((_) async {
        settingsCount++;
        return true;
      });

      final c = _createContainer(app, setup);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'proxyLan';

      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );

      final l = lookupAppLocalizations(const Locale('en'));
      final permGate1 = Completer<bool>();
      when(
        () => app.hasLocalNetworkPermission(),
      ).thenAnswer((_) => permGate1.future);
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      c.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      permGate1.complete(true);
      await tester.pumpAndSettle();
      expect(setup.starts, 0);
      expect(c.read(patchClashConfigProvider).allowLan, isFalse);

      // Switching to Root before denied result arrives must not request perm.
      final permGate2 = Completer<bool>();
      when(
        () => app.hasLocalNetworkPermission(),
      ).thenAnswer((_) => permGate2.future);
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      await tester.tap(find.text(l.tetherModeWifiRootTitle));
      await tester.pump();
      permGate2.complete(false);
      await tester.pumpAndSettle();
      expect(setup.starts, 0);
      expect(reqCount, 0);
      expect(settingsCount, 0);
      await _close(tester);
    },
  );

  testWidgets(
    'P2: unverified perm hides Active/Ready/3-of-3, stale refresh cannot flash QR, and cached vpnReady is not trusted on reopen',
    (tester) async {
      final app = _MockApp();
      var currentStatus = _status();
      var perm = true;
      var vpnReady = true;
      _stubBase(
        app,
        getStatus: () => currentStatus,
        getGateway: () => '192.168.42.1',
        getPerm: () => perm,
        getVpnReady: () => vpnReady,
      );

      final c = _createContainer(app, null);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'proxyLan';
      c
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));

      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );
      final l = lookupAppLocalizations(const Locale('en'));

      // R31: timed-out LAN perm keeps Active, Ready, 3/3, and QR hidden.
      c.read(appVisibleProvider.notifier).shown = false;
      await tester.pump();
      final stuckPerm = Completer<bool>();
      when(
        () => app.hasLocalNetworkPermission(),
      ).thenAnswer((_) => stuckPerm.future);
      c.read(appVisibleProvider.notifier).shown = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(l.tetherBadgeActive), findsNothing);
      expect(find.textContaining(l.tetherStatusReady), findsNothing);
      expect(find.text(l.tetherReqAllReady(3, 3)), findsNothing);
      expect(find.text(l.tetherShowQrButton), findsNothing);
      stuckPerm.complete(true);
      await tester.pumpAndSettle();

      // R33: stale refresh completing after resume cannot flash QR back on.
      when(() => app.hasLocalNetworkPermission()).thenAnswer((_) async => perm);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tetherShowQrButton));
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsOneWidget);

      final heldStatus = Completer<ShizukuTetherStatus>();
      var statusCalls = 0;
      when(() => app.getShizukuTetherStatus()).thenAnswer(
        (_) => ++statusCalls == 1
            ? heldStatus.future
            : Future.value(currentStatus),
      );
      await tester.pump(const Duration(seconds: 3));
      c.read(appVisibleProvider.notifier).shown = false;
      await tester.pump();
      perm = false;
      final newPermGate = Completer<bool>();
      when(
        () => app.hasLocalNetworkPermission(),
      ).thenAnswer((_) => newPermGate.future);
      c.read(appVisibleProvider.notifier).shown = true;
      await tester.pump();
      heldStatus.complete(currentStatus);
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsNothing);
      newPermGate.complete(false);
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsNothing);

      // R36: reopen Hub on API 34 while VPN probe pending must not show QR.
      await _close(tester);
      currentStatus = _status(sdkInt: 34, vpnReady: true, adbConnected: true);
      perm = true;
      vpnReady = true;
      when(
        () => app.getShizukuTetherStatus(),
      ).thenAnswer((_) async => currentStatus);
      when(() => app.hasLocalNetworkPermission()).thenAnswer((_) async => true);
      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );
      expect(find.text(l.tetherShowQrButton), findsOneWidget);
      await _close(tester);

      vpnReady = false;
      final vpnGate = Completer<bool>();
      when(() => app.isVpnReadyForTether()).thenAnswer((_) => vpnGate.future);
      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );
      expect(find.text(l.tetherShowQrButton), findsNothing);
      expect(find.text(l.tetherBadgeActive), findsNothing);
      vpnGate.complete(false);
      await tester.pumpAndSettle();
      await _close(tester);
    },
  );

  testWidgets(
    'P2 & P3: QuickControl polls VPN Standby in-place; gateway updates on network event; applying hides QR; hung save times out',
    (tester) async {
      final app = _MockApp();
      final setup = _RecordingSetup();
      var vpnReady = true;
      var gateway = '192.168.1.17';
      var addresses = <String>['192.168.1.17'];
      _stubBase(
        app,
        getStatus: () => _status(vpnReady: vpnReady),
        getGateway: () => gateway,
        getPerm: () => true,
        getVpnReady: () => vpnReady,
      );

      final c = _createContainer(app, setup);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'proxyLan';
      c
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: true, mixedPort: 7890));
      final l = lookupAppLocalizations(const Locale('en'));

      // R37/R38: QuickControlCard detects VPN Standby -> Ready in-place.
      await _mount(tester, c, const QuickControlCard());
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsOneWidget);
      vpnReady = false;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsNothing);
      vpnReady = true;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text(l.quickControlHotspotProxyOn(7890)), findsOneWidget);
      await _close(tester);

      // R39/R49: localIpProvider change refreshes Android gateway immediately.
      c.read(localIpProvider.notifier).value = '192.168.1.17';
      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => addresses,
        ),
      );
      await tester.tap(find.text(l.tetherShowQrButton));
      await tester.pumpAndSettle();
      gateway = '192.168.42.1';
      addresses = <String>['192.168.42.1'];
      c.read(localIpProvider.notifier).value = '192.168.42.1';
      await tester.pumpAndSettle();
      expect(
        tester.widget<QrCodeView>(find.byType(QrCodeView)).data,
        'http://192.168.42.1:7890',
      );
      gateway = '';
      addresses = const [];
      c.read(localIpProvider.notifier).value = null;
      await tester.pumpAndSettle();
      expect(find.byType(QrCodeView), findsNothing);
      await _close(tester);

      // R40: QR/Copy/Active stay hidden while applyProfile is in flight.
      gateway = '192.168.42.1';
      addresses = <String>['192.168.42.1'];
      c
          .read(patchClashConfigProvider.notifier)
          .update((s) => s.copyWith(allowLan: false));
      setup.applyGate = Completer<bool>();
      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => addresses,
        ),
      );
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(l.tetherShowQrButton), findsNothing);
      expect(find.text(l.tetherProxyHttpUrl), findsNothing);
      expect(find.text(l.tetherBadgeActive), findsNothing);
      setup.applyGate!.complete(false);
      await tester.pumpAndSettle();
      setup.applyGate = null;

      // R41: hung setPreferredShareMode times out without sticking toggle.
      final hungSave = Completer<bool>();
      when(
        () => app.setPreferredShareMode(any()),
      ).thenAnswer((_) => hungSave.future);
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text(l.tetherHotspotStarting), findsNothing);
      hungSave.complete(true);
      await _close(tester);
    },
  );

  testWidgets(
    'v0.9.100 audit (R59-R61, R69-R70): failed or timed-out native mode save aborts Proxy LAN and Wait Hotspot arming',
    (tester) async {
      final app = _MockApp();
      final setup = _RecordingSetup();
      _stubBase(
        app,
        getStatus: () => _status(),
        getGateway: () => '192.168.42.1',
        getPerm: () => true,
        getVpnReady: () => true,
      );
      when(
        () => app.setPreferredShareMode(any()),
      ).thenAnswer((_) async => false);
      expect(await syncPreferredShareMode(app, 'proxyLan'), isFalse);

      when(
        () => app.setPreferredShareMode(any()),
      ).thenThrow(PlatformException(code: 'PLATFORM_ERROR'));
      expect(await syncPreferredShareMode(app, 'proxyLan'), isFalse);

      when(
        () => app.setPreferredShareMode(any()),
      ).thenThrow(MissingPluginException());
      expect(await syncPreferredShareMode(app, 'proxyLan'), isFalse);

      final c = _createContainer(app, setup);
      addTearDown(c.dispose);
      c.read(tetherPreferredShareModeProvider.notifier).value = 'autoTesttun';
      await _mount(
        tester,
        c,
        TetherHubSheet(
          showAndroidControls: true,
          initialMode: TetherShareMode.proxyLan,
          loadLanAddresses: () async => const ['192.168.42.1'],
        ),
      );
      final l = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pumpAndSettle();
      expect(c.read(patchClashConfigProvider).allowLan, isFalse);
      expect(setup.applies, 0);

      // R69/R70: executeWaitHotspotModeToggle must not arm on save failure.
      var armCalls = 0;
      when(
        () => app.setWaitHotspotMode(
          enabled: any(named: 'enabled'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async {
        armCalls++;
        return _status();
      });
      var persisted = 0;
      final out = await executeWaitHotspotModeToggle(
        plugin: app,
        actions: c.read(systemActionProvider.notifier),
        l: l,
        mode: TetherShareMode.autoTesttun,
        enable: true,
        persistPreferredMode: () => persisted++,
        isMounted: () => true,
      );
      expect(out?.armedOk, isFalse);
      expect(armCalls, 0);
      expect(persisted, 0);
      await _close(tester);
    },
  );

  testWidgets(
    'v0.9.100 audit (R63/R65/R72/R74): reconciles late write after timeout, clears null initial mode, and never clobbers reopened Hub choice',
    (tester) async {
      const storeKey = 'flutter.tether_preferred_share_mode_v1';
      final store = SharedPreferencesStorePlatform.instance;
      final app = _MockApp();
      final setup = _RecordingSetup();
      _stubBase(
        app,
        getStatus: () => _status(),
        getGateway: () => '192.168.42.1',
        getPerm: () => true,
        getVpnReady: () => true,
      );

      // R74: null initial preference -> cancel removes proxyLan from store.
      final gateNull = Completer<bool>();
      when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
        final mode = inv.positionalArguments.single as String;
        await store.setValue('String', storeKey, mode);
        if (mode == 'proxyLan' && !gateNull.isCompleted) return gateNull.future;
        return true;
      });
      final c1 = _createContainer(app, setup);
      addTearDown(c1.dispose);
      final showHub = ValueNotifier(true);
      addTearDown(showHub.dispose);
      await _mount(
        tester,
        c1,
        ValueListenableBuilder<bool>(
          valueListenable: showHub,
          builder: (_, visible, _) => visible
              ? TetherHubSheet(
                  showAndroidControls: true,
                  initialMode: TetherShareMode.proxyLan,
                  loadLanAddresses: () async => const ['192.168.42.1'],
                )
              : const SizedBox.shrink(),
        ),
      );
      final l = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      showHub.value = false;
      await tester.pumpAndSettle();
      gateNull.complete(true);
      await tester.pumpAndSettle();
      expect((await store.getAll())[storeKey], isNull);

      // R63/R65: late write after 4s timeout is reconciled back to autoTesttun.
      await preferences.setTetherPreferredShareMode('autoTesttun');
      c1.read(tetherPreferredShareModeProvider.notifier).value = 'autoTesttun';
      final lateGate = Completer<void>();
      var firstProxy = true;
      when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
        final mode = inv.positionalArguments.single as String;
        if (mode == 'proxyLan' && firstProxy) {
          firstProxy = false;
          await lateGate.future;
        }
        await store.setValue('String', storeKey, mode);
        return true;
      });
      showHub.value = true;
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump(const Duration(milliseconds: 4100));
      lateGate.complete();
      await tester.pumpAndSettle();
      expect((await store.getAll())[storeKey], 'autoTesttun');

      // R72: reopened Hub picks Root -> cancelled Proxy save must not revert to Auto.
      final reopenGate = Completer<void>();
      var heldReopen = false;
      when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
        final mode = inv.positionalArguments.single as String;
        await store.setValue('String', storeKey, mode);
        if (mode == 'proxyLan' && !heldReopen) {
          heldReopen = true;
          await reopenGate.future;
        }
        return true;
      });
      await tester.tap(find.text(l.tetherProxyToggleTitle));
      await tester.pump();
      showHub.value = false;
      await tester.pumpAndSettle();
      showHub.value = true;
      await tester.pumpAndSettle();
      final rootRow = find.descendant(
        of: find.byType(TetherModeSelectorSection),
        matching: find.text(l.tetherModeWifiRootTitle),
      );
      await tester.ensureVisible(rootRow);
      await tester.tap(rootRow);
      await tester.pumpAndSettle();
      reopenGate.complete();
      await tester.pumpAndSettle();
      expect((await store.getAll())[storeKey], 'rootIptables');
      await _close(tester);
    },
  );
}
