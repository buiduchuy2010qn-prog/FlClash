import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:fl_clash/common/request_http.dart';
import 'package:fl_clash/common/request_release.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

export 'request_http.dart'
    show
        decompressUnlabeled,
        downloadTarget,
        getFileNameForDisposition,
        maxSubscriptionDownloadBytes;
export 'request_release.dart' show releaseTagsOfFeed;

class Request {
  static const v2raySubscriptionUa = 'v2rayNG/1.10.0';

  late final Dio dio;
  late final Dio _clashDio;

  @visibleForTesting
  late final Dio directDio;

  @visibleForTesting
  Dio get clashDio => _clashDio;

  @visibleForTesting
  bool allowProxyFallbackForTesting = false;

  /// Refuses an untrusted certificate even with the certificate check turned
  /// off, because what it fetches is installed, on Windows as administrator.
  @visibleForTesting
  late final Dio releaseDio;
  late final ReleaseDiscovery _releases;
  String? userAgent;

  ProviderReader? _read;

  void attach(ProviderReader read) {
    _read = read;
  }

  Request() {
    dio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    dio.httpClientAdapter = OverridesAwareAdapter(_verifyingClient);
    _clashDio = Dio();
    _clashDio.httpClientAdapter = OverridesAwareAdapter(() {
      final client = HttpClient();
      client.badCertificateCallback = _allowSubscriptionCert;
      client.findProxy = (Uri uri) {
        client.userAgent = _defaultClashUa;
        return _findProxy(uri);
      };
      return client;
    });
    directDio = Dio();
    directDio.httpClientAdapter = OverridesAwareAdapter(() {
      final client = HttpClient();
      client.badCertificateCallback = _allowSubscriptionCert;
      client.findProxy = (Uri _) => 'DIRECT';
      return client;
    });
    releaseDio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    releaseDio.httpClientAdapter = OverridesAwareAdapter(_verifyingClient);
    _releases = ReleaseDiscovery(dio: dio, releaseDio: releaseDio);
  }

  bool _allowSubscriptionCert(X509Certificate cert, String host, int port) {
    final read = _read;
    if (read == null) return false;
    return FlClashHttpOverrides.allowBadCertificateForReader(
      read,
      cert,
      host,
      port,
    );
  }

  HttpClient _verifyingClient() => HttpClient()
    ..badCertificateCallback = ((_, _, _) => false)
    ..findProxy = _findProxy;

  String _findProxy(Uri uri) {
    final read = _read;
    if (read == null) {
      return 'DIRECT';
    }
    return FlClashHttpOverrides.findProxyForReader(read, uri);
  }

  static bool _hasHeaderIgnoreCase(Map<String, Object> headers, String key) {
    final target = key.toLowerCase();
    return headers.keys.any((k) => k.toLowerCase() == target);
  }

  @visibleForTesting
  static bool looksLikeValidSubscriptionPayload(Uint8List? data) =>
      looksLikeValidSubscriptionBody(data);

  String get _defaultClashUa {
    final override = userAgent;
    if (override != null && override.isNotEmpty) return override;
    try {
      return globalState.ua;
    } catch (_) {
      return appName;
    }
  }

  Future<Response<T>> _downloadWithClient<T>(
    Dio client,
    String url,
    ResponseType responseType, {
    Map<String, Object> extraHeaders = const {},
  }) {
    final target = downloadTarget(url);
    final headers = <String, Object>{...target.headers, ...extraHeaders};
    if (!_hasHeaderIgnoreCase(headers, HttpHeaders.userAgentHeader)) {
      headers[HttpHeaders.userAgentHeader] = _defaultClashUa;
    }
    final cancelToken = CancelToken();
    return client
        .getUri<T>(
          target.uri,
          options: Options(responseType: responseType, headers: headers),
          cancelToken: cancelToken,
          onReceiveProgress: (received, total) {
            if (received > maxSubscriptionDownloadBytes ||
                total > maxSubscriptionDownloadBytes) {
              cancelToken.cancel('response exceeds download size limit');
            }
          },
        )
        .timeout(
          downloadTimeoutDuration,
          onTimeout: () {
            cancelToken.cancel();
            throw DioException.receiveTimeout(
              timeout: downloadTimeoutDuration,
              requestOptions: RequestOptions(path: url),
            );
          },
        );
  }

