import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/exception.dart';
import 'package:fl_clash/common/preferences.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/request.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/preferences.dart';

class _StalledHttpClient extends Fake implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  String Function(Uri url)? findProxy;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      Completer<HttpClientRequest>().future;
}

class _HostAdapter implements HttpClientAdapter {
  _HostAdapter(this.byHost);

  final Map<String, ResponseBody Function()> byHost;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return byHost[options.uri.host]!();
  }

  @override
  void close({bool force = false}) {}
}

class _PathAdapter implements HttpClientAdapter {
  _PathAdapter(this.byPath);

  final Map<String, ResponseBody Function()> byPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = byPath[options.uri.path];
    return answer == null ? ResponseBody.fromString('', 404) : answer();
  }

  @override
  void close({bool force = false}) {}
}

class _UrlAdapter implements HttpClientAdapter {
  _UrlAdapter(this.byUrl);

  final Map<String, ResponseBody Function()> byUrl;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = byUrl['${options.uri.host}${options.uri.path}'];
    return answer == null ? ResponseBody.fromString('', 404) : answer();
  }

  @override
  void close({bool force = false}) {}
}

/// Answers the release list by its page and everything else with a 404.
class _PageAdapter implements HttpClientAdapter {
  _PageAdapter(this.byPage);

  final Map<String, ResponseBody Function()> byPage;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = options.uri.path.endsWith('/releases')
        ? byPage[options.uri.queryParameters['page'] ?? '1']
        : null;
    return answer == null ? ResponseBody.fromString('', 404) : answer();
  }

  @override
  void close({bool force = false}) {}
}

const _feed = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xml:lang="en-US">
  <id>tag:github.com,2008:https://github.com/owner/repo/releases</id>
  <link type="text/html" rel="alternate" href="https://github.com/owner/repo/releases"/>
  <link type="application/atom+xml" rel="self" href="https://github.com/owner/repo/releases.atom"/>
  <title>Release notes from repo</title>
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/owner/repo/releases/tag/v0.9.3"/>
    <title>v0.9.3</title>
    <content type="html">&lt;h3&gt;Features&lt;/h3&gt;</content>
  </entry>
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/owner/repo/releases/tag/v0.9.4-rs.2"/>
  </entry>
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/owner/repo/releases/tag/v0.9.4-pre.2%2B2"/>
  </entry>
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/owner/repo/releases/tag/v0.9.4-pre.1"/>
  </entry>
