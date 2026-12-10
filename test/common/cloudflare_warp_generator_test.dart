import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/cloudflare_warp_generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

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

class _WarpMockAdapter implements HttpClientAdapter {
  _WarpMockAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions, int) handler;
  var _attempts = 0;
  final List<Uri> visited = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    visited.add(options.uri);
    return handler(options, ++_attempts);
  }

  @override
  void close({bool force = false}) {}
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

  test('x25519 rejects inputs other than 32 bytes', () {
    expect(() => x25519(Uint8List(16), Uint8List(32)), throwsArgumentError);
    expect(() => x25519(Uint8List(32), Uint8List(31)), throwsArgumentError);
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

  test('buildWarpClashYaml outputs valid parseable WireGuard YAML', () {
    final yamlText = buildWarpClashYaml(
      privateKey: 'privKeyBase64=',
      peerPublicKey: 'bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=',
      ipv4: '172.16.0.2/32',
      ipv6: '2606:4700:110::2/128',
      reserved: const [10, 20, 30],
    );
    final parsed = loadYaml(yamlText) as YamlMap;
    final proxies = parsed['proxies'] as YamlList;
    expect(proxies.length, defaultWarpEndpoints.length);

    final first = proxies.first as YamlMap;
    expect(first['type'], 'wireguard');
    expect(first['ip'], '172.16.0.2');
    expect(first['ipv6'], '2606:4700:110::2');
    expect(first['private-key'], 'privKeyBase64=');
    expect(first['public-key'], 'bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=');
    expect(first['reserved'], [10, 20, 30]);
    expect(first['mtu'], 1280);
    expect(first['udp'], isTrue);
    expect(first['remote-dns-resolve'], isTrue);
    expect(first['dns'], ['1.1.1.1', '1.0.0.1']);
    expect(yamlText, contains('MATCH,Cloudflare WARP'));
  });

  test(
    'registerCloudflareWarpProfile falls back to secondary endpoint',
    () async {
      final payload = jsonEncode({
        'config': {
          'client_id': base64Encode([4, 5, 6]),
          'interface': {
            'addresses': {
              'v4': '172.16.0.2/32',
              'v6': '2606:4700:110::2/128',
            },
          },
          'peers': [
            {'public_key': 'bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo='},
          ],
        },
      });
      final adapter = _WarpMockAdapter((options, attempt) async {
        if (attempt == 1) {
          throw DioException.connectionTimeout(
            timeout: const Duration(seconds: 1),
            requestOptions: options,
          );
        }
        return ResponseBody.fromString(
          payload,
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });
      final dio = Dio()..httpClientAdapter = adapter;

      final result = await registerCloudflareWarpProfile(
        client: dio,
        rng: Random(7),
      );
      expect(adapter.visited.length, 2);
      expect(result.ipv4, '172.16.0.2');
      expect(result.ipv6, '2606:4700:110::2');
      expect(result.reserved, [4, 5, 6]);
      expect(utf8.decode(result.yamlBytes), result.yamlContent);
    },
  );

  test('registerCloudflareWarpProfile throws on incomplete response', () async {
    final adapter = _WarpMockAdapter(
      (_, _) async => ResponseBody.fromString(
        jsonEncode({'config': <String, Object?>{}}),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );
    final dio = Dio()..httpClientAdapter = adapter;

    await expectLater(
      registerCloudflareWarpProfile(client: dio, rng: Random(1)),
      throwsException,
    );
  });
}
