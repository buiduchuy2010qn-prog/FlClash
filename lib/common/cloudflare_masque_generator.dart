import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'cloudflare_warp_generator.dart';

/// NIST P-256 (secp256r1) ECDSA keypair encoded in the exact DER formats
/// required by Cloudflare WARP MASQUE API (SPKI) and Concord MASQUE TLS (SEC1).
class P256KeyPair {
  const P256KeyPair({
    required this.privateKeySec1Der,
    required this.publicKeySpkiDer,
    required this.privateKeySec1Base64,
    required this.publicKeySpkiBase64,
  });

  final Uint8List privateKeySec1Der;
  final Uint8List publicKeySpkiDer;
  final String privateKeySec1Base64;
  final String publicKeySpkiBase64;
}

class MasqueEndpointSpec {
  const MasqueEndpointSpec({
    required this.name,
    required this.server,
    required this.port,
    required this.network,
  });

  final String name;
  final String server;
  final int port;
  final String network;
}

const List<MasqueEndpointSpec> defaultMasqueEndpoints = [
  MasqueEndpointSpec(
    name: 'WARP MASQUE H3 (162.159.198.1:443)',
    server: '162.159.198.1',
    port: 443,
    network: 'h3',
  ),
  MasqueEndpointSpec(
    name: 'WARP MASQUE H3 Backup (162.159.198.2:443)',
    server: '162.159.198.2',
    port: 443,
    network: 'h3',
  ),
  MasqueEndpointSpec(
    name: 'WARP MASQUE H3 Alt Port (162.159.198.1:4500)',
    server: '162.159.198.1',
    port: 4500,
    network: 'h3',
  ),
  MasqueEndpointSpec(
    name: 'WARP MASQUE H2 TCP (162.159.198.1:443)',
    server: '162.159.198.1',
    port: 443,
    network: 'h2',
  ),
];

// NIST P-256 (secp256r1) curve constants (FIPS 186-4 / SEC 2).
final BigInt _p256P = BigInt.parse(
  'ffffffff00000001000000000000000000000000ffffffffffffffffffffffff',
  radix: 16,
);
final BigInt _p256A = _p256P - BigInt.from(3);
final BigInt _p256B = BigInt.parse(
  '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b',
  radix: 16,
);
final BigInt _p256N = BigInt.parse(
  'ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551',
  radix: 16,
);
final BigInt _p256Gx = BigInt.parse(
  '6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296',
  radix: 16,
);
final BigInt _p256Gy = BigInt.parse(
  '4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5',
  radix: 16,
);

BigInt _modP(BigInt v) {
  final r = v % _p256P;
  return r.isNegative ? r + _p256P : r;
}

(BigInt, BigInt)? _ecAdd((BigInt, BigInt)? p1, (BigInt, BigInt)? p2) {
  if (p1 == null) return p2;
  if (p2 == null) return p1;
  final (x1, y1) = p1;
  final (x2, y2) = p2;
  if (x1 == x2) {
    if (_modP(y1 + y2) == BigInt.zero) return null;
    final num = _modP(BigInt.from(3) * x1 * x1 + _p256A);
    final den = _modP(BigInt.two * y1).modInverse(_p256P);
    final lam = _modP(num * den);
    final x3 = _modP(lam * lam - x1 - x2);
    final y3 = _modP(lam * (x1 - x3) - y1);
    return (x3, y3);
  }
  final num = _modP(y2 - y1);
  final den = _modP(x2 - x1).modInverse(_p256P);
  final lam = _modP(num * den);
  final x3 = _modP(lam * lam - x1 - x2);
  final y3 = _modP(lam * (x1 - x3) - y1);
  return (x3, y3);
}

(BigInt, BigInt) _ecMul(BigInt scalar, (BigInt, BigInt) point) {
  (BigInt, BigInt)? acc;
  (BigInt, BigInt)? addend = point;
  var k = scalar;
  while (k > BigInt.zero) {
    if ((k & BigInt.one) == BigInt.one) {
      acc = _ecAdd(acc, addend);
    }
    addend = _ecAdd(addend, addend);
    k = k >> 1;
  }
  if (acc == null) {
    throw StateError('Invalid P-256 scalar multiplication result');
  }
  return acc;
}

