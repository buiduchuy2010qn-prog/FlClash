import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' show join;

class Request {
  static const _releasesPerPage = 100;
  static const _releasePages = 5;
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
  String? userAgent;

  ProviderReader? _read;

  void attach(ProviderReader read) {
    _read = read;
  }

  Request() {
    dio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    _clashDio = Dio();
    _clashDio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.findProxy = _findProxy;
        return client;
      },
    );
    directDio = Dio();
    directDio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.findProxy = (Uri _) => 'DIRECT';
        return client;
      },
    );
    releaseDio = Dio(BaseOptions(headers: {'User-Agent': browserUa}));
    releaseDio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        return HttpClient()
          ..badCertificateCallback = ((_, _, _) => false)
          ..findProxy = _findProxy;
      },
    );
  }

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

  static final _subSchemePattern = RegExp(
    r'(vless|vmess|trojan|ss|ssr|hysteria2|hy2|hysteria|tuic|wireguard|wg|anytls|mieru|sudoku)://',
    caseSensitive: false,
  );

  static bool _looksLikeDecodedSubscription(String text) {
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

  @visibleForTesting
  static bool looksLikeValidSubscriptionPayload(Uint8List? data) {
    if (data == null || data.isEmpty) return false;
    var text = utf8.decode(data, allowMalformed: true);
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
            'getSubscriptionResponseForUrl fallback error ${compactError(fallbackError)}',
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
    var status = response.statusCode ?? 0;
    if ((status == 401 || status == 403) &&
        !authToken.toLowerCase().startsWith('bearer ')) {
      response = await getWith('Bearer $authToken');
      status = response.statusCode ?? 0;
    }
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
    var status = response.statusCode ?? 0;
    if ((status == 401 || status == 403) &&
        !authToken.toLowerCase().startsWith('bearer ')) {
      response = await getWith('Bearer $authToken');
      status = response.statusCode ?? 0;
    }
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

  List<String> _stableCandidates(Iterable<String> tags) {
    return [
      for (final tag in releaseTagsNewestFirst(tags, appReleaseLine))
        if (namesReleaseFiles(tag) &&
            !(ReleaseVersion.tryParse(tag)?.isPrerelease ?? true))
          tag,
    ];
  }

  Future<Map<String, dynamic>?> latestPlatformRelease({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    final targetAsset = asset ?? (os == null ? selfUpdateAsset : null);
    final targetOs = os ?? asset?.os ?? currentReleaseOs;
    try {
      for (var page = 1; page <= _releasePages; page++) {
        final response = await dio.get<List<dynamic>>(
          'https://api.github.com/repos/$repository/releases',
          queryParameters: {'per_page': _releasesPerPage, 'page': page},
          options: Options(responseType: ResponseType.json),
        );
        final items = response.data ?? const [];
        final releases = <String, Map<String, dynamic>>{};
        for (final item in items) {
          if (item is! Map) {
            continue;
          }
          final release = Map<String, dynamic>.from(item);
          if (release['draft'] == true || release['prerelease'] == true) {
            continue;
          }
          final tag = release['tag_name'];
          if (tag is String && tag.isNotEmpty) {
            releases[tag] = release;
          }
        }
        for (final tag in _stableCandidates(releases.keys)) {
          final release = releases[tag]!;
          if (release case {
            'assets': final List<dynamic> assets,
          } when _namesChecksums(assets, tag)) {
            if (releaseSupportsPlatform(
              release,
              asset: targetAsset,
              os: targetOs,
            )) {
              return release;
            }
          }
        }
        if (items.length < _releasesPerPage) {
          break;
        }
      }
      return null;
    } on DioException catch (error) {
      commonPrint.log(
        'latest platform release API failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    String? latestTag;
    try {
      final fallback = await latestRelease();
      final tag = fallback['tag_name'];
      if (tag is String &&
          tag.isNotEmpty &&
          namesReleaseFiles(tag) &&
          !(ReleaseVersion.tryParse(tag)?.isPrerelease ?? true)) {
        latestTag = tag;
        if (fallback['assets'] is! List) {
          try {
            final sums = await releaseDio.getUri<String>(
              releaseAssetUri(tag, updateChecksumsName(tag)),
              options: Options(responseType: ResponseType.plain),
            );
            fallback['assets'] = [
              for (final name in releaseAssetNamesFromChecksums(
                sums.data ?? '',
              ))
                {'name': name},
            ];
          } on DioException {
            // Fall through to Atom feed below instead of aborting early.
          }
        }
        if (fallback['assets'] is List &&
            releaseSupportsPlatform(
              fallback,
              asset: targetAsset,
              os: targetOs,
            )) {
          return fallback;
        }
      }
    } on DioException {
      // Continue to Atom feed fallback.
    }
    try {
      final feed = await dio.get<String>(
        'https://github.com/$repository/releases.atom',
        options: Options(responseType: ResponseType.plain),
      );
      for (final feedTag in _stableCandidates(
        releaseTagsOfFeed(feed.data ?? ''),
      )) {
        if (feedTag == latestTag) {
          continue;
        }
        try {
          final sums = await releaseDio.getUri<String>(
            releaseAssetUri(feedTag, updateChecksumsName(feedTag)),
            options: Options(responseType: ResponseType.plain),
          );
          final candidate = <String, dynamic>{
            'tag_name': feedTag,
            'assets': [
              for (final name in releaseAssetNamesFromChecksums(
                sums.data ?? '',
              ))
                {'name': name},
            ],
          };
          if (releaseSupportsPlatform(
            candidate,
            asset: targetAsset,
            os: targetOs,
          )) {
            return candidate;
          }
        } on DioException {
          continue;
        }
      }
    } on DioException {
      return null;
    }
    return null;
  }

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

  Future<Map<String, dynamic>> newestRelease(UpdateChannel channel) {
    return switch (channel) {
      UpdateChannel.stable => latestRelease(),
      UpdateChannel.pre => newestOfAllReleases(),
    };
  }

  /// `releases/latest` never names a prerelease, so this reads the list. The
  /// feed answers without the hourly API quota but carries no release body,
  /// and holds only GitHub's ten newest entries, so each can be probed.
  Future<Map<String, dynamic>> newestOfAllReleases({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    final filterPlatform = asset != null || os != null;
    try {
      for (var page = 1; page <= _releasePages; page++) {
        final response = await dio.get<List<dynamic>>(
          'https://api.github.com/repos/$repository/releases',
          queryParameters: {'per_page': _releasesPerPage, 'page': page},
          options: Options(responseType: ResponseType.json),
        );
        final listed = response.data!;
        final releases = {
          for (final release in listed)
            if (release case {'draft': false, 'tag_name': final String tag})
              tag: release as Map<String, dynamic>,
        };
        for (final tag in _candidates(releases.keys)) {
          final release = releases[tag];
          if (release case {
            'assets': final List<dynamic> assets,
          } when _namesChecksums(assets, tag)) {
            if (!filterPlatform ||
                releaseSupportsPlatform(release, asset: asset, os: os)) {
              return release;
            }
          }
        }
        if (listed.length < _releasesPerPage) {
          break;
        }
      }
      throw FormatException('No ${appReleaseLine.name} release in the list');
    } on DioException catch (error) {
      commonPrint.log(
        'release list API failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    final response = await dio.get<String>(
      'https://github.com/$repository/releases.atom',
      options: Options(responseType: ResponseType.plain),
    );
    for (final tag in _candidates(releaseTagsOfFeed(response.data ?? ''))) {
      if (!filterPlatform) {
        if (await _hasChecksums(tag)) return {'tag_name': tag};
        continue;
      }
      try {
        final sums = await releaseDio.getUri<String>(
          releaseAssetUri(tag, updateChecksumsName(tag)),
          options: Options(responseType: ResponseType.plain),
        );
        final candidate = <String, dynamic>{
          'tag_name': tag,
          'assets': [
            for (final name in releaseAssetNamesFromChecksums(sums.data ?? ''))
              {'name': name},
          ],
        };
        if (releaseSupportsPlatform(candidate, asset: asset, os: os)) {
          return candidate;
        }
      } on DioException {
        continue;
      }
    }
    throw FormatException('No ${appReleaseLine.name} release in the feed');
  }

  Iterable<String> _candidates(Iterable<String> tags) =>
      releaseTagsNewestFirst(tags, appReleaseLine).where(namesReleaseFiles);

  bool _namesChecksums(List<dynamic> assets, String tag) {
    final name = updateChecksumsName(tag);
    return assets.any((asset) => asset is Map && asset['name'] == name);
  }

  /// The feed lists bare tags too, such as one whose release is still building.
  Future<bool> _hasChecksums(String tag) async {
    try {
      await dio.headUri<void>(
        releaseAssetUri(tag, updateChecksumsName(tag)),
        options: Options(
          followRedirects: false,
          validateStatus: (status) => status != null && status < 400,
        ),
      );
      return true;
    } on DioException catch (error) {
      if (error.response?.statusCode == HttpStatus.notFound) return false;
      rethrow;
    }
  }

  /// The release page redirect still answers once the hourly API quota is spent.
  Future<Map<String, dynamic>> latestRelease() async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'https://api.github.com/repos/$repository/releases/latest',
        options: Options(responseType: ResponseType.json),
      );
      return response.data!;
    } on DioException catch (error) {
      commonPrint.log(
        'latest release API failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    final response = await dio.get<void>(
      'https://github.com/$repository/releases/latest',
      options: Options(
        followRedirects: false,
        validateStatus: (status) => status != null && status < 400,
      ),
    );
    final location = response.headers.value(HttpHeaders.locationHeader);
    final segments = Uri.tryParse(location ?? '')?.pathSegments ?? const [];
    final tagIndex = segments.indexOf('tag') + 1;
    if (tagIndex == 0 || tagIndex >= segments.length) {
      throw FormatException('No release tag in the redirect', location);
    }
    return {'tag_name': segments[tagIndex]};
  }

  Future<String> downloadVerifiedRelease({
    required String tag,
    required String name,
    required String directory,
    ProgressCallback? onReceiveProgress,
    void Function()? onVerifying,
    CancelToken? cancelToken,
  }) async {
    final checksums = updateChecksumsName(tag);
    final sums = await _releaseFile(
      checksums,
      () => releaseDio.getUri<String>(
        releaseAssetUri(tag, checksums),
        options: Options(responseType: ResponseType.plain),
        cancelToken: cancelToken,
      ),
    );
    final expected = releaseChecksum(sums.data ?? '', name);
    if (expected == null) {
      throw ReleaseFileMissingException(name);
    }
    final path = join(directory, name);
    final existingFile = File(path);
    if (existingFile.existsSync() && existingFile.lengthSync() > 0) {
      onVerifying?.call();
      if (await fileSha256(path) == expected) {
        return path;
      }
      await safeDeletePath(path);
    }
    final uri = releaseAssetUri(tag, name);
    await _releaseFile(name, () async {
      if (app case final android?) {
        await android.downloadFile(
          uri,
          path,
          title: name,
          onReceiveProgress: onReceiveProgress ?? (_, _) {},
          cancelToken: cancelToken ?? CancelToken(),
        );
      } else {
        await releaseDio.downloadUri(
          uri,
          path,
          onReceiveProgress: onReceiveProgress,
          cancelToken: cancelToken,
        );
      }
    });
    onVerifying?.call();
    if (await fileSha256(path) != expected) {
      throw ReleaseNotVerifiedException(name);
    }
    return path;
  }
}

// DownloadManager reports an HTTP failure by its status code.
Future<T> _releaseFile<T>(String name, Future<T> Function() fetch) async {
  try {
    return await fetch();
  } on DioException catch (error) {
    if (error.response?.statusCode == HttpStatus.notFound) {
      throw ReleaseFileMissingException(name);
    }
    rethrow;
  } on SystemDownloadException catch (error) {
    if (error.reason == HttpStatus.notFound) {
      throw ReleaseFileMissingException(name);
    }
    rethrow;
  }
}

final request = Request();

final _feedLink = RegExp(r'<link\b[^>]*\bhref="([^"]+)"');

@visibleForTesting
Iterable<String> releaseTagsOfFeed(String feed) sync* {
  for (final match in _feedLink.allMatches(feed)) {
    final segments = Uri.tryParse(match[1]!)?.pathSegments ?? const [];
    final tagIndex = segments.indexOf('tag') + 1;
    if (tagIndex > 0 && tagIndex < segments.length) {
      yield segments[tagIndex];
    }
  }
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
  try {
    return Uint8List.fromList(codec.decode(bytes));
  } on FormatException {
    return bytes;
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

String _decodeUserInfo(String value) {
  try {
    return Uri.decodeComponent(value);
  } on ArgumentError {
    return value;
  }
}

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
    if (res.length >= 2) {
      return Uri.decodeComponent(res[1]);
    }
  }
  final fileNameKey = parameters.keys.firstWhere(
    (key) => key == 'filename',
    orElse: () => '',
  );
  if (fileNameKey.isEmpty) return null;
  return parameters[fileNameKey];
}