</feed>
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getTextResponseForUrl propagates the typed DioException', () async {
    // flutter_test's mocked HttpClient answers every request with HTTP 400,
    // which Dio surfaces as a badResponse DioException.
    await expectLater(
      request.getTextResponseForUrl('http://127.0.0.1/anything'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.badResponse,
        ),
      ),
    );
  });

  test('getFileResponseForUrl propagates the typed DioException', () async {
    await expectLater(
      request.getFileResponseForUrl('http://127.0.0.1/anything'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.badResponse,
        ),
      ),
    );
  });

  group('latestRelease', () {
    Request requestAnswering(Map<String, ResponseBody Function()> byHost) {
      return Request()..dio.httpClientAdapter = _HostAdapter(byHost);
    }

    test('reads the release from the API', () async {
      final request = requestAnswering({
        'api.github.com': () => ResponseBody.fromString(
          '{"tag_name":"v1.2.3","body":"notes"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      });

      expect(await request.latestRelease(), {
        'tag_name': 'v1.2.3',
        'body': 'notes',
      });
    });

    test(
      'falls back to the release page when the API is rate limited',
      () async {
        final request = requestAnswering({
          'api.github.com': () => ResponseBody.fromString('{}', 403),
          'github.com': () => ResponseBody.fromString(
            '',
            302,
            headers: {
              HttpHeaders.locationHeader: [
                'https://github.com/owner/repo/releases/tag/v1.2.4',
              ],
            },
          ),
        });

        expect(await request.latestRelease(), {'tag_name': 'v1.2.4'});
      },
    );

    test('reads the tag from the first of repeated Location headers', () async {
      final request = requestAnswering({
        'api.github.com': () => ResponseBody.fromString('{}', 403),
        'github.com': () => ResponseBody.fromString(
          '',
          302,
          headers: {
            HttpHeaders.locationHeader: [
              'https://github.com/owner/repo/releases/tag/v1.2.4',
              'https://github.com/owner/repo/releases/tag/v1.2.5',
            ],
          },
        ),
      });

      expect(await request.latestRelease(), {'tag_name': 'v1.2.4'});
    });

    test('fails instead of answering when neither endpoint does', () async {
      final request = requestAnswering({
        'api.github.com': () => ResponseBody.fromString('{}', 403),
        'github.com': () => ResponseBody.fromString('', 503),
      });

      await expectLater(request.latestRelease(), throwsA(isA<DioException>()));
    });
  });

  group('newestRelease', () {
    ResponseBody json(Object body, [int status = 200]) {
      return ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    Request requestAnswering(Map<String, ResponseBody Function()> byUrl) {
      return Request()..dio.httpClientAdapter = _UrlAdapter(byUrl);
    }

    Map<String, Object> listed(
      String tag, {
      bool draft = false,
      String? body,
      bool uploaded = true,
    }) {
      return {
        'tag_name': tag,
        'draft': draft,
        'body': ?body,
        'assets': [
          if (uploaded) {'name': updateChecksumsName(tag)},
          {'name': 'FlClash-${releaseVersionOfTag(tag)}-android-arm64.apk'},
        ],
      };
    }

    const api = 'api.github.com/repos/$repository/releases';
    const feed = 'github.com/$repository/releases.atom';

    test('stable reads only the latest release', () async {
      final request = requestAnswering({
        '$api/latest': () => json({'tag_name': 'v1.2.0'}),
        api: () => json([
          {'tag_name': 'v1.3.0-pre.1'},
        ]),
      });

      expect(await request.newestRelease(UpdateChannel.stable), {
        'tag_name': 'v1.2.0',
      });
    });

    test('pre takes the newest published release from the list', () async {
      final request = requestAnswering({
        api: () => json([
          listed('v1.3.0-rs.4', body: 'rs'),
          listed('v1.3.0-pre.9', draft: true),
          listed('v1.3.0-pre.2', body: 'pre 2'),
          listed('v1.3.0-pre.10', body: 'pre 10'),
          listed('v1.2.0', body: 'stable'),
        ]),
      });

      final release = await request.newestRelease(UpdateChannel.pre);

      expect(release['tag_name'], 'v1.3.0-pre.10');
      expect(release['body'], 'pre 10');
    });

    test('pre passes over the -rs.N tags of the Concord preview', () async {
      final request = requestAnswering({
        api: () => json([
          listed('v0.9.5-rs.3'),
          listed('v0.9.6-pre.1', body: 'pre 1'),
          listed('v0.9.5-rs.1'),
          listed('v0.9.5'),
        ]),
      });

      final release = await request.newestRelease(UpdateChannel.pre);

      expect(release['tag_name'], 'v0.9.6-pre.1');
      expect(release['body'], 'pre 1');
    });

    test('pre answers a stable release newer than every prerelease', () async {
      final request = requestAnswering({
        api: () => json([listed('v1.3.0-pre.2'), listed('v1.3.0')]),
      });

      expect(
        (await request.newestRelease(UpdateChannel.pre))['tag_name'],
        'v1.3.0',
      );
    });

    test(
      'pre looks past a full page with no published release on it',
      () async {
        final request = Request()
          ..dio.httpClientAdapter = _PageAdapter({
            '1': () =>
                json([for (var i = 1; i <= 100; i++) listed('v1.3.0-rs.$i')]),
            '2': () => json([listed('v1.3.0-pre.2')]),
          });

        expect(
          (await request.newestRelease(UpdateChannel.pre))['tag_name'],
          'v1.3.0-pre.2',
        );
      },
    );

    test('pre skips a release still uploading its files', () async {
      final request = requestAnswering({
        api: () => json([
          listed('v1.3.0-pre.3', uploaded: false),
          listed('v1.3.0-pre.2'),
        ]),
      });

      expect(
        (await request.newestRelease(UpdateChannel.pre))['tag_name'],
        'v1.3.0-pre.2',
      );
    });

    String published(String tag) {
      final uri = releaseAssetUri(tag, updateChecksumsName(tag));
      return '${uri.host}${uri.path}';
    }

    ResponseBody redirect() => ResponseBody.fromString('', 302);

    test('pre falls back to the feed when the API is rate limited', () async {
      final request = requestAnswering({
        api: () => json({'message': 'rate limited'}, 403),
        feed: () => ResponseBody.fromString(_feed, 200),
        published('v0.9.4-pre.2+2'): redirect,
        published('v0.9.4-pre.1'): redirect,
      });

      expect(await request.newestRelease(UpdateChannel.pre), {
        'tag_name': 'v0.9.4-pre.2+2',
      });
    });

    test('pre skips a feed tag whose release has no files yet', () async {
      final request = requestAnswering({
        api: () => json({'message': 'rate limited'}, 403),
        feed: () => ResponseBody.fromString(_feed, 200),
        published('v0.9.4-pre.1'): redirect,
      });

      expect(await request.newestRelease(UpdateChannel.pre), {
        'tag_name': 'v0.9.4-pre.1',
      });
    });

    const unnamed = ['nightly', 'v1.3.0-beta-1', 'v1.2.0+1'];

    test(
      'pre passes over a listed tag no release files are named after',
      () async {
        final request = requestAnswering({
          api: () => json([
            for (final tag in unnamed)
              {'tag_name': tag, 'draft': false, 'assets': <Object>[]},
            listed('v1.2.0-pre.2'),
          ]),
        });

        expect(
          (await request.newestRelease(UpdateChannel.pre))['tag_name'],
          'v1.2.0-pre.2',
        );
      },
    );

    String entryOf(String tag) =>
        '<entry><link rel="alternate" type="text/html" '
        'href="https://github.com/$repository/releases/tag/'
        '${Uri.encodeComponent(tag)}"/></entry>';

    String feedOf(List<String> tags) => [
      '<feed xmlns="http://www.w3.org/2005/Atom">',
      ...tags.map(entryOf),
      '</feed>',
    ].join('\n');

    test(
      'pre passes over a feed tag no release files are named after',
      () async {
        final request = requestAnswering({
          api: () => json({'message': 'rate limited'}, 403),
          feed: () => ResponseBody.fromString(
            feedOf([...unnamed, 'v1.2.0-pre.2']),
            200,
          ),
          published('v1.2.0-pre.2'): redirect,
        });

        expect(await request.newestRelease(UpdateChannel.pre), {
          'tag_name': 'v1.2.0-pre.2',
        });
      },
    );

    test(
      'pre looks past every feed tag whose release has no files yet',
      () async {
        final request = requestAnswering({
          api: () => json({'message': 'rate limited'}, 403),
          feed: () => ResponseBody.fromString(
            feedOf([for (var n = 5; n > 0; n--) 'v1.2.0-pre.$n']),
            200,
          ),
          published('v1.2.0-pre.1'): redirect,
        });

        expect(await request.newestRelease(UpdateChannel.pre), {
          'tag_name': 'v1.2.0-pre.1',
        });
      },
    );

    test('pre fails when neither the API nor the feed answers', () async {
      final request = requestAnswering({
        api: () => json({}, 403),
        feed: () => ResponseBody.fromString('', 503),
      });

      await expectLater(
        request.newestRelease(UpdateChannel.pre),
        throwsA(isA<DioException>()),
      );
    });
  });

  test('releaseTagsOfFeed reads every entry and decodes the tag', () {
    expect(releaseTagsOfFeed(_feed).toList(), [
      'v0.9.3',
      'v0.9.4-rs.2',
      'v0.9.4-pre.2+2',
      'v0.9.4-pre.1',
    ]);
  });

  group('downloadVerifiedRelease', () {
    final name = releaseAssetName(
      version: '1.2.3',
      os: ReleaseOs.android,
      arch: ReleaseArch.arm64,
      extension: 'apk',
    );
    final package = utf8.encode('package');
    final digest = sha256.convert(package).toString();
    late Directory directory;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('release');
    });

    tearDown(() => directory.delete(recursive: true));

    const release = '/$repository/releases/download/v1.2.3';
    final sumsPath = '$release/${updateChecksumsName('v1.2.3')}';

    Request requestAt(Map<String, ResponseBody Function()> byPath) {
      return Request()..releaseDio.httpClientAdapter = _PathAdapter(byPath);
    }

    Request requestServing(String sums, List<int> asset) {
      return requestAt({
        sumsPath: () => ResponseBody.fromString(sums, 200),
        '$release/$name': () => ResponseBody.fromBytes(asset, 200),
      });
    }

    Future<String> download(Request request) {
      return request.downloadVerifiedRelease(
        tag: 'v1.2.3',
        name: name,
        directory: directory.path,
      );
    }

    test('keeps a file matching the published digest', () async {
      final request = requestServing('$digest  $name\n', package);

      final path = await download(request);

      expect(await File(path).readAsBytes(), package);
    });

    test('refuses a file that does not match', () async {
      final request = requestServing('$digest  $name\n', utf8.encode('x'));

      await expectLater(
        download(request),
        throwsA(isA<ReleaseNotVerifiedException>()),
      );
    });

    test('reports an asset the listing does not name as missing', () async {
      final request = requestServing('$digest  other.apk\n', package);

      await expectLater(
        download(request),
        throwsA(isA<ReleaseFileMissingException>()),
      );
      expect(directory.listSync(), isEmpty);
    });

    test('reports a checksum file the release lacks as missing', () async {
      final request = requestAt({});

      await expectLater(
        download(request),
        throwsA(isA<ReleaseFileMissingException>()),
      );
    });

    test('reports an asset the release lacks as missing', () async {
      final request = requestAt({
        sumsPath: () => ResponseBody.fromString('$digest  $name\n', 200),
      });

      await expectLater(
        download(request),
        throwsA(
          isA<ReleaseFileMissingException>().having(
            (error) => error.name,
            'name',
            name,
          ),
        ),
      );
    });

    test('leaves any other failure as it was', () async {
      final request = requestAt({
        sumsPath: () => ResponseBody.fromString('', 503),
      });

      await expectLater(download(request), throwsA(isA<DioException>()));
    });
  });

  group('downloadTarget', () {
    test('sends a URL without credentials unchanged', () {
      final target = downloadTarget('https://example.com/a.yaml?x=1');

      expect(target.uri.toString(), 'https://example.com/a.yaml?x=1');
      expect(target.headers, isEmpty);
    });

    test('moves decoded credentials into the Authorization header', () {
      for (final url in [
        'https://me@mail.com:p:w@dav.example.com/dav/a.yaml',
        'https://me%40mail.com:p%3Aw@dav.example.com/dav/a.yaml',
      ]) {
        final target = downloadTarget(url);

        expect(target.uri.toString(), 'https://dav.example.com/dav/a.yaml');
        expect(
          target.headers[HttpHeaders.authorizationHeader],
          'Basic ${base64.encode(utf8.encode('me@mail.com:p:w'))}',
        );
      }
    });

    test('keeps credentials whose escapes do not decode as they are', () {
      for (final userInfo in ['me:p%', 'me:p%FF']) {
        final target = downloadTarget('https://$userInfo@dav.example.com/a');

        expect(
          target.headers[HttpHeaders.authorizationHeader],
          'Basic ${base64.encode(utf8.encode(userInfo))}',
        );
      }
    });
  });

  group('decompressUnlabeled', () {
    final yaml = utf8.encode('proxies: []\n');

    test('inflates a gzip or zlib body that arrived unlabeled', () {
      for (final codec in [gzip, zlib]) {
        final body = Uint8List.fromList(codec.encode(yaml));

        expect(decompressUnlabeled(body), yaml);
      }
    });

    test('leaves a plain body untouched', () {
      final body = Uint8List.fromList(yaml);

      expect(decompressUnlabeled(body), same(body));
    });

    test('keeps a body that only starts like gzip', () {
      final body = Uint8List.fromList([0x1f, 0x8b, 1, 2, 3]);

      expect(decompressUnlabeled(body), same(body));
    });

    Uint8List compressedZeros(int length) =>
        Uint8List.fromList(gzip.encode(Uint8List(length)));

    test('inflates a payload as large as a download may be', () {
      final body = compressedZeros(maxSubscriptionDownloadBytes);

      expect(
        decompressUnlabeled(body),
        hasLength(maxSubscriptionDownloadBytes),
      );
    });

    test('rejects a payload that inflates past the limit', () {
      final body = compressedZeros(maxSubscriptionDownloadBytes + 1);

      expect(() => decompressUnlabeled(body), throwsFormatException);
    });
  });

  testWidgets('a stalled download fails at the shared download deadline', (
    tester,
  ) async {
    late final Future<Response<String>> pending;
    HttpOverrides.runZoned(() {
      pending = Request().getTextResponseForUrl('http://127.0.0.1/stalled');
    }, createHttpClient: (_) => _StalledHttpClient());
    var settled = false;
    final outcome = expectLater(
      pending.whenComplete(() => settled = true),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.receiveTimeout,
        ),
      ),
    );

    await tester.pump(downloadTimeoutDuration - const Duration(seconds: 1));
    expect(settled, isFalse);
    await tester.pump(const Duration(seconds: 1));
    await outcome;
  });

  test('recreates the cached HTTP client when HttpOverrides changes', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    PackageInfo? savedInfo;
    try {
      savedInfo = globalState.packageInfo;
    } catch (_) {}
    addTearDown(() {
      if (savedInfo != null) {
        globalState.packageInfo = savedInfo;
      }
    });
    globalState.container = container;
    globalState.packageInfo = PackageInfo(
      appName: 'FlClash',
      packageName: 'com.follow.clash',
      version: '1.0.0',
      buildNumber: '1',
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) async {
      req.response.write('ok');
      await req.response.close();
    });
    final url = 'http://127.0.0.1:${server.port}/ping';
    final client = Request();

    await expectLater(
      client.getTextResponseForUrl(url),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'statusCode',
          HttpStatus.badRequest,
        ),
      ),
    );

    final bindingOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = bindingOverrides);
    expect((await client.getTextResponseForUrl(url)).data, 'ok');

    HttpOverrides.global = bindingOverrides;
    await expectLater(
      client.getTextResponseForUrl(url),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'statusCode',
          HttpStatus.badRequest,
        ),
      ),
    );
  });

  group('latestPlatformRelease and checkForUpdate', () {
    const windowsSetup = (
      os: ReleaseOs.windows,
      arch: ReleaseArch.amd64,
      form: ReleaseForm.setup,
      extension: 'exe',
    );
    const androidArm64 = (
      os: ReleaseOs.android,
      arch: ReleaseArch.arm64,
      form: null,
      extension: 'apk',
    );

    final releasesPayload = json.encode([
      {
        'tag_name': 'v0.9.68-pre.1',
        'draft': false,
        'prerelease': true,
        'assets': [
          {'name': 'FlClash-0.9.68-pre.1-windows-amd64-setup.exe'},
          {'name': 'FlClash-0.9.68-pre.1-android-arm64.apk'},
          {'name': 'FlClash-0.9.68-pre.1-SHA256SUMS'},
        ],
      },
      {
        'tag_name': 'v0.9.26',
        'draft': false,
        'prerelease': false,
        'assets': [
          {'name': 'FlClash-0.9.26-android-arm64.apk'},
          {'name': 'FlClash-0.9.26-SHA256SUMS'},
        ],
      },
      {
        'tag_name': 'v0.9.10',
        'draft': false,
        'prerelease': false,
        'assets': [
          {'name': 'FlClash-0.9.10-android-arm64.apk'},
          {'name': 'FlClash-0.9.10-windows-amd64-setup.exe'},
          {'name': 'FlClash-0.9.10-windows-amd64-portable.zip'},
          {'name': 'FlClash-0.9.10-SHA256SUMS'},
        ],
      },
    ]);

    test('selects the latest matching platform release and skips APK-only and '
        'prerelease tags', () async {
      final savedAsset = resolveSelfUpdateAsset;
      final savedOs = resolveCurrentReleaseOs;
      PackageInfo? savedInfo;
      try {
        savedInfo = globalState.packageInfo;
      } catch (_) {}
      addTearDown(() {
        resolveSelfUpdateAsset = savedAsset;
        resolveCurrentReleaseOs = savedOs;
        if (savedInfo != null) {
          globalState.packageInfo = savedInfo;
        }
      });

      final req = Request()
        ..dio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.path == '/repos/$repository/releases') {
            return ResponseBody.fromString(
              releasesPayload,
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{}', 404);
        });

      resolveSelfUpdateAsset = () => windowsSetup;
      resolveCurrentReleaseOs = () => ReleaseOs.windows;

      globalState.packageInfo = PackageInfo(
        appName: appName,
        packageName: packageName,
        version: '0.9.10',
        buildNumber: '1',
      );
      expect(await req.checkForUpdate(), isNull);

      globalState.packageInfo = PackageInfo(
        appName: appName,
        packageName: packageName,
        version: '0.9.9',
        buildNumber: '1',
      );
      final windowsUpdate = await req.checkForUpdate();
      expect(windowsUpdate?['tag_name'], 'v0.9.10');

      resolveSelfUpdateAsset = () => null;
      final portableWindows = await req.latestPlatformRelease(
        os: ReleaseOs.windows,
      );
      expect(portableWindows?['tag_name'], 'v0.9.10');

      resolveSelfUpdateAsset = () => androidArm64;
      resolveCurrentReleaseOs = () => ReleaseOs.android;
      final androidUpdate = await req.checkForUpdate();
      expect(androidUpdate?['tag_name'], 'v0.9.26');
    });

    test('verifies SHA256SUMS on redirect fallback and falls back to Atom when '
        'latest lacks checksums', () async {
      final savedAsset = resolveSelfUpdateAsset;
      final savedOs = resolveCurrentReleaseOs;
      PackageInfo? savedInfo;
      try {
        savedInfo = globalState.packageInfo;
      } catch (_) {}
      addTearDown(() {
        resolveSelfUpdateAsset = savedAsset;
        resolveCurrentReleaseOs = savedOs;
        if (savedInfo != null) {
          globalState.packageInfo = savedInfo;
        }
      });

      const sumsAndroid =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa  '
          'FlClash-0.9.26-android-arm64.apk\n';
      const sumsWindows =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb  '
          'FlClash-0.9.10-windows-amd64-setup.exe\n';
      const atomFeed =
          '<feed xmlns="http://www.w3.org/2005/Atom">'
          '<entry><link rel="alternate" type="text/html" '
          'href="https://github.com/$repository/releases/tag/v0.9.26"/></entry>'
          '<entry><link rel="alternate" type="text/html" '
          'href="https://github.com/$repository/releases/tag/v0.9.10"/></entry>'
          '</feed>';

      final req = Request()
        ..dio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.host == 'api.github.com') {
            return ResponseBody.fromString('{}', 403);
          }
          if (options.uri.path.endsWith('/releases.atom')) {
            return ResponseBody.fromString(atomFeed, 200);
          }
          return ResponseBody.fromString(
            '',
            302,
            headers: {
              HttpHeaders.locationHeader: [
                'https://github.com/$repository/releases/tag/v0.9.26',
              ],
            },
          );
        })
        ..releaseDio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.path ==
              '/$repository/releases/download/v0.9.10/'
                  'FlClash-0.9.10-SHA256SUMS') {
            return ResponseBody.fromString(sumsWindows, 200);
          }
          return ResponseBody.fromString('', 404);
        });

      resolveSelfUpdateAsset = () => windowsSetup;
      resolveCurrentReleaseOs = () => ReleaseOs.windows;
      final atomFallback = await req.latestPlatformRelease();
      expect(atomFallback?['tag_name'], 'v0.9.10');

      final redirectReq = Request()
        ..dio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.host == 'api.github.com') {
            return ResponseBody.fromString('{}', 403);
          }
          if (options.uri.path.endsWith('/releases.atom')) {
            return ResponseBody.fromString('', 404);
          }
          return ResponseBody.fromString(
            '',
            302,
            headers: {
              HttpHeaders.locationHeader: [
                'https://github.com/$repository/releases/tag/v0.9.26',
              ],
            },
          );
        })
        ..releaseDio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.path ==
              '/$repository/releases/download/v0.9.26/'
                  'FlClash-0.9.26-SHA256SUMS') {
            return ResponseBody.fromString(sumsAndroid, 200);
          }
          return ResponseBody.fromString('', 404);
        });

      expect(await redirectReq.latestPlatformRelease(), isNull);
      resolveSelfUpdateAsset = () => androidArm64;
      resolveCurrentReleaseOs = () => ReleaseOs.android;
      final androidFallback = await redirectReq.latestPlatformRelease();
      expect(androidFallback?['tag_name'], 'v0.9.26');
    });

    test(
      'paginates past Android-only releases and skips v0.9.68-pre.1',
      () async {
        final req = Request();
        final requestedPages = <int>[];
        req.dio.httpClientAdapter = _CaptureAdapter((options) {
          final page =
              int.tryParse(options.queryParameters['page']?.toString() ?? '') ??
              1;
          requestedPages.add(page);
          final body = switch (page) {
            1 => jsonEncode([
              for (var i = 0; i < 100; i++)
                {
                  'tag_name': 'v0.9.${160 - i}',
                  'draft': false,
                  'prerelease': false,
                  'assets': [
                    {'name': 'FlClash-0.9.${160 - i}-android-arm64.apk'},
                    {'name': updateChecksumsName('v0.9.${160 - i}')},
                  ],
                },
            ]),
            2 => jsonEncode([
              {
                'tag_name': 'nightly',
                'draft': false,
                'prerelease': false,
                'assets': [
                  {'name': 'FlClash-nightly-windows-amd64-setup.exe'},
                ],
              },
              {
                'tag_name': 'v0.9.68-pre.1',
                'draft': false,
                'prerelease': true,
                'assets': [
                  {'name': updateChecksumsName('v0.9.68-pre.1')},
                  {'name': 'FlClash-0.9.68-pre.1-windows-amd64-setup.exe'},
                ],
              },
              {
                'tag_name': 'v0.9.40',
                'draft': false,
                'prerelease': false,
                'assets': [
                  {'name': updateChecksumsName('v0.9.40')},
                  {'name': 'FlClash-0.9.40-windows-amd64-setup.exe'},
                ],
              },
            ]),
            _ => '[]',
          };
          return ResponseBody.fromString(
            body,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final release = await req.latestPlatformRelease(os: ReleaseOs.windows);
        expect(release?['tag_name'], 'v0.9.40');
        expect(requestedPages, [1, 2]);
      },
    );

    test(
      'newestOfAllReleases skips prereleases missing assets for target OS',
      () async {
        final req = Request();
        req.dio.httpClientAdapter = _CaptureAdapter((options) {
          final body = jsonEncode([
            {
              'tag_name': 'v1.4.0-pre.1',
              'draft': false,
              'prerelease': true,
              'assets': [
                {'name': updateChecksumsName('v1.4.0-pre.1')},
                {'name': 'FlClash-1.4.0-pre.1-android-arm64.apk'},
              ],
            },
            {
              'tag_name': 'v1.3.0-pre.2',
              'draft': false,
              'prerelease': true,
              'assets': [
                {'name': updateChecksumsName('v1.3.0-pre.2')},
                {'name': 'FlClash-1.3.0-pre.2-windows-amd64-setup.exe'},
              ],
            },
          ]);
          return ResponseBody.fromString(
            body,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final release = await req.newestOfAllReleases(os: ReleaseOs.windows);
        expect(release?['tag_name'], 'v1.3.0-pre.2');
      },
    );

    test('throws DioException when every GitHub endpoint fails', () async {
      final savedAsset = resolveSelfUpdateAsset;
      final savedOs = resolveCurrentReleaseOs;
      addTearDown(() {
        resolveSelfUpdateAsset = savedAsset;
        resolveCurrentReleaseOs = savedOs;
      });
      resolveSelfUpdateAsset = () => windowsSetup;
      resolveCurrentReleaseOs = () => ReleaseOs.windows;

      final req = Request()
        ..dio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.host == 'api.github.com') {
            return ResponseBody.fromString('{}', 403);
          }
          return ResponseBody.fromString('', 503);
        });

      await expectLater(
        req.latestPlatformRelease(),
        throwsA(isA<DioException>()),
      );
      await expectLater(req.checkForUpdate(), throwsA(isA<DioException>()));
    });

    test(
      'rate-limited latestPlatformRelease compares fallback and feed to pick '
      'newer single-platform patch release',
      () async {
        const atom =
            '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/$repository/releases/tag/v0.9.69"/>
  </entry>
  <entry>
    <link rel="alternate" type="text/html" href="https://github.com/$repository/releases/tag/v0.9.68"/>
  </entry>
</feed>
''';
        const sums68 =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa  '
            'FlClash-0.9.68-android-arm64.apk\n'
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb  '
            'FlClash-0.9.68-windows-amd64-setup.exe\n';
        const sums69 =
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc  '
            'FlClash-0.9.69-android-arm64.apk\n';

        final req = Request();
        req.dio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.host == 'api.github.com') {
            return ResponseBody.fromString('{"message":"rate limit"}', 403);
          }
          if (options.uri.path == '/$repository/releases/latest') {
            return ResponseBody.fromString(
              '',
              302,
              headers: {
                HttpHeaders.locationHeader: [
                  'https://github.com/$repository/releases/tag/v0.9.68',
                ],
              },
            );
          }
          if (options.uri.path == '/$repository/releases.atom') {
            return ResponseBody.fromString(atom, 200);
          }
          return ResponseBody.fromString('', 404);
        });
        req.releaseDio.httpClientAdapter = _CaptureAdapter((options) {
          if (options.uri.path.endsWith('/v0.9.68/FlClash-0.9.68-SHA256SUMS')) {
            return ResponseBody.fromString(sums68, 200);
          }
          if (options.uri.path.endsWith('/v0.9.69/FlClash-0.9.69-SHA256SUMS')) {
            return ResponseBody.fromString(sums69, 200);
          }
          return ResponseBody.fromString('', 404);
        });

        final androidRelease = await req.latestPlatformRelease(
          os: ReleaseOs.android,
        );
        expect(androidRelease?['tag_name'], 'v0.9.69');

        final windowsRelease = await req.latestPlatformRelease(
          os: ReleaseOs.windows,
        );
        expect(windowsRelease?['tag_name'], 'v0.9.68');
      },
    );
  });

  group('subscription device identity and routing', () {
    test(
      'getOrCreateDeviceHwid returns stable 32-hex ID across reloads',
      () async {
        await mockPreferences();
        final first = await preferences.getOrCreateDeviceHwid();
        expect(first, matches(RegExp(r'^[0-9a-f]{32}$')));

        await preferences.rebind();
        final second = await preferences.getOrCreateDeviceHwid();
        expect(second, first);
      },
    );

    test('getSubscriptionResponseForUrl uses directDio first and falls back to '
        'clashDio on network failure', () async {
      await mockPreferences();
      final req = Request();
      final capturedDirect = <Map<String, dynamic>>[];
      final capturedClash = <Map<String, dynamic>>[];

      req.directDio.httpClientAdapter = _CaptureAdapter((options) {
        capturedDirect.add(Map<String, dynamic>.from(options.headers));
        return ResponseBody.fromString('proxies: []', 200);
      });
      req.clashDio.httpClientAdapter = _CaptureAdapter((options) {
        capturedClash.add(Map<String, dynamic>.from(options.headers));
        return ResponseBody.fromString('proxies: []', 200);
      });

      final directRes = await req.getSubscriptionResponseForUrl(
        'https://sub.example.com/profile',
        hwid: '0123456789abcdef0123456789abcdef',
      );
      expect(utf8.decode(directRes.data!), 'proxies: []');
      expect(capturedDirect, hasLength(1));
      expect(capturedClash, isEmpty);
      expect(
        capturedDirect.single['x-hwid'],
        '0123456789abcdef0123456789abcdef',
      );
      expect(capturedDirect.single['x-device-os'], Platform.operatingSystem);

      req.allowProxyFallbackForTesting = true;
      req.directDio.httpClientAdapter = _FailingAdapter(
        DioExceptionType.connectionTimeout,
      );
      final fallbackRes = await req.getSubscriptionResponseForUrl(
        'https://sub.example.com/profile',
        hwid: '0123456789abcdef0123456789abcdef',
      );
      expect(utf8.decode(fallbackRes.data!), 'proxies: []');
      expect(capturedClash, hasLength(1));
      expect(
        capturedClash.single['x-hwid'],
        '0123456789abcdef0123456789abcdef',
      );
      expect(capturedClash.single['x-device-os'], Platform.operatingSystem);

      final releaseHeaders = <Map<String, dynamic>>[];
      req.dio.httpClientAdapter = _CaptureAdapter((options) {
        releaseHeaders.add(Map<String, dynamic>.from(options.headers));
        return ResponseBody.fromString(
          '{"tag_name":"v1.0.0"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      await req.latestRelease();
      expect(releaseHeaders.single.containsKey('x-hwid'), isFalse);
      expect(releaseHeaders.single.containsKey('x-device-os'), isFalse);
    });

    test('getSubscriptionResponseForUrl falls back to clashDio on HTML or '
        'badResponse', () async {
      await mockPreferences();
      final req = Request()..allowProxyFallbackForTesting = true;
      var clashCalls = 0;

      const portalHtml = '<html><body>Portal</body></html>';
      req.directDio.httpClientAdapter = _CaptureAdapter(
        (_) => ResponseBody.fromString(portalHtml, 200),
      );
      req.clashDio.httpClientAdapter = _CaptureAdapter((_) {
        clashCalls++;
        return ResponseBody.fromString('proxies: []', 200);
      });

      final htmlFallback = await req.getSubscriptionResponseForUrl(
        'https://sub.example.com/profile',
        hwid: '0123456789abcdef0123456789abcdef',
      );
      expect(utf8.decode(htmlFallback.data!), 'proxies: []');
      expect(clashCalls, 1);

      req.directDio.httpClientAdapter = _FailingAdapter(
        DioExceptionType.badResponse,
      );
      final badRespFallback = await req.getSubscriptionResponseForUrl(
        'https://sub.example.com/profile',
        hwid: '0123456789abcdef0123456789abcdef',
      );
      expect(utf8.decode(badRespFallback.data!), 'proxies: []');
      expect(clashCalls, 2);
    });
  });
}

class _CaptureAdapter implements HttpClientAdapter {
  _CaptureAdapter(this.onFetch);

  final ResponseBody Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FailingAdapter implements HttpClientAdapter {
  _FailingAdapter(this.type);

  final DioExceptionType type;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(requestOptions: options, type: type);
  }

  @override
  void close({bool force = false}) {}
}