Uint8List _bigIntToBytes32(BigInt value) {
  final out = Uint8List(32);
  var cur = value;
  for (var i = 31; i >= 0; i--) {
    out[i] = (cur & BigInt.from(0xff)).toInt();
    cur = cur >> 8;
  }
  return out;
}

BigInt _bytesToBigInt(Uint8List bytes) {
  var out = BigInt.zero;
  for (final b in bytes) {
    out = (out << 8) | BigInt.from(b);
  }
  return out;
}

bool isValidP256Point(BigInt x, BigInt y) {
  if (x < BigInt.zero || x >= _p256P || y < BigInt.zero || y >= _p256P) {
    return false;
  }
  final lhs = _modP(y * y);
  final rhs = _modP(x * x * x + _p256A * x + _p256B);
  return lhs == rhs;
}

/// Generates a NIST P-256 keypair in both SEC1 ECPrivateKey DER (121 bytes)
/// and SubjectPublicKeyInfo DER (91 bytes).
P256KeyPair generateP256KeyPair([Random? rng]) {
  final random = rng ?? Random.secure();
  BigInt d;
  do {
    final bytes = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      bytes[i] = random.nextInt(256);
    }
    d = _bytesToBigInt(bytes) % _p256N;
  } while (d <= BigInt.zero || d >= _p256N);

  final (qx, qy) = _ecMul(d, (_p256Gx, _p256Gy));
  if (!isValidP256Point(qx, qy)) {
    throw StateError('Generated P-256 public key is not on curve');
  }

  final dBytes = _bigIntToBytes32(d);
  final pubUncompressed = Uint8List(65)
    ..[0] = 0x04
    ..setRange(1, 33, _bigIntToBytes32(qx))
    ..setRange(33, 65, _bigIntToBytes32(qy));

  // RFC 5480 SPKI for id-ecPublicKey (1.2.840.10045.2.1) + prime256v1 (1.2.840.10045.3.1.7)
  const spkiPrefix = <int>[
    0x30, 0x59, // SEQUENCE (89 bytes)
    0x30, 0x13, // SEQUENCE (19 bytes)
    0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01, // id-ecPublicKey
    0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, // prime256v1
    0x03, 0x42, 0x00, // BIT STRING (66 bytes, 0 unused bits)
  ];
  final spki = Uint8List(spkiPrefix.length + pubUncompressed.length)
    ..setRange(0, spkiPrefix.length, spkiPrefix)
    ..setRange(spkiPrefix.length, spkiPrefix.length + 65, pubUncompressed);

  // RFC 5915 SEC1 ECPrivateKey (required by Concord masque/tls.rs PrivateKeyDer::Sec1)
  const sec1Head = <int>[
    0x30, 0x77, // SEQUENCE (119 bytes)
    0x02, 0x01, 0x01, // INTEGER version = 1
    0x04, 0x20, // OCTET STRING (32 bytes private key)
  ];
  const sec1Mid = <int>[
    0xa0, 0x0a, // [0] EXPLICIT parameters (10 bytes)
    0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, // prime256v1
    0xa1, 0x44, // [1] EXPLICIT publicKey (68 bytes)
    0x03, 0x42, 0x00, // BIT STRING (66 bytes, 0 unused bits)
  ];
  final sec1 = Uint8List(sec1Head.length + 32 + sec1Mid.length + 65);
  var off = 0;
  sec1.setRange(off, off + sec1Head.length, sec1Head);
  off += sec1Head.length;
  sec1.setRange(off, off + 32, dBytes);
  off += 32;
  sec1.setRange(off, off + sec1Mid.length, sec1Mid);
  off += sec1Mid.length;
  sec1.setRange(off, off + 65, pubUncompressed);

  return P256KeyPair(
    privateKeySec1Der: sec1,
    publicKeySpkiDer: spki,
    privateKeySec1Base64: base64Encode(sec1),
    publicKeySpkiBase64: base64Encode(spki),
  );
}

