import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/manager/vpn_manager.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/config/on_demand.dart';
import 'package:fl_clash/views/proxies/proxy_settings_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/host_scaffold.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

const _appChannel = MethodChannel('$packageName/app');

Future<ProviderContainer> _pumpWidget(
  WidgetTester tester, {
  required Widget child,
  bool wrapInSheet = true,
  bool withAndroidPlugin = false,
  bool disablePrivateRouteBypass = false,
  Profile? profile,
}) async {
  tester.view
    ..physicalSize = const Size(390, 900)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(() => TestProfiles([?profile])),
      packageIconSourceProvider.overrideWithValue(null),
      if (profile != null)
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
      if (withAndroidPlugin) mobileAppPluginProvider.overrideWithValue(App()),
      if (disablePrivateRouteBypass)
        networkSettingProvider.overrideWithBuild(
          (_, _) => const NetworkProps(bypassPrivateRoute: false),
        ),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(390, 900);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: wrapInSheet
            ? SheetProvider(type: SheetType.bottomSheet, child: child)
            : HostScaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _centerAndTap(
  WidgetTester tester,
  Finder target, {
  double delta = 220,
}) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      delta,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _drainAndUnmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 6));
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

  testWidgets('ProxySettingsSheet exposes Wave C automation toggles', (
    tester,
  ) async {
    final container = await _pumpWidget(
      tester,
      wrapInSheet: false,
      child: const ProxySettingsSheet(),
    );
    final l = lookupAppLocalizations(const Locale('en'));

    expect(find.text(l.autoTestAfterSubUpdate), findsOneWidget);
    expect(find.text(l.autoSortAfterDelayTest), findsOneWidget);
    expect(find.text(l.hideTimeoutProxies), findsOneWidget);

    await tester.tap(find.text(l.autoSortAfterDelayTest));
    await tester.pumpAndSettle();
    expect(container.read(autoSortAfterDelayTestProvider), isTrue);

    await tester.tap(find.text(l.hideTimeoutProxies));
    await tester.pumpAndSettle();
    expect(
      container.read(proxiesStyleSettingProvider).hideTimeoutProxies,
      isTrue,
    );
  });

  testWidgets(
    'PrivacySafetySheet renders single-device guard and kill switch',
    (tester) async {
      var openVpnCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appChannel, (call) async {
            if (call.method == 'openVpnSettings') {
              openVpnCalls++;
              return true;
            }
            return null;
          });

      await _pumpWidget(
        tester,
        wrapInSheet: false,
        withAndroidPlugin: true,
        child: const PrivacySafetySheet(),
      );
      final l = lookupAppLocalizations(const Locale('en'));

      expect(find.text(l.smartModeSingleDevice), findsOneWidget);
      expect(find.text(l.hideIp), findsOneWidget);
      expect(openVpnCalls, 0);

      await _drainAndUnmount(tester);
    },
  );

  testWidgets('OnDemandView includes autoSwitchNodeByNetwork', (tester) async {
    final container = await _pumpWidget(
      tester,
      wrapInSheet: false,
      withAndroidPlugin: true,
      child: const OnDemandView(isAndroid: true),
    );
    final l = lookupAppLocalizations(const Locale('en'));

    await _centerAndTap(tester, find.text(l.networkAutoSwitchTitle));
    expect(container.read(autoSwitchNodeByNetworkProvider), isTrue);

    await _drainAndUnmount(tester);
  });

  testWidgets('BankPrivacySheet wires Wave D Wireless ADB auto-grant', (
    tester,
  ) async {
    var autoGrantCalls = 0;
    String? submittedCode;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          switch (call.method) {
            case 'getBankPrivacyStatus':
              return <String, Object?>{
                'supported': true,
                'sdkInt': 34,
                'hasWriteSecureSettings': false,
                'developerOptionsEnabled': true,
                'usbDebuggingEnabled': true,
                'wirelessDebuggingEnabled': false,
                'exposedCount': 2,
                'isBankSafe': false,
                'grantCommand': 'pm grant cmd',
                'adbGrantCommand': 'adb shell pm grant cmd',
              };
            case 'getAdbPairingStatus':
              return <String, Object?>{
                'supported': true,
                'paired': false,
                'pairingServiceRunning': false,
                'discoveredHost': '127.0.0.1',
                'discoveredPort': 37123,
              };
            case 'submitAdbPairingCode':
              final args = call.arguments as Map<Object?, Object?>;
              submittedCode = args['code']?.toString();
              return <String, Object?>{
                'ok': true,
                'paired': true,
                'message': 'Paired',
              };
            case 'autoGrantBankPermissionViaAdb':
              autoGrantCalls++;
              return <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'message': 'Granted',
              };
          }
          return null;
        });

    await _pumpWidget(
      tester,
      withAndroidPlugin: true,
      child: const AdbSetupSheet(),
    );
    final l = lookupAppLocalizations(const Locale('en'));

    await _centerAndTap(tester, find.text(l.adbPairManualToggle));

    final codeField = find.byType(EditableText).first;
    await Scrollable.ensureVisible(tester.element(codeField), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.enterText(codeField, '654321');
    await _centerAndTap(tester, find.text(l.adbPairSubmit));
    expect(submittedCode, '654321');

    await tester.scrollUntilVisible(
      find.text(l.bankPrivacyPermissionMissing).first,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await _centerAndTap(
      tester,
      find.text(l.bankPrivacyPermissionMissing).first,
      delta: 220,
    );
    expect(autoGrantCalls, 1);

    await _drainAndUnmount(tester);
  });

  testWidgets('CarrierPlanSheet displays SIM diagnostics and custom probe', (
    tester,
  ) async {
    String? probedHost;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, (call) async {
          switch (call.method) {
            case 'probeCarrierPlans':
              return <String, Object?>{
                'ok': true,
                'state': 'plan_hosts_reachable',
                'carrier': 'Viettel',
                'hasGeneralData': false,
                'cellularValidated': false,
                'detectedPlans': [
                  {
                    'id': 'tiktok',
                    'host': 'm.tiktok.com',
                    'reachable': true,
                    'latencyMs': 28,
                    'protocol': 'TLS',
                  },
                ],
              };
            case 'probeCustomCarrierHost':
              final args = call.arguments as Map<Object?, Object?>;
              probedHost = args['host']?.toString();
              return <String, Object?>{
                'ok': true,
                'host': probedHost ?? '',
                'dnsResolved': true,
                'resolvedIp': '203.0.113.10',
                'tls443Ok': true,
                'tls443Ms': 31,
                'http80Ok': false,
                'http80Ms': 0,
              };
          }
          return null;
        });

    const profile = Profile(
      id: 9,
      label: 'Carrier SIM',
      autoUpdateDuration: Duration.zero,
    );
    await _pumpWidget(
      tester,
      withAndroidPlugin: true,
      profile: profile,
      child: CarrierPlanSheet(
        initialProfile: profile,
        showCarrierDiagnostics: true,
        yamlLoader: (_) async => '',
      ),
    );
    final l = lookupAppLocalizations(const Locale('en'));

    await tester.scrollUntilVisible(
      find.text(l.carrierProbeTitle),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(l.carrierProbeStatusPlanHosts), findsOneWidget);
    expect(find.text('Viettel'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(l.carrierCustomHostRun),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.byType(EditableText).first),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'cdn.example.com');
    await _centerAndTap(tester, find.text(l.carrierCustomHostRun));

    expect(probedHost, 'cdn.example.com');
    expect(find.text('203.0.113.10'), findsOneWidget);
    expect(
      find.text(l.carrierCustomHostApplyTitle('cdn.example.com')),
      findsOneWidget,
    );

    await _drainAndUnmount(tester);
  });

  testWidgets('TetherHubSheet & HotspotQrSheet wire Windows backend & hideIp', (
    tester,
  ) async {
    var startCalls = 0;
    final backend = WindowsHotspotBackend(
      getStatus: () async => const WindowsHotspotStatus(
        supported: true,
        active: false,
        state: 'Off',
        ssid: 'FlClash-PC',
        clientCount: 0,
        maxClients: 8,
      ),
      startHotspot: () async {
        startCalls++;
        return const WindowsHotspotStatus(
          supported: true,
          active: true,
          state: 'On',
          ssid: 'FlClash-PC',
          clientCount: 1,
          maxClients: 8,
          clients: [
            WindowsHotspotClient(
              ip: '192.168.137.42',
              mac: 'aa:bb:cc:dd:ee:ff',
              hostname: 'Pixel-9',
            ),
          ],
        );
      },
      stopHotspot: () async => const WindowsHotspotStatus.unsupported(),
      openSettings: () async => true,
    );

    final tetherContainer = await _pumpWidget(
      tester,
      child: TetherHubSheet(
        loadLanAddresses: () async => const ['192.168.137.1'],
        showAndroidControls: false,
        windowsHotspotBackend: backend,
      ),
    );
    final l = lookupAppLocalizations(const Locale('en'));

    await tester.scrollUntilVisible(
      find.text(l.winHotspotToggleTitle),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(l.winHotspotToggleTitle));
    await tester.pumpAndSettle();
    expect(startCalls, 1);
    expect(tetherContainer.read(patchClashConfigProvider).tun.enable, isTrue);
    expect(find.text('Pixel-9'), findsOneWidget);

    await _drainAndUnmount(tester);

    final container = await _pumpWidget(
      tester,
      child: const HotspotQrSheet(host: '192.168.43.1', port: 7890),
    );
    container
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(hideIp: true));
    await tester.pumpAndSettle();

    expect(find.text('http://${IpQualityText.mask}:7890'), findsOneWidget);
    expect(find.text('http://192.168.43.1:7890'), findsNothing);
  });

  testWidgets(
    'VpnManager autoShareOnVpn respects preferred share mode without clobbering TestTun',
    (tester) async {
      var rootShareCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appChannel, (call) async {
            if (call.method == 'setRootHotspotShare') {
              rootShareCalls++;
              return true;
            }
            if (call.method == 'getShizukuTetherStatus') {
              return {'sdkInt': 34, 'rootGranted': true};
            }
            if (call.method == 'isVpnReadyForTether' ||
                call.method == 'hasLocalNetworkPermission' ||
                call.method == 'setPreferredShareMode') {
              return true;
            }
            return null;
          });

      // Default / autoTesttun on Android: must NOT enable allowLan or invoke root iptables.
      await preferences.setAutoShareOnVpn(true);
      await preferences.setRootHotspotShare(true);
      await preferences.setTetherPreferredShareMode('autoTesttun');
      final container = await _pumpWidget(
        tester,
        wrapInSheet: false,
        withAndroidPlugin: true,
        disablePrivateRouteBypass: true,
        child: const VpnManager(child: SizedBox.shrink()),
      );
      container.read(runTimeProvider.notifier).value = 1;
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
      expect(rootShareCalls, 0);

      // rootIptables mode + rootHotspotShare: invokes setRootHotspotShare, leaves allowLan false.
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      container.read(tetherPreferredShareModeProvider.notifier).value =
          'rootIptables';
      container.read(runTimeProvider.notifier).value = 2;
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
      expect(rootShareCalls, 1);

      // proxyLan mode: enables allowLan, does NOT invoke setRootHotspotShare again.
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      container.read(tetherPreferredShareModeProvider.notifier).value =
          'proxyLan';
      container.read(runTimeProvider.notifier).value = 3;
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).allowLan, isTrue);
      expect(rootShareCalls, 1);

      // Legacy null preferred mode must NOT auto-enable root or allowLan (#12).
      container.read(runTimeProvider.notifier).value = null;
      await tester.pump();
      container.read(tetherPreferredShareModeProvider.notifier).value = null;
      container.read(runTimeProvider.notifier).value = 4;
      await tester.pumpAndSettle();
      expect(rootShareCalls, 1);
    },
  );
}
