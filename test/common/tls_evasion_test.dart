import 'package:fl_clash/common/tls_evasion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('sanitizeDecoyTtl', () {
    test('clamps to 0..255', () {
      expect(sanitizeDecoyTtl(-5), 0);
      expect(sanitizeDecoyTtl(0), 0);
      expect(sanitizeDecoyTtl(7), 7);
      expect(sanitizeDecoyTtl(255), 255);
      expect(sanitizeDecoyTtl(999), 255);
    });
  });

  group('sanitizeDecoyMethod', () {
    test('normalizes aliases and falls back to hello', () {
      expect(sanitizeDecoyMethod('hello'), 'hello');
      expect(sanitizeDecoyMethod(' DECOY222 '), 'hello');
      expect(sanitizeDecoyMethod('clienthello'), 'hello');
      expect(sanitizeDecoyMethod('swap'), 'swap');
      expect(sanitizeDecoyMethod('fullhello'), 'swap');
      expect(sanitizeDecoyMethod('GET'), 'get');
      expect(sanitizeDecoyMethod('Post'), 'post');
      expect(sanitizeDecoyMethod('invalid'), defaultDecoyMethod);
      expect(sanitizeDecoyMethod(''), defaultDecoyMethod);
    });
  });

  group('applyTlsEvasionToRawConfig', () {
    test('emits configured decoyMethod (swap/get/post)', () {
      final raw = {
        'proxies': [
          {
            'name': 'vt',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'servername': 'node.secret.net',
          },
        ],
      };
      for (final method in ['swap', 'get', 'post']) {
        final res = applyTlsEvasionToRawConfig(
          raw,
          TlsEvasionSettings(autoDecoySni: true, decoyMethod: method),
        );
        final proxy = (res.config['proxies'] as List)[0] as Map;
        expect(proxy['decoy-opts'], {
          'sni': 'free.example.com',
          'method': method,
        });
      }
    });
    test('attaches decoy-opts automatically when server differs from SNI', () {
      final raw = {
        'proxies': [
          {
            'name': 'viettel-ws',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'servername': 'node.secret.net',
            'tfo': true,
            'mptcp': true,
          },
          {
            'name': 'same-host',
            'type': 'trojan',
            'server': 'node.example.com',
            'port': 443,
            'sni': 'node.example.com',
          },
          {
            'name': 'ip-server',
            'type': 'vless',
            'server': '198.51.100.10',
            'port': 443,
            'tls': true,
            'servername': 'node.secret.net',
          },
          {
            'name': 'hy2',
            'type': 'hysteria2',
            'server': 'free.example.com',
            'port': 443,
            'sni': 'node.secret.net',
          },
        ],
      };

      final res = applyTlsEvasionToRawConfig(
        raw,
        const TlsEvasionSettings(autoDecoySni: true, tlsFragment: true),
      );
      expect(res.applied, isTrue);
      expect(res.decoyCount, 1);
      expect(res.fragmentCount, 2);

      final proxies = res.config['proxies'] as List;
      final viettel = proxies[0] as Map;
      expect(viettel['decoy-opts'], {
        'sni': 'free.example.com',
        'method': 'hello',
      });
      expect(viettel.containsKey('tfo'), isFalse);
      expect(viettel.containsKey('mptcp'), isFalse);
      expect(viettel['tls-fragment'], {
        'enable': true,
        'length': '50-100',
        'interval': '10-20',
      });

      final sameHost = proxies[1] as Map;
      expect(sameHost.containsKey('decoy-opts'), isFalse);
      expect(sameHost['tls-fragment'], {
        'enable': true,
        'length': '50-100',
        'interval': '10-20',
      });

      final ipServer = proxies[2] as Map;
      expect(ipServer.containsKey('decoy-opts'), isFalse);
      expect(ipServer['tls-fragment'], isNotNull);

      final hy2 = proxies[3] as Map;
      expect(hy2.containsKey('decoy-opts'), isFalse);
      expect(hy2.containsKey('tls-fragment'), isFalse);
    });

    test('manual decoy SNI and fixed TTL override auto and skip fragment', () {
      final raw = {
        'proxies': [
          {
            'name': 'reality-node',
            'type': 'vless',
            'server': '198.51.100.10',
            'port': 443,
            'reality-opts': {'public-key': 'abc'},
            'tfo': true,
          },
          {
            'name': 'preconfigured-link',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'decoy-opts': {'sni': 'link.example.com', 'ttl': 5},
            'mptcp': true,
          },
          {
            'name': 'kcp-skip',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'network': 'kcp',
          },
        ],
      };

      final res = applyTlsEvasionToRawConfig(
        raw,
        const TlsEvasionSettings(
          customDecoySni: ' Custom.VN. ',
          decoyTtl: 9,
          tlsFragment: true,
        ),
      );
      expect(res.applied, isTrue);
      expect(res.decoyCount, 1);
      expect(res.fragmentCount, 0);

      final proxies = res.config['proxies'] as List;
      final reality = proxies[0] as Map;
      expect(reality['decoy-opts'], {
        'sni': 'custom.vn',
        'method': 'hello',
        'ttl': 9,
      });
      expect(reality.containsKey('tfo'), isFalse);
      expect(reality['tls-fragment'], {
        'enable': true,
        'length': '50-100',
        'interval': '10-20',
      });

      final pre = proxies[1] as Map;
      expect(pre['decoy-opts'], {'sni': 'link.example.com', 'ttl': 5});
      expect(pre.containsKey('mptcp'), isFalse);
      expect(pre['tls-fragment'], {
        'enable': true,
        'length': '50-100',
        'interval': '10-20',
      });

      final kcp = proxies[2] as Map;
      expect(kcp.containsKey('decoy-opts'), isFalse);
      expect(kcp.containsKey('tls-fragment'), isFalse);
    });

    test('rewrites xhttp download-settings', () {
      final raw = {
        'proxies': [
          {
            'name': 'xhttp-node',
            'type': 'vless',
            'server': 'up.example.com',
            'port': 443,
            'tls': true,
            'servername': 'up-sni.net',
            'network': 'xhttp',
            'xhttp-opts': {
              'path': '/x',
              'download-settings': {
                'server': 'dl.example.com',
                'port': 443,
                'tls': true,
                'servername': 'dl-sni.net',
                'tfo': true,
              },
            },
          },
        ],
      };

      final res = applyTlsEvasionToRawConfig(
        raw,
        const TlsEvasionSettings(autoDecoySni: true),
      );
      expect(res.decoyCount, 2);
      final proxy = (res.config['proxies'] as List)[0] as Map;
      expect((proxy['decoy-opts'] as Map)['sni'], 'up.example.com');
      final dl = (proxy['xhttp-opts'] as Map)['download-settings'] as Map;
      expect((dl['decoy-opts'] as Map)['sni'], 'dl.example.com');
      expect(dl.containsKey('tfo'), isFalse);
    });

    test(
      'skips auto decoy when SNI is a carrier zero-rated host and server is ordinary VPS',
      () {
        final raw = {
          'proxies': [
            {
              'name': 'tiktok-pack',
              'type': 'vless',
              'server': 'vn1.panel.fun',
              'port': 443,
              'tls': true,
              'servername': 'v16-webapp.tiktok.com',
            },
            {
              'name': 'lienquan-pack',
              'type': 'vless',
              'server': 'vn2.panel.fun',
              'port': 443,
              'tls': true,
              'servername': 'dl.kgvn.garenanow.com',
            },
            {
              'name': 'viettel-0d',
              'type': 'vless',
              'server': 'lq.viettel.vn',
              'port': 443,
              'tls': true,
              'servername': 'real.vps.example.com',
            },
            {
              'name': 'both-zero-rated',
              'type': 'vless',
              'server': 'lq.viettel.vn',
              'port': 443,
              'tls': true,
              'servername': 'v16-webapp.tiktok.com',
            },
          ],
        };

        final res = applyTlsEvasionToRawConfig(
          raw,
          const TlsEvasionSettings(autoDecoySni: true),
        );
        final proxies = (res.config['proxies'] as List).cast<Map>();
        expect(proxies[0].containsKey('decoy-opts'), isFalse);
        expect(proxies[1].containsKey('decoy-opts'), isFalse);
        expect((proxies[2]['decoy-opts'] as Map)['sni'], 'lq.viettel.vn');
        expect((proxies[3]['decoy-opts'] as Map)['sni'], 'lq.viettel.vn');

        final manual = applyTlsEvasionToRawConfig(
          raw,
          const TlsEvasionSettings(
            autoDecoySni: true,
            customDecoySni: 'manual.viettel.vn',
          ),
        );
        final manualProxies = (manual.config['proxies'] as List).cast<Map>();
        expect(
          (manualProxies[0]['decoy-opts'] as Map)['sni'],
          'manual.viettel.vn',
        );
      },
    );
  });

  group('countTlsEvasionStrategies', () {
    test('tallies decoy, fragment, and plain proxies accurately', () {
      final raw = {
        'proxies': [
          {
            'name': 'pre-decoy',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'decoy-opts': {'sni': 'link.example.com'},
          },
          {
            'name': 'auto-decoy',
            'type': 'vless',
            'server': 'free.example.com',
            'port': 443,
            'tls': true,
            'servername': 'node.secret.net',
          },
          {
            'name': 'frag-node',
            'type': 'trojan',
            'server': 'node.example.com',
            'port': 443,
            'sni': 'node.example.com',
          },
          {
            'name': 'plain-hy2',
            'type': 'hysteria2',
            'server': 'free.example.com',
            'port': 443,
            'sni': 'node.secret.net',
          },
        ],
      };

      final counts = countTlsEvasionStrategies(
        raw,
        const TlsEvasionSettings(autoDecoySni: true, tlsFragment: true),
      );
      expect(counts, (decoy: 2, fragment: 1, plain: 1));
      expect(countTlsEvasionStrategies(const {}, const TlsEvasionSettings()), (
        decoy: 0,
        fragment: 0,
        plain: 0,
      ));
    });
  });
}
