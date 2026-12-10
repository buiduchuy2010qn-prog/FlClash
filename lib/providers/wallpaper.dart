import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

enum WallpaperQuality {
  standard(maxPixels: 1440, key: 'standard'),
  uhd2k(maxPixels: 2880, key: 'uhd2k'),
  ultra8k(maxPixels: 7680, key: 'ultra8k');

  const WallpaperQuality({required this.maxPixels, required this.key});

  final int maxPixels;
  final String key;

  static WallpaperQuality fromKey(String? raw) {
    return WallpaperQuality.values.firstWhere(
      (item) => item.key == raw,
      orElse: () => WallpaperQuality.uhd2k,
    );
  }
}

class WallpaperState {
  const WallpaperState({
    this.path,
    this.quality = WallpaperQuality.uhd2k,
    this.scrimOpacity = 0.72,
    this.revision = 0,
  });

  final String? path;
  final WallpaperQuality quality;
  final double scrimOpacity;
  final int revision;

  bool get hasWallpaper => path != null && path!.isNotEmpty;

  WallpaperState copyWith({
    String? path,
    bool clearPath = false,
    WallpaperQuality? quality,
    double? scrimOpacity,
    int? revision,
  }) {
    return WallpaperState(
      path: clearPath ? null : (path ?? this.path),
      quality: quality ?? this.quality,
      scrimOpacity: clampWallpaperScrim(scrimOpacity ?? this.scrimOpacity),
      revision: revision ?? this.revision,
    );
  }
}

double clampWallpaperScrim(double value) {
  if (value.isNaN) return 0.72;
  return value.clamp(0.35, 0.90).toDouble();
}

class WallpaperNotifier extends Notifier<WallpaperState> {
  static const _wallpaperFileName = 'custom_wallpaper.img';
  var _disposed = false;
  var _epoch = 0;

  @override
  WallpaperState build() {
    _disposed = false;
    _epoch = 0;
    ref.onDispose(() => _disposed = true);
    unawaited(_hydrate(_epoch));
    return const WallpaperState();
  }

  Future<void> _hydrate(int expectedEpoch) async {
    final storedPath = await preferences.getWallpaperPath();
    final qualityKey = await preferences.getWallpaperQuality();
    final scrim = await preferences.getWallpaperScrimOpacity();
    if (_disposed || _epoch != expectedEpoch) return;

    var resolvedPath = storedPath;
    if (resolvedPath != null && resolvedPath.isNotEmpty) {
      final exists = await File(resolvedPath).exists();
      if (!exists) {
        resolvedPath = null;
        await preferences.setWallpaperPath(null);
      }
    }
    if (_disposed || _epoch != expectedEpoch) return;
    state = WallpaperState(
      path: resolvedPath,
      quality: WallpaperQuality.fromKey(qualityKey),
      scrimOpacity: clampWallpaperScrim(scrim),
      revision: state.revision + 1,
    );
  }

  Future<void> setWallpaperBytes(Uint8List bytes) async {
    _epoch++;
    final homeDir = await appPath.homeDirPath;
    final targetPath = p.join(homeDir, _wallpaperFileName);
    await File(targetPath).safeWriteAsBytes(bytes);
    await preferences.setWallpaperPath(targetPath);
    if (_disposed) return;
    state = state.copyWith(path: targetPath, revision: state.revision + 1);
  }

  Future<void> setQuality(WallpaperQuality quality) async {
    _epoch++;
    await preferences.setWallpaperQuality(quality.key);
    if (_disposed) return;
    state = state.copyWith(quality: quality, revision: state.revision + 1);
  }

  Future<void> setScrimOpacity(double value) async {
    _epoch++;
    final clamped = clampWallpaperScrim(value);
    await preferences.setWallpaperScrimOpacity(clamped);
    if (_disposed) return;
    state = state.copyWith(scrimOpacity: clamped);
  }

  Future<void> clearWallpaper() async {
    _epoch++;
    final currentPath = state.path;
    await preferences.setWallpaperPath(null);
    if (currentPath != null && currentPath.isNotEmpty) {
      await File(currentPath).safeDelete();
    }
    if (_disposed) return;
    state = state.copyWith(clearPath: true, revision: state.revision + 1);
  }
}

final wallpaperProvider = NotifierProvider<WallpaperNotifier, WallpaperState>(
  WallpaperNotifier.new,
);
