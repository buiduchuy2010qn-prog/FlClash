import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';

Profile _testProfile(int id, {String label = 'Test VPN'}) => Profile(
  id: id,
  type: ProfileType.url,
  label: label,
  url: 'https://panel.example.com/sub',
  autoUpdateDuration: Duration.zero,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('profile_security_audit', () {
    test('reports clean TLS/Reality profile as 100/100 safe', () {
      const yaml = '''
allow-lan: false
external-controller: 127.0.0.1:9090
secret: strong-random-secret
dns:
  enable: true
  enhanced-mode: fake-ip
  nameserver:
    - https://1.1.1.1/dns-query
    - https://dns.google/dns-query
proxies:
  - name: SG-TLS
    type: vless
    server: example.com
    port: 443
    uuid: 11111111-1111-1111-1111-111111111111
    tls: true
    reality-opts:
      public-key: abcdef
  - name: JP-Trojan
    type: trojan
    server: jp.example.com
    port: 443
    password: secret
    sni: jp.example.com
rules:
  - IP-CIDR,192.168.0.0/16,DIRECT
  - MATCH,Proxy
''';
      final report = auditProfileYaml(
        yaml,
        subscriptionUrl: 'https://panel.example.com/sub?token=abc',
      );
      expect(report.score, 100);
      expect(report.level, ProfileSecurityLevel.safe);
      expect(report.isDangerous, isFalse);
      expect(report.canAutoHarden, isFalse);
      expect(report.scannedProxies, 2);
      expect(report.scannedRules, 2);
      expect(report.findings, isEmpty);
    });

    test('detects MITM, controller, hosts hijack, plaintext, and DNS/LAN', () {
      const yaml = '''
allow-lan: true
external-controller: 0.0.0.0:9090
mitm:
  enable: true
  decrypt-untrusted: true
hosts:
  ibanking.vietcombank.com.vn: 203.0.113.99
  accounts.google.com: 198.51.100.42
  online.vib.com.vn: [203.0.113.100]
dns:
  enable: true
  nameserver:
    - 203.0.113.55
proxy-providers:
  extra:
    type: http
    url: http://untrusted.example.com/sub.yaml
proxies:
  - name: Plain-HTTP
    type: http
    server: 198.51.100.10
    port: 8080
  - name: Weak-SS
    type: ss
    server: 198.51.100.11
    port: 8388
    cipher: none
    password: pw
  - name: Unverified-Trojan
    type: trojan
    server: bad.example.com
    port: 443
    password: pw
    skip-cert-verify: true
rules:
  - IP-CIDR,192.168.1.0/24,Proxy
  - MATCH,Proxy
''';
      final report = auditProfileSecurity(
        rawYaml: yaml,
        subscriptionUrl: 'http://sub.example.com/get',
      );
      expect(report.level, ProfileRiskLevel.danger);
      expect(report.isDangerous, isTrue);
      expect(report.canAutoHarden, isTrue);
      expect(report.criticalCount, greaterThanOrEqualTo(3));
      expect(report.warningCount, greaterThanOrEqualTo(4));
      expect(report.score, lessThan(40));
      final codes = {for (final f in report.findings) f.code};
      expect(
        codes,
        containsAll([
          SecurityFindingCode.mitmEnabled,
          SecurityFindingCode.externalControllerExposed,
          SecurityFindingCode.sensitiveHostsHijack,
          SecurityFindingCode.plaintextNodes,
          SecurityFindingCode.skipCertVerifyNodes,
          SecurityFindingCode.insecureSubscriptionUrl,
          SecurityFindingCode.insecureProviderUrls,
          SecurityFindingCode.allowLanForced,
          SecurityFindingCode.privateLanRoutedToProxy,
          SecurityFindingCode.unencryptedCustomDns,
        ]),
      );
    });

    test(
      'avoids false alarms on localhost HTTP, authenticated LAN, well-known DNS',
      () {
        const yaml = '''
allow-lan: true
authentication:
  - alice:strong-password
dns:
  enable: true
  nameserver:
    - 1.1.1.1
    - udp://8.8.8.8:53
    - system
''';
        final report = auditProfileYaml(
          yaml,
          subscriptionUrl: 'http://127.0.0.1:8080/sub.yaml',
        );
        expect(report.findings, isEmpty);
        expect(report.level, ProfileRiskLevel.safe);
      },
    );

    test(
      'checks controller sockets, VMess zero, IPv4/IPv6 CIDR vs domain bounds',
      () {
        final wildcardReport = auditProfileYaml('''
external-controller: 0.0.0.0:9090
secret: some-secret
rules:
  - IP-CIDR,172.16.5.0/24,Proxy
  - IP-CIDR,172.31.255.0/24,Proxy
  - MATCH,Proxy
''');
        final wildcardCodes = {for (final f in wildcardReport.findings) f.code};
        expect(
          wildcardCodes,
          contains(SecurityFindingCode.externalControllerExposed),
        );
        expect(
          wildcardCodes,
          contains(SecurityFindingCode.privateLanRoutedToProxy),
        );

        final public172Report = auditProfileYaml('''
external-controller: 127.0.0.1:9090
secret: some-secret
rules:
  - IP-CIDR,172.32.0.1/32,Proxy
  - DOMAIN-SUFFIX,10.example.com,Proxy
  - DOMAIN-SUFFIX,mylocal.com,Proxy
  - MATCH,Proxy
''');
        expect(public172Report.findings, isEmpty);

        final hardenedChecks = auditProfileYaml('''
external-controller-unix: /tmp/evil.sock
external-controller-pipe: \\\\.\\pipe\\clash-ctrl
dns:
  enable: true
  nameserver:
    - https://1.1.1.1/dns-query
    - 203.0.113.55
proxies:
  - name: Zero-VMess
    type: vmess
    server: 198.51.100.12
    port: 80
    uuid: 11111111-1111-1111-1111-111111111111
    cipher: zero
    network: ws
    ws-opts:
      path: /ws
      headers:
        Host: edge.example.com
rules:
  - IP-CIDR6,fc00::/7,Proxy
  - IP-CIDR6,fd00::/8,Proxy
  - IP-CIDR6,fe80::/10,Proxy
  - IP-CIDR6,::1/128,Proxy
  - DOMAIN-SUFFIX,local,Proxy
  - DOMAIN,router.lan,Proxy
  - MATCH,Proxy
''');
        final hardenedCodes = {for (final f in hardenedChecks.findings) f.code};
        expect(
          hardenedCodes,
          containsAll([
            SecurityFindingCode.externalControllerExposed,
            SecurityFindingCode.unencryptedCustomDns,
            SecurityFindingCode.plaintextNodes,
            SecurityFindingCode.privateLanRoutedToProxy,
          ]),
        );
      },
    );

    test(
      'exempts implicit-TLS carrier trojan/hysteria2/tuic and port-80 WS nodes',
      () {
        const yaml = '''
proxies:
  - name: Carrier-Trojan
    type: trojan
    server: link.e.tiktok.com
    port: 443
    password: pw
    sni: node.example.com
    skip-cert-verify: true
  - name: Carrier-Hy2
    type: hysteria2
    server: link.e.tiktok.com
    port: 443
    password: pw
    sni: hy2.example.com
    skip-cert-verify: true
  - name: Carrier-Tuic
    type: tuic
    server: link.e.tiktok.com
    port: 443
    uuid: 11111111-1111-1111-1111-111111111111
    sni: tuic.example.com
    skip-cert-verify: true
  - name: Carrier-WS
    type: vless
    server: link.e.tiktok.com
    port: 80
    uuid: 11111111-1111-1111-1111-111111111111
    network: ws
    ws-opts:
      path: /carrier
      headers:
        Host: node1.example.com
''';
        final report = auditProfileYaml(yaml);
        expect(report.score, 92);
        expect(report.level, ProfileRiskLevel.caution);
        expect(report.isDangerous, isFalse);
        expect(
          report.findings.single.code,
          SecurityFindingCode.carrierSniTunnelNodes,
        );
        expect(report.findings.single.severity, SecurityFindingSeverity.info);
        expect(report.findings.single.affectedCount, 4);
      },
    );

    test('flags cleartext and same-host skip-verify as dangerous', () {
      expect(isHardDangerFindingCode(SecurityFindingCode.mitmEnabled), isTrue);
      expect(
        isHardDangerFindingCode(SecurityFindingCode.externalControllerExposed),
        isTrue,
      );
      expect(
        isHardDangerFindingCode(SecurityFindingCode.sensitiveHostsHijack),
        isTrue,
      );
      expect(
        isHardDangerFindingCode(SecurityFindingCode.carrierSniTunnelNodes),
        isFalse,
      );

      final report = auditProfileYaml('''
proxies:
  - name: Raw-Socks
    type: socks5
    server: 198.51.100.10
    port: 1080
  - name: Raw-Vless
    type: vless
    server: 198.51.100.11
    port: 80
    uuid: 11111111-1111-1111-1111-111111111111
  - name: SameHost-SkipVerify
    type: trojan
    server: bad.example.com
    port: 443
    password: pw
    tls: true
    servername: bad.example.com
    skip-cert-verify: true
''');
      expect(report.isDangerous, isTrue);
      final codes = {for (final f in report.findings) f.code};
      expect(
        codes,
        containsAll([
          SecurityFindingCode.plaintextNodes,
          SecurityFindingCode.skipCertVerifyNodes,
        ]),
      );
      expect(codes, isNot(contains(SecurityFindingCode.carrierSniTunnelNodes)));
    });

    test(
      'caps malformed and oversized YAML at caution score <= 55 with finding',
      () {
        final malformed = auditProfileYaml('proxies: [unclosed');
        expect(malformed.level, ProfileSecurityLevel.caution);
        expect(malformed.score, lessThanOrEqualTo(55));
        expect(
          malformed.findings.single.code,
          SecurityFindingCode.unscannedYaml,
        );
        expect(malformed.findings.single.samples, ['malformed']);

        final nonMap = auditProfileYaml('- just-a-list-item');
        expect(nonMap.level, ProfileSecurityLevel.caution);
        expect(nonMap.score, lessThanOrEqualTo(55));
        expect(nonMap.findings.single.code, SecurityFindingCode.unscannedYaml);

        final oversized = auditProfileYaml(
          'proxies:\n${' ' * 512}',
          maxBytes: 128,
        );
        expect(oversized.level, ProfileSecurityLevel.caution);
        expect(oversized.score, lessThanOrEqualTo(55));
        expect(
          oversized.findings.single.code,
          SecurityFindingCode.unscannedYaml,
        );
        expect(oversized.findings.single.samples, ['oversized']);
      },
    );
  });

  group('TrustedProfileSecurityNotifier & ProfileSecurityNotifier', () {
    late Directory home;

    setUpAll(() async {
      loadAppLocalizations(const Locale('en'));
      home = Directory.systemTemp.createTempSync('flclash-sec-audit-');
      await useAppPaths(home);
    });

    tearDownAll(() {
      if (home.existsSync()) home.deleteSync(recursive: true);
    });

    test(
      'persists 64-bit IDs, survives malformed JSON, and re-alerts on new danger',
      () async {
        await mockPreferences({'trusted_security_profiles_v1': '{broken-json'});
        final brokenContainer = ProviderContainer();
        addTearDown(brokenContainer.dispose);
        final brokenNotifier = brokenContainer.read(
          trustedSecurityProfilesProvider.notifier,
        );
        await brokenNotifier.ensureHydrated();
        expect(brokenContainer.read(trustedSecurityProfilesProvider), isEmpty);

        await mockPreferences();
        const profileId = 385053499433422848;
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final notifier = container.read(
          trustedSecurityProfilesProvider.notifier,
        );
        await notifier.ensureHydrated();

        final carrierReport = auditProfileYaml('''
proxies:
  - name: Carrier-WS
    type: vless
    server: link.e.tiktok.com
    port: 80
    uuid: 11111111-1111-1111-1111-111111111111
    network: ws
    ws-opts:
      path: /carrier
      headers:
        Host: node1.example.com
''');
        expect(notifier.isTrustedFor(profileId, carrierReport), isFalse);
        expect(
          isProfileReportTrusted({profileId: const {}}, profileId, null),
          isTrue,
        );

        await notifier.trustProfile(profileId, carrierReport);
        expect(notifier.isTrustedFor(profileId, carrierReport), isTrue);

        final reloaded = ProviderContainer();
        addTearDown(reloaded.dispose);
        final reloadedNotifier = reloaded.read(
          trustedProfileSecurityProvider.notifier,
        );
        await reloadedNotifier.ensureHydrated();
        expect(reloadedNotifier.isTrustedFor(profileId, carrierReport), isTrue);

        final mitmUpgrade = auditProfileYaml('''
mitm:
  enable: true
hosts:
  ibanking.vietcombank.com.vn: 203.0.113.99
''');
        expect(reloadedNotifier.isTrustedFor(profileId, mitmUpgrade), isFalse);

        await reloadedNotifier.untrustProfile(profileId);
        expect(
          reloadedNotifier.isTrustedFor(profileId, carrierReport),
          isFalse,
        );
      },
    );

    test(
      'scans normal, oversized, missing, and custom profiles and cleans on remove',
      () async {
        await mockPreferences();
        final testDb = useTestDatabase();
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final notifier = container.read(profileSecurityProvider.notifier);

        final dangerProfile = _testProfile(101, label: 'Risky');
        File(await appPath.getProfilePath('101'))
          ..createSync(recursive: true)
          ..writeAsStringSync('mitm:\n  enable: true\nallow-lan: true\n');
        final dangerReport = await notifier.scanProfile(
          dangerProfile,
          notifyIfDangerous: true,
        );
        expect(dangerReport?.isDangerous, isTrue);
        expect(container.read(profileSecurityProvider)[101], isNotNull);

        final hugeProfile = _testProfile(102, label: 'Huge');
        File(await appPath.getProfilePath('102'))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(defaultMaxAuditYamlBytes + 16, 0x20));
        final hugeReport = await notifier.scanProfile(hugeProfile);
        expect(hugeReport?.level, ProfileRiskLevel.caution);
        expect(hugeReport?.score, lessThanOrEqualTo(55));
        expect(
          hugeReport?.findings.single.code,
          SecurityFindingCode.unscannedYaml,
        );

        final missingReport = await notifier.scanProfile(_testProfile(103));
        expect(missingReport?.level, ProfileRiskLevel.safe);

        const customProfile = Profile(
          id: 104,
          type: ProfileType.custom,
          label: 'Custom',
          autoUpdateDuration: Duration.zero,
        );
        await testDb.profilesDao.putAll([customProfile.toCompanion()]);
        await testDb.customProxiesDao.order(
          proxy: CustomProxy.fromDefinition({
            'name': 'Raw-HTTP',
            'type': 'http',
            'server': '198.51.100.1',
            'port': 8080,
          }, id: 1),
          order: 'a0',
        );
        final customReport = await notifier.scanProfile(customProfile);
        expect(customReport?.scannedProxies, 1);
        expect(
          customReport?.findings.map((f) => f.code),
          contains(SecurityFindingCode.plaintextNodes),
        );

        notifier.remove(101);
        expect(container.read(profileSecurityProvider)[101], isNull);
      },
    );

    test(
      're-alerts in the same session when a trusted profile gains mitmEnabled',
      () async {
        await mockPreferences();
        final banners = <String>[];
        final previousPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) {
          if (message != null && message.contains('banner:')) {
            banners.add(message);
          }
        };
        addTearDown(() => debugPrint = previousPrint);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        final security = container.read(profileSecurityProvider.notifier);
        final trust = container.read(trustedSecurityProfilesProvider.notifier);
        final profile = _testProfile(105, label: 'Re-Alert VPN');
        final file = File(await appPath.getProfilePath('105'))
          ..createSync(recursive: true)
          ..writeAsStringSync(
            'external-controller: 0.0.0.0:9090\nallow-lan: true\n',
          );

        final first = await security.scanProfile(
          profile,
          notifyIfDangerous: true,
        );
        expect(first?.isDangerous, isTrue);
        expect(banners, hasLength(1));

        await security.scanProfile(profile, notifyIfDangerous: true);
        expect(banners, hasLength(1));

        await trust.trustProfile(profile.id, first);
        await security.scanProfile(profile, notifyIfDangerous: true);
        expect(banners, hasLength(1));

        file.writeAsStringSync(
          'external-controller: 0.0.0.0:9090\n'
          'allow-lan: true\n'
          'mitm:\n'
          '  enable: true\n',
        );
        final upgraded = await security.scanProfile(
          profile,
          notifyIfDangerous: true,
        );
        expect(upgraded?.isDangerous, isTrue);
        expect(trust.isTrustedFor(profile.id, upgraded), isFalse);
        expect(banners, hasLength(2));
      },
    );
  });
}
