import 'package:drift/native.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/features/smart_hub/smart_hub_decoy_card.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:fl_clash/views/usage/usage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _RecordingSetupAction extends SetupAction {
  var applyCalls = 0;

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

class _FakePortalApiClient implements PortalApiClient {
  var loginCalls = 0;
  var statusCalls = 0;
  var sessionCalls = 0;
  String? lastPassword;

  @override
  Future<String> login({
    required String origin,
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastPassword = password;
    return 'tok_live_123';
  }

  @override
  Future<PortalSubscribeSnapshot> fetchStatus({
    required String origin,
    required String authToken,
  }) async {
    statusCalls++;
    return PortalSubscribeSnapshot(
      email: 'alice@example.com',
      subscribeUrl: '$origin/api/v1/client/subscribe?token=abc',
      subscriptionInfo: SubscriptionInfo(
        upload: 1024 * 1024 * 512,
        download: 1024 * 1024 * 1536,
        total: 10 * 1024 * 1024 * 1024,
        expire:
            DateTime.now()
                .add(const Duration(days: 12))
                .millisecondsSinceEpoch ~/
            1000,
      ),
      deviceMeta: SubscriptionDeviceMeta(
        onlineDevices: 2,
        deviceLimit: 5,
        planName: 'Standard 10GB',
        resetDay: 15,
        source: DeviceMetaSource.portal,
        updatedAt: DateTime(2026, 12, 10),
      ),
    );
  }

  @override
  Future<List<PortalActiveSession>> fetchActiveSessions({
    required String origin,
    required String authToken,
  }) async {
    sessionCalls++;
    return const [
      PortalActiveSession(id: 's1', ip: '203.0.113.42', ua: 'Android Phone'),
    ];
  }
}

Profile _sampleProfile({int id = 11}) => Profile(
  id: id,
  type: ProfileType.url,
  label: 'Primary Plan',
  url: 'https://panel.example.com/sub',
  subscriptionInfo: SubscriptionInfo(
    upload: 1024 * 1024 * 256,
    download: 1024 * 1024 * 768,
    total: 5 * 1024 * 1024 * 1024,
    expire:
        DateTime.now().add(const Duration(days: 5)).millisecondsSinceEpoch ~/
        1000,
  ),
  autoUpdateDuration: Duration.zero,
);

Future<ProviderContainer> _pumpSheet(
  WidgetTester tester, {
  required Widget child,
  _RecordingSetupAction? setupAction,
  _FakePortalApiClient? portalClient,
  CoreController? coreController,
  Profile? profile,
  bool startVpn = true,
  bool wrapInSheet = true,
  bool settle = true,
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
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
      if (portalClient != null)
        portalApiClientProvider.overrideWithValue(portalClient),
      if (coreController != null)
        coreHandlerProvider.overrideWithValue(coreController),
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
  if (startVpn) {
    container.read(runTimeProvider.notifier).value = 1000;
  }

  final home = wrapInSheet
      ? SheetProvider(type: SheetType.bottomSheet, child: child)
      : child;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(locale: const Locale('en'), child: home),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return container;
}

OutboundIp _outboundIp(
  String body, {
  String url = 'https://1.1.1.1/cdn-cgi/trace',
}) => OutboundIp(
  url: url,
  body: body,
  delay: 40,
  chains: const ['DIRECT'],
  stamp: const RouteStampDto(epoch: 1, version: 1, running: true),
  hits: const [],
  nodeHits: const [],
);

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  test('portal_sync and carrier_plan_helpers parse valid and edge inputs', () {
    expect(
      derivePortalOrigin('https://Panel.Example.com:8443/api/v1/sub?x=1'),
      'https://panel.example.com:8443',
    );
    expect(derivePortalOrigin('ftp://invalid.example.com'), isNull);
    expect(
      parsePortalLoginToken({
        'data': {'auth_data': 'Bearer tok_xyz'},
      }),
      'Bearer tok_xyz',
    );
    expect(
      parsePortalErrorMessage({'message': 'Invalid credentials'}),
      'Invalid credentials',
    );

    final snap = parsePortalSubscribeResponse({
      'data': {
        'email': 'u@example.com',
        'subscribe_url': 'https://panel.example.com/sub/u',
        'u': 1024,
        'd': 2048,
        'transfer_enable': 10240,
        'expired_at': 1893456000,
        'alive_ip': 2,
        'device_limit': 4,
        'reset_day': 10,
        'plan': {'name': 'Pro Plan'},
      },
    }, origin: 'https://panel.example.com');
    expect(snap, isNotNull);
    expect(snap!.email, 'u@example.com');
    expect(snap.deviceMeta.badgeLabel, '2/4');
    expect(snap.deviceMeta.planName, 'Pro Plan');
    expect(snap.deviceMeta.resetDay, 10);

    final rejectedScheme = parsePortalSubscribeResponse({
      'data': {'subscribe_url': 'file:///etc/passwd', 'email': 'a@b.com'},
    }, origin: 'https://panel.example.com');
    expect(rejectedScheme?.subscribeUrl, isNull);

    final sessions = parsePortalActiveSessionsResponse({
      'data': [
        {'id': '1', 'ua': 'Laptop', 'ip': '198.51.100.7'},
      ],
    });
    expect(sessions.single.ua, 'Laptop');
    expect(sessions.single.ip, '198.51.100.7');

    final now = DateTime(2026, 12, 10);
    final expired = summarizeDataPlan(
      SubscriptionInfo(
        total: 1000,
        upload: 500,
        download: 450,
        expire:
            now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch ~/
            1000,
      ),
      now: now,
    );
    expect(expired?.alertLevel, DataPlanAlertLevel.expired);
    expect(
      parseLeakProbeResult(const OutboundIpResult(body: '203.0.113.5')).ip,
      '203.0.113.5',
    );
  });

  testWidgets('SmartHubSheet toggles presets, applies SNI, shows oversized '
      'warning, and opens native UsageView', (tester) async {
    final previousDb = usageDatabase;
    final tempDb = UsageDatabase(NativeDatabase.memory());
    usageDatabase = tempDb;
    addTearDown(() async {
      usageDatabase = previousDb;
      await tempDb.close();
    });
    final setupAction = _RecordingSetupAction();
    final container = await _pumpSheet(
      tester,
      child: const SmartHubSheet(),
      setupAction: setupAction,
      profile: _sampleProfile(),
    );

    final scrollFinder = find.byType(CustomScrollView);
    final bodyContext = tester.element(scrollFinder);
    final l10n = AppLocalizations.of(bodyContext);
    final sliverPadding = tester.widget<SliverPadding>(
      find.byType(SliverPadding),
    );
    expect(bodyContext.bottomInset, 16);
    expect(sliverPadding.padding.resolve(TextDirection.ltr).bottom, 36);

    final presetTile = find.ancestor(
      of: find.text(l10n.optimize4gPreset),
      matching: find.byType(ListItem),
    );
    expect(tester.getSize(presetTile).height, greaterThanOrEqualTo(44));

    await tester.tap(find.text(l10n.optimize4gPreset));
    await tester.pumpAndSettle();
    expect(container.read(optimize4gPresetProvider), isTrue);
    expect(setupAction.applyCalls, 1);

    await tester.tap(find.text(l10n.speedBoostPreset));
    await tester.pumpAndSettle();
    expect(container.read(speedBoostPresetProvider), isTrue);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text(l10n.adBlockShieldTitle),
      150,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.adBlockShieldTitle)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.adBlockShieldTitle));
    await tester.pumpAndSettle();
    expect(container.read(adBlockShieldProvider), isTrue);

    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.smartFailoverTitle)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.smartFailoverTitle));
    await tester.pumpAndSettle();
    expect(container.read(autoFailoverProvider), isTrue);

    await tester.scrollUntilVisible(
      find.text(l10n.privacyScreenShield),
      150,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.privacyScreenShield)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.privacyScreenShield));
    await tester.pumpAndSettle();
    expect(container.read(privacyScreenShieldProvider), isTrue);

    container.read(sniOverrideOversizedWarningProvider.notifier).value = true;
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(l10n.customSniApply),
      200,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.customSniApply)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.customSniOversizedWarning), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(SmartHubSniOverrideSection),
        matching: find.byType(EditableText),
      ),
      'cdn.example.net',
    );
    await tester.tap(find.text(l10n.customSniApply));
    await tester.pumpAndSettle();
    expect(container.read(customSniOverrideProvider), 'cdn.example.net');

    await tester.tap(find.text(l10n.customSniClear));
    await tester.pumpAndSettle();
    expect(container.read(customSniOverrideProvider), isEmpty);

    await tester.scrollUntilVisible(
      find.text(l10n.traffic),
      200,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.traffic)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.traffic));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(UsageView), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SpeedtestSheet handles VPN-stopped state and displays results', (
    tester,
  ) async {
    var invokedPort = 0;
    final container = await _pumpSheet(
      tester,
      startVpn: false,
      child: SpeedtestSheet(
        speedtestRunner: ({required int mixedPort}) async {
          invokedPort = mixedPort;
          return const ActiveSpeedtestResult(
            endpoint: 'https://speed.cloudflare.com/__down',
            bytesDownloaded: 1024 * 1024,
            ttfbMs: 88,
            duration: Duration(milliseconds: 400),
            mbps: 20.97,
          );
        },
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    expect(find.text(l10n.speedtestVpnRequired), findsOneWidget);
    await tester.tap(find.text(l10n.speedtestRun));
    await tester.pumpAndSettle();
    expect(invokedPort, 0);

    container.read(runTimeProvider.notifier).value = 1000;
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.speedtestRun));
    await tester.pumpAndSettle();

    expect(invokedPort, greaterThan(0));
    expect(find.text('20.97 Mbps'), findsOneWidget);
    expect(find.text('88 ms'), findsOneWidget);
    expect(find.text('speed.cloudflare.com'), findsOneWidget);
    expect(find.text(l10n.speedtestActiveNote), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('LeakCheckSheet evaluates tunnel isolation, DNS, IPv6, and '
      'hideIp masking', (tester) async {
    final mocks = coreMocks();
    when(
      () => mocks.api.outboundIp(
        any(),
        any(),
        timeout: any(named: 'timeout'),
        guard: any(named: 'guard'),
      ),
    ).thenAnswer((inv) async {
      final proxy = inv.positionalArguments[0] as String;
      final urls = inv.positionalArguments[1] as List<String>;
      final isV6 = urls.first.contains('2606:') || urls.first.contains('api6');
      if (isV6) {
        return _outboundIp('');
      }
      if (proxy == directOutbound) {
        return _outboundIp('ip=198.51.100.10\nloc=VN\ntls=TLSv1.3\n');
      }
      return _outboundIp('ip=203.0.113.99\nloc=SG\ntls=TLSv1.3\n');
    });

    final container = await _pumpSheet(
      tester,
      coreController: mocks.controller,
      child: const LeakCheckSheet(),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    expect(find.text(l10n.leakCheckProtected), findsOneWidget);
    expect(find.text('203.0.113.99 · SG'), findsOneWidget);
    expect(find.text('198.51.100.10 · VN'), findsOneWidget);
    expect(find.text(l10n.leakCheckDnsSafe), findsOneWidget);
    expect(find.text(l10n.leakCheckIpv6Safe), findsOneWidget);

    container
        .read(patchClashConfigProvider.notifier)
        .update(
          (s) => s.copyWith(
            dns: s.dns.copyWith(
              enable: true,
              enhancedMode: DnsMode.fakeIp,
              nameserver: const ['udp://1.1.1.1:53', 'tcp://8.8.8.8:53'],
            ),
            dnsOverrideKeys: const {
              DnsOverrideKey.enable,
              DnsOverrideKey.enhancedMode,
              DnsOverrideKey.nameserver,
            },
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text(l10n.leakCheckDnsWarn), findsOneWidget);
    expect(find.text(l10n.leakCheckExposed), findsOneWidget);

    container
        .read(patchClashConfigProvider.notifier)
        .update(
          (s) => s.copyWith(
            dns: baselineDns,
            dnsOverrideKeys: const {
              DnsOverrideKey.enable,
              DnsOverrideKey.enhancedMode,
              DnsOverrideKey.nameserver,
            },
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text(l10n.leakCheckDnsSafe), findsOneWidget);
    expect(find.text(l10n.leakCheckProtected), findsOneWidget);

    container
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(hideIp: true));
    await tester.pumpAndSettle();
    expect(find.textContaining(IpQualityText.mask), findsNWidgets(2));
    expect(find.text('203.0.113.99 · SG'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CarrierPlanSheet shows quota summary and toggles alerts', (
    tester,
  ) async {
    final profile = _sampleProfile();
    final container = await _pumpSheet(
      tester,
      profile: profile,
      child: CarrierPlanSheet(
        initialProfile: profile,
        yamlLoader: (_) async => '',
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text(l10n.dataPlanRemainingLabel), findsOneWidget);
    expect(find.text(l10n.dataPlanDailyBudgetLabel), findsOneWidget);

    await tester.tap(find.text(l10n.expiryAlertsToggle));
    await tester.pumpAndSettle();
    expect(container.read(expiryAlertsEnabledProvider), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PortalAccountSheet never stores plaintext passwords and clears '
      'saved fields on Remember-off and Disconnect', (tester) async {
    await mockPreferences({'portal_saved_password_v1': 'legacy-secret'});
    final portalClient = _FakePortalApiClient();
    final profile = _sampleProfile();
    final container = await _pumpSheet(
      tester,
      profile: profile,
      portalClient: portalClient,
      child: PortalAccountSheet(initialProfile: profile),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('portal_saved_password_v1'), isFalse);

    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'https://portal.example.com');
    await tester.enterText(fields.at(1), 'alice@example.com');
    await tester.enterText(fields.at(2), 'super-secret-pass');
    await tester.tap(find.text(l10n.portalRememberLogin));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.portalSignInSync));
    await tester.pumpAndSettle();

    expect(portalClient.loginCalls, 1);
    expect(portalClient.statusCalls, 1);
    expect(portalClient.sessionCalls, 1);
    expect(await preferences.getPortalRememberLogin(), isTrue);
    expect(
      await preferences.getPortalSavedOrigin(),
      'https://portal.example.com',
    );
    expect(await preferences.getPortalSavedEmail(), 'alice@example.com');
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('super-secret-pass')));
    }
    expect(find.text('Android Phone'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text(l10n.portalSignInSync),
      200,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.portalSignInSync)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    final portalFooterRect = tester.getRect(
      find.text(l10n.portalSecurityFooter),
    );
    final portalButtonRect = tester.getRect(find.text(l10n.portalSignInSync));
    expect(
      portalFooterRect.bottom,
      lessThanOrEqualTo(portalButtonRect.top - 8),
    );

    await tester.scrollUntilVisible(
      find.text(l10n.portalRememberLogin),
      -200,
      scrollable: scrollable,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(l10n.portalRememberLogin)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.portalRememberLogin));
    await tester.pumpAndSettle();
    expect(await preferences.getPortalRememberLogin(), isFalse);
    expect(await preferences.getPortalSavedOrigin(), isNull);
    expect(await preferences.getPortalSavedEmail(), isNull);

    await tester.scrollUntilVisible(
      find.text(l10n.portalDisconnect),
      250,
      scrollable: scrollable,
    );
    await tester.tap(find.text(l10n.portalDisconnect));
    await tester.pumpAndSettle();
    expect(container.read(portalAccountsProvider).entries, isEmpty);
    expect(await preferences.getPortalSavedOrigin(), isNull);
    expect(await preferences.getPortalSavedEmail(), isNull);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PortalConnectSheet connects without storing passwords', (
    tester,
  ) async {
    final portalClient = _FakePortalApiClient();
    final profile = _sampleProfile();
    final container = await _pumpSheet(
      tester,
      profile: profile,
      portalClient: portalClient,
      child: PortalConnectSheet(profile: profile),
    );
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'https://portal.example.com');
    await tester.enterText(fields.at(1), 'alice@example.com');
    await tester.enterText(fields.at(2), 'connect-pass');
    await tester.tap(find.byTooltip('Sign In & Sync'));
    await tester.pumpAndSettle();

    expect(portalClient.loginCalls, 1);
    expect(container.read(portalAccountsProvider)[profile.id], isNotNull);
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('connect-pass')));
    }
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dashboard bar Smart Hub button opens SmartHubSheet', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      wrapInSheet: false,
      settle: false,
      child: const DashboardView(platform: SupportPlatform.Android),
    );
    expect(find.byTooltip('Smart Hub'), findsOneWidget);
    await tester.tap(find.byTooltip('Smart Hub'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(SmartHubSheet), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'SmartHubDecoySniSection footer does not overlap Apply button and saves settings',
    (tester) async {
      final setupAction = _RecordingSetupAction();
      final container = await _pumpSheet(
        tester,
        child: const SmartHubSheet(),
        setupAction: setupAction,
        profile: _sampleProfile(),
      );
      final scrollable = find.byType(Scrollable).first;
      final l10n = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );

      await tester.scrollUntilVisible(
        find.text(l10n.decoyManualApply),
        200,
        scrollable: scrollable,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text(l10n.decoyManualApply)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();

      final footerRect = tester.getRect(find.text(l10n.decoyEvasionFooter));
      final applyRect = tester.getRect(find.text(l10n.decoyManualApply));
      expect(footerRect.bottom, lessThanOrEqualTo(applyRect.top - 8));
      expect(find.text(l10n.decoyMethodLabel), findsOneWidget);
      expect(container.read(decoyMethodProvider), defaultDecoyMethod);

      final fields = find.descendant(
        of: find.byType(SmartHubDecoySniSection),
        matching: find.byType(EditableText),
      );
      // Enter TTL only while Auto Decoy is off: saves TTL without crashing.
      await tester.enterText(fields.at(1), '7');
      await tester.tap(find.text(l10n.decoyManualApply));
      await tester.pumpAndSettle();
      expect(container.read(decoyTtlProvider), 7);
      expect(container.read(customDecoySniProvider), isEmpty);

      // Switch decoy method via the container & verify reset restores default.
      container.read(decoyMethodProvider.notifier).value = 'swap';
      await tester.pumpAndSettle();
      expect(find.text(l10n.decoyMethodSwap), findsOneWidget);

      // Toggle Auto Decoy & TLS Fragment, then enter manual SNI and reset.
      await Scrollable.ensureVisible(
        tester.element(find.text(l10n.autoDecoySniTitle)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.autoDecoySniTitle));
      await tester.pumpAndSettle();
      expect(container.read(autoDecoySniProvider), isTrue);

      await tester.tap(find.text(l10n.tlsFragmentTitle));
      await tester.pumpAndSettle();
      expect(container.read(tlsFragmentProvider), isTrue);

      await Scrollable.ensureVisible(
        tester.element(find.text(l10n.decoyManualApply)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(0), 'free.example.com');
      await tester.tap(find.text(l10n.decoyManualApply));
      await tester.pumpAndSettle();
      expect(container.read(customDecoySniProvider), 'free.example.com');

      await tester.tap(find.text(l10n.decoyManualReset));
      await tester.pumpAndSettle();
      expect(container.read(customDecoySniProvider), isEmpty);
      expect(container.read(decoyMethodProvider), defaultDecoyMethod);
      expect(container.read(decoyTtlProvider), 0);
      expect(setupAction.applyCalls, greaterThanOrEqualTo(5));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ToolsView Smart Hub row opens SmartHubSheet', (tester) async {
    await _pumpSheet(tester, wrapInSheet: false, child: const ToolsView());
    expect(find.text('Smart Hub'), findsOneWidget);
    await tester.tap(find.text('Smart Hub'));
    await tester.pumpAndSettle();
    expect(find.byType(SmartHubSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
