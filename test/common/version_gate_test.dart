import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/version_gate.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/version_gate.dart';
import 'package:fl_clash/widgets/version_gate_overlay.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_app.dart';

class _FakeCertificate implements X509Certificate {
  @override
  String get issuer => 'CN=Untrusted';

  @override
  String get subject => 'CN=raw.githubusercontent.com';

  @override
  DateTime get startValidity => DateTime(2026);

  @override
  DateTime get endValidity => DateTime(2027);

  @override
  Uint8List get der => Uint8List(0);

  @override
  String get pem => '';

  @override
  Uint8List get sha1 => Uint8List(0);
}

class _RecordingHttpClient extends Mock implements HttpClient {
  bool Function(X509Certificate, String, int)? badCertCallback;

  @override
  set badCertificateCallback(
    bool Function(X509Certificate cert, String host, int port)? callback,
  ) {
    badCertCallback = callback;
  }
}

class _PermissiveHttpOverrides extends HttpOverrides {
  _RecordingHttpClient? lastClient;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = _RecordingHttpClient();
    client.badCertificateCallback = (_, _, _) => true;
    lastClient = client;
    return client;
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.body);

  final String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(body, 200);
  }

  @override
  void close({bool force = false}) {}
}

class _FixedVersionGateNotifier extends VersionGateNotifier {
  _FixedVersionGateNotifier(this._initial);

  final VersionGateState _initial;
  var checkNowCalls = 0;

  @override
  VersionGateState build() => _initial;

  @override
  Future<void> checkNow() async {
    checkNowCalls++;
  }
}

