import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Wave 2 Anti-DPI extensions', () {
    test('Decoy and Fragment coexist for non-TCP fallback', () {
      final raw = {
        'proxies': [
          {
            'name': 'vless-tls',
            'type': 'vless',
            'server': 'edge.example.com',
            'port': 443,
            'tls': true,
            'servername': 'cdn.example.net',
          },
        ],
      };
      final res = applyTlsEvasionToRawConfig(
        raw,
        const TlsEvasionSettings(
          autoDecoySni: true,
          tlsFragment: true,
          decoyDropMode: 'ipopt',
          fragmentLength: '30-60',
          fragmentInterval: '0',
        ),
      );
      expect(res.applied, isTrue);
      final proxy = (res.config['proxies'] as List).first as Map;
      expect(proxy['decoy-opts'], {
        'sni': 'edge.example.com',
        'method': 'hello',
        'drop': 'ipopt',
      });
      expect(proxy['tls-fragment'], {
        'enable': true,
        'length': '30-60',
        'interval': '0',
      });
    });

    test(
      'rawTcpSplit emits mode tcp on plain HTTP/WS port 80 and snell nodes',
      () {
        final raw = {
          'proxies': [
            {
              'name': 'vless-http80',
              'type': 'vless',
              'server': '10.0.0.1',
              'port': 80,
              'tls': false,
              'network': 'ws',
            },
            {
              'name': 'snell-obfs',
              'type': 'snell',
              'server': '10.0.0.2',
              'port': 80,
            },
          ],
        };
        final res = applyTlsEvasionToRawConfig(
          raw,
          const TlsEvasionSettings(
            rawTcpSplit: true,
            fragmentLength: '10-20',
            fragmentInterval: '10-20',
          ),
        );
        expect(res.applied, isTrue);
        expect(res.fragmentCount, 2);
        final proxies = (res.config['proxies'] as List).cast<Map>();
        expect(proxies[0]['tls-fragment']['mode'], 'tcp');
        expect(proxies[1]['tls-fragment']['mode'], 'tcp');
      },
    );

    test('supports ss v2ray-plugin TLS, naive, and hex decoy payload', () {
      final raw = {
        'proxies': [
          {
            'name': 'ss-v2ray',
            'type': 'ss',
            'server': 'ss.example.com',
            'port': 443,
            'plugin': 'v2ray-plugin',
            'plugin-opts': {
              'mode': 'websocket',
              'tls': true,
              'host': 'cdn.net',
            },
          },
          {
            'name': 'naive-1',
            'type': 'naive',
            'server': 'naive.example.com',
            'port': 443,
            'sni': 'cdn.net',
          },
        ],
      };
      final res = applyTlsEvasionToRawConfig(
        raw,
        const TlsEvasionSettings(
          decoyMethod: 'hex',
          decoyHex: '0x1603010008010000040303aabb',
        ),
      );
      expect(res.applied, isTrue);
      expect(res.decoyCount, 2);
      final proxies = (res.config['proxies'] as List).cast<Map>();
      expect(proxies[0]['decoy-opts']['method'], 'hex');
      expect(proxies[0]['decoy-opts']['hex'], '1603010008010000040303aabb');
      expect(proxies[1]['decoy-opts']['method'], 'hex');
    });
  });
}
