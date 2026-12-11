import 'dart:io';

const int maxDartSniOverrideBytes = 4 * 1024 * 1024;

class SniOverrideResult {
  const SniOverrideResult({
    required this.config,
    required this.modifiedCount,
    required this.applied,
    required this.skippedOversized,
  });

  factory SniOverrideResult.unchanged(
    Map<String, dynamic> config, {
    bool skippedOversized = false,
  }) {
    return SniOverrideResult(
      config: config,
      modifiedCount: 0,
      applied: false,
      skippedOversized: skippedOversized,
    );
  }

  final Map<String, dynamic> config;
  final int modifiedCount;
  final bool applied;
  final bool skippedOversized;
}

String sanitizeSniOverrideHost(String raw) {
  var trimmed = raw.trim().toLowerCase();
  if (trimmed.endsWith('.')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  if (trimmed.isEmpty || trimmed.length > 253) {
    return '';
  }
  if (InternetAddress.tryParse(trimmed) != null) {
    return '';
  }
  final labels = trimmed.split('.');
  if (labels.length < 2) {
    return '';
  }
  for (final label in labels) {
    if (label.isEmpty || label.length > 63) {
      return '';
    }
    for (var i = 0; i < label.length; i++) {
      final code = label.codeUnitAt(i);
      final isLowerAlphaNum =
          (code >= 0x61 && code <= 0x7A) || (code >= 0x30 && code <= 0x39);
      if (isLowerAlphaNum) {
        continue;
      }
      if (code == 0x2D && i > 0 && i < label.length - 1) {
        continue;
      }
      return '';
    }
  }
  return trimmed;
}

bool _isExplicitTrue(Object? value) {
  if (value == true) {
    return true;
  }
  if (value is String) {
    return value.trim().toLowerCase() == 'true';
  }
  return false;
}

bool _isExplicitFalse(Object? value) {
  if (value == false) {
    return true;
  }
  if (value is String) {
    return value.trim().toLowerCase() == 'false';
  }
  return false;
}

Map<String, dynamic> _cloneStringMap(Map raw) => {
  for (final entry in raw.entries) entry.key.toString(): entry.value,
};

Map<String, dynamic> _withHostHeader(Map rawOpts, Object hostValue) {
  final opts = _cloneStringMap(rawOpts);
  final existingHeaders = opts['headers'];
  final headers = existingHeaders is Map
      ? _cloneStringMap(existingHeaders)
      : <String, dynamic>{};
  headers.removeWhere((key, _) => key.toLowerCase() == 'host');
  headers['Host'] = hostValue;
  opts['headers'] = headers;
  return opts;
}

(Object?, bool) _rewriteProxyItem(Object? item, String safeHost) {
  if (item is! Map) {
    return (item, false);
  }
  if (item['reality-opts'] != null) {
    return (item, false);
  }
  final proxyType = item['type']?.toString().trim().toLowerCase() ?? '';
  switch (proxyType) {
    case 'vless' || 'vmess':
      return _rewriteV2rayProxy(item, safeHost);
    case 'trojan' || 'hysteria2' || 'tuic' || 'anytls':
      return _rewriteTlsProxy(item, safeHost);
    default:
      return (item, false);
  }
}

Map<String, dynamic> _rewriteXhttpOpts(
  Map rawXhttpOpts,
  String safeHost, {
  required bool parentTls,
}) {
  final nextXhttp = _withHostHeader(rawXhttpOpts, safeHost);
  nextXhttp['host'] = safeHost;
  final downloadSettings = nextXhttp['download-settings'];
  if (downloadSettings is Map && downloadSettings['reality-opts'] == null) {
    final nextDownload = _withHostHeader(downloadSettings, safeHost);
    nextDownload['host'] = safeHost;
    final downloadHasTls =
        !_isExplicitFalse(nextDownload['tls']) &&
        (_isExplicitTrue(nextDownload['tls']) ||
            nextDownload['servername'] != null ||
            parentTls);
    if (downloadHasTls) {
      nextDownload['servername'] = safeHost;
      nextDownload['skip-cert-verify'] = true;
    }
    nextXhttp['download-settings'] = nextDownload;
  }
  return nextXhttp;
}

(Map<String, dynamic>, bool) _rewriteV2rayProxy(Map item, String safeHost) {
  final proxy = _cloneStringMap(item);
  var changed = false;
  final hasTls =
      !_isExplicitFalse(proxy['tls']) &&
      (_isExplicitTrue(proxy['tls']) || proxy['servername'] != null);
  if (hasTls) {
    proxy['servername'] = safeHost;
    proxy['skip-cert-verify'] = true;
    changed = true;
  }
  final wsOpts = proxy['ws-opts'];
  if (wsOpts is Map) {
    proxy['ws-opts'] = _withHostHeader(wsOpts, safeHost);
    changed = true;
  }
  final httpOpts = proxy['http-opts'];
  if (httpOpts is Map) {
    proxy['http-opts'] = _withHostHeader(httpOpts, <String>[safeHost]);
    changed = true;
  }
  final h2Opts = proxy['h2-opts'];
  if (h2Opts is Map) {
    final nextH2 = _cloneStringMap(h2Opts);
    nextH2['host'] = <String>[safeHost];
    proxy['h2-opts'] = nextH2;
    changed = true;
  }
  final xhttpOpts = proxy['xhttp-opts'];
  if (xhttpOpts is Map) {
    proxy['xhttp-opts'] = _rewriteXhttpOpts(
      xhttpOpts,
      safeHost,
      parentTls: hasTls,
    );
    changed = true;
  }
  return (proxy, changed);
}

(Map<String, dynamic>, bool) _rewriteTlsProxy(Map item, String safeHost) {
  final proxy = _cloneStringMap(item);
  proxy['sni'] = safeHost;
  proxy['skip-cert-verify'] = true;
  final wsOpts = proxy['ws-opts'];
  if (wsOpts is Map) {
    proxy['ws-opts'] = _withHostHeader(wsOpts, safeHost);
  }
  final httpOpts = proxy['http-opts'];
  if (httpOpts is Map) {
    proxy['http-opts'] = _withHostHeader(httpOpts, <String>[safeHost]);
  }
  final h2Opts = proxy['h2-opts'];
  if (h2Opts is Map) {
    final nextH2 = _cloneStringMap(h2Opts);
    nextH2['host'] = <String>[safeHost];
    proxy['h2-opts'] = nextH2;
  }
  final xhttpOpts = proxy['xhttp-opts'];
  if (xhttpOpts is Map) {
    proxy['xhttp-opts'] = _rewriteXhttpOpts(
      xhttpOpts,
      safeHost,
      parentTls: true,
    );
  }
  return (proxy, true);
}

SniOverrideResult applySniOverrideToRawConfig(
  Map<String, dynamic> rawConfig,
  String sniHost,
) {
  final nextConfig = Map<String, dynamic>.from(rawConfig)
    ..remove('x-sni-override');
  final safeHost = sanitizeSniOverrideHost(sniHost);
  if (safeHost.isEmpty) {
    return SniOverrideResult.unchanged(nextConfig);
  }
  final proxies = nextConfig['proxies'];
  if (proxies is! List) {
    return SniOverrideResult.unchanged(nextConfig);
  }
  var modifiedCount = 0;
  final nextProxies = <Object?>[];
  for (final item in proxies) {
    final (rewritten, changed) = _rewriteProxyItem(item, safeHost);
    if (changed) {
      modifiedCount++;
      nextProxies.add(rewritten);
    } else {
      nextProxies.add(item);
    }
  }
  nextConfig['proxies'] = nextProxies;
  return SniOverrideResult(
    config: nextConfig,
    modifiedCount: modifiedCount,
    applied: modifiedCount > 0,
    skippedOversized: false,
  );
}

Future<bool> exceedsDartSniOverrideLimit(
  String profilePath, {
  int maxBytes = maxDartSniOverrideBytes,
}) async {
  try {
    final file = File(profilePath);
    if (!await file.exists()) {
      return false;
    }
    return await file.length() > maxBytes;
  } catch (_) {
    return false;
  }
}
