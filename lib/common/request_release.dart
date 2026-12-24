import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' show join;

final _feedLink = RegExp(r'<link\b[^>]*\bhref="([^"]+)"');

typedef _FallbackProbe = ({
  Map<String, dynamic>? release,
  String? latestTag,
  bool answered,
  DioException? error,
});

typedef _FeedProbe = ({
  Map<String, dynamic>? release,
  bool answered,
  DioException? error,
});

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

typedef SystemReleaseDownloader =
    Future<void> Function(
      Uri uri,
      String path, {
      required String title,
      required ProgressCallback onReceiveProgress,
      required CancelToken cancelToken,
    });

@visibleForTesting
SystemReleaseDownloader? systemReleaseDownloaderOverride;

class ReleaseDiscovery {
  ReleaseDiscovery({required this.dio, required this.releaseDio});

  static const _releasesPerPage = 100;
  static const _releasePages = 5;

  final Dio dio;
  final Dio releaseDio;

  Iterable<String> _candidates(Iterable<String> tags) =>
      releaseTagsNewestFirst(tags).where(namesReleaseFiles);

  List<String> _stableCandidates(Iterable<String> tags) {
    return [
      for (final tag in releaseTagsNewestFirst(tags))
        if (namesReleaseFiles(tag) &&
            !(ReleaseVersion.tryParse(tag)?.isPrerelease ?? true))
          tag,
    ];
  }

  bool _namesChecksums(List<dynamic> assets, String tag) {
    final name = updateChecksumsName(tag);
    return assets.any((asset) => asset is Map && asset['name'] == name);
  }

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

