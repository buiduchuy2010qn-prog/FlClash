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

  Future<(Map<String, dynamic>?, String?)> _latestPlatformReleaseFromFallback({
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
        return (null, null);
      }
      latestTag = tag;
      if (fallback['assets'] case final List<dynamic> assets) {
        if (_namesChecksums(assets, tag) &&
            releaseSupportsPlatform(fallback, asset: asset, os: os)) {
          return (fallback, latestTag);
        }
        return (null, latestTag);
      }
      try {
        final candidate = await _fetchChecksumsCandidate(
          tag,
          asset: asset,
          os: os,
        );
        if (candidate != null) {
          return (candidate, latestTag);
        }
      } on DioException {
        return (null, latestTag);
      }
    } on DioException {
      return (null, latestTag);
    } on FormatException {
      return (null, latestTag);
    }
    return (null, latestTag);
  }

  Future<Map<String, dynamic>?> _latestPlatformReleaseFromFeed({
    String? skipTag,
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    try {
      final feed = await dio.get<String>(
        'https://github.com/$repository/releases.atom',
        options: Options(responseType: ResponseType.plain),
      );
      for (final feedTag in _stableCandidates(
        releaseTagsOfFeed(feed.data ?? ''),
      )) {
        if (feedTag == skipTag) continue;
        try {
          final candidate = await _fetchChecksumsCandidate(
            feedTag,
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
    } on DioException {
      return null;
    }
    return null;
  }

  Future<Map<String, dynamic>?> latestPlatformRelease({
    SelfUpdateAsset? asset,
    ReleaseOs? os,
  }) async {
    final targetAsset = asset ?? (os == null ? selfUpdateAsset : null);
    final targetOs = os ?? asset?.os ?? currentReleaseOs;
    try {
      return await _latestPlatformReleaseFromApi(
        asset: targetAsset,
        os: targetOs,
      );
    } on DioException catch (error) {
      commonPrint.log(
        'latest platform release API failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    final (fallback, latestTag) = await _latestPlatformReleaseFromFallback(
      asset: targetAsset,
      os: targetOs,
    );
    if (fallback != null) {
      return fallback;
    }
    return _latestPlatformReleaseFromFeed(
      skipTag: latestTag,
      asset: targetAsset,
      os: targetOs,
    );
  }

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
    if (await fileSha256(path) != expected) {
      throw ReleaseNotVerifiedException(name);
    }
    return path;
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
