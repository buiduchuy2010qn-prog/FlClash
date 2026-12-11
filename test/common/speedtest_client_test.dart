import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

Future<HttpServer> _startLoopbackProxy(
  Future<void> Function(HttpRequest request) handler,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    try {
      await handler(request);
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  });
  return server;
}

void main() {
  HttpOverrides? bindingOverrides;

  setUp(() {
    bindingOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
  });

  tearDown(() {
    HttpOverrides.global = bindingOverrides;
  });

  test('rejects invalid mixed ports and formats proxy credentials', () async {
    final zeroPort = await runActiveProxySpeedtest(mixedPort: 0);
    expect(zeroPort.ok, isFalse);
    expect(zeroPort.error, contains('VPN proxy port is unavailable'));

    final highPort = await runActiveProxySpeedtest(mixedPort: 70000);
    expect(highPort.ok, isFalse);
    expect(highPort.error, contains('VPN proxy port is unavailable'));

    expect(formatSpeedtestProxy(7890), 'PROXY 127.0.0.1:7890');
    expect(
      formatSpeedtestProxy(7890, proxyCredential: 'host:secret'),
      'PROXY host:secret@127.0.0.1:7890',
    );
  });

  test('measures real throughput and TTFB over local loopback proxy', () async {
    final payload = Uint8List.fromList(List<int>.filled(128 * 1024, 65));
    var receivedHost = '';
    final server = await _startLoopbackProxy((request) async {
      receivedHost = request.headers.host ?? request.uri.host;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      request.response.statusCode = HttpStatus.ok;
      request.response.add(payload);
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));

    final result = await runActiveProxySpeedtest(
      mixedPort: server.port,
      proxyCredential: 'host:secret',
      endpoints: [Uri.parse('http://primary.speed.test/blob')],
      timeout: const Duration(seconds: 5),
    );

    expect(result.ok, isTrue);
    expect(receivedHost, 'primary.speed.test');
    expect(result.bytesDownloaded, payload.length);
    expect(result.ttfbMs, greaterThan(0));
    expect(result.duration, greaterThan(Duration.zero));
    expect(result.mbps, greaterThan(0));
    expect(Uri.parse(result.endpoint).host, 'primary.speed.test');
  });

  test('falls back to secondary endpoint on error or short body', () async {
    final fallbackPayload = Uint8List.fromList(List<int>.filled(32 * 1024, 66));
    final visited = <String>[];
    final server = await _startLoopbackProxy((request) async {
      final path = request.uri.path;
      visited.add(path);
      if (path == '/err') {
        request.response.statusCode = HttpStatus.serviceUnavailable;
        request.response.write('unavailable');
      } else if (path == '/tiny') {
        request.response.statusCode = HttpStatus.ok;
        request.response.add(Uint8List(512));
      } else {
        request.response.statusCode = HttpStatus.ok;
        request.response.add(fallbackPayload);
      }
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));

    final result = await runActiveProxySpeedtest(
      mixedPort: server.port,
      endpoints: [
        Uri.parse('http://primary.test/err'),
        Uri.parse('http://second.test/tiny'),
        Uri.parse('http://third.test/good'),
      ],
      timeout: const Duration(seconds: 5),
    );

    expect(visited, ['/err', '/tiny', '/good']);
    expect(result.ok, isTrue);
    expect(Uri.parse(result.endpoint).host, 'third.test');
    expect(result.bytesDownloaded, fallbackPayload.length);
  });

  test('caps downloaded bytes at maxBytes cleanly', () async {
    final chunk = Uint8List.fromList(List<int>.filled(16 * 1024, 67));
    final server = await _startLoopbackProxy((request) async {
      request.response.statusCode = HttpStatus.ok;
      for (var i = 0; i < 16; i++) {
        request.response.add(chunk);
        await request.response.flush();
      }
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));

    final result = await runActiveProxySpeedtest(
      mixedPort: server.port,
      maxBytes: 32 * 1024,
      endpoints: [Uri.parse('http://capped.test/stream')],
      timeout: const Duration(seconds: 5),
    );

    expect(result.ok, isTrue);
    expect(result.bytesDownloaded, greaterThanOrEqualTo(32 * 1024));
    expect(result.bytesDownloaded, lessThan(256 * 1024));
  });

  test('reports Timeout on stalled zero-byte response stream', () async {
    final hold = Completer<void>();
    final server = await _startLoopbackProxy((request) async {
      request.response.statusCode = HttpStatus.ok;
      await request.response.flush();
      await hold.future;
      await request.response.close();
    });
    addTearDown(() async {
      if (!hold.isCompleted) hold.complete();
      await server.close(force: true);
    });

    final result = await runActiveProxySpeedtest(
      mixedPort: server.port,
      endpoints: [Uri.parse('http://stalled.test/hang')],
      timeout: const Duration(milliseconds: 120),
    );

    expect(result.ok, isFalse);
    expect(result.bytesDownloaded, 0);
    expect(result.error, 'Timeout');
  });

  test('returns error when proxy port refuses connections', () async {
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final closedPort = probe.port;
    await probe.close();

    final result = await runActiveProxySpeedtest(
      mixedPort: closedPort,
      endpoints: [Uri.parse('http://offline.test/file')],
      timeout: const Duration(seconds: 2),
    );

    expect(result.ok, isFalse);
    expect(result.bytesDownloaded, 0);
    expect(result.error, isNotEmpty);
  });

  test(
    'aborts stalled stream immediately when cancel completes without retrying fallback',
    () async {
      final hold = Completer<void>();
      var requests = 0;
      final server = await _startLoopbackProxy((request) async {
        requests++;
        request.response.statusCode = HttpStatus.ok;
        await request.response.flush();
        await hold.future;
        await request.response.close();
      });
      addTearDown(() async {
        if (!hold.isCompleted) hold.complete();
        await server.close(force: true);
      });

      final cancel = Completer<void>();
      Timer(const Duration(milliseconds: 50), () {
        if (!cancel.isCompleted) cancel.complete();
      });
      final watch = Stopwatch()..start();
      final result = await runActiveProxySpeedtest(
        mixedPort: server.port,
        endpoints: [
          Uri.parse('http://first.cancel.test/hang'),
          Uri.parse('http://second.cancel.test/skip'),
        ],
        timeout: const Duration(seconds: 10),
        cancel: cancel.future,
      );
      watch.stop();

      expect(result.ok, isFalse);
      expect(result.error, 'Cancelled');
      expect(requests, 1);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    },
  );
}
