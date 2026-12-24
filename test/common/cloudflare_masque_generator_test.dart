import 'dart:convert';
import 'dart:math';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('WARP AmneziaWG & MASQUE generators', () {
    test('generateP256KeyPair emits exact RFC 5915 SEC1 and RFC 5480 SPKI', () {
      final kp = generateP256KeyPair(Random(42));
      expect(kp.privateKeySec1Der.length, 121);
      expect(kp.publicKeySpkiDer.length, 91);

      // SEC1 header: SEQUENCE(0x77), INTEGER 1, OCTET STRING(32)
      expect(kp.privateKeySec1Der.sublist(0, 7), [
        0x30,
        0x77,
        0x02,
        0x01,
        0x01,
        0x04,
        0x20,
      ]);
      // SPKI header: SEQUENCE(0x59), AlgId(ecPublicKey + prime256v1), BIT STRING
      expect(kp.publicKeySpkiDer.sublist(0, 4), [0x30, 0x59, 0x30, 0x13]);
      // Uncompressed EC point starts with 0x04 at offset 26 in SPKI and 56 in SEC1
      expect(kp.publicKeySpkiDer[26], 0x04);
      expect(kp.privateKeySec1Der[56], 0x04);
      // Both encodings carry the exact same 65-byte public key point
      expect(kp.publicKeySpkiDer.sublist(26), kp.privateKeySec1Der.sublist(56));
      // SPKI validates through normalizeMasquePeerPublicKey
      expect(
        normalizeMasquePeerPublicKey(kp.publicKeySpkiBase64),
        kp.publicKeySpkiBase64,
      );
    });

    test(
      'normalizeMasquePeerPublicKey strips PEM armor and rejects WireGuard keys',
      () {
        final kp = generateP256KeyPair(Random(7));
        final pem =
            '-----BEGIN PUBLIC KEY-----\n${kp.publicKeySpkiBase64}\n-----END PUBLIC KEY-----';
        expect(normalizeMasquePeerPublicKey(pem), kp.publicKeySpkiBase64);
        // 32-byte X25519 key is not ECDSA SPKI
        final wgKey = generateX25519KeyPair(Random(7)).publicKeyBase64;
        expect(normalizeMasquePeerPublicKey(wgKey), isNull);
      },
    );

    test('parseWarpMasqueEnrollment produces valid H3 + H2 MASQUE YAML', () {
      final clientKey = generateP256KeyPair(Random(11));
      final serverKey = generateP256KeyPair(Random(12));
      final enrolled = parseWarpMasqueEnrollment({
        'config': {
          'interface': {
            'addresses': {'v4': '172.16.0.2/32', 'v6': '2606:4700::2/128'},
          },
          'peers': [
            {
              'endpoint_pub_key':
                  '-----BEGIN PUBLIC KEY-----\n${serverKey.publicKeySpkiBase64}\n-----END PUBLIC KEY-----',
            },
          ],
        },
      }, clientKey);

      expect(enrolled.ipv4, '172.16.0.2');
      expect(enrolled.ipv6, '2606:4700::2');
      final doc = loadYaml(enrolled.yamlContent) as YamlMap;
      final proxies = (doc['proxies'] as YamlList).cast<YamlMap>();
      expect(proxies.length, defaultMasqueEndpoints.length);
      expect(proxies.first['type'], 'masque');
      expect(proxies.first['network'], 'h3');
      expect(proxies.last['network'], 'h2');
      expect(proxies.first['private-key'], clientKey.privateKeySec1Base64);
      expect(proxies.first['public-key'], serverKey.publicKeySpkiBase64);
      expect(utf8.decode(enrolled.yamlBytes), enrolled.yamlContent);
    });

    test('buildWarpClashYaml emits valid AmneziaWG option when enabled', () {
      final wg = generateX25519KeyPair(Random(9));
      final yaml = buildWarpClashYaml(
        privateKey: wg.privateKeyBase64,
        peerPublicKey: wg.publicKeyBase64,
        ipv4: '172.16.0.2',
        ipv6: '2606:4700::2',
        reserved: const [1, 2, 3],
        amneziaWg: true,
      );
      final doc = loadYaml(yaml) as YamlMap;
      final proxies = (doc['proxies'] as YamlList).cast<YamlMap>();
      final awg = proxies.first['amnezia-wg-option'] as YamlMap;
      expect(awg['jc'], 4);
      expect(awg['jmin'], 40);
      expect(awg['jmax'], 70);
      expect(awg['s1'], 0);
      expect(awg['s2'], 0);
      expect(awg['h1'], '1');
      expect(awg['h4'], '4');
      final groups = (doc['proxy-groups'] as YamlList).cast<YamlMap>();
      expect(groups.last['type'], 'smart');
    });
  });
}
