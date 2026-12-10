import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/common/common.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

class OverridesAwareAdapter implements HttpClientAdapter {
  OverridesAwareAdapter([this._createHttpClient]);

  final HttpClient Function()? _createHttpClient;
  HttpOverrides? _overrides;
  IOHttpClientAdapter? _inner;
  var _closed = false;

  IOHttpClientAdapter _adapter() {
    final current = HttpOverrides.current;
    final existing = _inner;
    if (existing != null && identical(_overrides, current)) {
      return existing;
    }
    existing?.close();
    _overrides = current;
    return _inner = IOHttpClientAdapter(createHttpClient: _createHttpClient);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    if (_closed) {
      throw StateError(
        "Can't establish connection after the adapter was closed.",
      );
    }
    return _adapter().fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {
    _closed = true;
    _inner?.close(force: force);
    _inner = null;
  }
}

const maxSubscriptionDownloadBytes = 128 * 1024 * 1024;

final class _DecompressionOverflow implements Exception {
  const _DecompressionOverflow();
}

final class _BoundedBytesSink implements Sink<List<int>> {
  _BoundedBytesSink(this.maxBytes);

  final int maxBytes;
  final BytesBuilder _builder = BytesBuilder(copy: false);

  Uint8List takeBytes() => _builder.takeBytes();

  @override
  void add(List<int> data) {
    if (_builder.length + data.length > maxBytes) {
      throw const _DecompressionOverflow();
    }
    _builder.add(data);
  }

  @override
  void close() {}
}

/// Some subscription servers send a gzip or zlib body without saying so in
/// Content-Encoding, which is the only signal dart:io decompresses on.
Uint8List decompressUnlabeled(Uint8List bytes) {
  final codec = switch (bytes) {
    [0x1f, 0x8b, ...] => gzip,
    [0x78, final flags, ...] when (0x78 << 8 | flags) % 31 == 0 => zlib,
    _ => null,
  };
  if (codec == null) {
    return bytes;
  }
  final sink = _BoundedBytesSink(maxSubscriptionDownloadBytes);
  try {
    codec.decoder.startChunkedConversion(sink)
      ..add(bytes)
      ..close();
    return sink.takeBytes();
  } on _DecompressionOverflow {
    throw const FormatException('Decompressed payload is too large');
  } on FormatException {
    return bytes;
  }
}

final _subSchemePattern = RegExp(
  r'(vless|vmess|trojan|ss|ssr|hysteria2|hy2|hysteria|tuic|wireguard|wg|anytls|mieru|sudoku)://',
  caseSensitive: false,
);

bool _looksLikeDecodedSubscription(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('<!doctype html') || lower.startsWith('<html')) {
    return false;
  }
  if (_subSchemePattern.hasMatch(trimmed)) return true;
  if (trimmed.contains('proxies:') ||
      trimmed.contains('proxy-providers:') ||
      trimmed.contains('"outbounds"') ||
      (trimmed.contains('[Interface]') && trimmed.contains('[Peer]'))) {
    return true;
  }
  return false;
}

bool looksLikeValidSubscriptionBody(Uint8List? data) {
  if (data == null || data.isEmpty) return false;
  final Uint8List raw;
  try {
    raw = decompressUnlabeled(data);
  } on FormatException {
    return false;
  }
  var text = utf8.decode(raw, allowMalformed: true);
  if (text.startsWith('\uFEFF')) {
    text = text.substring(1);
  }
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  if (_looksLikeDecodedSubscription(trimmed)) return true;
  final compact = trimmed.replaceAll(RegExp(r'\s+'), '');
  if (compact.length < 12) return false;
  final normalized = compact.replaceAll('-', '+').replaceAll('_', '/');
  final padded = normalized.padRight(
    normalized.length + ((4 - normalized.length % 4) % 4),
    '=',
  );
  try {
    final decoded = utf8.decode(base64.decode(padded), allowMalformed: true);
    return _looksLikeDecodedSubscription(decoded);
  } catch (_) {
    return false;
  }
}

/// dart:io turns [Uri.userInfo] into Basic credentials still percent-encoded.
@visibleForTesting
({Uri uri, Map<String, Object> headers}) downloadTarget(String url) {
  final uri = url.webUri ?? Uri.parse(url);
  if (uri.userInfo.isEmpty) {
    return (uri: uri, headers: const {});
  }
  final credentials = uri.userInfo.split(':').map(_decodeUserInfo).join(':');
  return (
    uri: uri.replace(userInfo: ''),
    headers: {
      HttpHeaders.authorizationHeader:
          'Basic ${base64.encode(utf8.encode(credentials))}',
    },
  );
}

String? _tryDecodeComponent(String value) {
  try {
    return Uri.decodeComponent(value);
  } on ArgumentError {
    return null;
  } on FormatException {
    return null;
  }
}

String _decodeUserInfo(String value) => _tryDecodeComponent(value) ?? value;

String? getFileNameForDisposition(String? disposition) {
  if (disposition == null) return null;
  final parseValue = HeaderValue.parse(disposition);
  final parameters = parseValue.parameters;
  final fileNamePointKey = parameters.keys.firstWhere(
    (key) => key == 'filename*',
    orElse: () => '',
  );
  if (fileNamePointKey.isNotEmpty) {
    final res = parameters[fileNamePointKey]?.split("''") ?? [];
    final decoded = res.length >= 2 ? _tryDecodeComponent(res[1]) : null;
    if (decoded != null) {
      return decoded;
    }
  }
  final fileNameKey = parameters.keys.firstWhere(
    (key) => key == 'filename',
    orElse: () => '',
  );
  if (fileNameKey.isEmpty) return null;
  return parameters[fileNameKey];
}
