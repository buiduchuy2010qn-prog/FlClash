import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/carrier_diagnostics_section.dart';
import 'package:fl_clash/features/smart_hub/carrier_ip_hunter_section.dart';
import 'package:fl_clash/features/smart_hub/carrier_sni_override_section.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/smart_hub_decoy_card.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/preferences.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _MockApp extends Mock implements App {}

class _ControllableSetupAction extends SetupAction {
  var nextApplyResult = true;
  var applyCalls = 0;

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCalls++;
    return nextApplyResult;
  }

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return true;
  }
}

class _SlowProxiesAction extends ProxiesAction {
  final switchCalls = <(String, String)>[];
  final completer = Completer<bool>();

  @override
  Future<bool> changeProxy({
    required String groupName,
    required String proxyName,
    int? profileId,
  }) {
    switchCalls.add((groupName, proxyName));
    return completer.future;
  }

  @override
  Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) async {}
}

Profile _sampleProfile() => const Profile(
  id: 77,
  type: ProfileType.url,
  label: 'Task 7 Test',
  url: 'https://panel.example.com/sub',
  autoUpdateDuration: Duration.zero,
);

Future<ProviderContainer> _pumpWidget(
  WidgetTester tester, {
  required Widget child,
  _ControllableSetupAction? setupAction,
  _SlowProxiesAction? proxiesAction,
  App? mobileApp,
  Profile? profile,
  bool isAndroid = false,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(TestProfiles.new),
      packageIconSourceProvider.overrideWithValue(null),
      presetPlatformIsAndroidProvider.overrideWithValue(isAndroid),
      presetPlatformIsDesktopProvider.overrideWithValue(!isAndroid),
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
      if (proxiesAction != null)
        proxiesActionProvider.overrideWith(() => proxiesAction),
      if (mobileApp != null)
        mobileAppPluginProvider.overrideWithValue(mobileApp),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(390, 844);
  if (profile != null) {
    container.read(profilesProvider.notifier).put(profile);
    container.read(currentProfileIdProvider.notifier).value = profile.id;
  }
  container.read(runTimeProvider.notifier).value = 1000;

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

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  testWidgets(
    'NetworkOptimizeSheet rolls back presets and configs when syncTunnel fails',
    (tester) async {
      final setupAction = _ControllableSetupAction()..nextApplyResult = false;
      final container = await _pumpWidget(
        tester,
        child: const NetworkOptimizeSheet(),
        setupAction: setupAction,
        profile: _sampleProfile(),
      );

      final beforeClash = container.read(patchClashConfigProvider);
      final beforeVpn = container.read(vpnSettingProvider);
      final beforeNetwork = container.read(networkSettingProvider);
      final beforeOpt4g = container.read(optimize4gPresetProvider);
      final beforeSpeed = container.read(speedBoostPresetProvider);
      final beforeOptSnap = await preferences.getOptimize4gSnapshot();
      final beforeSpeedSnap = await preferences.getSpeedBoostSnapshot();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NetworkOptimizeSheet)),
      );
      await tester.tap(find.text(l10n.networkMode4gTitle));
      await tester.pumpAndSettle();

      expect(container.read(optimize4gPresetProvider), beforeOpt4g);
      expect(container.read(speedBoostPresetProvider), beforeSpeed);
      expect(container.read(patchClashConfigProvider), beforeClash);
      expect(container.read(vpnSettingProvider), beforeVpn);
      expect(container.read(networkSettingProvider), beforeNetwork);
      expect(await preferences.getOptimize4gSnapshot(), beforeOptSnap);
      expect(await preferences.getSpeedBoostSnapshot(), beforeSpeedSnap);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );

  test('DecoyMethodNotifier rejects hex mode when decoyHex < 12 chars', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(decoyMethodProvider.notifier).value = 'swap';
    expect(container.read(decoyMethodProvider), 'swap');

    container.read(dpiAdvancedConfigProvider.notifier).value =
        const DpiAdvancedConfig(decoyHex: 'aabbcc');
    container.read(decoyMethodProvider.notifier).value = 'hex';
    expect(container.read(decoyMethodProvider), 'swap');

    container.read(dpiAdvancedConfigProvider.notifier).value =
        const DpiAdvancedConfig(decoyHex: '010203040506');
    container.read(decoyMethodProvider.notifier).value = 'hex';
    expect(container.read(decoyMethodProvider), 'hex');
  });

  testWidgets(
    'CarrierSniOverrideSection and SmartHubDecoySniSection roll back on apply failure',
    (tester) async {
      final setupAction = _ControllableSetupAction()..nextApplyResult = false;
      final container = await _pumpWidget(
        tester,
        child: const Scaffold(
          title: '0d',
          body: SingleChildScrollView(
            child: Column(
              children: [
                CarrierSniOverrideSection(),
                SmartHubDecoySniSection(),
              ],
            ),
          ),
        ),
        setupAction: setupAction,
        profile: _sampleProfile(),
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(CarrierSniOverrideSection)),
      );
      container.read(customSniOverrideProvider.notifier).value = 'old.host.vn';
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(CarrierSniOverrideSection),
          matching: find.byType(EditableText),
        ),
        'new.host.vn',
      );
      await tester.tap(find.text(l10n.customSniApply));
      await tester.pumpAndSettle();
      expect(container.read(customSniOverrideProvider), 'old.host.vn');

      final prevDecoy = container.read(autoDecoySniProvider);
      await tester.scrollUntilVisible(
        find.text(l10n.autoDecoySniTitle),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(l10n.autoDecoySniTitle));
      await tester.pumpAndSettle();
      expect(container.read(autoDecoySniProvider), prevDecoy);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CarrierIpHunterSection ignores stale running poll after stop and keeps '
    'polling until native reports running=false',
    (tester) async {
      const channel = MethodChannel('task7_ip_hunter_test');
      final stalePoll = Completer<Map<String, Object?>>();
      var statusCalls = 0;
      var stopCalls = 0;
      var finishUnwind = false;

      final mockApp = _MockApp();
      when(() => mockApp.methodChannel).thenReturn(channel);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'getIpHunterStatus':
                statusCalls++;
                if (statusCalls == 1) {
                  return <String, Object?>{
                    'running': true,
                    'round': 1,
                    'maxRounds': 10,
                    'currentIp': '116.107.1.1',
                  };
                }
                if (statusCalls == 2) {
                  return stalePoll.future;
                }
                return <String, Object?>{
                  'running': !finishUnwind,
                  'round': 1,
                  'maxRounds': 10,
                  'cancelled': true,
                  'currentIp': '116.107.1.1',
                };
              case 'stopIpHunter':
                stopCalls++;
                return <String, Object?>{
                  'running': true,
                  'round': 1,
                  'maxRounds': 10,
                  'cancelled': true,
                  'currentIp': '116.107.1.1',
                };
              default:
                return null;
            }
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      await _pumpWidget(
        tester,
        child: const Scaffold(
          title: 'Hunter',
          body: SingleChildScrollView(child: CarrierIpHunterSection()),
        ),
        mobileApp: mockApp,
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byType(CarrierIpHunterSection)),
      );
      expect(find.text(l10n.ipHunterStopButton), findsOneWidget);

      // Trigger poll #2 which stays in-flight.
      await tester.pump(const Duration(milliseconds: 1250));
      expect(statusCalls, 2);

      // Tap Stop while poll #2 is in-flight; native reports running=true, cancelled=true.
      await tester.tap(find.text(l10n.ipHunterStopButton));
      await tester.pump();
      expect(stopCalls, 1);

      // Resolve stale poll #2 with running=true, cancelled=false; UI must ignore it.
      stalePoll.complete(<String, Object?>{
        'running': true,
        'round': 2,
        'maxRounds': 10,
        'cancelled': false,
        'currentIp': '116.107.1.99',
      });
      await tester.pump();
      expect(find.text('116.107.1.99'), findsNothing);

      // Next poll still runs while stopping, then transitions to idle once native stops.
      finishUnwind = true;
      await tester.pump(const Duration(milliseconds: 1250));
      await tester.pump();
      expect(statusCalls, greaterThanOrEqualTo(3));
      expect(find.text(l10n.ipHunterStartButton), findsOneWidget);

      // Ensure polling stopped cleanly after running=false.
      final settledCalls = statusCalls;
      await tester.pump(const Duration(milliseconds: 2500));
      expect(statusCalls, settledCalls);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CarrierDiagnosticsSection._selectNodeAndConnect ignores re-entrant taps',
    (tester) async {
      final slowProxies = _SlowProxiesAction();
      final container = await _pumpWidget(
        tester,
        child: Scaffold(
          title: 'Carrier',
          body: SingleChildScrollView(
            child: CarrierDiagnosticsSection(
              profile: _sampleProfile(),
              showDiagnostics: false,
              yamlLoader: (_) async => '''
proxies:
  - name: "VN TikTok Node"
    type: vmess
    server: edge.example.net
    port: 443
    tls: true
    servername: m.tiktok.com
''',
            ),
          ),
        ),
        proxiesAction: slowProxies,
        profile: _sampleProfile(),
      );
      container.read(groupsProvider.notifier).value = const [
        Group(
          name: 'Proxy',
          type: GroupType.Selector,
          now: 'DIRECT',
          all: [Proxy(name: 'VN TikTok Node', type: 'vmess')],
        ),
      ];
      await tester.pumpAndSettle();

      await tester.tap(find.text('VN TikTok Node'));
      await tester.tap(find.text('VN TikTok Node'), warnIfMissed: false);
      await tester.pump();
      expect(slowProxies.switchCalls, [('Proxy', 'VN TikTok Node')]);

      slowProxies.completer.complete(true);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );
}
