import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/profiles/profile_qr_card.dart';
import 'package:fl_clash/views/profiles/profile_qr_sheet.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/test_app.dart';

void main() {
  setUpAll(() {
    globalState.packageInfo = PackageInfo(
      appName: 'FlClash',
      packageName: 'com.follow.clash',
      version: '0.9.106',
      buildNumber: '2027010101',
    );
  });

  group('Profile QR card helpers', () {
    test('sanitizes export filenames while keeping readable sub names', () {
      expect(
        profileQrExportFileName('Viettel VIP 4G'),
        'FlClash_QR_Viettel_VIP_4G.png',
      );
      expect(
        profileQrExportFileName('Gói 4G: Chính / Dự phòng?'),
        'FlClash_QR_Gói_4G_Chính_Dự_phòng.png',
      );
      expect(
        profileQrExportFileName('   ...   '),
        'FlClash_QR_Subscription.png',
      );
      final longName = profileQrExportFileName('A' * 90);
      expect(longName, startsWith('FlClash_QR_'));
      expect(longName, endsWith('.png'));
      expect(longName.length, lessThanOrEqualTo(63));
    });

    test('extracts clean host without leaking secret tokens or userinfo', () {
      expect(
        profileQrSafeHost(
          'https://user:pass@Sub.Example.VN/api/v1/subscribe?token=secret123#frag',
        ),
        'sub.example.vn',
      );
      expect(profileQrSafeHost('not a url'), '');
    });

    test('hides redundant host pill when display name equals host', () {
      expect(
        profileQrShouldShowHost(
          displayName: 'panel.automationgame.fun',
          host: 'panel.automationgame.fun',
          showHost: true,
        ),
        isFalse,
      );
      expect(
        profileQrShouldShowHost(
          displayName: '  PANEL.AUTOMATIONGAME.FUN  ',
          host: 'panel.automationgame.fun',
          showHost: true,
        ),
        isFalse,
      );
      expect(
        profileQrShouldShowHost(
          displayName: 'Viettel VIP 4G',
          host: 'panel.automationgame.fun',
          showHost: true,
        ),
        isTrue,
      );
      expect(
        profileQrShouldShowHost(
          displayName: 'Viettel VIP 4G',
          host: 'panel.automationgame.fun',
          showHost: false,
        ),
        isFalse,
      );
    });

    test('builds raw URL or Clash install-config URI with name', () {
      const url = 'https://sub.example.com/clash?token=abc';
      expect(
        profileQrPayload(url: url, label: 'VIP 4G', embedName: false),
        url,
      );
      final named = profileQrPayload(
        url: url,
        label: 'VIP 4G',
        embedName: true,
      );
      expect(named, startsWith('clash://install-config?'));
      final parsed = Uri.parse(named);
      expect(parsed.queryParameters['url'], url);
      expect(parsed.queryParameters['name'], 'VIP 4G');
    });

    test('formats dates with zero-padded day and month', () {
      expect(formatProfileQrDate(DateTime(2026, 3, 7)), '07/03/2026');
      expect(formatProfileQrDate(DateTime(2026, 12, 31)), '31/12/2026');
    });
  });

  group('ProfileQrSheet floating AlertDialog glass flows', () {
    const sampleProfile = Profile(
      id: 42,
      type: ProfileType.url,
      label: 'Viettel VIP 4G',
      url: 'https://sub.provider.vn/api/v1/client/subscribe?token=secret999',
      autoUpdateDuration: Duration(days: 1),
      subscriptionInfo: SubscriptionInfo(
        upload: 2 * 1024 * 1024 * 1024,
        download: 10 * 1024 * 1024 * 1024,
        total: 100 * 1024 * 1024 * 1024,
        expire: 1798675200,
      ),
    );

    ProviderContainer setupContainer(
      WidgetTester tester, {
      Size size = const Size(390, 844),
    }) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(viewSizeProvider.notifier).update((_) => size);
      return container;
    }

    testWidgets(
      'renders real Prism UI AlertDialog across all 3 LiquidGlass tiers without extra theme selector',
      (tester) async {
        for (final quality in const [
          null,
          LiquidGlassQuality.standard,
          LiquidGlassQuality.ultra,
        ]) {
          final container = setupContainer(tester, size: const Size(375, 812));
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: TestApp(
                themeMode: ThemeMode.dark,
                liquidGlass: quality,
                child: const ProfileQrSheet(profile: sampleProfile),
              ),
            ),
          );
          await tester.pump();
          final l10n = currentAppLocalizations;

          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.byType(ConnectedButtonGroup), findsNothing);
          expect(find.text('Viettel VIP 4G'), findsOneWidget);
          expect(find.text('sub.provider.vn'), findsAtLeastNWidgets(1));
          expect(find.textContaining('secret999'), findsNothing);
          expect(find.text(l10n.subQrTrafficLabel), findsOneWidget);
          expect(find.text(l10n.subQrExpireLabel), findsOneWidget);
          expect(find.text(l10n.close), findsOneWidget);
          expect(find.text(l10n.subQrSaveImage), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'opens via showProfileQrSheet as a floating AlertDialog over the active screen',
      (tester) async {
        final container = setupContainer(tester, size: const Size(390, 844));
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: TestApp(
              themeMode: ThemeMode.dark,
              liquidGlass: LiquidGlassQuality.ultra,
              child: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showProfileQrSheet(context, sampleProfile),
                    child: const Text('Open QR'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Open QR'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Viettel VIP 4G'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders Vietnamese ultra-glass AlertDialog on 360dp phone at 1.3x text scale without clipping',
      (tester) async {
        final container = setupContainer(tester, size: const Size(360, 800));
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: TestApp(
              locale: const Locale('vi'),
              themeMode: ThemeMode.dark,
              liquidGlass: LiquidGlassQuality.ultra,
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: const ProfileQrSheet(profile: sampleProfile),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('GÓI SUB'), findsOneWidget);
        expect(find.text('Đóng'), findsOneWidget);
        expect(find.text('Lưu ảnh QR'), findsOneWidget);
        expect(find.text('Dung lượng'), findsOneWidget);
        expect(find.text('Hạn dùng'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders ProfileQrPosterCard cleanly in all 3 glass modes for dark and light themes',
      (tester) async {
        for (final themeMode in const [ThemeMode.dark, ThemeMode.light]) {
          for (final mode in LiquidGlassMode.values) {
            final container = setupContainer(
              tester,
              size: const Size(420, 860),
            );
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: TestApp(
                  themeMode: themeMode,
                  child: Center(
                    child: SingleChildScrollView(
                      child: ProfileQrPosterCard(
                        displayName: 'panel.automationgame.fun',
                        qrData: 'https://panel.automationgame.fun/sub?t=1',
                        host: 'panel.automationgame.fun',
                        glassMode: mode,
                        showHost: true,
                        showPlanInfo: true,
                        embedName: false,
                        subscriptionInfo: sampleProfile.subscriptionInfo,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(find.byType(ProfileQrPosterCard), findsOneWidget);
            expect(find.text('panel.automationgame.fun'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'saves PNG via export poster overlay with sanitized filename and copies active payload',
      (tester) async {
        String? savedFileName;
        Uint8List? savedBytes;
        String? copiedText;
        LiquidGlassMode? capturedPosterMode;
        Size? capturedPosterSize;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copiedText = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        final container = setupContainer(tester, size: const Size(1200, 960));
        final fakePng = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: TestApp(
              themeMode: ThemeMode.dark,
              liquidGlass: LiquidGlassQuality.ultra,
              child: ProfileQrSheet(
                profile: sampleProfile,
                captureOverride: (key) async {
                  final poster = tester.widget<ProfileQrPosterCard>(
                    find.byType(ProfileQrPosterCard),
                  );
                  capturedPosterMode = poster.glassMode;
                  capturedPosterSize =
                      (key.currentContext!.findRenderObject()! as RenderBox)
                          .size;
                  return fakePng;
                },
                saveFileOverride: (name, bytes) async {
                  savedFileName = name;
                  savedBytes = bytes;
                  return Uri.file('/tmp/$name');
                },
              ),
            ),
          ),
        );
        await tester.pump();
        final l10n = currentAppLocalizations;

        await tester.tap(find.text(l10n.subQrSaveImage));
        await tester.pumpAndSettle();

        expect(capturedPosterMode, LiquidGlassMode.ultra);
        expect(capturedPosterSize, isNotNull);
        expect(capturedPosterSize!.width, ProfileQrPosterCard.cardWidth);
        expect(capturedPosterSize!.height, lessThan(700));
        expect(savedFileName, 'FlClash_QR_Viettel_VIP_4G.png');
        expect(savedBytes, fakePng);
        expect(find.byType(ProfileQrPosterCard), findsNothing);
        expect(find.text(l10n.subQrSavedFile), findsOneWidget);

        await tester.tap(find.text(l10n.copyLink));
        await tester.pump();
        expect(copiedText, sampleProfile.url);

        await tester.tap(find.text(l10n.subQrEmbedName));
        await tester.pump();

        await tester.tap(find.text(l10n.copyLink));
        await tester.pump();
        expect(copiedText, startsWith('clash://install-config?'));
        expect(
          Uri.parse(copiedText!).queryParameters['name'],
          'Viettel VIP 4G',
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
