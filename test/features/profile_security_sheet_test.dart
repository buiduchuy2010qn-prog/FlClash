import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/profile_security_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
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

class _StubProfileSecurityNotifier extends ProfileSecurityNotifier {
  _StubProfileSecurityNotifier(this.nextReport);

  ProfileSecurityReport nextReport;
  var scanCalls = 0;

  @override
  Future<Set<String>> readHijackedSensitiveHostKeys(Profile profile) async =>
      const {'ibanking.vietcombank.com.vn'};

  @override
  Future<ProfileSecurityReport?> scanProfile(
    Profile profile, {
    bool notifyIfDangerous = false,
  }) async {
    scanCalls++;
    state = {...state, profile.id: nextReport};
    return nextReport;
  }
}

Profile _testProfile(int id, {String label = 'Test VPN'}) => Profile(
  id: id,
  type: ProfileType.url,
  label: label,
  url: 'https://panel.example.com/sub',
  autoUpdateDuration: Duration.zero,
);

ProfileSecurityReport _allFindingsReport() => ProfileSecurityReport(
  score: 12,
  level: ProfileRiskLevel.danger,
  scannedProxies: 5,
  scannedRules: 4,
  scannedAt: DateTime(2026, 12, 10),
  findings: [
    for (final (code, severity, sample) in const [
      (SecurityFindingCode.mitmEnabled, SecurityFindingSeverity.critical, ''),
      (
        SecurityFindingCode.externalControllerExposed,
        SecurityFindingSeverity.critical,
        '0.0.0.0:9090',
      ),
      (
        SecurityFindingCode.sensitiveHostsHijack,
        SecurityFindingSeverity.critical,
        'ibanking.vietcombank.com.vn',
      ),
      (
        SecurityFindingCode.plaintextNodes,
        SecurityFindingSeverity.critical,
        'Plain-HTTP',
      ),
      (
        SecurityFindingCode.skipCertVerifyNodes,
        SecurityFindingSeverity.warning,
        'Bad-TLS',
      ),
      (
        SecurityFindingCode.carrierSniTunnelNodes,
        SecurityFindingSeverity.info,
        'Carrier-WS',
      ),
      (
        SecurityFindingCode.insecureSubscriptionUrl,
        SecurityFindingSeverity.warning,
        'http://sub.example.com/get',
      ),
      (
        SecurityFindingCode.insecureProviderUrls,
        SecurityFindingSeverity.warning,
        'extra',
      ),
      (SecurityFindingCode.allowLanForced, SecurityFindingSeverity.warning, ''),
      (
        SecurityFindingCode.privateLanRoutedToProxy,
        SecurityFindingSeverity.warning,
        'IP-CIDR,192.168.1.0/24,Proxy',
      ),
      (
        SecurityFindingCode.unencryptedCustomDns,
        SecurityFindingSeverity.warning,
        '203.0.113.55',
      ),
      (
        SecurityFindingCode.unscannedYaml,
        SecurityFindingSeverity.warning,
        'malformed',
      ),
    ])
      ProfileSecurityFinding(
        code: code,
        severity: severity,
        affectedCount: 1,
        samples: sample.isEmpty ? const [] : [sample],
      ),
  ],
);