/// Strips optional PEM header/footer and whitespace, returning base64-encoded
/// DER SubjectPublicKeyInfo if valid ECDSA SPKI (OID 1.2.840.10045.2.1).
String? normalizeMasquePeerPublicKey(String raw) {
  final stripped = raw
      .replaceAll(RegExp(r'-----BEGIN [^-]+-----'), '')
      .replaceAll(RegExp(r'-----END [^-]+-----'), '')
      .replaceAll(RegExp(r'\s+'), '');
  if (stripped.isEmpty) return null;
  try {
    final der = base64Decode(base64.normalize(stripped));
    // ECDSA SPKI starts with ASN.1 SEQUENCE (0x30) and contains OID 1.2.840.10045.2.1.
    const ecOid = <int>[0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01];
    if (der.length < 40 ||
        der[0] != 0x30 ||
        !_containsSubsequence(der, ecOid)) {
      return null;
    }
    return base64Encode(der);
  } catch (_) {
    return null;
  }
}

bool _containsSubsequence(Uint8List haystack, List<int> needle) {
  outer:
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

String _yamlQuote(String value) {
  final escaped = value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  return '"$escaped"';
}

String buildWarpMasqueClashYaml({
  required String privateKeySec1Base64,
  required String peerPublicKeySpkiBase64,
  required String ipv4,
  required String ipv6,
  List<MasqueEndpointSpec> endpoints = defaultMasqueEndpoints,
}) {
  final cleanV4 = ipv4.split('/').first.trim();
  final cleanV6 = ipv6.split('/').first.trim();
  final sb = StringBuffer()
    ..writeln('mixed-port: 7890')
    ..writeln('allow-lan: false')
    ..writeln('mode: rule')
    ..writeln('ipv6: true')
    ..writeln('log-level: warning')
    ..writeln('dns:')
    ..writeln('  enable: true')
    ..writeln('  ipv6: true')
    ..writeln('  enhanced-mode: fake-ip')
    ..writeln('  default-nameserver:')
    ..writeln('    - 1.1.1.1')
    ..writeln('    - 8.8.8.8')
    ..writeln('  nameserver:')
    ..writeln('    - https://1.1.1.1/dns-query')
    ..writeln('    - https://cloudflare-dns.com/dns-query')
    ..writeln('proxies:');

  for (final ep in endpoints) {
    sb
      ..writeln('  - name: ${_yamlQuote(ep.name)}')
      ..writeln('    type: masque')
      ..writeln('    server: ${_yamlQuote(ep.server)}')
      ..writeln('    port: ${ep.port}')
      ..writeln('    network: ${ep.network}')
      ..writeln('    sni: "consumer-masque.cloudflareclient.com"')
      ..writeln('    uri: "https://cloudflareaccess.com"')
      ..writeln('    ip: ${_yamlQuote(cleanV4)}');
    if (cleanV6.isNotEmpty) {
      sb.writeln('    ipv6: ${_yamlQuote(cleanV6)}');
    }
    sb
      ..writeln('    private-key: ${_yamlQuote(privateKeySec1Base64)}')
      ..writeln('    public-key: ${_yamlQuote(peerPublicKeySpkiBase64)}')
      ..writeln('    udp: true')
      ..writeln('    mtu: 1280')
      ..writeln('    remote-dns-resolve: true')
      ..writeln('    dns:')
      ..writeln('      - 1.1.1.1')
      ..writeln('      - 1.0.0.1');
  }

  sb
    ..writeln('proxy-groups:')
    ..writeln('  - name: "Cloudflare WARP MASQUE"')
    ..writeln('    type: select')
    ..writeln('    proxies:')
    ..writeln('      - "Auto Fastest"');
  for (final ep in endpoints) {
    sb.writeln('      - ${_yamlQuote(ep.name)}');
  }
  sb
    ..writeln('  - name: "Auto Fastest"')
    ..writeln('    type: smart')
    ..writeln('    url: "https://www.gstatic.com/generate_204"')
    ..writeln('    interval: 180')
    ..writeln('    tolerance: 50')
    ..writeln('    proxies:');
  for (final ep in endpoints) {
    sb.writeln('      - ${_yamlQuote(ep.name)}');
  }

  sb
    ..writeln('rules:')
    ..writeln('  - GEOIP,PRIVATE,DIRECT,no-resolve')
    ..writeln('  - MATCH,Cloudflare WARP MASQUE');
  return sb.toString();
}

Map<String, dynamic>? _asJsonMap(Object? raw) {
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String && raw.trim().startsWith('{')) {
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }
  return null;
}

