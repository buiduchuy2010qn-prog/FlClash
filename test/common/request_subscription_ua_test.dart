import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testFallbackUa = 'FlClash/v0.9.68 clash-verge';

  group('Request.getSubscriptionResponseForUrl v2rayNG UA parity', () {
    late HttpServer server;
    late List<String> seenUserAgents;
    late void Function(HttpRequest req) handler;
    HttpOverrides? bindingOverrides;

    setUp(() async {
      bindingOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      seenUserAgents = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) {
        seenUserAgents.add(
          req.headers.value(HttpHeaders.userAgentHeader) ?? '',
        );
        handler(req);
      });
    });

    tearDown(() async {
      HttpOverrides.global = bindingOverrides;
      await server.close(force: true);
    });

    test(
      'uses v2rayNG/1.10.0 first and accepts base64 share links in one call',
      () async {
        final shareLinks = base64.encode(
          utf8.encode(
            'vless://11111111-1111-1111-1111-111111111111@1.2.3.4:443?type=ws#VN-0d',
          ),
        );
        handler = (req) {
          req.response
            ..statusCode = HttpStatus.ok
            ..write(shareLinks)
            ..close();
        };

        final client = Request();
        final url = 'http://127.0.0.1:${server.port}/sub';
        final response = await client.getSubscriptionResponseForUrl(
          url,
          hwid: '0123456789abcdef0123456789abcdef',
        );

        expect(response.statusCode, HttpStatus.ok);
        expect(utf8.decode(response.data!), shareLinks);
        expect(seenUserAgents, [Request.v2raySubscriptionUa]);
      },
    );

    test(
      'falls back to FlClash UA when server rejects v2rayNG with 403',
      () async {
        const clashYaml =
            'proxies:\n  - {name: n1, type: socks5, server: 1.2.3.4, port: 1080}\n';
        handler = (req) {
          final ua = req.headers.value(HttpHeaders.userAgentHeader) ?? '';
          if (ua == Request.v2raySubscriptionUa) {
            req.response
              ..statusCode = HttpStatus.forbidden
              ..write('forbidden')
              ..close();
            return;
          }
          req.response
            ..statusCode = HttpStatus.ok
            ..write(clashYaml)
            ..close();
        };

        final client = Request()..userAgent = testFallbackUa;
        final url = 'http://127.0.0.1:${server.port}/sub';
        final response = await client.getSubscriptionResponseForUrl(
          url,
          hwid: '0123456789abcdef0123456789abcdef',
        );

        expect(response.statusCode, HttpStatus.ok);
        expect(utf8.decode(response.data!), clashYaml);
        expect(seenUserAgents, [Request.v2raySubscriptionUa, testFallbackUa]);
      },
    );

    test(
      'falls back to FlClash UA when v2rayNG returns HTML error page',
      () async {
        const clashYaml =
            'proxies:\n  - {name: n2, type: socks5, server: 1.2.3.4, port: 1080}\n';
        handler = (req) {
          final ua = req.headers.value(HttpHeaders.userAgentHeader) ?? '';
          if (ua == Request.v2raySubscriptionUa) {
            req.response
              ..statusCode = HttpStatus.ok
              ..write('<!DOCTYPE html><html><body>Clash only</body></html>')
              ..close();
            return;
          }
          req.response
            ..statusCode = HttpStatus.ok
            ..write(clashYaml)
            ..close();
        };

        final client = Request()..userAgent = testFallbackUa;
        final url = 'http://127.0.0.1:${server.port}/sub';
        final response = await client.getSubscriptionResponseForUrl(
          url,
          hwid: '0123456789abcdef0123456789abcdef',
        );

        expect(response.statusCode, HttpStatus.ok);
        expect(utf8.decode(response.data!), clashYaml);
        expect(seenUserAgents, [Request.v2raySubscriptionUa, testFallbackUa]);
      },
    );

    test(
      'accepts unlabeled gzip and zlib payloads in one call and decodes them',
      () async {
        const clashYaml =
            'proxies:\n  - {name: gz, type: socks5, server: 1.2.3.4, port: 1080}\n';
        for (final codec in [gzip, zlib]) {
          seenUserAgents.clear();
          final encoded = Uint8List.fromList(
            codec.encode(utf8.encode(clashYaml)),
          );
          handler = (req) {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(encoded)
              ..close();
          };

          final client = Request();
          final url = 'http://127.0.0.1:${server.port}/sub';
          final response = await client.getSubscriptionResponseForUrl(
            url,
            hwid: '0123456789abcdef0123456789abcdef',
          );

          expect(seenUserAgents, [Request.v2raySubscriptionUa]);
          expect(utf8.decode(decompressUnlabeled(response.data!)), clashYaml);
        }
      },
    );

    test(
      'looksLikeValidSubscriptionPayload rejects HTML and accepts Clash/v2ray '
      'and compressed payloads',
      () {
        expect(
          Request.looksLikeValidSubscriptionPayload(
            Uint8List.fromList(utf8.encode('<html>blocked</html>')),
          ),
          isFalse,
        );
        expect(
          Request.looksLikeValidSubscriptionPayload(
            Uint8List.fromList(utf8.encode('proxies:\n  - name: a\n')),
          ),
          isTrue,
        );
        expect(
          Request.looksLikeValidSubscriptionPayload(
            Uint8List.fromList(
              utf8.encode(
                base64.encode(utf8.encode('trojan://pass@1.2.3.4:443#t1')),
              ),
            ),
          ),
          isTrue,
        );
        expect(
          Request.looksLikeValidSubscriptionPayload(
            Uint8List.fromList(
              gzip.encode(utf8.encode('vless://id@1.2.3.4:443#v1')),
            ),
          ),
          isTrue,
        );
        expect(
          Request.looksLikeValidSubscriptionPayload(
            Uint8List.fromList(
              zlib.encode(
                utf8.encode(
                  base64.encode(utf8.encode('trojan://pass@1.2.3.4:443#t2')),
                ),
              ),
            ),
          ),
          isTrue,
        );
      },
    );
  });
}