void main() {
  group('VersionGateEvaluator', () {
    test('fails open when policy is null or minVersionCode is zero', () {
      expect(
        VersionGateEvaluator.isBlocked(currentVersionCode: 10, policy: null),
        isFalse,
      );
      expect(
        VersionGateEvaluator.isBlocked(
          currentVersionCode: 10,
          policy: VersionGatePolicy(
            minVersionCode: 0,
            latestVersion: '0.9.7',
            downloadUrl: '',
            message: '',
            fetchedAt: DateTime.now(),
          ),
        ),
        isFalse,
      );
    });

    test('blocks outdated builds and allows current or newer builds', () {
      final policy = VersionGatePolicy(
        minVersionCode: 2026120100,
        latestVersion: '1.0.0',
        downloadUrl: 'https://github.com/buiduchuy2010qn-prog/FlClash/releases',
        message: 'Update required',
        fetchedAt: DateTime.now(),
      );
      expect(
        VersionGateEvaluator.isBlocked(
          currentVersionCode: 2026110100,
          policy: policy,
        ),
        isTrue,
      );
      expect(
        VersionGateEvaluator.isBlocked(
          currentVersionCode: 2026120100,
          policy: policy,
        ),
        isFalse,
      );
      expect(
        VersionGateEvaluator.isBlocked(
          currentVersionCode: 2027010100,
          policy: policy,
        ),
        isFalse,
      );
    });

    test(
      'respects 6 hour cache TTL and fails open on network errors',
      () async {
        final now = DateTime(2026, 11, 24, 12);
        final fresh = VersionGatePolicy(
          minVersionCode: 100,
          latestVersion: '0.9.8',
          downloadUrl: '',
          message: '',
          fetchedAt: now.subtract(const Duration(hours: 5, minutes: 59)),
        );
        final stale = VersionGatePolicy(
          minVersionCode: 100,
          latestVersion: '0.9.8',
          downloadUrl: '',
          message: '',
          fetchedAt: now.subtract(const Duration(hours: 6)),
        );
        expect(fresh.isExpired(now: now), isFalse);
        expect(stale.isExpired(now: now), isTrue);

        final roundtrip = VersionGatePolicy.decodeCache(fresh.encodeCache());
        expect(roundtrip?.minVersionCode, 100);
        expect(roundtrip?.latestVersion, '0.9.8');

        final dio = Dio(
          BaseOptions(connectTimeout: const Duration(milliseconds: 50)),
        );
        final failed = await const VersionGateEvaluator().fetchPolicy(
          client: dio,
          url: 'http://127.0.0.1:1/nonexistent.json',
        );
        dio.close();
        expect(failed, isNull);
      },
    );

    test('separates android and windows platform policies', () {
      final raw = {
        'minVersionCode': 0,
        'latestVersion': '0.9.26',
        'downloadUrl': '',
        'message': '',
        'android': {
          'minVersionCode': 2026114616,
          'latestVersion': '0.9.26',
          'downloadUrl': 'https://example.com/android',
          'message': 'Android update',
        },
        'windows': {
          'minVersionCode': 2026112323,
          'latestVersion': '0.9.10',
          'downloadUrl': 'https://example.com/windows',
          'message': 'Windows update',
        },
      };

      final android = VersionGatePolicy.fromJson(raw, platform: 'android');
      final windows = VersionGatePolicy.fromJson(raw, platform: 'windows');
      final linux = VersionGatePolicy.fromJson(raw, platform: 'linux');

      expect(android?.latestVersion, '0.9.26');
      expect(android?.minVersionCode, 2026114616);
      expect(windows?.latestVersion, '0.9.10');
      expect(windows?.minVersionCode, 2026112323);
      expect(linux?.latestVersion, isEmpty);
      expect(linux?.minVersionCode, 0);
    });

    test('fetchPolicy decodes a platform-scoped JSON response', () async {
      final payload = json.encode({
        'android': {
          'minVersionCode': 2026121001,
          'latestVersion': '0.9.68',
          'downloadUrl': 'https://example.com/dl',
          'message': 'Please upgrade',
        },
      });
      final dio = Dio()..httpClientAdapter = _StubAdapter(payload);
      final policy = await const VersionGateEvaluator().fetchPolicy(
        client: dio,
        platform: 'android',
      );
      dio.close();

      expect(policy?.minVersionCode, 2026121001);
      expect(policy?.latestVersion, '0.9.68');
      expect(policy?.message, 'Please upgrade');
    });

    test('ignores remote fetchedAtMs while decodeCache honors it', () async {
      final fixedNow = DateTime(2026, 12, 30, 10, 0);
      final poisonedMs = DateTime(2099, 1, 1).millisecondsSinceEpoch;
      final payload = json.encode({
        'fetchedAtMs': poisonedMs,
        'android': {
          'minVersionCode': 2026121001,
          'latestVersion': '0.9.102',
          'downloadUrl': 'https://github.com/buiduchuy2010qn-prog/FlClash',
          'message': 'Upgrade',
          'fetchedAtMs': poisonedMs,
        },
      });
      final dio = Dio()..httpClientAdapter = _StubAdapter(payload);
      addTearDown(dio.close);

      final fetched = await const VersionGateEvaluator().fetchPolicy(
        client: dio,
        platform: 'android',
        now: fixedNow,
      );
      expect(fetched?.fetchedAt, fixedNow);

      final cachedAt = DateTime(2026, 12, 30, 8, 30);
      final encoded = VersionGatePolicy(
        minVersionCode: 2026121001,
        latestVersion: '0.9.102',
        downloadUrl: 'https://github.com/buiduchuy2010qn-prog/FlClash',
        message: 'Upgrade',
        fetchedAt: cachedAt,
      ).encodeCache();
      final decoded = VersionGatePolicy.decodeCache(encoded);
      expect(decoded?.fetchedAt, cachedAt);
    });

    test('createDefaultClient enforces TLS under permissive overrides', () {
      final overrides = _PermissiveHttpOverrides();
      HttpOverrides.runWithHttpOverrides(() {
        final dio = const VersionGateEvaluator().createDefaultClient();
        addTearDown(dio.close);
        final adapter = dio.httpClientAdapter as IOHttpClientAdapter;
        expect(adapter.createHttpClient, isNotNull);
        adapter.createHttpClient!();
        final callback = overrides.lastClient?.badCertCallback;
        expect(callback, isNotNull);
        expect(
          callback!(_FakeCertificate(), 'raw.githubusercontent.com', 443),
          isFalse,
        );
      }, overrides);
    });
  });

  group('VersionGateOverlay', () {
    testWidgets('shows blocking prompt when blocked and retries on tap', (
      tester,
    ) async {
      final fake = _FixedVersionGateNotifier(
        VersionGateState(
          blocked: true,
          policy: VersionGatePolicy(
            minVersionCode: 2026121002,
            latestVersion: '0.9.69',
            downloadUrl: 'https://github.com/buiduchuy2010qn-prog/FlClash',
            message: 'Required upgrade',
            fetchedAt: DateTime(2026, 12, 10),
          ),
        ),
      );
      await tester.pumpWidget(
        TestApp(
          overrides: [versionGateProvider.overrideWith(() => fake)],
          child: const VersionGateOverlay(child: Text('home-body')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('Required upgrade'), findsOneWidget);
      expect(find.text('v0.9.69'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('home-body'),
          matching: find.byType(ExcludeFocus),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Check again'));
      await tester.pump();
      expect(fake.checkNowCalls, 1);
    });

    testWidgets('renders child directly when not blocked', (tester) async {
      final fake = _FixedVersionGateNotifier(const VersionGateState());
      await tester.pumpWidget(
        TestApp(
          overrides: [versionGateProvider.overrideWith(() => fake)],
          child: const VersionGateOverlay(child: Text('home-body')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('home-body'), findsOneWidget);
      expect(find.text('Update Required'), findsNothing);
    });

    testWidgets('uses localized Vietnamese fallback text', (tester) async {
      addTearDown(() => loadAppLocalizations(const Locale('en')));
      final fake = _FixedVersionGateNotifier(
        VersionGateState(
          blocked: true,
          policy: VersionGatePolicy(
            minVersionCode: 2026121002,
            latestVersion: '0.9.69',
            downloadUrl: 'https://github.com/buiduchuy2010qn-prog/FlClash',
            message: '',
            fetchedAt: DateTime(2026, 12, 10),
          ),
        ),
      );
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('vi'),
          overrides: [versionGateProvider.overrideWith(() => fake)],
          child: const VersionGateOverlay(child: Text('home-body')),
        ),
      );
      await tester.pumpAndSettle();

      final vi = lookupAppLocalizations(const Locale('vi'));
      expect(find.text('Yêu cầu cập nhật'), findsOneWidget);
      expect(find.text(vi.updateRequiredDesc), findsOneWidget);
      expect(find.text('Tải xuống'), findsOneWidget);
      expect(find.text('Kiểm tra lại'), findsOneWidget);
    });

    test('resolveTrustedDownloadUri allows only trusted HTTPS fork hosts', () {
      const fallback =
          'https://github.com/buiduchuy2010qn-prog/FlClash/releases';
      const allowed = [
        'https://github.com/buiduchuy2010qn-prog/FlClash',
        'https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest',
        'https://buiduchuy2010qn-prog.github.io/FlClash/',
        'https://buiduchuy2010qn-prog.github.io/FlClash/download',
      ];
      for (final url in allowed) {
        expect(
          VersionGateOverlay.resolveTrustedDownloadUri(url).toString(),
          url,
        );
      }

      const rejected = [
        '',
        'http://github.com/buiduchuy2010qn-prog/FlClash/releases',
        'https://evil.example/buiduchuy2010qn-prog/FlClash',
        'https://github.com/buiduchuy2010qn-prog/FlClash-evil/releases',
        'https://buiduchuy2010qn-prog.github.io/FlClash-evil',
        'https://github.com/buiduchuy2010qn-prog/FlClash/../other/repo',
        'https://user@github.com/buiduchuy2010qn-prog/FlClash/releases',
        'https://github.com:8443/buiduchuy2010qn-prog/FlClash/releases',
      ];
      for (final url in rejected) {
        expect(
          VersionGateOverlay.resolveTrustedDownloadUri(url).toString(),
          fallback,
        );
      }
    });

    testWidgets('download button falls back to trusted URL', (tester) async {
      final launched = <Uri>[];
      final previous = VersionGateOverlay.launchDownload;
      VersionGateOverlay.launchDownload = (uri) async {
        launched.add(uri);
        return true;
      };
      addTearDown(() => VersionGateOverlay.launchDownload = previous);

      final fake = _FixedVersionGateNotifier(
        VersionGateState(
          blocked: true,
          policy: VersionGatePolicy(
            minVersionCode: 2026121002,
            latestVersion: '0.9.102',
            downloadUrl: 'http://evil.example/fake.apk',
            message: 'Required upgrade',
            fetchedAt: DateTime(2026, 12, 30),
          ),
        ),
      );
      await tester.pumpWidget(
        TestApp(
          overrides: [versionGateProvider.overrideWith(() => fake)],
          child: const VersionGateOverlay(child: Text('home-body')),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Download'));
      await tester.pump();
      expect(launched, [
        Uri.parse('https://github.com/buiduchuy2010qn-prog/FlClash/releases'),
      ]);
    });
  });
}