Future<Map<String, dynamic>> _enrollMasqueDevice(
  Dio dio,
  X25519KeyPair initialWgKey,
  P256KeyPair p256Key,
) async {
  const bases = [
    'https://api.cloudflareclient.com/v0a4480/reg',
    'https://api.cloudflareclient.com/v0a2483/reg',
  ];
  const commonHeaders = {
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
    'User-Agent': '1.1.1.1/6.35',
    'CF-Client-Version': 'a-6.35-4480',
  };
  Object? lastError;
  for (final base in bases) {
    try {
      final regResp = await dio.post<Object?>(
        base,
        data: jsonEncode({
          'key': initialWgKey.publicKeyBase64,
          'install_id': '',
          'fcm_token': '',
          'tos': DateTime.now().toUtc().toIso8601String(),
          'model': 'Android',
          'type': 'Android',
          'locale': 'en_US',
        }),
        options: Options(
          headers: commonHeaders,
          responseType: ResponseType.json,
        ),
      );
      final regMap = _asJsonMap(regResp.data);
      final deviceId = regMap?['id']?.toString().trim() ?? '';
      final token = regMap?['token']?.toString().trim() ?? '';
      if (deviceId.isEmpty || token.isEmpty) {
        throw Exception('WARP MASQUE registration missing id or token');
      }
      final patchResp = await dio.patch<Object?>(
        '$base/$deviceId',
        data: jsonEncode({
          'key': p256Key.publicKeySpkiBase64,
          'key_type': 'secp256r1',
          'tunnel_type': 'masque',
        }),
        options: Options(
          headers: {...commonHeaders, 'Authorization': 'Bearer $token'},
          responseType: ResponseType.json,
        ),
      );
      final enrolled = _asJsonMap(patchResp.data);
      if (enrolled != null) return enrolled;
    } catch (error) {
      lastError = error;
    }
  }
  throw Exception('Cloudflare WARP MASQUE enrollment failed: $lastError');
}

WarpGeneratedProfile parseWarpMasqueEnrollment(
  Map<String, dynamic> responseMap,
  P256KeyPair keyPair,
) {
  final config = responseMap['config'];
  if (config is! Map) {
    throw Exception('Cloudflare WARP MASQUE response missing config');
  }
  final iface = config['interface'];
  final addresses = iface is Map ? iface['addresses'] : null;
  final ipv4 = addresses is Map
      ? (addresses['v4']?.toString().trim() ?? '')
      : '';
  final ipv6 = addresses is Map
      ? (addresses['v6']?.toString().trim() ?? '')
      : '';
  final peers = config['peers'];
  final firstPeer = peers is List && peers.isNotEmpty ? peers.first : null;
  String? peerSpki;
  if (firstPeer is Map) {
    final candidates = [
      firstPeer['endpoint_pub_key']?.toString(),
      firstPeer['public_key']?.toString(),
    ];
    for (final raw in candidates) {
      if (raw == null || raw.trim().isEmpty) continue;
      final normalized = normalizeMasquePeerPublicKey(raw);
      if (normalized != null) {
        peerSpki = normalized;
        break;
      }
    }
  }
  if (ipv4.isEmpty || peerSpki == null) {
    throw Exception(
      'Cloudflare WARP MASQUE response missing interface IP or ECDSA SPKI key',
    );
  }
  final yamlContent = buildWarpMasqueClashYaml(
    privateKeySec1Base64: keyPair.privateKeySec1Base64,
    peerPublicKeySpkiBase64: peerSpki,
    ipv4: ipv4,
    ipv6: ipv6,
  );
  return WarpGeneratedProfile(
    yamlBytes: Uint8List.fromList(utf8.encode(yamlContent)),
    yamlContent: yamlContent,
    ipv4: ipv4.split('/').first.trim(),
    ipv6: ipv6.split('/').first.trim(),
    reserved: const [0, 0, 0],
  );
}

Future<WarpGeneratedProfile> registerCloudflareMasqueProfile({
  Dio? client,
  Random? rng,
}) async {
  final initialWgKey = generateX25519KeyPair(rng);
  final p256Key = generateP256KeyPair(rng);
  final dio =
      client ??
      Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 10),
        ),
      );
  try {
    final responseMap = await _enrollMasqueDevice(dio, initialWgKey, p256Key);
    return parseWarpMasqueEnrollment(responseMap, p256Key);
  } finally {
    if (client == null) {
      dio.close();
    }
  }
}