  Future<Map<String, dynamic>?> _fetchChecksumsCandidate(
    String tag, {
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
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
    return releaseSupportsPlatform(candidate, asset: asset, os: os)
        ? candidate
        : null;
  }

  Future<Map<String, dynamic>?> _latestPlatformReleaseFromApi({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    for (var page = 1; page <= _releasePages; page++) {
      final response = await dio.get<List<dynamic>>(
        'https://api.github.com/repos/$repository/releases',
        queryParameters: {'per_page': _releasesPerPage, 'page': page},
        options: Options(responseType: ResponseType.json),
      );
      final items = response.data ?? const [];
      final releases = <String, Map<String, dynamic>>{};
      for (final item in items) {
        if (item is! Map) continue;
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
          if (releaseSupportsPlatform(release, asset: asset, os: os)) {
            return release;
          }
        }
      }
      if (items.length < _releasesPerPage) {
        break;
      }
    }
    return null;
  }

  Future<_FallbackProbe> _latestPlatformReleaseFromFallback({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    String? latestTag;
    try {
      final fallback = await latestRelease();
      final tag = fallback['tag_name'];
      if (tag is! String ||
          tag.isEmpty ||
          !namesReleaseFiles(tag) ||
          (ReleaseVersion.tryParse(tag)?.isPrerelease ?? true)) {
        return (release: null, latestTag: null, answered: true, error: null);
      }
      latestTag = tag;
      if (fallback['assets'] case final List<dynamic> assets) {
        if (_namesChecksums(assets, tag) &&
            releaseSupportsPlatform(fallback, asset: asset, os: os)) {
          return (
            release: fallback,
            latestTag: latestTag,
            answered: true,
            error: null,
          );
        }
        return (
          release: null,
          latestTag: latestTag,
          answered: true,
          error: null,
        );
      }
      try {
        final candidate = await _fetchChecksumsCandidate(
          tag,
          asset: asset,
          os: os,
        );
        return (
          release: candidate,
          latestTag: latestTag,
          answered: true,
          error: null,
        );
      } on DioException catch (error) {
        final notFound = error.response?.statusCode == HttpStatus.notFound;
        return (
          release: null,
          latestTag: latestTag,
          answered: notFound,
          error: notFound ? null : error,
        );
      }
    } on DioException catch (error) {
      return (
        release: null,
        latestTag: latestTag,
        answered: false,
        error: error,
      );
    } on FormatException {
      return (
        release: null,
        latestTag: latestTag,
        answered: false,
        error: null,
      );
    }
  }

  Future<_FeedProbe> _latestPlatformReleaseFromFeed({
    String? skipTag,
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    try {
      final feed = await dio.get<String>(
        'https://github.com/$repository/releases.atom',
        options: Options(responseType: ResponseType.plain),
      );
      var answered = false;
      var triedAny = false;
      DioException? lastError;
      for (final feedTag in _stableCandidates(
        releaseTagsOfFeed(feed.data ?? ''),
      )) {
        if (feedTag == skipTag) continue;
        triedAny = true;
        try {
          final candidate = await _fetchChecksumsCandidate(
            feedTag,
            asset: asset,
            os: os,
          );
          if (candidate != null) {
            return (release: candidate, answered: true, error: null);
          }
          answered = true;
        } on DioException catch (error) {
          if (error.response?.statusCode == HttpStatus.notFound) {
            answered = true;
          } else {
            lastError = error;
          }
        }
      }
      final resolved = !triedAny || answered || lastError == null;
      return (
        release: null,
        answered: resolved,
        error: resolved ? null : lastError,
      );
    } on DioException catch (error) {
      return (release: null, answered: false, error: error);
    }
  }

  Map<String, dynamic>? _pickNewerRelease(
    Map<String, dynamic>? a,
    Map<String, dynamic>? b,
  ) {
    if (a == null) return b;
    if (b == null) return a;
    final va = switch (a['tag_name']) {
      final String tag => ReleaseVersion.tryParse(tag),
      _ => null,
    };
    final vb = switch (b['tag_name']) {
      final String tag => ReleaseVersion.tryParse(tag),
      _ => null,
    };
    if (va == null) return b;
    if (vb == null) return a;
    return vb > va ? b : a;
  }

  Future<Map<String, dynamic>?> latestPlatformRelease({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    final targetAsset = asset ?? (os == null ? selfUpdateAsset : null);
    final targetOs = os ?? asset?.os ?? currentReleaseOs;
    final DioException apiError;
    try {
      return await _latestPlatformReleaseFromApi(
        asset: targetAsset,
        os: targetOs,
      );
    } on DioException catch (error) {
      apiError = error;
      commonPrint.log(
        'latest platform release API failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    final fallback = await _latestPlatformReleaseFromFallback(
      asset: targetAsset,
      os: targetOs,
    );
    final feed = await _latestPlatformReleaseFromFeed(
      skipTag: fallback.answered ? fallback.latestTag : null,
      asset: targetAsset,
      os: targetOs,
    );
    final chosen = _pickNewerRelease(fallback.release, feed.release);
    if (chosen != null) {
      return chosen;
    }
    if (fallback.answered || feed.answered) {
      return null;
    }
    throw feed.error ?? fallback.error ?? apiError;
  }

  Future<Map<String, dynamic>?> newestOfAllReleases({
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
      if (filterPlatform) {
        return null;
      }
      throw const FormatException('No release in the list');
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
        final candidate = await _fetchChecksumsCandidate(
          tag,
          asset: asset,
          os: os,
        );
        if (candidate != null) {
          return candidate;
        }
      } on DioException {
        continue;
      }
    }
    if (filterPlatform) {
      return null;
    }
    throw const FormatException('No release in the feed');
  }

  /// The release page redirect answers once the hourly API quota is spent.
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
    final location = response.headers.firstValue(HttpHeaders.locationHeader);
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
    final partPath = '$path.part';
    await safeDeletePath(partPath);
    final uri = releaseAssetUri(tag, name);
    try {
      await _releaseFile(
        name,
        () => _downloadAndVerifyPart(
          uri: uri,
          name: name,
          partPath: partPath,
          expected: expected,
          onReceiveProgress: onReceiveProgress,
          onVerifying: onVerifying,
          cancelToken: cancelToken,
        ),
      );
      await File(partPath).replaceTarget(path);
      return path;
    } finally {
      await safeDeletePath(partPath);
    }
  }

  Future<void> _downloadAndVerifyPart({
    required Uri uri,
    required String name,
    required String partPath,
    required String expected,
    ProgressCallback? onReceiveProgress,
    void Function()? onVerifying,
    CancelToken? cancelToken,
  }) async {
    final downloader = systemReleaseDownloaderOverride ?? app?.downloadFile;
    if (downloader != null) {
      var fallback = false;
      try {
        await downloader(
          uri,
          partPath,
          title: name,
          onReceiveProgress: onReceiveProgress ?? (_, _) {},
          cancelToken: cancelToken ?? CancelToken(),
        );
        final staged = File(partPath);
        if (staged.existsSync() && staged.lengthSync() > 0) {
          onVerifying?.call();
          if (await fileSha256(partPath) == expected) {
            return;
          }
          commonPrint.log(
            'System download digest mismatch for $name, falling back to HTTP',
            logLevel: LogLevel.warning,
          );
        } else {
          commonPrint.log(
            'System download missing file for $name, falling back to HTTP',
            logLevel: LogLevel.warning,
          );
        }
        fallback = true;
      } on SystemDownloadException catch (error) {
        if (error.reason == HttpStatus.notFound ||
            (cancelToken?.isCancelled ?? false)) {
          rethrow;
        }
        commonPrint.log(
          'System download failed (${error.reason}), falling back to HTTP',
          logLevel: LogLevel.warning,
        );
        fallback = true;
      }
      if (fallback) {
        await safeDeletePath(partPath);
        try {
          await app?.clearDownloads();
        } catch (_) {}
      }
    }
    await releaseDio.downloadUri(
      uri,
      partPath,
      onReceiveProgress: onReceiveProgress,
      cancelToken: cancelToken,
    );
    onVerifying?.call();
    if (await fileSha256(partPath) != expected) {
      throw ReleaseNotVerifiedException(name);
    }
  }
}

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
