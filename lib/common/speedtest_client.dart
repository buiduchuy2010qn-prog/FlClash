import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

const int minSpeedtestBytes = 4096;
const int defaultSpeedtestMaxBytes = 2 * 1024 * 1024;
const Duration defaultSpeedtestTimeout = Duration(seconds: 12);

final List<Uri> defaultSpeedtestEndpoints = List<Uri>.unmodifiable([
  Uri.parse('https://speed.cloudflare.com/__down?bytes=2097152'),
  Uri.parse('https://cachefly.cachefly.net/1mb.test'),
]);

@immutable
class ActiveSpeedtestResult {
  const ActiveSpeedtestResult({
    this.mbps = 0,
    this.ttfbMs = 0,
    this.bytesDownloaded = 0,
    this.duration = Duration.zero,
    this.endpoint = '',
    this.error = '',
  });

  final double mbps;
  final int ttfbMs;
  final int bytesDownloaded;
  final Duration duration;
  final String endpoint;
  final String error;

  bool get ok =>
      error.isEmpty && bytesDownloaded >= minSpeedtestBytes && mbps > 0;

  @override
  bool operator ==(Object other) =>
      other is ActiveSpeedtestResult &&
      other.mbps == mbps &&
      other.ttfbMs == ttfbMs &&
      other.bytesDownloaded == bytesDownloaded &&
      other.duration == duration &&
      other.endpoint == endpoint &&
      other.error == error;

  @override
  int get hashCode =>
      Object.hash(mbps, ttfbMs, bytesDownloaded, duration, endpoint, error);
}

String formatSpeedtestProxy(int mixedPort, {String proxyCredential = ''}) {
  final userInfo = proxyCredential.isNotEmpty ? '$proxyCredential@' : '';
  return 'PROXY ${userInfo}127.0.0.1:$mixedPort';
}

Future<ActiveSpeedtestResult> runActiveProxySpeedtest({
  required int mixedPort,
  String proxyCredential = '',
  int maxBytes = defaultSpeedtestMaxBytes,
  Duration timeout = defaultSpeedtestTimeout,
  List<Uri>? endpoints,
  Future<void>? cancel,
  HttpClient Function()? httpClientFactory,
}) async {
  if (mixedPort <= 0 || mixedPort > 65535) {
    return const ActiveSpeedtestResult(error: 'VPN proxy port is unavailable');
  }
  if (maxBytes < minSpeedtestBytes) {
    return const ActiveSpeedtestResult(
      error: 'Speedtest target byte count is too small',
    );
  }
  if (timeout <= Duration.zero) {
    return const ActiveSpeedtestResult(error: 'Speedtest timeout expired');
  }
  var cancelled = false;
  if (cancel != null) {
    unawaited(
      cancel.then((_) => cancelled = true, onError: (_, _) => cancelled = true),
    );
  }
  final targets = endpoints != null && endpoints.isNotEmpty
      ? endpoints
      : defaultSpeedtestEndpoints;
  final createClient = httpClientFactory ?? HttpClient.new;
  var lastEndpoint = '';
  var lastError = 'Speedtest failed';
  for (final endpoint in targets) {
    if (cancelled) {
      return ActiveSpeedtestResult(
        endpoint: lastEndpoint.isEmpty ? endpoint.toString() : lastEndpoint,
        error: 'Cancelled',
      );
    }
    lastEndpoint = endpoint.toString();
    final attempt = await _probeSpeedtestEndpoint(
      endpoint: endpoint,
      mixedPort: mixedPort,
      proxyCredential: proxyCredential,
      maxBytes: maxBytes,
      timeout: timeout,
      cancel: cancel,
      isCancelled: () => cancelled,
      createClient: createClient,
    );
    if (attempt.ok) {
      return attempt;
    }
    if (cancelled) {
      return ActiveSpeedtestResult(endpoint: lastEndpoint, error: 'Cancelled');
    }
    if (attempt.error.isNotEmpty) {
      lastError = attempt.error;
    }
  }
  return ActiveSpeedtestResult(endpoint: lastEndpoint, error: lastError);
}

