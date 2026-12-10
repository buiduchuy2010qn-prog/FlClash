import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/version_gate.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/version_gate.dart';
import 'package:fl_clash/widgets/version_gate_overlay.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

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
  });
}
