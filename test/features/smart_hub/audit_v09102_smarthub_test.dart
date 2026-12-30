import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/adb_diagnostic_sheet.dart';
import 'package:fl_clash/features/smart_hub/carrier_ip_hunter_section.dart';
import 'package:fl_clash/features/smart_hub/hotspot_automation_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_actions.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_extras.dart';
import 'package:fl_clash/l10n/l10n.dart';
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

import '../../helpers/preferences.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _MockApp extends Mock implements App {}

class _RecordingSetupAction extends SetupAction {
  final events = <String>[];
  var nextApplyResult = true;
  var throwOnApply = false;
  var disableTunOnApply = false;
  Completer<bool>? applyGate;

  @override
  void setTun(bool enable) {
    events.add('setTun:$enable');
    super.setTun(enable);
  }

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    events.add('apply');
    if (throwOnApply) throw StateError('apply boom');
    if (disableTunOnApply) {
      ref.read(tunDisabledThisRunProvider.notifier).value = true;
    }
    return applyGate?.future ?? Future.value(nextApplyResult);
  }

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }
}

ShizukuTetherStatus _tetherStatus({
  bool active = false,
  bool wifiHotspotActive = false,
  bool waitHotspotArmed = false,
  String waitHotspotMode = '',
  String lastError = '',
}) => ShizukuTetherStatus(
  state: ShizukuState.ready,
  active: active,
  wifiHotspotActive: wifiHotspotActive,
  autoShareOnVpn: false,
  includeUsb: false,
  lastError: lastError,
  sdkInt: 34,
  waitHotspotArmed: waitHotspotArmed,
  waitHotspotMode: waitHotspotMode,
);

