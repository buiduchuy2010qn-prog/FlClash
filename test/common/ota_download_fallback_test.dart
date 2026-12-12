import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/exception.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/request.dart';
import 'package:fl_clash/common/request_release.dart';
import 'package:flutter_test/flutter_test.dart';

class _MapAdapter implements HttpClientAdapter {
  _MapAdapter(this.routes);

  final Map<String, ResponseBody Function()> routes;
  final List<String> paths = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    final builder = routes[options.uri.path];
    if (builder != null) {
      return builder();
    }
    return ResponseBody.fromString('not found', 404);
  }

  @override
  void close({bool force = false}) {}
}

SystemReleaseDownloader _failingDownloader(
  int reason, {
  Future<void> Function(String path)? beforeThrow,
}) {
  return (
    uri,
    path, {
    required title,
    required onReceiveProgress,
    required cancelToken,
  }) async {
    if (beforeThrow != null) {
      await beforeThrow(path);
    }
    throw SystemDownloadException(reason);
  };
}

void main() {
  final name = releaseAssetName(
    version: '0.9.69',
    os: ReleaseOs.android,
    arch: ReleaseArch.arm64,
    extension: 'apk',
  );
  final payload = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2, 3, 4]);
  final digest = sha256.convert(payload).toString();
  const releasePrefix = '/$repository/releases/download/v0.9.69';
  final sumsPath = '$releasePrefix/${updateChecksumsName('v0.9.69')}';
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ota_fallback');
    systemReleaseDownloaderOverride = null;
  });

  tearDown(() async {
    systemReleaseDownloaderOverride = null;
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  });

  test('falls back to releaseDio when Android DownloadManager fails', () async {
    var systemAttempts = 0;
    systemReleaseDownloaderOverride = _failingDownloader(
      1004,
      beforeThrow: (path) async {
        systemAttempts++;
        await File(path).writeAsBytes(const [1, 2, 3]);
      },
    );
    final adapter = _MapAdapter({
      sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
      '$releasePrefix/$name': () => ResponseBody.fromBytes(payload, 200),
    });
    final req = Request()..releaseDio.httpClientAdapter = adapter;

    final path = await req.downloadVerifiedRelease(
      tag: 'v0.9.69',
      name: name,
      directory: dir.path,
    );

    expect(systemAttempts, 1);
    expect(adapter.paths, [sumsPath, '$releasePrefix/$name']);
    expect(await File(path).readAsBytes(), payload);
  });

  test('does not fall back when Android DownloadManager reports 404', () async {
    systemReleaseDownloaderOverride = _failingDownloader(HttpStatus.notFound);
    final adapter = _MapAdapter({
      sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
      '$releasePrefix/$name': () => ResponseBody.fromBytes(payload, 200),
    });
    final req = Request()..releaseDio.httpClientAdapter = adapter;

    await expectLater(
      req.downloadVerifiedRelease(
        tag: 'v0.9.69',
        name: name,
        directory: dir.path,
      ),
      throwsA(isA<ReleaseFileMissingException>()),
    );
    expect(adapter.paths, [sumsPath]);
  });

  test('does not fall back when DownloadManager fails after cancel', () async {
    final token = CancelToken();
    systemReleaseDownloaderOverride = _failingDownloader(
      1004,
      beforeThrow: (_) async => token.cancel('user'),
    );
    final adapter = _MapAdapter({
      sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
      '$releasePrefix/$name': () => ResponseBody.fromBytes(payload, 200),
    });
    final req = Request()..releaseDio.httpClientAdapter = adapter;

    await expectLater(
      req.downloadVerifiedRelease(
        tag: 'v0.9.69',
        name: name,
        directory: dir.path,
        cancelToken: token,
      ),
      throwsA(isA<SystemDownloadException>()),
    );
    expect(adapter.paths, [sumsPath]);
  });

  test(
    'falls back to releaseDio when DownloadManager leaves missing or corrupt part file',
    () async {
      for (final corruptBytes in <List<int>?>[
        null,
        const [9, 8, 7, 6],
      ]) {
        var systemAttempts = 0;
        systemReleaseDownloaderOverride =
            (
              uri,
              path, {
              required title,
              required onReceiveProgress,
              required cancelToken,
            }) async {
              systemAttempts++;
              if (corruptBytes != null) {
                await File(path).writeAsBytes(corruptBytes);
              }
            };
        final adapter = _MapAdapter({
          sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
          '$releasePrefix/$name': () => ResponseBody.fromBytes(payload, 200),
        });
        final req = Request()..releaseDio.httpClientAdapter = adapter;

        final path = await req.downloadVerifiedRelease(
          tag: 'v0.9.69',
          name: name,
          directory: dir.path,
        );

        expect(systemAttempts, 1);
        expect(adapter.paths, [sumsPath, '$releasePrefix/$name']);
        expect(await File(path).readAsBytes(), payload);
        expect(File('$path.part').existsSync(), isFalse);
        await File(path).delete();
      }
    },
  );

  test('reuses verified final APK on disk without re-downloading', () async {
    final finalFile = File('${dir.path}${Platform.pathSeparator}$name');
    await finalFile.writeAsBytes(payload);
    var systemAttempts = 0;
    systemReleaseDownloaderOverride =
        (
          uri,
          path, {
          required title,
          required onReceiveProgress,
          required cancelToken,
        }) async {
          systemAttempts++;
        };
    final adapter = _MapAdapter({
      sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
    });
    final req = Request()..releaseDio.httpClientAdapter = adapter;

    final path = await req.downloadVerifiedRelease(
      tag: 'v0.9.69',
      name: name,
      directory: dir.path,
    );

    expect(path, finalFile.path);
    expect(systemAttempts, 0);
    expect(adapter.paths, [sumsPath]);
    expect(File('$path.part').existsSync(), isFalse);
  });
}