Future<ActiveSpeedtestResult> _probeSpeedtestEndpoint({
  required Uri endpoint,
  required int mixedPort,
  required String proxyCredential,
  required int maxBytes,
  required Duration timeout,
  required Future<void>? cancel,
  required bool Function() isCancelled,
  required HttpClient Function() createClient,
}) async {
  final client = createClient();
  final stopwatch = Stopwatch()..start();
  final deadline = DateTime.now().add(timeout);
  var closed = false;
  void closeClient() {
    if (closed) return;
    closed = true;
    client.close(force: true);
  }

  if (cancel != null) {
    unawaited(
      cancel.then((_) => closeClient(), onError: (_, _) => closeClient()),
    );
  }
  try {
    if (isCancelled()) {
      return ActiveSpeedtestResult(
        endpoint: endpoint.toString(),
        error: 'Cancelled',
      );
    }
    client.connectionTimeout = timeout;
    client.findProxy = (_) =>
        formatSpeedtestProxy(mixedPort, proxyCredential: proxyCredential);
    final request = await client
        .getUrl(endpoint)
        .timeout(_remainingUntil(deadline));
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    final response = await request.close().timeout(_remainingUntil(deadline));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return ActiveSpeedtestResult(
        endpoint: endpoint.toString(),
        error: 'HTTP ${response.statusCode}',
      );
    }
    return await _measureResponseStream(
      response: response,
      endpoint: endpoint,
      maxBytes: maxBytes,
      deadline: deadline,
      stopwatch: stopwatch,
      cancel: cancel,
      isCancelled: isCancelled,
    );
  } on TimeoutException {
    return ActiveSpeedtestResult(
      endpoint: endpoint.toString(),
      error: isCancelled() ? 'Cancelled' : 'Timeout',
    );
  } on Object catch (error) {
    return ActiveSpeedtestResult(
      endpoint: endpoint.toString(),
      error: isCancelled() ? 'Cancelled' : error.toString(),
    );
  } finally {
    stopwatch.stop();
    closeClient();
  }
}

Duration _remainingUntil(DateTime deadline) {
  final left = deadline.difference(DateTime.now());
  return left.isNegative ? Duration.zero : left;
}

Future<ActiveSpeedtestResult> _measureResponseStream({
  required HttpClientResponse response,
  required Uri endpoint,
  required int maxBytes,
  required DateTime deadline,
  required Stopwatch stopwatch,
  required Future<void>? cancel,
  required bool Function() isCancelled,
}) async {
  var bytes = 0;
  var timedOut = false;
  var cancelled = isCancelled();
  int? ttfbMs;
  final completer = Completer<void>();
  late final StreamSubscription<List<int>> sub;
  final timer = Timer(_remainingUntil(deadline), () {
    if (!completer.isCompleted) {
      timedOut = true;
      unawaited(sub.cancel());
      completer.complete();
    }
  });
  sub = response.listen(
    (chunk) {
      if (chunk.isEmpty) {
        return;
      }
      ttfbMs ??= math.max(1, stopwatch.elapsedMilliseconds);
      final remaining = maxBytes - bytes;
      bytes += chunk.length > remaining ? remaining : chunk.length;
      if (bytes >= maxBytes && !completer.isCompleted) {
        unawaited(sub.cancel());
        completer.complete();
      }
    },
    onError: (Object error, StackTrace stackTrace) {
      if (!completer.isCompleted) {
        if (isCancelled() || cancelled) {
          cancelled = true;
          completer.complete();
        } else {
          completer.completeError(error, stackTrace);
        }
      }
    },
    onDone: () {
      if (!completer.isCompleted) {
        completer.complete();
      }
    },
    cancelOnError: true,
  );
  if (cancelled && !completer.isCompleted) {
    unawaited(sub.cancel());
    completer.complete();
  } else if (cancel != null) {
    unawaited(
      cancel.then(
        (_) {
          if (!completer.isCompleted) {
            cancelled = true;
            unawaited(sub.cancel());
            completer.complete();
          }
        },
        onError: (_, _) {
          if (!completer.isCompleted) {
            cancelled = true;
            unawaited(sub.cancel());
            completer.complete();
          }
        },
      ),
    );
  }
  try {
    await completer.future;
  } finally {
    timer.cancel();
    await sub.cancel();
  }
  if (cancelled || isCancelled()) {
    return ActiveSpeedtestResult(
      bytesDownloaded: bytes,
      ttfbMs: ttfbMs ?? 0,
      duration: stopwatch.elapsed,
      endpoint: endpoint.toString(),
      error: 'Cancelled',
    );
  }
  if (bytes < minSpeedtestBytes) {
    return ActiveSpeedtestResult(
      bytesDownloaded: bytes,
      ttfbMs: ttfbMs ?? 0,
      duration: stopwatch.elapsed,
      endpoint: endpoint.toString(),
      error: timedOut ? 'Timeout' : 'Insufficient payload ($bytes bytes)',
    );
  }
  final elapsedMicros = math.max(1, stopwatch.elapsedMicroseconds);
  final mbps = (bytes * 8.0) / elapsedMicros;
  return ActiveSpeedtestResult(
    mbps: mbps,
    ttfbMs: ttfbMs ?? math.max(1, stopwatch.elapsedMilliseconds),
    bytesDownloaded: bytes,
    duration: Duration(microseconds: elapsedMicros),
    endpoint: endpoint.toString(),
  );
}
