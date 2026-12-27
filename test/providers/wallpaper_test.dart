import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/wallpaper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory homeDir;

  setUp(() async {
    await mockPreferences();
    homeDir = await Directory.systemTemp.createTemp('wallpaper_test');
    await useAppPaths(homeDir);
  });

  tearDown(() async {
    if (await homeDir.exists()) {
      await homeDir.delete(recursive: true);
    }
  });

  group('WallpaperState and clarity tiers', () {
    test('quality tiers map keys and pixel caps correctly', () {
      expect(WallpaperQuality.standard.maxPixels, 1440);
      expect(WallpaperQuality.uhd2k.maxPixels, 2880);
      expect(WallpaperQuality.ultra8k.maxPixels, 7680);

      expect(WallpaperQuality.fromKey('standard'), WallpaperQuality.standard);
      expect(WallpaperQuality.fromKey('uhd2k'), WallpaperQuality.uhd2k);
      expect(WallpaperQuality.fromKey('ultra8k'), WallpaperQuality.ultra8k);
      expect(WallpaperQuality.fromKey('unknown'), WallpaperQuality.uhd2k);
      expect(WallpaperQuality.fromKey(null), WallpaperQuality.uhd2k);
    });

    test('scrim opacity clamps safely within readability bounds', () {
      expect(clampWallpaperScrim(0.0), 0.35);
      expect(clampWallpaperScrim(0.55), 0.55);
      expect(clampWallpaperScrim(1.5), 0.90);
      expect(clampWallpaperScrim(double.nan), 0.72);
    });

    test('WallpaperState copyWith updates path, clearPath, and scrim', () {
      const initial = WallpaperState();
      expect(initial.hasWallpaper, isFalse);

      final selected = initial.copyWith(
        path: 'custom_wallpaper.img',
        quality: WallpaperQuality.ultra8k,
        scrimOpacity: 0.2,
        revision: 2,
      );
      expect(selected.hasWallpaper, isTrue);
      expect(selected.quality, WallpaperQuality.ultra8k);
      expect(selected.scrimOpacity, 0.35);
      expect(selected.revision, 2);

      final cleared = selected.copyWith(clearPath: true);
      expect(cleared.hasWallpaper, isFalse);
      expect(cleared.path, isNull);
    });
  });

  group('WallpaperNotifier persistence', () {
    test('saves, persists, rehydrates, and clears wallpaper bytes', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(wallpaperProvider.notifier);
      await notifier.ensureHydrated();
      expect(container.read(wallpaperProvider).hasWallpaper, isFalse);

      final sampleBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
      await notifier.setWallpaperBytes(sampleBytes);
      await notifier.setQuality(WallpaperQuality.ultra8k);
      await notifier.setScrimOpacity(0.50);

      final saved = container.read(wallpaperProvider);
      expect(saved.hasWallpaper, isTrue);
      expect(saved.quality, WallpaperQuality.ultra8k);
      expect(saved.scrimOpacity, 0.50);
      expect(File(saved.path!).readAsBytesSync(), sampleBytes);

      final reloaded = ProviderContainer();
      addTearDown(reloaded.dispose);
      await reloaded.read(wallpaperProvider.notifier).ensureHydrated();

      final hydrated = reloaded.read(wallpaperProvider);
      expect(hydrated.hasWallpaper, isTrue);
      expect(hydrated.path, saved.path);
      expect(hydrated.quality, WallpaperQuality.ultra8k);
      expect(hydrated.scrimOpacity, 0.50);

      await reloaded.read(wallpaperProvider.notifier).clearWallpaper();
      expect(reloaded.read(wallpaperProvider).hasWallpaper, isFalse);
      expect(File(saved.path!).existsSync(), isFalse);
      expect(await preferences.getWallpaperPath(), isNull);
    });

    test('clears stale wallpaper path when file is missing on disk', () async {
      await preferences.setWallpaperPath('${homeDir.path}/missing.img');
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(wallpaperProvider.notifier).ensureHydrated();

      expect(container.read(wallpaperProvider).hasWallpaper, isFalse);
      expect(await preferences.getWallpaperPath(), isNull);
    });
  });
}
