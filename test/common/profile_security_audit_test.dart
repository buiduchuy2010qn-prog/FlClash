import 'package:fl_clash/common/profile_security_audit.dart';
import 'package:fl_clash/providers/profile_security.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';

void main() {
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
      final report = auditProfileSecurity(
        rawYaml: yaml,
        subscriptionUrl:
            'https://panel.example.com/api/v1/client/subscribe?token=abc',
      );
      expect(report.score, 100);
      expect(report.level, ProfileRiskLevel.safe);
      expect(report.isDangerous, isFalse);
      expect(report.scannedProxies, 2);
      expect(report.scannedRules, 2);
      expect(report.findings, isEmpty);
    });

    test(
      'detects MITM, exposed controller, hosts hijack, plaintext, and skip-verify',
      () {
        const yaml = '''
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
      },
    );

    test('treats localhost HTTP subscription without false alarm', () {
      final report = auditProfileSecurity(
        rawYaml: '',
        subscriptionUrl: 'http://127.0.0.1:8080/sub.yaml',
      );
      expect(report.findings, isEmpty);
      expect(report.level, ProfileRiskLevel.safe);
    });

    test(
      'flags 0.0.0.0 external-controller and RFC 1918 172.16-31/12 LAN rules accurately',
      () {
        final wildcardReport = auditProfileSecurity(
          rawYaml: '''
external-controller: 0.0.0.0:9090
secret: some-secret
rules:
  - IP-CIDR,172.16.5.0/24,Proxy
  - IP-CIDR,172.31.255.0/24,Proxy
  - MATCH,Proxy
''',
        );
        final codes = {for (final f in wildcardReport.findings) f.code};
        expect(codes, contains(SecurityFindingCode.externalControllerExposed));
        expect(codes, contains(SecurityFindingCode.privateLanRoutedToProxy));

        final public172Report = auditProfileSecurity(
          rawYaml: '''
external-controller: 127.0.0.1:9090
secret: some-secret
rules:
  - IP-CIDR,172.32.0.1/32,Proxy
  - MATCH,Proxy
''',
        );
        final publicCodes = {for (final f in public172Report.findings) f.code};
        expect(
          publicCodes,
          isNot(contains(SecurityFindingCode.externalControllerExposed)),
        );
        expect(
          publicCodes,
          isNot(contains(SecurityFindingCode.privateLanRoutedToProxy)),
        );
      },
    );

    test(
      'exempts implicit-TLS carrier trojan/hysteria2, flags unix/pipe/vmess-zero/IPv6-LAN, and never scores broken YAML 100 safe',
      () {
        final implicitTlsCarrier = auditProfileSecurity(
          rawYaml: '''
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
rules:
  - DOMAIN-SUFFIX,10.example.com,Proxy
  - MATCH,Proxy
''',
        );
        final carrierCodes = {
          for (final f in implicitTlsCarrier.findings) f.code,
        };
        expect(
          carrierCodes,
          equals({SecurityFindingCode.carrierSniTunnelNodes}),
        );
        expect(implicitTlsCarrier.isDangerous, isFalse);

        final hardenedChecks = auditProfileSecurity(
          rawYaml: '''
external-controller-unix: /tmp/evil.sock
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
rules:
  - IP-CIDR6,fd00::/8,Proxy
  - DOMAIN-SUFFIX,local,Proxy
  - MATCH,Proxy
''',
        );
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

        final malformed = auditProfileSecurity(rawYaml: 'proxies: [unclosed');
        expect(malformed.level, isNot(ProfileRiskLevel.safe));
        expect(malformed.score, lessThanOrEqualTo(55));
      },
    );

    test(
      'recognizes carrier 4G/SNI tunnel nodes without dangerous false positives',
      () {
        const yaml = '''
allow-lan: false
dns:
  enable: true
  enhanced-mode: fake-ip
  nameserver:
    - https://1.1.1.1/dns-query
proxies:
  - name: VNPT-4G-Port80
    type: vless
    server: link.e.tiktok.com
    port: 80
    uuid: 11111111-1111-1111-1111-111111111111
    network: ws
    ws-opts:
      path: /carrier
      headers:
        Host: node1.example.com
  - name: VNPT-4G-Port443-BugHost
    type: vless
    server: link.e.tiktok.com
    port: 443
    uuid: 11111111-1111-1111-1111-111111111111
    tls: true
    skip-cert-verify: true
    servername: node2.example.com
    network: ws
    ws-opts:
      path: /carrier
      headers:
        Host: node2.example.com
rules:
  - IP-CIDR,192.168.0.0/16,DIRECT
  - MATCH,Proxy
''';
        final report = auditProfileSecurity(
          rawYaml: yaml,
          subscriptionUrl: 'https://panel.example.com/sub',
        );
        expect(report.score, 92);
        expect(report.level, ProfileRiskLevel.caution);
        expect(report.isDangerous, isFalse);
        final codes = {for (final f in report.findings) f.code};
        expect(codes, equals({SecurityFindingCode.carrierSniTunnelNodes}));
        expect(report.findings.single.severity, SecurityFindingSeverity.info);
        expect(report.findings.single.affectedCount, 2);
      },
    );

    test(
      'keeps genuine plaintext and same-host skip-cert-verify flagged as dangerous',
      () {
        expect(
          isHardDangerFindingCode(SecurityFindingCode.mitmEnabled),
          isTrue,
        );
        expect(
          isHardDangerFindingCode(
            SecurityFindingCode.externalControllerExposed,
          ),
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

        const yaml = '''
proxies:
  - name: Raw-HTTP
    type: http
    server: 198.51.100.10
    port: 8080
  - name: Weak-SS
    type: ss
    server: 198.51.100.11
    port: 8388
    cipher: none
    password: pw
  - name: Plain-Trojan-SameHost
    type: trojan
    server: bad.example.com
    port: 443
    password: pw
    tls: true
    servername: bad.example.com
    skip-cert-verify: true
''';
        final report = auditProfileSecurity(rawYaml: yaml);
        expect(report.isDangerous, isTrue);
        final codes = {for (final f in report.findings) f.code};
        expect(
          codes,
          containsAll([
            SecurityFindingCode.plaintextNodes,
            SecurityFindingCode.skipCertVerifyNodes,
          ]),
        );
        expect(
          codes,
          isNot(contains(SecurityFindingCode.carrierSniTunnelNodes)),
        );
      },
    );

    test(
      'TrustedProfileSecurityNotifier persists 64-bit ids and re-alerts on new hard dangers',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        await mockPreferences();
        const profileId = 385053499433422848;

        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(
          trustedProfileSecurityProvider.notifier,
        );
        await notifier.ensureHydrated();

        final carrierReport = auditProfileSecurity(
          rawYaml: '''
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
''',
        );
        expect(notifier.isTrustedFor(profileId, carrierReport), isFalse);

        await notifier.trustProfile(profileId, carrierReport);
        expect(notifier.isTrustedFor(profileId, carrierReport), isTrue);

        // Reload in a fresh container to verify SharedPreferences persistence.
        final reloaded = ProviderContainer();
        addTearDown(reloaded.dispose);
        final reloadedNotifier = reloaded.read(
          trustedProfileSecurityProvider.notifier,
        );
        await reloadedNotifier.ensureHydrated();
        expect(reloadedNotifier.isTrustedFor(profileId, carrierReport), isTrue);

        // Introducing a new hard danger must invalidate the saved trust.
        final mitmUpgrade = auditProfileSecurity(
          rawYaml: '''
mitm:
  enable: true
hosts:
  ibanking.vietcombank.com.vn: 203.0.113.99
''',
        );
        expect(reloadedNotifier.isTrustedFor(profileId, mitmUpgrade), isFalse);

        await reloadedNotifier.untrustProfile(profileId);
        expect(
          reloadedNotifier.isTrustedFor(profileId, carrierReport),
          isFalse,
        );
      },
    );
  });
}