Future<ProviderContainer> _pumpTestWidget(
  WidgetTester tester, {
  required Widget child,
  _RecordingSetupAction? setupAction,
  App? mobileApp,
  bool initCore = false,
  bool vpnRunning = false,
}) async {
  tester.view
    ..physicalSize = const Size(420, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(TestProfiles.new),
      packageIconSourceProvider.overrideWithValue(null),
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
      if (mobileApp != null)
        mobileAppPluginProvider.overrideWithValue(mobileApp),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(420, 2000);
  if (initCore) {
    container.read(initProvider.notifier).value = true;
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
  }
  if (vpnRunning) {
    container.read(runTimeProvider.notifier).value = 1;
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(type: SheetType.bottomSheet, child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _unmountAndDrain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 6));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const HotspotAutomationConfig());
  });

  setUp(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
  });

  group('Audit 1.3: tether_hub_actions preferred mode & banners', () {
    test('clears native preferredShareMode when rolling back null', () async {
      final app = _MockApp();
      final synced = <String>[];
      var cancelled = false;
      when(() => app.isVpnReadyForTether()).thenAnswer((_) async => true);
      when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
        final mode = inv.positionalArguments.single as String;
        synced.add(mode);
        if (mode == 'proxyLan') cancelled = true;
        return true;
      });
      final l = lookupAppLocalizations(const Locale('en'));

      final ok = await prepareAndroidProxyLanToggle(
        plugin: app,
        l: l,
        sdkInt: 34,
        lanPermissionDenied: false,
        onFixLocalNetwork: () async {},
        onMarkLanDenied: () {},
        ensureVpnStarted: () async => true,
        isVpnStarted: () => true,
        isCancelled: () => cancelled,
        onVpnReady: (_) {},
        persistProxyLanPreference: () {},
        disarmConflictingModes: () async {},
        previousPreferredMode: null,
      );

      expect(ok, isFalse);
      expect(synced, ['proxyLan', '']);
      expect(await preferences.getTetherPreferredShareMode(), isNull);
    });

    test(
      'executeAllowLanToggle restores preferredShareMode on apply fail/throw',
      () async {
        final app = _MockApp();
        final synced = <String>[];
        when(() => app.isVpnReadyForTether()).thenAnswer((_) async => true);
        when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
          synced.add(inv.positionalArguments.single as String);
          return true;
        });
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(tetherPreferredShareModeProvider.notifier).value =
            'autoTesttun';
        await preferences.setTetherPreferredShareMode('autoTesttun');

        final l = lookupAppLocalizations(const Locale('en'));
        var allowLan = false;
        Future<bool> prepare() => prepareAndroidProxyLanToggle(
          plugin: app,
          l: l,
          sdkInt: 34,
          lanPermissionDenied: false,
          onFixLocalNetwork: () async {},
          onMarkLanDenied: () {},
          ensureVpnStarted: () async => true,
          isVpnStarted: () => true,
          isCancelled: () => false,
          onVpnReady: (_) {},
          persistProxyLanPreference: () =>
              container.read(tetherPreferredShareModeProvider.notifier).value =
                  TetherShareMode.proxyLan.name,
          disarmConflictingModes: () async {},
          previousPreferredMode: 'autoTesttun',
        );

        await executeAllowLanToggle(
          l: l,
          enable: true,
          isAndroidMode: true,
          previousAllowLan: false,
          prepareAndroid: prepare,
          setAllowLan: (v) => allowLan = v,
          isConfigMounted: () => true,
          applyProfile: () async => false,
          startDesktopVpn: () async {},
          isVpnUpAfterApply: () => true,
          mixedPort: () => 7890,
          isMounted: () => true,
          onApplyError: (_) {},
          onRefreshAndroid: () {},
        );

        expect(allowLan, isFalse);
        expect(synced, ['proxyLan', 'autoTesttun']);
        expect(container.read(tetherPreferredShareModeProvider), 'autoTesttun');
        expect(await preferences.getTetherPreferredShareMode(), 'autoTesttun');

        synced.clear();
        await executeAllowLanToggle(
          l: l,
          enable: true,
          isAndroidMode: true,
          previousAllowLan: false,
          prepareAndroid: prepare,
          setAllowLan: (v) => allowLan = v,
          isConfigMounted: () => true,
          applyProfile: () async => throw StateError('core failed'),
          startDesktopVpn: () async {},
          isVpnUpAfterApply: () => true,
          mixedPort: () => 7890,
          isMounted: () => true,
          onApplyError: (_) {},
          onRefreshAndroid: () {},
        );

        expect(allowLan, isFalse);
        expect(synced, ['proxyLan', 'autoTesttun']);
        expect(container.read(tetherPreferredShareModeProvider), 'autoTesttun');

        synced.clear();
        await executeAllowLanToggle(
          l: l,
          enable: true,
          isAndroidMode: true,
          previousAllowLan: false,
          prepareAndroid: prepare,
          setAllowLan: (v) => allowLan = v,
          isConfigMounted: () => true,
          applyProfile: () async => true,
          startDesktopVpn: () async {},
          isVpnUpAfterApply: () => true,
          mixedPort: () => 7890,
          isMounted: () => true,
          onApplyError: (_) {},
          onRefreshAndroid: () {},
        );

        expect(allowLan, isTrue);
        expect(synced, ['proxyLan']);
        expect(container.read(tetherPreferredShareModeProvider), 'proxyLan');
      },
    );

    test(
      'executeWaitHotspotModeToggle rolls back mode when !armed and persists '
      'only after armed succeeds',
      () async {
        final app = _MockApp();
        final synced = <String>[];
        when(() => app.setPreferredShareMode(any())).thenAnswer((inv) async {
          synced.add(inv.positionalArguments.single as String);
          return true;
        });
        when(
          () => app.setWaitHotspotMode(
            enabled: any(named: 'enabled'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async => _tetherStatus(lastError: 'no root'));
        await preferences.setTetherPreferredShareMode('proxyLan');
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final l = lookupAppLocalizations(const Locale('en'));

        var persisted = 0;
        final failed = await executeWaitHotspotModeToggle(
          plugin: app,
          actions: container.read(systemActionProvider.notifier),
          l: l,
          mode: TetherShareMode.rootIptables,
          enable: true,
          persistPreferredMode: () => persisted++,
          isMounted: () => true,
        );
        expect(failed?.armedOk, isFalse);
        expect(persisted, 0);
        expect(synced, ['rootIptables', 'proxyLan']);
        expect(await preferences.getTetherPreferredShareMode(), 'proxyLan');

        synced.clear();
        when(
          () => app.setWaitHotspotMode(
            enabled: any(named: 'enabled'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer(
          (_) async => _tetherStatus(
            waitHotspotArmed: true,
            waitHotspotMode: 'auto_testtun',
          ),
        );
        final armed = await executeWaitHotspotModeToggle(
          plugin: app,
          actions: container.read(systemActionProvider.notifier),
          l: l,
          mode: TetherShareMode.autoTesttun,
          enable: true,
          persistPreferredMode: () => persisted++,
          isMounted: () => true,
        );
        expect(armed?.armedOk, isTrue);
        expect(persisted, 1);
        expect(synced, ['autoTesttun']);
      },
    );

    testWidgets(
      'executeStartSystemHotspotNow shows error banner even when Wi-Fi '
      'hotspot is already active',
      (tester) async {
        final app = _MockApp();
        when(() => app.startSystemHotspotNow()).thenAnswer(
          (_) async => _tetherStatus(
            active: false,
            wifiHotspotActive: true,
            lastError: 'VPN tunnel required for hotspot',
          ),
        );
        await _pumpTestWidget(tester, child: const SizedBox.shrink());

        await executeStartSystemHotspotNow(
          plugin: app,
          ensureVpnStarted: () async => true,
          isMounted: () => true,
          onStatus: (_) {},
          onRefresh: () {},
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('VPN tunnel required for hotspot'), findsOneWidget);
        await _unmountAndDrain(tester);
      },
    );
  });

  group('Audit M-02: Smart Hub sheets error handling & rollbacks', () {
    testWidgets(
      'NetworkOptimizeSheet rolls back even when unmounted or throwing',
      (tester) async {
        final setup = _RecordingSetupAction()..applyGate = Completer<bool>();
        final showSheet = ValueNotifier(true);
        addTearDown(showSheet.dispose);

        final container = await _pumpTestWidget(
          tester,
          setupAction: setup,
          child: ValueListenableBuilder<bool>(
            valueListenable: showSheet,
            builder: (_, visible, _) => visible
                ? const NetworkOptimizeSheet()
                : const SizedBox.shrink(),
          ),
        );
        final l = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.text(l.smartGroupUpgradeTitle));
        await tester.pump();
        expect(container.read(smartGroupUpgradeProvider), isTrue);

        showSheet.value = false;
        await tester.pump();
        setup.applyGate!.complete(false);
        await tester.pumpAndSettle();
        expect(container.read(smartGroupUpgradeProvider), isFalse);

        setup
          ..applyGate = null
          ..throwOnApply = true;
        showSheet.value = true;
        await tester.pumpAndSettle();

        await tester.tap(find.text(l.adBlockShieldDesc));
        await tester.pumpAndSettle();
        expect(container.read(adBlockShieldProvider), isFalse);
        expect(tester.takeException(), isNull);
        await _unmountAndDrain(tester);
      },
    );

    testWidgets(
      'AdbDiagnosticSheet clears spinner and recovers when plugin throws',
      (tester) async {
        final app = _MockApp();
        var calls = 0;
        when(() => app.runAdbDiagnostic()).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            throw PlatformException(code: 'DIAG_ERR', message: 'adb offline');
          }
          return const AdbDiagnosticReport.unsupported();
        });

        await _pumpTestWidget(
          tester,
          mobileApp: app,
          child: const AdbDiagnosticSheet(),
        );
        final l = lookupAppLocalizations(const Locale('en'));

        expect(find.byType(ActivityIndicator), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(l.adbDiagRun));
        await tester.pumpAndSettle();
        expect(calls, 2);
        expect(find.byType(ActivityIndicator), findsNothing);
        expect(tester.takeException(), isNull);
        await _unmountAndDrain(tester);
      },
    );

    testWidgets(
      'CarrierIpHunterSection does not leak unhandled error on stop throw',
      (tester) async {
        const channel = MethodChannel('audit_v09102_ip_hunter_test');
        final app = _MockApp();
        when(() => app.methodChannel).thenReturn(channel);
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'getIpHunterStatus') {
            return <String, Object?>{
              'running': true,
              'round': 1,
              'maxRounds': 10,
              'currentIp': '10.0.0.2',
            };
          }
          if (call.method == 'stopIpHunter') {
            throw PlatformException(code: 'STOP', message: 'stop failed');
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        await _pumpTestWidget(
          tester,
          mobileApp: app,
          child: const Scaffold(
            title: 'Hunter',
            body: SingleChildScrollView(child: CarrierIpHunterSection()),
          ),
        );
        final l = lookupAppLocalizations(const Locale('en'));

        expect(find.text(l.ipHunterStopButton), findsOneWidget);
        await tester.tap(find.text(l.ipHunterStopButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text(l.ipHunterStartButton), findsOneWidget);
        final startBtn = tester.widget<FilledButton>(
          find.ancestor(
            of: find.text(l.ipHunterStartButton),
            matching: find.byType(FilledButton),
          ),
        );
        expect(startBtn.onPressed, isNotNull);
        await _unmountAndDrain(tester);
      },
    );

    testWidgets(
      'HotspotAutomationSheet rolls back optimistic toggle on save error',
      (tester) async {
        final app = _MockApp();
        when(() => app.setHotspotAutomationConfig(any())).thenThrow(
          PlatformException(code: 'SAVE_ERR', message: 'save failed'),
        );

        await _pumpTestWidget(
          tester,
          mobileApp: app,
          child: HotspotAutomationSheet(
            initialConfig: const HotspotAutomationConfig(notifyNewClient: true),
            onStatusUpdated: (_) {},
          ),
        );
        final l = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.text(l.hotspotAutoNotifyNewClient));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final toggle = tester.widget<Switch>(find.byType(Switch).first);
        expect(toggle.value, isTrue);
        await _unmountAndDrain(tester);
      },
    );
  });

  group('Audit M-03: SmartHubBackupCodec merge cross-field consistency', () {
    test(
      'preserves local DPI & tether suites on merge without split-brain',
      () async {
        const localDpi = DpiAdvancedConfig(
          decoyDropMode: 'md5',
          rawTcpSplit: true,
        );
        await preferences.setDpiAdvancedConfig(localDpi);
        await preferences.setDecoyMethod('hello');
        await preferences.setDecoyTtl(0);
        await preferences.setAutoDecoySni(true);
        await preferences.setTlsFragment(true);
        await preferences.setCustomDecoySni('local.example.vn');
        await preferences.setTetherPreferredShareMode('rootIptables');
        await preferences.setRootHotspotShare(true);
        await preferences.setAutoShareOnVpn(true);
        await preferences.setTetherIncludeUsb(true);
        await preferences.setOptimize4gPreset(true);
        await preferences.setSpeedBoostPreset(false);

        await SmartHubBackupCodec.restoreExtras({
          'v': SmartHubBackupCodec.schemaVersion,
          'dpiAdvancedConfig': const DpiAdvancedConfig(
            decoyHex: '1603010010aabbcc',
            decoyDropMode: 'ipopt',
          ).toJson(),
          'decoyMethod': 'hex',
          'decoyTtl': 9,
          'autoDecoySni': false,
          'tlsFragment': false,
          'customDecoySni': 'backup.example.vn',
          'tetherPreferredShareMode': 'proxyLan',
          'rootHotspotShare': false,
          'autoShareOnVpn': false,
          'tetherIncludeUsb': false,
          'optimize4gPreset': false,
          'speedBoostPreset': true,
        }, isOverride: false);

        expect(await preferences.getDpiAdvancedConfig(), localDpi);
        expect(await preferences.getDecoyMethod(), 'hello');
        expect(await preferences.getDecoyTtl(), 0);
        expect(await preferences.getAutoDecoySni(), isTrue);
        expect(await preferences.getTlsFragment(), isTrue);
        expect(await preferences.getCustomDecoySni(), 'local.example.vn');
        expect(await preferences.getTetherPreferredShareMode(), 'rootIptables');
        expect(await preferences.getRootHotspotShare(), isTrue);
        expect(await preferences.getAutoShareOnVpn(), isTrue);
        expect(await preferences.getTetherIncludeUsb(), isTrue);
        expect(await preferences.getOptimize4gPreset(), isTrue);
        expect(await preferences.getSpeedBoostPreset(), isFalse);
      },
    );

    test(
      'rejects decoyMethod=hex when effective decoyHex is empty on merge',
      () async {
        await preferences.setDecoyMethod('swap');
        await SmartHubBackupCodec.restoreExtras({
          'v': SmartHubBackupCodec.schemaVersion,
          'decoyMethod': 'hex',
        }, isOverride: false);

        expect(await preferences.getDecoyMethod(), 'swap');

        await SmartHubBackupCodec.restoreExtras({
          'v': SmartHubBackupCodec.schemaVersion,
          'decoyMethod': 'hex',
        }, isOverride: true);
        expect(await preferences.getDecoyMethod(), defaultDecoyMethod);
      },
    );
  });

  group('Audit M-06: Windows Hotspot TUN routing & rollback', () {
    testWidgets(
      'routes TUN through setTun(true), awaits apply, and rolls back on fail',
      (tester) async {
        final setup = _RecordingSetupAction();
        var activeOnStart = false;
        final backend = WindowsHotspotBackend(
          getStatus: () async => const WindowsHotspotStatus(
            supported: true,
            active: false,
            state: 'Off',
            ssid: 'PC-AP',
            clientCount: 0,
            maxClients: 8,
          ),
          startHotspot: () async {
            setup.events.add('startHotspot');
            return WindowsHotspotStatus(
              supported: true,
              active: activeOnStart,
              state: activeOnStart ? 'On' : 'Off',
              ssid: 'PC-AP',
              clientCount: 0,
              maxClients: 8,
              error: activeOnStart ? '' : 'Wi-Fi adapter off',
            );
          },
          stopHotspot: () async => const WindowsHotspotStatus.unsupported(),
          openSettings: () async => true,
        );

        final container = await _pumpTestWidget(
          tester,
          setupAction: setup,
          initCore: true,
          child: Scaffold(
            title: 'Win',
            body: SingleChildScrollView(
              child: TetherHubWindowsSection(backend: backend),
            ),
          ),
        );
        final l = lookupAppLocalizations(const Locale('en'));
        container.read(tunDisabledThisRunProvider.notifier).value = true;

        await tester.tap(find.text(l.winHotspotToggleTitle));
        await tester.pumpAndSettle();

        expect(container.read(tunDisabledThisRunProvider), isFalse);
        expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
        expect(setup.events, [
          'setTun:true',
          'apply',
          'startHotspot',
          'setTun:false',
          'apply',
        ]);

        setup
          ..events.clear()
          ..disableTunOnApply = true;
        activeOnStart = true;
        await tester.tap(find.text(l.winHotspotToggleTitle));
        await tester.pumpAndSettle();
        expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
        expect(setup.events, ['setTun:true', 'apply', 'setTun:false']);

        await _unmountAndDrain(tester);
      },
    );
  });

  group('Audit Low #6: QuickControlCard desktop LAN VPN gate', () {
    testWidgets(
      'shows warning paused badge when desktop allowLan is on but VPN is off',
      (tester) async {
        final container = await _pumpTestWidget(
          tester,
          child: const QuickControlCard(),
        );
        container
            .read(patchClashConfigProvider.notifier)
            .update((s) => s.copyWith(allowLan: true));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(QuickControlCard));
        final l = AppLocalizations.of(ctx);
        final colors = ctx.colorScheme;

        final pausedFinder = find.text(l.tetherProxyNeedsVpnBadge);
        expect(pausedFinder, findsOneWidget);
        expect(find.text(l.allowLan), findsNothing);
        expect(tester.widget<Text>(pausedFinder).style?.color, colors.warning);

        container.read(runTimeProvider.notifier).value = 1;
        await tester.pumpAndSettle();

        final activeFinder = find.text(l.allowLan);
        expect(activeFinder, findsOneWidget);
        expect(tester.widget<Text>(activeFinder).style?.color, colors.success);
        await _unmountAndDrain(tester);
      },
    );
  });
}
