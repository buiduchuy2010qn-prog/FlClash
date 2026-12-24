import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/about_update_card.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status_builtin.dart';
import 'package:fl_clash/views/profiles/add.dart';
import 'package:fl_clash/views/theme_wallpaper.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod/misc.dart' show Override;

import '../helpers/app_paths.dart';
import '../helpers/host_scaffold.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

// dart format off
final _samplePngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);
// dart format on

class _RecordingWarpProfilesAction extends ProfilesAction {
  var warpCalls = 0;
  WarpTransportMode? lastMode;

  @override
  Future<WarpGeneratedProfile?> addCloudflareWarpProfile({
    WarpTransportMode mode = WarpTransportMode.wireguard,
    Future<WarpGeneratedProfile> Function()? register,
  }) async {
    warpCalls++;
    lastMode = mode;
    return null;
  }
}

Future<void> _waitUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 50 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}

Future<ProviderContainer> _pumpView(
  WidgetTester tester, {
  required Widget child,
  List<Override> overrides = const [],
}) async {
  const size = Size(480, 960);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(TestProfiles.new),
      packageIconSourceProvider.overrideWithValue(null),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = size;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(locale: const Locale('en'), child: child),
    ),
  );
  await tester.pump();
  return container;
}

void main() {
  late Directory homeDir;

  setUpAll(() {
    globalState.packageInfo = PackageInfo(
      appName: 'FlClash',
      packageName: 'com.follow.clash',
      version: '0.9.68',
      buildNumber: '1',
    );
  });

  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
    homeDir = await Directory.systemTemp.createTemp('wave_b_widgets');
    await useAppPaths(homeDir);
  });

  tearDown(() async {
    if (await homeDir.exists()) {
      await homeDir.delete(recursive: true);
    }
  });

  testWidgets('ThemeWallpaperSection picks, switches quality, and clears', (
    tester,
  ) async {
    final container = await _pumpView(
      tester,
      child: HostScaffold(
        body: ListView(
          children: [
            ThemeWallpaperSection(onPickImage: () async => _samplePngBytes),
          ],
        ),
      ),
    );
    await tester.runAsync(pumpEventQueue);
    await tester.pump();

    expect(find.text('Custom App Wallpaper'), findsOneWidget);
    expect(find.text('Choose Wallpaper Image'), findsOneWidget);
    expect(find.text('Reset Default Background'), findsNothing);
    expect(find.text('Ultra Original 8K (7680p)'), findsOneWidget);

    await tester.tap(find.text('Ultra Original 8K (7680p)'));
    await _waitUntil(
      tester,
      () =>
          container.read(wallpaperProvider).quality == WallpaperQuality.ultra8k,
    );
    expect(container.read(wallpaperProvider).quality, WallpaperQuality.ultra8k);

    await tester.tap(find.text('Choose Wallpaper Image'));
    await _waitUntil(
      tester,
      () => container.read(wallpaperProvider).hasWallpaper,
    );
    expect(container.read(wallpaperProvider).hasWallpaper, isTrue);
    expect(find.text('Reset Default Background'), findsOneWidget);
    expect(find.text('Readability Overlay'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);

    await tester.tap(find.text('Reset Default Background'));
    await _waitUntil(
      tester,
      () => !container.read(wallpaperProvider).hasWallpaper,
    );
    expect(container.read(wallpaperProvider).hasWallpaper, isFalse);
    expect(find.text('Reset Default Background'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutView swaps check button for OTA progress card states', (
    tester,
  ) async {
    final container = await _pumpView(tester, child: const AboutView());

    expect(find.text('Check for updates'), findsOneWidget);
    expect(find.byType(AboutUpdateProgressCard), findsNothing);

    final download = container.read(updateDownloadStateProvider.notifier);
    download.value = const UpdateDownloading(
      'v0.9.69',
      received: 5 * 1024 * 1024,
      total: 10 * 1024 * 1024,
      speedBytesPerSec: 1024 * 1024,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(AboutUpdateProgressCard), findsOneWidget);
    expect(find.text('Downloading update'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('0.9.68 → 0.9.69'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    download.value = const UpdateVerifying('v0.9.69', total: 10 * 1024 * 1024);
    await tester.pump();
    expect(find.text('Verifying update'), findsOneWidget);
    expect(
      find.text('Checking SHA-256 signature for integrity...'),
      findsOneWidget,
    );

    download.value = const UpdateInstalling('v0.9.69', '/tmp/update.apk');
    await tester.pump();
    expect(find.text('Installing update'), findsOneWidget);

    download.value = const UpdateReady('v0.9.69', '/tmp/update.apk');
    await tester.pump();
    expect(find.text('Update ready'), findsOneWidget);
    expect(find.text('Install now'), findsOneWidget);
    expect(find.text('Delete APK'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutUpdateProgressCard invokes cancel, install, and discard', (
    tester,
  ) async {
    var cancelled = 0;
    var installed = 0;
    var discarded = 0;

    await _pumpView(
      tester,
      child: HostScaffold(
        body: Center(
          child: AboutUpdateProgressCard(
            updateState: const UpdateDownloading(
              'v0.9.69',
              received: 2048,
              total: 4096,
            ),
            currentVersion: '0.9.68',
            onCancel: () => cancelled++,
            onInstall: () => installed++,
            onDiscard: () => discarded++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(cancelled, 1);

    await _pumpView(
      tester,
      child: HostScaffold(
        body: Center(
          child: AboutUpdateProgressCard(
            updateState: const UpdateReady('v0.9.69', '/tmp/update.apk'),
            currentVersion: '0.9.68',
            onCancel: () => cancelled++,
            onInstall: () => installed++,
            onDiscard: () => discarded++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Install now'));
    await tester.tap(find.text('Delete APK'));
    await tester.pump();
    expect(installed, 1);
    expect(discarded, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AddProfileMenu includes Portal Account and 1-Tap WARP', (
    tester,
  ) async {
    final action = _RecordingWarpProfilesAction();
    await _pumpView(
      tester,
      overrides: [profilesActionProvider.overrideWith(() => action)],
      child: HostScaffold(
        body: Center(
          child: AddProfileMenu(
            builder: (open) =>
                FilledButton(onPressed: open, child: const Text('Add')),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Portal Account Sync'), findsOneWidget);
    expect(find.text('Create Cloudflare WARP Free Backup'), findsOneWidget);

    await tester.tap(find.text('Create Cloudflare WARP Free Backup'));
    await tester.pumpAndSettle();
    expect(find.text('Standard WireGuard'), findsOneWidget);
    expect(find.text('AmneziaWG (Anti-UDP DPI)'), findsOneWidget);
    expect(find.text('MASQUE (HTTP/3 + H2 443)'), findsOneWidget);

    await tester.tap(find.text('AmneziaWG (Anti-UDP DPI)'));
    await tester.pumpAndSettle();
    expect(action.warpCalls, 1);
    expect(action.lastMode, WarpTransportMode.amneziaWg);
    expect(tester.takeException(), isNull);
  });

  test('UpdateStatus maps verifying and installing phases cleanly', () {
    const verifying = UpdateStatus(UpdateVerifying('v0.9.69', total: 100));
    const installing = UpdateStatus(UpdateInstalling('v0.9.69', '/tmp/a.apk'));

    expect(verifying.pillKind, UpdateVerifying);
    expect(verifying.confirms, isFalse);
    expect(verifying.pillNumber(1), isNull);

    expect(installing.pillKind, UpdateInstalling);
    expect(installing.confirms, isFalse);
    expect(installing.pillNumber(1), isNull);
  });
}