  Future<Response<T>> _download<T>(String url, ResponseType responseType) {
    return _downloadWithClient<T>(_clashDio, url, responseType);
  }

  Future<Response<Uint8List>> _fetchSubscriptionWithHeaders(
    String url,
    Uri targetUri,
    Map<String, Object> extraHeaders,
  ) async {
    final hasProxyFallback =
        _findProxy(targetUri) != 'DIRECT' || allowProxyFallbackForTesting;
    try {
      final directRes = await _downloadWithClient<Uint8List>(
        directDio,
        url,
        ResponseType.bytes,
        extraHeaders: extraHeaders,
      );
      if (hasProxyFallback &&
          !looksLikeValidSubscriptionPayload(directRes.data)) {
        try {
          final proxyRes = await _downloadWithClient<Uint8List>(
            _clashDio,
            url,
            ResponseType.bytes,
            extraHeaders: extraHeaders,
          );
          if (looksLikeValidSubscriptionPayload(proxyRes.data)) {
            return proxyRes;
          }
        } catch (_) {}
      }
      return directRes;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || !hasProxyFallback) {
        rethrow;
      }
      return _downloadWithClient<Uint8List>(
        _clashDio,
        url,
        ResponseType.bytes,
        extraHeaders: extraHeaders,
      );
    }
  }

  Future<Response<Uint8List>> getSubscriptionResponseForUrl(
    String url, {
    String? hwid,
  }) async {
    final target = downloadTarget(url);
    final deviceHwid = hwid ?? await preferences.getOrCreateDeviceHwid();
    final hasCustomUa = _hasHeaderIgnoreCase(
      target.headers,
      HttpHeaders.userAgentHeader,
    );
    final baseHeaders = <String, Object>{
      'x-hwid': deviceHwid,
      'x-device-os': Platform.operatingSystem,
    };
    if (hasCustomUa) {
      try {
        return await _fetchSubscriptionWithHeaders(
          url,
          target.uri,
          baseHeaders,
        );
      } catch (e) {
        commonPrint.log(
          'getSubscriptionResponseForUrl error ${compactError(e)}',
          logLevel: LogLevel.warning,
        );
        rethrow;
      }
    }

    final v2rayHeaders = <String, Object>{
      ...baseHeaders,
      HttpHeaders.userAgentHeader: v2raySubscriptionUa,
      'Accept': '*/*',
    };
    Map<String, Object> buildClashHeaders() => <String, Object>{
      ...baseHeaders,
      HttpHeaders.userAgentHeader: _defaultClashUa,
    };

    try {
      final primary = await _fetchSubscriptionWithHeaders(
        url,
        target.uri,
        v2rayHeaders,
      );
      if (looksLikeValidSubscriptionPayload(primary.data)) {
        return primary;
      }
      try {
        final fallback = await _fetchSubscriptionWithHeaders(
          url,
          target.uri,
          buildClashHeaders(),
        );
        if (looksLikeValidSubscriptionPayload(fallback.data)) {
          return fallback;
        }
      } catch (_) {}
      return primary;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.badResponse) {
        try {
          return await _fetchSubscriptionWithHeaders(
            url,
            target.uri,
            buildClashHeaders(),
          );
        } catch (fallbackError) {
          commonPrint.log(
            'getSubscriptionResponseForUrl fallback failed: '
            '${compactError(fallbackError)}',
            logLevel: LogLevel.warning,
          );
          rethrow;
        }
      }
      commonPrint.log(
        'getSubscriptionResponseForUrl error ${compactError(e)}',
        logLevel: LogLevel.warning,
      );
      rethrow;
    } catch (e) {
      commonPrint.log(
        'getSubscriptionResponseForUrl error ${compactError(e)}',
        logLevel: LogLevel.warning,
      );
      rethrow;
    }
  }

  static const _portalTimeout = Duration(seconds: 12);

  Future<Response<T>> _sendPortalRequest<T>(
    Uri uri,
    Future<Response<T>> Function(Dio client, CancelToken cancelToken) call,
  ) async {
    Future<Response<T>> run(Dio client) {
      final cancelToken = CancelToken();
      return call(client, cancelToken).timeout(
        _portalTimeout,
        onTimeout: () {
          cancelToken.cancel();
          throw DioException.receiveTimeout(
            timeout: _portalTimeout,
            requestOptions: RequestOptions(path: uri.toString()),
          );
        },
      );
    }

    try {
      return await run(directDio);
    } on DioException catch (e) {
      final hasProxyFallback = _findProxy(uri) != 'DIRECT';
      final isNetworkFailure =
          e.type != DioExceptionType.badResponse &&
          e.type != DioExceptionType.cancel;
      if (!isNetworkFailure ||
          (!hasProxyFallback && !allowProxyFallbackForTesting)) {
        rethrow;
      }
      return run(_clashDio);
    }
  }

  Object? _decodeJsonPayload(Object? data) {
    if (data is Map || data is List) return data;
    if (data is String && data.trim().isNotEmpty) {
      try {
        return json.decode(data);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<Response<Object?>> _portalGetWithTokenRetry(
    Uri uri,
    String authToken,
  ) async {
    Future<Response<Object?>> getWith(String headerAuth) {
      return _sendPortalRequest<Object?>(
        uri,
        (client, cancelToken) => client.getUri<Object?>(
          uri,
          options: Options(
            responseType: ResponseType.json,
            headers: {
              'User-Agent': browserUa,
              'Accept': 'application/json',
              'Cache-Control': 'no-cache',
              'Authorization': headerAuth,
            },
            validateStatus: (code) => code != null && code < 600,
          ),
          cancelToken: cancelToken,
        ),
      );
    }

    var response = await getWith(authToken);
    final status = response.statusCode ?? 0;
    if ((status == 401 || status == 403) &&
        !authToken.toLowerCase().startsWith('bearer ')) {
      response = await getWith('Bearer $authToken');
    }
    return response;
  }

  Future<String> loginPlanPortal({
    required String origin,
    required String email,
    required String password,
  }) async {
    final normalizedOrigin = derivePortalOrigin(origin);
    if (normalizedOrigin == null) {
      throw const MessageException('Invalid portal URL');
    }
    final uri = Uri.parse('$normalizedOrigin/api/v1/passport/auth/login');
    final response = await _sendPortalRequest<Object?>(
      uri,
      (client, cancelToken) => client.postUri<Object?>(
        uri,
        data: {'email': email.trim(), 'password': password},
        options: Options(
          responseType: ResponseType.json,
          headers: {
            'User-Agent': browserUa,
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          validateStatus: (code) => code != null && code < 600,
        ),
        cancelToken: cancelToken,
      ),
    );
    final payload = _decodeJsonPayload(response.data);
    final status = response.statusCode ?? 0;
    final token = parsePortalLoginToken(payload);
    if (status >= 400 || token == null || token.isEmpty) {
      final message = parsePortalErrorMessage(payload);
      throw MessageException(message ?? 'HTTP $status');
    }
    return token;
  }

  Future<PortalSubscribeSnapshot> fetchPlanPortalStatus({
    required String origin,
    required String authToken,
  }) async {
    final normalizedOrigin = derivePortalOrigin(origin);
    if (normalizedOrigin == null) {
      throw const MessageException('Invalid portal URL');
    }
    final uri = Uri.parse('$normalizedOrigin/api/v1/user/getSubscribe');
    final response = await _portalGetWithTokenRetry(uri, authToken);
    final status = response.statusCode ?? 0;
    if (status == 401 || status == 403) {
      throw const PortalAuthExpiredException();
    }
    final payload = _decodeJsonPayload(response.data);
    if (status >= 400) {
      throw MessageException(
        parsePortalErrorMessage(payload) ?? 'HTTP $status',
      );
    }
    final snapshot = parsePortalSubscribeResponse(
      payload,
      origin: normalizedOrigin,
    );
    if (snapshot == null) {
      throw const MessageException('Empty subscription telemetry');
    }
    return snapshot;
  }

  Future<List<PortalActiveSession>> fetchPlanPortalActiveSessions({
    required String origin,
    required String authToken,
  }) async {
    final normalizedOrigin = derivePortalOrigin(origin);
    if (normalizedOrigin == null) {
      throw const MessageException('Invalid portal URL');
    }
    final uri = Uri.parse('$normalizedOrigin/api/v1/user/getActiveSession');
    final response = await _portalGetWithTokenRetry(uri, authToken);
    final status = response.statusCode ?? 0;
    if (status == 401 || status == 403) {
      throw const PortalAuthExpiredException();
    }
    final payload = _decodeJsonPayload(response.data);
    if (status >= 400) {
      throw MessageException(
        parsePortalErrorMessage(payload) ?? 'HTTP $status',
      );
    }
    return parsePortalActiveSessionsResponse(payload);
  }

  Future<Response<Uint8List>> getFileResponseForUrl(String url) async {
    try {
      return await _download<Uint8List>(url, ResponseType.bytes);
    } catch (e) {
      commonPrint.log(
        'getFileResponseForUrl error ${compactError(e)}',
        logLevel: LogLevel.warning,
      );
      rethrow;
    }
  }

  Future<Response<String>> getTextResponseForUrl(String url) async {
    try {
      return await _download<String>(url, ResponseType.plain);
    } catch (e) {
      commonPrint.log(
        'getTextResponseForUrl error ${compactError(e)}',
        logLevel: LogLevel.warning,
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> latestPlatformRelease({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) => _releases.latestPlatformRelease(asset: asset, os: os);

  /// Null when this build is current; throws when GitHub cannot be asked.
  Future<Map<String, dynamic>?> checkForUpdate([
    UpdateChannel channel = UpdateChannel.stable,
  ]) async {
    final release = switch (channel) {
      UpdateChannel.stable => await latestPlatformRelease(
        asset: selfUpdateAsset,
        os: currentReleaseOs,
      ),
      UpdateChannel.pre => await newestOfAllReleases(
        asset: selfUpdateAsset,
        os: currentReleaseOs,
      ),
    };
    if (release == null) {
      return null;
    }
    final tag = release['tag_name'] as String;
    final remoteVersion = tag.startsWith('v') ? tag.substring(1) : tag;
    final info = globalState.packageInfo;
    final remote = ReleaseVersion.tryParse(tag);
    final hasUpdate = switch (remote) {
      final r? => r > installedReleaseVersion(info.version),
      null => () {
        final hasBuild =
            remoteVersion.contains('+') || remoteVersion.contains('-vi.');
        final localVersion = hasBuild && info.buildNumber.isNotEmpty
            ? '${info.version}+${info.buildNumber}'
            : info.version;
        return compareVersions(remoteVersion, localVersion) > 0;
      }(),
    };
    if (!hasUpdate) {
      return null;
    }
    return release;
  }

  Future<Map<String, dynamic>> newestRelease(UpdateChannel channel) async {
    return switch (channel) {
      UpdateChannel.stable => await latestRelease(),
      UpdateChannel.pre =>
        await newestOfAllReleases() ??
            (throw const FormatException('No release in the feed')),
    };
  }

  Future<Map<String, dynamic>?> newestOfAllReleases({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) => _releases.newestOfAllReleases(asset: asset, os: os);

  Future<Map<String, dynamic>> latestRelease() => _releases.latestRelease();

  Future<String> downloadVerifiedRelease({
    required String tag,
    required String name,
    required String directory,
    ProgressCallback? onReceiveProgress,
    void Function()? onVerifying,
    CancelToken? cancelToken,
  }) => _releases.downloadVerifiedRelease(
    tag: tag,
    name: name,
    directory: directory,
    onReceiveProgress: onReceiveProgress,
    onVerifying: onVerifying,
    cancelToken: cancelToken,
  );
}

final request = Request();
