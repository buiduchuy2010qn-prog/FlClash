import 'package:fl_clash/providers/wallpaper.dart';
import 'package:test/test.dart';

void main() {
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
}
