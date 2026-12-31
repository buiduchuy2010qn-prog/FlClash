import 'dart:ffi' show Abi;

import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n_en.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/about_details_section.dart';
import 'package:fl_clash/views/about_update_card.dart';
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
      version: '0.9.102',
      buildNumber: '2026123023',
    );
  });

  group('About details helpers', () {
    test('formats platform labels, fingerprints, and install forms', () {
      final l10n = AppLocalizationsEn();
      expect(
        aboutPlatformLabel(os: ReleaseOs.android, abi: Abi.androidArm64),
        'Android · arm64',
      );
      expect(
        aboutPlatformLabel(os: ReleaseOs.windows, abi: Abi.windowsX64),
        'Windows · amd64',
      );
      expect(aboutShortFingerprint(aboutAndroidCertSha256), '598f9a01…5d81ce');
      expect(
        aboutInstallFormLabel(l10n, os: ReleaseOs.android),
        l10n.aboutInstallApk,
      );
      expect(
        aboutInstallFormLabel(
          l10n,
          os: ReleaseOs.windows,
          asset: (
            os: ReleaseOs.windows,
            arch: ReleaseArch.amd64,
            form: ReleaseForm.setup,
            extension: 'exe',
          ),
        ),
        l10n.aboutInstallSetup,
      );
      expect(
        aboutInstallFormLabel(l10n, os: ReleaseOs.windows),
        l10n.aboutInstallPortable,
      );
      expect(
        aboutReleaseTagUrl('0.9.102', builtTag: ''),
        'https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.102',
      );
    });

    test(
      'builds structured diagnostics with Android fingerprint and flags',
      () {
        final text = buildAboutDiagnosticsText(
          versionLabel: 'v0.9.102',
          buildNumber: '2026123023',
          platformLabel: 'Android · arm64',
          installModeLabel: 'Android APK',
          coreStatusLabel: 'Running',
          coreProcessLabel: 'Embedded JNI',
          channelLabel: 'Stable',
          isAndroid: true,
          developerMode: true,
          safeMode: false,
        );
        expect(text, contains('FlClash v0.9.102 (build 2026123023)'));
        expect(text, contains('Platform: Android · arm64 (Android APK)'));
        expect(text, contains('Core: Concord Rust (Running · Embedded JNI)'));
        expect(text, contains('Android V2 SHA-256: $aboutAndroidCertSha256'));
        expect(text, contains('Flags: Developer mode'));
      },
    );
  });

  group('AboutView upgraded layout and interactions', () {
    ProviderContainer setupContainer(
      WidgetTester tester, {
      Size size = const Size(1400, 1000),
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

    Future<void> expectAboutViewRendersCleanly(
      WidgetTester tester, {
      required Size size,
      required ThemeMode themeMode,
    }) async {
      final container = setupContainer(tester, size: size);
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(themeMode: themeMode, child: const AboutView()),
        ),
      );
      await tester.pump();
      final l10n = currentAppLocalizations;

      expect(find.byType(AboutRuntimeStrip), findsOneWidget);
      expect(find.byType(AboutQuickActionsRow), findsOneWidget);
      expect(find.text(l10n.aboutForkEdition), findsOneWidget);
      expect(find.text(l10n.aboutCoreConnected), findsAtLeastNWidgets(1));
      expect(find.text('#2026123023'), findsOneWidget);
      expect(find.text(l10n.updateChannel), findsOneWidget);
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 6; i++) {
        await tester.drag(scrollable, const Offset(0, -350));
        await tester.pump();
      }
      expect(find.text('Bùi Đức Huy'), findsOneWidget);
      expect(find.text('concord-net & chen08209'), findsOneWidget);
      expect(find.byType(AboutFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testWidgets(
      'renders runtime strip, quick actions, system info, and credits on desktop light',
      (tester) => expectAboutViewRendersCleanly(
        tester,
        size: const Size(1400, 1000),
        themeMode: ThemeMode.light,
      ),
    );

    testWidgets(
      'renders runtime strip, quick actions, system info, and credits on phone dark',
      (tester) => expectAboutViewRendersCleanly(
        tester,
        size: const Size(375, 812),
        themeMode: ThemeMode.dark,
      ),
    );

    testWidgets(
      'renders Vietnamese liquid glass AboutView on 360dp phone at 1.3x scale with aligned pills',
      (tester) async {
        final container = setupContainer(tester, size: const Size(360, 800));
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.connected;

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
                  child: const AboutView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Bản Fork Việt'), findsOneWidget);
        expect(find.text('Nhân xử lý'), findsAtLeastNWidgets(1));
        expect(find.text('Đang chạy'), findsAtLeastNWidgets(1));
        expect(find.text('OTA'), findsOneWidget);
        expect(find.text('#2026123023'), findsOneWidget);
        expect(find.text('Kiểm tra cập nhật'), findsOneWidget);
        expect(find.text('Trang tải'), findsOneWidget);
        expect(find.text('Nhật ký'), findsOneWidget);
        expect(find.text('Sao chép'), findsOneWidget);

        final versionPillHeight = tester
            .getSize(find.widgetWithText(AboutPill, 'v0.9.102'))
            .height;
        final licensePillHeight = tester
            .getSize(find.widgetWithText(AboutPill, 'GPL-3.0'))
            .height;
        expect(
          (versionPillHeight - licensePillHeight).abs(),
          lessThanOrEqualTo(1.5),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('copies diagnostics and unlocks Developer shortcut pill', (
      tester,
    ) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final container = setupContainer(tester, size: const Size(1400, 1000));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: AboutView()),
        ),
      );
      await tester.pump();
      final l10n = currentAppLocalizations;

      await tester.tap(find.text(l10n.aboutQuickCopy));
      await tester.pump();
      expect(copiedText, contains('FlClash v0.9.102 (build 2026123023)'));
      expect(copiedText, contains('Core: Concord Rust'));

      expect(container.read(appSettingProvider).developerMode, isFalse);
      final logo = find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage,
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(logo.first);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      expect(container.read(appSettingProvider).developerMode, isTrue);
      expect(
        find.widgetWithText(AboutPill, l10n.developerMode),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
