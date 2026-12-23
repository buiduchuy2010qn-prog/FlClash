import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/leak_check_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildAdBlockRules produces unique REJECT DOMAIN-SUFFIX rules', () {
    final rules = buildAdBlockRules();

    expect(rules, isNotEmpty);
    expect(rules.length, greaterThanOrEqualTo(50));
    expect(adBlockDomainSuffixes.toSet().length, adBlockDomainSuffixes.length);

    final ids = <int>{};
    for (final rule in rules) {
      expect(rule.id, isNegative);
      expect(ids.add(rule.id), isTrue);
      expect(rule.ruleAction, RuleAction.DOMAIN_SUFFIX);
      expect(rule.ruleTarget, RuleTarget.REJECT.value);
      expect(rule.content, isNotNull);
      expect(rule.content, isNotEmpty);
      expect(rule.rawValue, 'DOMAIN-SUFFIX,${rule.content},REJECT');
    }
  });

  test('buildQuicBlockRules blocks UDP 443 and 853 with stable IDs', () {
    final rules = buildQuicBlockRules();

    expect(rules, hasLength(2));
    expect(rules[0].id, -200001);
    expect(rules[0].ruleAction, RuleAction.AND);
    expect(rules[0].rawValue, 'AND,((NETWORK,UDP),(DST-PORT,443)),REJECT');
    expect(rules[1].id, -200002);
    expect(rules[1].ruleAction, RuleAction.AND);
    expect(rules[1].rawValue, 'AND,((NETWORK,UDP),(DST-PORT,853)),REJECT');
  });

  test('isBlockedByAdBlock blocks ad hosts and keeps core apps safe', () {
    expect(isBlockedByAdBlock('doubleclick.net'), isTrue);
    expect(isBlockedByAdBlock('ad.doubleclick.net'), isTrue);
    expect(isBlockedByAdBlock('pagead2.googlesyndication.com'), isTrue);
    expect(isBlockedByAdBlock('  ADS.TIKTOK.COM  '), isTrue);
    expect(isBlockedByAdBlock('admicro.vn'), isTrue);

    expect(isBlockedByAdBlock(''), isFalse);
    expect(isBlockedByAdBlock('notdoubleclick.net'), isFalse);
    expect(isBlockedByAdBlock('zalo.me'), isFalse);
    expect(isBlockedByAdBlock('vietcombank.com.vn'), isFalse);
    expect(isBlockedByAdBlock('techcombank.com.vn'), isFalse);
    expect(isBlockedByAdBlock('momo.vn'), isFalse);
    expect(isBlockedByAdBlock('youtube.com'), isFalse);
    expect(isBlockedByAdBlock('google.com'), isFalse);
    expect(isBlockedByAdBlock('tiktok.com'), isFalse);
  });

  test(
    'isEncryptedDnsUrl and isEncryptedDnsConfig require real encrypted upstreams',
    () {
      for (final encrypted in const [
        'https://1.1.1.1/dns-query',
        'tls://1.1.1.1:853',
        'quic://dns.adguard-dns.com',
        'h3://dns.google/dns-query',
        'doh://cloudflare-dns.com/dns-query',
        'dot://dns.quad9.net',
        'doq://dns.adguard.com',
      ]) {
        expect(isEncryptedDnsUrl(encrypted), isTrue, reason: encrypted);
      }
      for (final plain in const [
        '1.1.1.1',
        'udp://1.1.1.1:53',
        'tcp://8.8.8.8:53',
        'http://1.1.1.1/dns-query',
        'system',
        'dhcp://en0',
      ]) {
        expect(isEncryptedDnsUrl(plain), isFalse, reason: plain);
      }

      expect(isEncryptedDnsConfig(baselineDns), isTrue);
      expect(isEncryptedDnsConfig(const Dns(enable: false)), isFalse);
      expect(
        isEncryptedDnsConfig(
          const Dns(
            enable: true,
            enhancedMode: DnsMode.fakeIp,
            nameserver: ['udp://1.1.1.1:53', 'tcp://8.8.8.8:53'],
          ),
        ),
        isFalse,
      );
      expect(
        isEncryptedDnsConfig(
          const Dns(
            enable: true,
            enhancedMode: DnsMode.normal,
            nameserver: ['1.1.1.1'],
            fallback: ['tls://1.0.0.1:853'],
          ),
        ),
        isTrue,
      );
    },
  );

  test(
    'resolveEffectiveDns applies baselineDns fallback and active overrides',
    () {
      final defaultResolved = resolveEffectiveDns(
        overrides: const ProfileOverrides(),
      );
      expect(defaultResolved.enable, isTrue);
      expect(isEncryptedDnsConfig(defaultResolved), isTrue);

      final plainProfileNoOverrides = resolveEffectiveDns(
        overrides: const ProfileOverrides(),
        profileDns: const {
          'enable': true,
          'enhanced-mode': 'fake-ip',
          'nameserver': ['udp://1.1.1.1:53'],
        },
      );
      expect(isEncryptedDnsConfig(plainProfileNoOverrides), isFalse);

      final overriddenToDoh = resolveEffectiveDns(
        overrides: const ProfileOverrides(
          dns: Dns(enable: true, nameserver: ['https://1.1.1.1/dns-query']),
          dnsOverrideKeys: {DnsOverrideKey.enable, DnsOverrideKey.nameserver},
        ),
        profileDns: const {
          'enable': true,
          'nameserver': ['udp://1.1.1.1:53'],
        },
      );
      expect(isEncryptedDnsConfig(overriddenToDoh), isTrue);
    },
  );

  test(
    'isIpv6LeakDetected flags direct IPv6 exposure without IPv6 TUN capture',
    () {
      const v6Isp = LeakProbeRecord(ip: '2001:db8::10');
      const v6Proxy = LeakProbeRecord(ip: '2606:4700::99');
      const v6Empty = LeakProbeRecord();

      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: true,
          ipv6Enabled: true,
          tunnelIpv6: v6Isp,
          directIpv6: v6Isp,
        ),
        isTrue,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: false,
          ipv6Enabled: false,
          tunnelIpv6: v6Empty,
          directIpv6: v6Isp,
        ),
        isTrue,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: true,
          ipv6Enabled: false,
          tunnelIpv6: v6Empty,
          directIpv6: v6Isp,
        ),
        isTrue,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: false,
          ipv6Enabled: false,
          tunnelIpv6: v6Proxy,
          directIpv6: v6Isp,
        ),
        isFalse,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: true,
          ipv6Enabled: false,
          tunnelIpv6: v6Empty,
          directIpv6: v6Isp,
          isAndroid: true,
        ),
        isFalse,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: false,
          ipv6Enabled: false,
          tunnelIpv6: v6Empty,
          directIpv6: v6Isp,
          isAndroid: true,
        ),
        isTrue,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: true,
          ipv6Enabled: false,
          tunnelIpv6: v6Isp,
          directIpv6: v6Isp,
          isAndroid: true,
        ),
        isTrue,
      );
      expect(
        isIpv6LeakDetected(
          isStart: true,
          tunEnabled: false,
          ipv6Enabled: false,
          tunnelIpv6: v6Empty,
          directIpv6: v6Empty,
        ),
        isFalse,
      );
    },
  );
}
