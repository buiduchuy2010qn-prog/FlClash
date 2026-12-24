import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

enum WarpTransportMode { wireguard, amneziaWg, masque }

class X25519KeyPair {
  const X25519KeyPair({
    required this.privateKey,
    required this.publicKey,
    required this.privateKeyBase64,
    required this.publicKeyBase64,
  });

  final Uint8List privateKey;
  final Uint8List publicKey;
  final String privateKeyBase64;
  final String publicKeyBase64;
}

class WarpEndpointSpec {
  const WarpEndpointSpec({
    required this.name,
    required this.server,
    required this.port,
  });

  final String name;
  final String server;
  final int port;
}

class WarpGeneratedProfile {
  const WarpGeneratedProfile({
    required this.yamlBytes,
    required this.yamlContent,
    required this.ipv4,
    required this.ipv6,
    required this.reserved,
  });

  final Uint8List yamlBytes;
  final String yamlContent;
  final String ipv4;
  final String ipv6;
  final List<int> reserved;
}

final BigInt _curveP = (BigInt.one << 255) - BigInt.from(19);
final BigInt _curveA24 = BigInt.from(121665);

BigInt _decodeLittleEndian(Uint8List bytes) {
  var result = BigInt.zero;
  for (var i = bytes.length - 1; i >= 0; i--) {
    result = (result << 8) | BigInt.from(bytes[i]);
  }
  return result;
}

Uint8List _encodeLittleEndian32(BigInt value) {
  final out = Uint8List(32);
  var cur = value % _curveP;
  if (cur.isNegative) {
    cur += _curveP;
  }
  for (var i = 0; i < 32; i++) {
    out[i] = (cur & BigInt.from(0xff)).toInt();
    cur = cur >> 8;
  }
  return out;
}

Uint8List x25519(Uint8List scalarBytes, Uint8List uCoordBytes) {
  if (scalarBytes.length != 32 || uCoordBytes.length != 32) {
    throw ArgumentError('X25519 inputs must be exactly 32 bytes');
  }
  final kBytes = Uint8List.fromList(scalarBytes);
  kBytes[0] &= 248;
  kBytes[31] &= 127;
  kBytes[31] |= 64;
  final k = _decodeLittleEndian(kBytes);

  final uBytes = Uint8List.fromList(uCoordBytes);
  uBytes[31] &= 127;
  final x1 = _decodeLittleEndian(uBytes) % _curveP;

  var x2 = BigInt.one;
  var z2 = BigInt.zero;
  var x3 = x1;
  var z3 = BigInt.one;
  var swap = 0;

  for (var t = 254; t >= 0; t--) {
    final kt = ((k >> t) & BigInt.one).toInt();
    swap ^= kt;
    if (swap == 1) {
      final tx = x2;
      x2 = x3;
      x3 = tx;
      final tz = z2;
      z2 = z3;
      z3 = tz;
    }
    swap = kt;

    final a = (x2 + z2) % _curveP;
    final aa = (a * a) % _curveP;
    final b = (x2 - z2 + _curveP) % _curveP;
    final bb = (b * b) % _curveP;
    final e = (aa - bb + _curveP) % _curveP;
    final c = (x3 + z3) % _curveP;
    final d = (x3 - z3 + _curveP) % _curveP;
    final da = (d * a) % _curveP;
    final cb = (c * b) % _curveP;

    final sumDaCb = (da + cb) % _curveP;
    x3 = (sumDaCb * sumDaCb) % _curveP;
    final diffDaCb = (da - cb + _curveP) % _curveP;
    z3 = (x1 * ((diffDaCb * diffDaCb) % _curveP)) % _curveP;
    x2 = (aa * bb) % _curveP;
    z2 = (e * ((aa + (_curveA24 * e) % _curveP) % _curveP)) % _curveP;
  }

  if (swap == 1) {
    final tx = x2;
    x2 = x3;
    x3 = tx;
    final tz = z2;
    z2 = z3;
    z3 = tz;
  }

  final invZ2 = z2.modPow(_curveP - BigInt.two, _curveP);
  final outVal = (x2 * invZ2) % _curveP;
  return _encodeLittleEndian32(outVal);
}

X25519KeyPair generateX25519KeyPair([Random? rng]) {
  final random = rng ?? Random.secure();
  final priv = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    priv[i] = random.nextInt(256);
  }
  priv[0] &= 248;
  priv[31] &= 127;
  priv[31] |= 64;

  final basePoint = Uint8List(32);
  basePoint[0] = 9;
  final pub = x25519(priv, basePoint);
  return X25519KeyPair(
    privateKey: priv,
    publicKey: pub,
    privateKeyBase64: base64Encode(priv),
    publicKeyBase64: base64Encode(pub),
  );
}

List<int> decodeWarpReservedBytes(String clientIdBase64) {
  final trimmed = clientIdBase64.trim();
  if (trimmed.isEmpty) return const [0, 0, 0];
  try {
    final normalized = base64.normalize(trimmed);
    final raw = base64Decode(normalized);
    if (raw.length < 3) return const [0, 0, 0];
    return [raw[0] & 0xff, raw[1] & 0xff, raw[2] & 0xff];
  } catch (_) {
    return const [0, 0, 0];
  }
}

const List<WarpEndpointSpec> defaultWarpEndpoints = [
  WarpEndpointSpec(
    name: 'WARP Optimal (162.159.192.1)',
    server: '162.159.192.1',
    port: 2408,
  ),
  WarpEndpointSpec(
    name: 'WARP Backup 1 (162.159.193.1)',
    server: '162.159.193.1',
    port: 1701,
  ),
  WarpEndpointSpec(
    name: 'WARP Port 500 (162.159.192.1)',
    server: '162.159.192.1',
    port: 500,
  ),
  WarpEndpointSpec(
    name: 'WARP Multi-Network (Domain)',
    server: 'engage.cloudflareclient.com',
    port: 2408,
  ),
];

