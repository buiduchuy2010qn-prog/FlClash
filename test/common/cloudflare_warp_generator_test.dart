import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:fl_clash/common/cloudflare_warp_generator.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _bytesToHex(Uint8List bytes) {
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

void main() {
  test('x25519 matches RFC 7748 Section 5.2 and 6.1 test vectors', () {
    final scalar1 = _hexToBytes(
      'a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4',
    );
    final uCoord1 = _hexToBytes(
      'e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c',
    );
    final out1 = x25519(scalar1, uCoord1);
    expect(
      _bytesToHex(out1),
      'c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552',
    );

    final alicePriv = _hexToBytes(
      '77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a',
    );
    final basePoint = Uint8List(32)..[0] = 9;
    final alicePub = x25519(alicePriv, basePoint);
    expect(
      _bytesToHex(alicePub),
      '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a',
    );
  });

  test('generateX25519KeyPair produces clamped 32-byte base64 keys', () {
    final kp = generateX25519KeyPair(Random(42));
    expect(kp.privateKey.length, 32);
    expect(kp.publicKey.length, 32);
    expect(kp.privateKey[0] & 7, 0);
    expect(kp.privateKey[31] & 128, 0);
    expect(kp.privateKey[31] & 64, 64);
    expect(base64Decode(kp.privateKeyBase64), kp.privateKey);
    expect(base64Decode(kp.publicKeyBase64), kp.publicKey);
  });

  test('decodeWarpReservedBytes decodes 3-byte client_id cleanly', () {
    expect(decodeWarpReservedBytes(base64Encode([12, 198, 7])), [12, 198, 7]);
    expect(decodeWarpReservedBytes(''), [0, 0, 0]);
    expect(decodeWarpReservedBytes('!!!invalid'), [0, 0, 0]);
  });

  test('buildWarpClashYaml outputs valid WireGuard Clash.Meta config', () {
    final yamlText = buildWarpClashYaml(
      privateKey: 'privKeyBase64=',
      peerPublicKey: 'bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=',
      ipv4: '172.16.0.2/32',
      ipv6: '2606:4700:110::2/128',
      reserved: const [10, 20, 30],
    );
    expect(yamlText, contains('type: wireguard'));
    expect(yamlText, contains('ip: "172.16.0.2"'));
    expect(yamlText, contains('ipv6: "2606:4700:110::2"'));
    expect(yamlText, contains('reserved: [10, 20, 30]'));
    expect(yamlText, contains('https://cloudflare-dns.com/dns-query'));
    expect(yamlText, contains('MATCH,Cloudflare WARP'));
  });
}
