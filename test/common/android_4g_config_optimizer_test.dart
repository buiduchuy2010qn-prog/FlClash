import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android 4G / 0đ YAML config optimizer', () {
    test(
      'androidDoTHosts has 10 resolvers and androidFakeIpBypass has 65+',
      () {
        expect(androidDoTHosts.length, 10);
        expect(androidDoTHosts['1dot1dot1dot1.cloudflare-dns.com'], isNotEmpty);
        expect(androidDoTHosts['dns.google'], isNotEmpty);
        expect(androidDoTHosts['dns.quad9.net'], isNotEmpty);
        expect(androidDoTHosts['dns.adguard-dns.com'], isNotEmpty);
        expect(androidFakeIpBypass.length, greaterThanOrEqualTo(65));
        expect(androidFakeIpBypass, contains('mtalk.google.com'));
        expect(androidFakeIpBypass, contains('connectivitycheck.gstatic.com'));
        expect(androidFakeIpBypass, contains('*.ntp.org'));
      },
    );

    test('sanitizeUntrustedHosts strips banking/gov hijacks and keeps DoH', () {
      final sanitized = sanitizeUntrustedHosts({
        'hosts': {
          'vcbdigibank.vietcombank.com.vn': '10.0.0.1',
          'dichvucong.gov.vn': '10.0.0.2',
          'mbbank.com.vn': '10.0.0.3',
          'dns.google': ['8.8.8.8'],
          'custom.internal': '192.168.1.50',
        },
      });
      final hosts = sanitized['hosts'] as Map;
      expect(hosts.containsKey('vcbdigibank.vietcombank.com.vn'), isFalse);
      expect(hosts.containsKey('dichvucong.gov.vn'), isFalse);
      expect(hosts.containsKey('mbbank.com.vn'), isFalse);
      expect(hosts['dns.google'], ['8.8.8.8']);
      expect(hosts['custom.internal'], '192.168.1.50');
    });

    test('optimizeAndroid4gConfig applies full 4G hygiene on Android', () {
      final raw = <String, dynamic>{
        'hosts': {'mbbank.com.vn': '1.2.3.4'},
        'sniffer': {'enable': false},
        'dns': {
          'enable': true,
          'nameserver': ['https://dns.alidns.com/dns-query'],
        },
        'proxies': [
          {'name': 'Hạn sử dụng: 2026-12-31', 'type': 'trojan'},
          {
            'name': 'SG-HY2',
            'type': 'hysteria2',
            'server': '1.2.3.4',
            'port': 443,
            'up': '100 Mbps',
            'down': '200 Mbps',
          },
          {
            'name': 'VN-WG',
            'type': 'wireguard',
            'server': '5.6.7.8',
            'port': 51820,
            'mtu': 1500,
          },
          {
            'name': 'SG-VLESS',
            'type': 'vless',
            'server': '9.9.9.9',
            'port': 443,
          },
        ],
        'proxy-groups': [
          {
            'name': 'Proxy',
            'type': 'select',
            'proxies': [
              'Hạn sử dụng: 2026-12-31',
              'SG-HY2',
              'VN-WG',
              'SG-VLESS',
            ],
          },
        ],
        'proxy-providers': {
          'sub1': {
            'type': 'http',
            'url': 'https://example.com/sub',
            'health-check': {'enable': true, 'interval': 300},
          },
        },
      };

      final result = optimizeAndroid4gConfig(
        raw,
        isAndroid: true,
        optimize4gActive: true,
        forceSnifferEnable: true,
      );

      expect(result['unified-delay'], isTrue);
      expect(result['tcp-concurrent'], isFalse);
      expect(result['ipv6'], isFalse);
      expect((result['profile'] as Map)['store-fake-ip'], isTrue);

      final hosts = result['hosts'] as Map;
      expect(hosts.containsKey('mbbank.com.vn'), isFalse);
      expect(hosts.containsKey('dns.google'), isTrue);
      expect(hosts.containsKey('1dot1dot1dot1.cloudflare-dns.com'), isTrue);

      final sniffer = result['sniffer'] as Map;
      expect(sniffer['enable'], isTrue);
      final sniff = sniffer['sniff'] as Map;
      expect((sniff['HTTP'] as Map)['override-destination'], isFalse);
      expect((sniff['TLS'] as Map)['ports'], contains('5228'));
      expect((sniff['QUIC'] as Map)['ports'], contains('443'));

      final dns = result['dns'] as Map;
      expect(dns['default-nameserver'], contains('system'));
      expect(dns['fake-ip-filter'], contains('mtalk.google.com'));

      final proxies = (result['proxies'] as List).cast<Map>();
      final hy2 = proxies.firstWhere((p) => p['name'] == 'SG-HY2');
      expect(hy2.containsKey('up'), isFalse);
      expect(hy2.containsKey('down'), isFalse);
      expect(hy2['udp'], isTrue);

      final wg = proxies.firstWhere((p) => p['name'] == 'VN-WG');
      expect(wg['mtu'], 1280);

      final group = (result['proxy-groups'] as List).first as Map;
      final ordered = (group['proxies'] as List).cast<String>();
      expect(ordered.last, 'Hạn sử dụng: 2026-12-31');
      expect(ordered.first, 'SG-HY2');

      final provider = (result['proxy-providers'] as Map)['sub1'] as Map;
      expect((provider['health-check'] as Map)['enable'], isFalse);
    });

    test('isDummyInfoProxyName flags info banners but keeps normal nodes', () {
      expect(isDummyInfoProxyName('Hạn sử dụng: 30 ngày'), isTrue);
      expect(isDummyInfoProxyName('Remaining Traffic: 120 GB'), isTrue);
      expect(isDummyInfoProxyName('剩余流量：50G'), isTrue);
      expect(isDummyInfoProxyName('SG-TikTok-01'), isFalse);
      expect(isDummyInfoProxyName('VN-Vina-0d'), isFalse);
    });

    test(
      'sets client-fingerprint for implicit TLS trojan/REALITY and User-Agent for plain WS 80',
      () {
        final raw = <String, dynamic>{
          'proxies': [
            {
              'name': 'Viettel-Trojan',
              'type': 'trojan',
              'server': 'free.example.com',
              'port': 443,
              'password': 'pw',
            },
            {
              'name': 'Vina-WS-80',
              'type': 'vmess',
              'server': 'node.example.com',
              'port': 80,
              'tls': false,
              'network': 'ws',
              'ws-opts': {
                'path': '/ws',
                'headers': {'Host': 'zero.example.com'},
              },
            },
          ],
        };
        final result = optimizeAndroid4gConfig(
          raw,
          isAndroid: true,
          optimize4gActive: true,
        );
        final proxies = (result['proxies'] as List).cast<Map>();
        final trojan = proxies.firstWhere((p) => p['name'] == 'Viettel-Trojan');
        expect(trojan['client-fingerprint'], 'chrome120');

        final vina = proxies.firstWhere((p) => p['name'] == 'Vina-WS-80');
        final wsHeaders = ((vina['ws-opts'] as Map)['headers'] as Map);
        expect(wsHeaders['Host'], 'zero.example.com');
        expect(wsHeaders['User-Agent'], isA<String>());
        expect((wsHeaders['User-Agent'] as String).isNotEmpty, isTrue);
      },
    );

    test(
      'optimize4gActive forces unified-delay true while inactive preserves false',
      () {
        final forced = optimizeAndroid4gConfig(
          {'unified-delay': false, 'tcp-concurrent': true},
          isAndroid: true,
          optimize4gActive: true,
        );
        expect(forced['unified-delay'], isTrue);
        expect(forced['tcp-concurrent'], isFalse);

        final preserved = optimizeAndroid4gConfig(
          {'unified-delay': false, 'tcp-concurrent': true},
          isAndroid: true,
          optimize4gActive: false,
        );
        expect(preserved['unified-delay'], isFalse);
        expect(preserved['tcp-concurrent'], isTrue);
      },
    );

    test('Hysteria2 optimization preserves realistic asymmetric 4G Brutal caps '
        'while stripping low symmetric or single-sided templates', () {
      final raw = <String, dynamic>{
        'proxies': [
          {
            'name': 'HY2-4G-Realistic',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': '50 Mbps',
            'down': '500 Mbps',
          },
          {
            'name': 'HY2-Template-100',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': '100 Mbps',
            'down': '100 Mbps',
          },
          {
            'name': 'HY2-Single-Low-Up',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': '50 Mbps',
          },
        ],
      };
      final result = optimizeAndroid4gConfig(
        raw,
        isAndroid: true,
        optimize4gActive: true,
      );
      final proxies = (result['proxies'] as List).cast<Map>();

      final realistic = proxies.firstWhere(
        (p) => p['name'] == 'HY2-4G-Realistic',
      );
      expect(realistic['up'], '50 Mbps');
      expect(realistic['down'], '500 Mbps');

      final template = proxies.firstWhere(
        (p) => p['name'] == 'HY2-Template-100',
      );
      expect(template.containsKey('up'), isFalse);
      expect(template.containsKey('down'), isFalse);

      final singleLow = proxies.firstWhere(
        (p) => p['name'] == 'HY2-Single-Low-Up',
      );
      expect(singleLow.containsKey('up'), isFalse);
      expect(singleLow.containsKey('down'), isFalse);
    });

    test('Hysteria2 bare numeric up/down rates are treated as Mbps', () {
      final raw = <String, dynamic>{
        'proxies': [
          {
            'name': 'HY2-Bare-High',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': 50,
            'down': 500,
          },
          {
            'name': 'HY2-Bare-String-High',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': '100',
            'down': '500',
          },
          {
            'name': 'HY2-Bare-Low-Template',
            'type': 'hysteria2',
            'server': 'hy2.example.com',
            'port': 443,
            'password': 'pw',
            'up': 100,
            'down': 100,
          },
        ],
      };
      final result = optimizeAndroid4gConfig(
        raw,
        isAndroid: true,
        optimize4gActive: true,
      );
      final proxies = (result['proxies'] as List).cast<Map>();

      final bareHigh = proxies.firstWhere((p) => p['name'] == 'HY2-Bare-High');
      expect(bareHigh['up'], 50);
      expect(bareHigh['down'], 500);

      final bareStrHigh = proxies.firstWhere(
        (p) => p['name'] == 'HY2-Bare-String-High',
      );
      expect(bareStrHigh['up'], '100');
      expect(bareStrHigh['down'], '500');

      final bareLow = proxies.firstWhere(
        (p) => p['name'] == 'HY2-Bare-Low-Template',
      );
      expect(bareLow.containsKey('up'), isFalse);
      expect(bareLow.containsKey('down'), isFalse);
    });

    test('reorders .invalid and .local dummy nodes behind real proxies', () {
      final raw = <String, dynamic>{
        'proxies': [
          {
            'name': 'Notice-A',
            'type': 'vless',
            'server': 'notice.invalid',
            'port': 443,
          },
          {
            'name': 'Notice-B',
            'type': 'vless',
            'server': 'status.local',
            'port': 443,
          },
          {'name': 'VN-1', 'type': 'vless', 'server': '1.2.3.4', 'port': 443},
        ],
        'proxy-groups': [
          {
            'name': 'Select',
            'type': 'select',
            'proxies': ['Notice-A', 'DIRECT', 'Notice-B', 'VN-1'],
          },
        ],
      };
      final result = optimizeAndroid4gConfig(raw, isAndroid: true);
      final group = (result['proxy-groups'] as List).single as Map;
      expect(group['proxies'], ['VN-1', 'Notice-A', 'Notice-B', 'DIRECT']);
    });
  });
}