String _yamlQuote(String value) {
  final escaped = value.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  return '"$escaped"';
}

String buildWarpClashYaml({
  required String privateKey,
  required String peerPublicKey,
  required String ipv4,
  required String ipv6,
  required List<int> reserved,
  bool amneziaWg = false,
  List<WarpEndpointSpec> endpoints = defaultWarpEndpoints,
}) {
  final cleanV4 = ipv4.split('/').first.trim();
  final cleanV6 = ipv6.split('/').first.trim();
  final resList = reserved.length >= 3
      ? reserved.take(3).toList()
      : const [0, 0, 0];
  final groupTitle = amneziaWg
      ? 'Cloudflare WARP AmneziaWG'
      : 'Cloudflare WARP';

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
      ..writeln('    type: wireguard')
      ..writeln('    server: ${_yamlQuote(ep.server)}')
      ..writeln('    port: ${ep.port}')
      ..writeln('    ip: ${_yamlQuote(cleanV4)}');
    if (cleanV6.isNotEmpty) {
      sb.writeln('    ipv6: ${_yamlQuote(cleanV6)}');
    }
    sb
      ..writeln('    private-key: ${_yamlQuote(privateKey)}')
      ..writeln('    public-key: ${_yamlQuote(peerPublicKey)}')
      ..writeln('    reserved: [${resList[0]}, ${resList[1]}, ${resList[2]}]')
      ..writeln('    udp: true')
      ..writeln('    mtu: 1280');
    if (amneziaWg) {
      sb
        ..writeln('    amnezia-wg-option:')
        ..writeln('      jc: 4')
        ..writeln('      jmin: 40')
        ..writeln('      jmax: 70')
        ..writeln('      s1: 0')
        ..writeln('      s2: 0')
        ..writeln('      h1: "1"')
        ..writeln('      h2: "2"')
        ..writeln('      h3: "3"')
        ..writeln('      h4: "4"');
    }
    sb
      ..writeln('    remote-dns-resolve: true')
      ..writeln('    dns:')
      ..writeln('      - 1.1.1.1')
      ..writeln('      - 1.0.0.1');
  }

  sb
    ..writeln('proxy-groups:')
    ..writeln('  - name: ${_yamlQuote(groupTitle)}')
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
    ..writeln('  - MATCH,$groupTitle');
  return sb.toString();
}

Future<Map<String, dynamic>> _requestWarpRegistration(
  Dio dio,
  Map<String, Object?> payload,
) async {
  const urls = [
    'https://api.cloudflareclient.com/v0a884/reg',
    'https://api.cloudflareclient.com/v0a1922/reg',
  ];
  Object? lastError;
  for (final url in urls) {
    try {
      final resp = await dio.post<Object?>(
        url,
        data: jsonEncode(payload),
        options: Options(
          headers: const {
            'Content-Type': 'application/json; charset=UTF-8',
            'Accept': 'application/json',
            'User-Agent': 'okhttp/3.12.1',
          },
          responseType: ResponseType.json,
        ),
      );
      final raw = resp.data;
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      if (raw is String && raw.trim().startsWith('{')) {
        return Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (e) {
      lastError = e;
    }
  }
  throw Exception('Cloudflare WARP registration failed: $lastError');
}

WarpGeneratedProfile _parseWarpRegistration(
  Map<String, dynamic> responseMap,
  X25519KeyPair keyPair, {
  bool amneziaWg = false,
}) {
  final config = responseMap['config'];
  if (config is! Map) {
    throw Exception('Cloudflare WARP response missing config');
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
  final peerPublicKey = firstPeer is Map
      ? (firstPeer['public_key']?.toString().trim() ?? '')
      : '';
  final clientId = config['client_id']?.toString() ?? '';

  if (ipv4.isEmpty || peerPublicKey.isEmpty) {
    throw Exception('Cloudflare WARP response missing interface or peer key');
  }

  final reserved = decodeWarpReservedBytes(clientId);
  final yamlContent = buildWarpClashYaml(
    privateKey: keyPair.privateKeyBase64,
    peerPublicKey: peerPublicKey,
    ipv4: ipv4,
    ipv6: ipv6,
    reserved: reserved,
    amneziaWg: amneziaWg,
  );

  return WarpGeneratedProfile(
    yamlBytes: Uint8List.fromList(utf8.encode(yamlContent)),
    yamlContent: yamlContent,
    ipv4: ipv4.split('/').first.trim(),
    ipv6: ipv6.split('/').first.trim(),
    reserved: reserved,
  );
}

Future<WarpGeneratedProfile> registerCloudflareWarpProfile({
  Dio? client,
  Random? rng,
  bool amneziaWg = false,
}) async {
  final keyPair = generateX25519KeyPair(rng);
  final dio =
      client ??
      Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 10),
        ),
      );
  final payload = <String, Object?>{
    'key': keyPair.publicKeyBase64,
    'install_id': '',
    'fcm_token': '',
    'tos': DateTime.now().toUtc().toIso8601String(),
    'model': 'PC',
    'type': 'Android',
    'locale': 'en_US',
  };
  try {
    final responseMap = await _requestWarpRegistration(dio, payload);
    return _parseWarpRegistration(responseMap, keyPair, amneziaWg: amneziaWg);
  } finally {
    if (client == null) {
      dio.close();
    }
  }
}