Future<ProviderContainer> _pumpSecuritySheet(
  WidgetTester tester, {
  required Widget child,
  required ProfileSecurityReport report,
  _RecordingSetupAction? setupAction,
  _StubProfileSecurityNotifier? stubSecurity,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final stub = stubSecurity ?? _StubProfileSecurityNotifier(report);
  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(TestProfiles.new),
      profileSecurityProvider.overrideWith(() => stub),
      if (setupAction != null)
        setupActionProvider.overrideWith(() => setupAction),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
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
    'renders findings, toggles trust, runs auto-harden, and rescans',
    (tester) async {
      final profile = _testProfile(77, label: 'Demo Profile');
      final setupAction = _RecordingSetupAction();
      final stub = _StubProfileSecurityNotifier(_allFindingsReport());
      final container = await _pumpSecuritySheet(
        tester,
        child: ProfileSecuritySheet(profile: profile),
        report: _allFindingsReport(),
        setupAction: setupAction,
        stubSecurity: stub,
      );

      final scrollFinder = find.byType(CustomScrollView);
      expect(scrollFinder, findsOneWidget);
      final bodyContext = tester.element(scrollFinder);
      final sliverPadding = tester.widget<SliverPadding>(
        find.byType(SliverPadding),
      );
      final resolved = sliverPadding.padding.resolve(TextDirection.ltr);
      expect(bodyContext.bottomInset, 16);
      expect(resolved.top, bodyContext.contentTopPadding);
      expect(resolved.bottom, 36);

      final l10n = AppLocalizations.of(bodyContext);
      expect(stub.scanCalls, 1);
      final dangerScore = '12/100 · ${l10n.securityLevelDanger}';
      expect(find.text(dangerScore), findsOneWidget);

      final trustRow = find.ancestor(
        of: find.text(l10n.securityTrustProfile),
        matching: find.byType(ListItem),
      );
      expect(tester.getSize(trustRow).height, greaterThanOrEqualTo(44));

      await tester.tap(find.byTooltip(l10n.securityRescan));
      await tester.pumpAndSettle();
      expect(stub.scanCalls, 2);

      await tester.tap(find.text(l10n.securityTrustProfile));
      await tester.pumpAndSettle();
      expect(find.text(l10n.securityTrustedProfileTitle), findsOneWidget);
      expect(
        find.text('12/100 · ${l10n.securityLevelTrusted}'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.securityTrustedProfileTitle));
      await tester.pumpAndSettle();
      expect(find.text(l10n.securityTrustProfile), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.securityAutoHarden));
      await tester.pumpAndSettle();
      expect(setupAction.applyCalls, 1);
      expect(stub.scanCalls, 3);
      expect(container.read(patchClashConfigProvider).allowLan, isFalse);
      expect(container.read(patchClashConfigProvider).dns.enable, isTrue);
      expect(container.read(appSettingProvider).hideIp, isTrue);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text(l10n.securityFindingUnscannedTitle),
        300,
        scrollable: scrollable,
      );
      expect(find.text(l10n.securityFindingUnscannedTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('renders safe report cleanly with no findings', (tester) async {
    final profile = _testProfile(88, label: 'Clean Profile');
    final safeReport = ProfileSecurityReport(
      score: 100,
      level: ProfileRiskLevel.safe,
      scannedProxies: 2,
      scannedRules: 1,
      findings: const [],
      scannedAt: DateTime(2026, 12, 10),
    );
    await _pumpSecuritySheet(
      tester,
      child: ProfileSecuritySheet(profile: profile),
      report: safeReport,
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(CustomScrollView)),
    );
    expect(find.text(l10n.securityNoRisksTitle), findsOneWidget);
    final safeScore = '100/100 · ${l10n.securityLevelSafe}';
    expect(find.text(safeScore), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('buildProfileSecurityAuditItem shows states and opens sheet', (
    tester,
  ) async {
    final profile = _testProfile(89, label: 'Audit Item Profile');
    final trustedProfile = _testProfile(90, label: 'Trusted Profile');
    final dangerReport = _allFindingsReport();
    final safeReport = ProfileSecurityReport(
      score: 100,
      level: ProfileRiskLevel.safe,
      scannedProxies: 2,
      scannedRules: 1,
      findings: const [],
      scannedAt: DateTime(2026, 12, 10),
    );
    final cautionReport = ProfileSecurityReport(
      score: 72,
      level: ProfileRiskLevel.caution,
      scannedProxies: 1,
      scannedRules: 0,
      findings: const [
        ProfileSecurityFinding(
          code: SecurityFindingCode.allowLanForced,
          severity: SecurityFindingSeverity.warning,
          affectedCount: 1,
        ),
      ],
      scannedAt: DateTime(2026, 12, 10),
    );
    final container = await _pumpSecuritySheet(
      tester,
      child: Consumer(
        builder: (context, ref, _) => ListView(
          children: [
            buildProfileSecurityAuditItem(
              context: context,
              ref: ref,
              profile: profile,
              securityReport: null,
            ),
            buildProfileSecurityAuditItem(
              context: context,
              ref: ref,
              profile: profile,
              securityReport: safeReport,
            ),
            buildProfileSecurityAuditItem(
              context: context,
              ref: ref,
              profile: profile,
              securityReport: cautionReport,
            ),
            buildProfileSecurityAuditItem(
              context: context,
              ref: ref,
              profile: profile,
              securityReport: dangerReport,
            ),
            buildProfileSecurityAuditItem(
              context: context,
              ref: ref,
              profile: trustedProfile,
              securityReport: dangerReport,
            ),
          ],
        ),
      ),
      report: safeReport,
    );

    await container
        .read(trustedSecurityProfilesProvider.notifier)
        .trustProfile(trustedProfile.id, dangerReport);
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(tester.element(find.byType(ListView)));
    expect(find.text(l10n.securityAuditSubtitle), findsOneWidget);
    expect(
      find.text(l10n.securityAuditSummary(100, l10n.securityLevelSafe)),
      findsOneWidget,
    );
    expect(
      find.text(l10n.securityAuditSummary(72, l10n.securityLevelCaution)),
      findsOneWidget,
    );
    expect(
      find.text(l10n.securityAuditSummary(12, l10n.securityLevelDanger)),
      findsOneWidget,
    );
    expect(
      find.text(l10n.securityAuditSummary(12, l10n.securityLevelTrusted)),
      findsOneWidget,
    );
    await tester.tap(find.text(l10n.securityAuditSubtitle));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSecuritySheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Auto Harden preserves user hosts, disables MITM, enforces cert verify, '
    'persists hardening, and resolves mitigated findings on rescan',
    (tester) async {
      final home = Directory.systemTemp.createTempSync('flclash-harden-sheet-');
      addTearDown(() {
        if (home.existsSync()) home.deleteSync(recursive: true);
      });
      await useAppPaths(home);

      final profile = _testProfile(501, label: 'Hardening Profile');
      File(await appPath.getProfilePath('501'))
        ..createSync(recursive: true)
        ..writeAsStringSync('''
allow-lan: true
external-controller: 0.0.0.0:9090
mitm:
  enable: true
  decrypt-untrusted: true
hosts:
  ibanking.vietcombank.com.vn: 203.0.113.99
  accounts.google.com: 198.51.100.42
dns:
  enable: true
  nameserver:
    - 203.0.113.55
proxies:
  - name: Plain-HTTP
    type: http
    server: 198.51.100.10
    port: 8080
  - name: SG-TLS
    type: trojan
    server: sg.example.com
    port: 443
    password: secret
  - name: JP-TLS
    type: trojan
    server: jp.example.com
    port: 443
    password: secret
rules:
  - IP-CIDR,192.168.1.0/24,Proxy
  - DOMAIN,router.lan,Proxy
  - MATCH,Proxy
''');

      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(top: 24, bottom: 16);
      addTearDown(tester.view.reset);

      final setupAction = _RecordingSetupAction();
      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          setupActionProvider.overrideWith(() => setupAction),
        ],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;

      container
          .read(patchClashConfigProvider.notifier)
          .update(
            (state) => state.copyWith(
              hosts: const {'my-nas.home': '192.168.1.50'},
              mitm: const Mitm(
                enable: true,
                decryptUntrusted: true,
                capture: true,
                skipServerCertVerify: true,
              ),
            ),
          );
      container
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(checkCertificate: false));

      Future<void> pumpRealIoUntil(bool Function() done) async {
        for (var i = 0; i < 100 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: ProfileSecuritySheet(profile: profile),
            ),
          ),
        ),
      );
      await pumpRealIoUntil(
        () => container.read(profileSecurityProvider)[501] != null,
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(CustomScrollView)),
      );
      final beforeReport = container.read(profileSecurityProvider)[501]!;
      expect(beforeReport.isDangerous, isTrue);
      expect(
        beforeReport.findings.map((f) => f.code),
        containsAll([
          SecurityFindingCode.mitmEnabled,
          SecurityFindingCode.externalControllerExposed,
          SecurityFindingCode.sensitiveHostsHijack,
          SecurityFindingCode.allowLanForced,
          SecurityFindingCode.unencryptedCustomDns,
          SecurityFindingCode.privateLanRoutedToProxy,
          SecurityFindingCode.plaintextNodes,
        ]),
      );

      await tester.tap(find.text(l10n.securityAutoHarden));
      await tester.pump();
      await pumpRealIoUntil(() {
        final current = container.read(profileSecurityProvider)[501];
        return current != null && !current.isDangerous;
      });
      await tester.pumpAndSettle();

      final patch = container.read(patchClashConfigProvider);
      expect(patch.hosts['my-nas.home'], '192.168.1.50');
      expect(
        patch.hosts['ibanking.vietcombank.com.vn'],
        'ibanking.vietcombank.com.vn',
      );
      expect(patch.hosts['accounts.google.com'], 'accounts.google.com');
      expect(patch.mitm.enable, isFalse);
      expect(patch.mitm.decryptUntrusted, isFalse);
      expect(patch.mitm.capture, isFalse);
      expect(patch.mitm.skipServerCertVerify, isFalse);
      expect(container.read(appSettingProvider).checkCertificate, isTrue);
      expect(container.read(hardenedSecurityProfilesProvider), contains(501));

      final afterReport = container.read(profileSecurityProvider)[501]!;
      expect(afterReport.isDangerous, isFalse);
      expect(afterReport.score, 88);
      expect(afterReport.level, ProfileRiskLevel.caution);
      expect(afterReport.findings.map((f) => f.code).toList(), [
        SecurityFindingCode.plaintextNodes,
      ]);
      expect(afterReport.scannedRules, 3);
      expect(
        find.text('88/100 · ${l10n.securityLevelCaution}'),
        findsOneWidget,
      );
      expect(find.text(l10n.securityAutoHarden), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ListItem),
          matching: find.text(l10n.securityAutoHardenApplied),
        ),
        findsOneWidget,
      );

      final reloaded = ProviderContainer();
      addTearDown(reloaded.dispose);
      await reloaded
          .read(trustedSecurityProfilesProvider.notifier)
          .ensureHydrated();
      expect(
        reloaded
            .read(trustedSecurityProfilesProvider.notifier)
            .isProfileHardened(501),
        isTrue,
      );

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'EffectiveSecurityOverrideContext refuses to mask privateLanRoutedToProxy '
    'when allowLan is true or private bypass transport is inactive',
    () {
      const yamlInput = '''
rules:
  - IP-CIDR,192.168.1.0/24,Proxy
  - MATCH,Proxy
''';
      final desktopAllowLan = EffectiveSecurityOverrideContext.fromConfig(
        isHardened: true,
        patchConfig: const PatchClashConfig(allowLan: true),
        overrides: const ProfileOverrides(),
        networkProps: const NetworkProps(
          bypassPrivateRoute: true,
          systemProxy: true,
        ),
        isAndroidOverride: false,
      );
      expect(desktopAllowLan.privateLanBypassEffective, isFalse);
      final reportAllowLan = auditEffectiveProfileSecurityTask((
        rawYaml: yamlInput,
        subscriptionUrl: null,
        context: desktopAllowLan,
      ));
      expect(
        reportAllowLan.findings.map((f) => f.code),
        contains(SecurityFindingCode.privateLanRoutedToProxy),
      );

      final androidProxyOnly = EffectiveSecurityOverrideContext.fromConfig(
        isHardened: true,
        patchConfig: const PatchClashConfig(allowLan: false),
        overrides: const ProfileOverrides(),
        networkProps: const NetworkProps(
          bypassPrivateRoute: true,
          systemProxy: true,
        ),
        vpnProps: const VpnProps(enable: false),
        isAndroidOverride: true,
      );
      expect(androidProxyOnly.privateLanBypassEffective, isFalse);
      final reportProxyOnly = auditEffectiveProfileSecurityTask((
        rawYaml: yamlInput,
        subscriptionUrl: null,
        context: androidProxyOnly,
      ));
      expect(
        reportProxyOnly.findings.map((f) => f.code),
        contains(SecurityFindingCode.privateLanRoutedToProxy),
      );
    },
  );
}
