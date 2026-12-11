import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:flutter/painting.dart' show FileImage, ResizeImage, imageCache;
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

void evictWallpaperImageCache(String path) {
  if (path.isEmpty) return;
  try {
    final fileImage = FileImage(File(path));
    imageCache.evict(fileImage);
    for (final quality in WallpaperQuality.values) {
      imageCache.evict(ResizeImage(fileImage, width: quality.maxPixels));
    }
  } catch (_) {}
}

class WallpaperNotifier extends Notifier<WallpaperState> {
  static const _wallpaperFileName = 'custom_wallpaper.img';
  var _disposed = false;
  var _epoch = 0;
  Completer<WallpaperState>? _hydratedCompleter;

  Future<WallpaperState> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  WallpaperState build() {
    _disposed = false;
    _epoch = 0;
    final completer = Completer<WallpaperState>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(const WallpaperState());
      }
    });
    unawaited(_hydrate(_epoch, completer));
    return const WallpaperState();
  }

  void _completeHydration(WallpaperState value) {
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(value);
    }
  }

  Future<void> _hydrate(
    int expectedEpoch,
    Completer<WallpaperState> completer,
  ) async {
    var result = const WallpaperState();
    try {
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
      result = WallpaperState(
        path: resolvedPath,
        quality: WallpaperQuality.fromKey(qualityKey),
        scrimOpacity: clampWallpaperScrim(scrim),
        revision: state.revision + 1,
      );
      state = result;
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  Future<void> setWallpaperBytes(Uint8List bytes) async {
    _epoch++;
    final homeDir = await appPath.homeDirPath;
    final targetPath = p.join(homeDir, _wallpaperFileName);
    await File(targetPath).safeWriteAsBytes(bytes);
    evictWallpaperImageCache(targetPath);
    await preferences.setWallpaperPath(targetPath);
    if (_disposed) return;
    state = state.copyWith(path: targetPath, revision: state.revision + 1);
    _completeHydration(state);
  }

  Future<void> setQuality(WallpaperQuality quality) async {
    _epoch++;
    await preferences.setWallpaperQuality(quality.key);
    if (_disposed) return;
    state = state.copyWith(quality: quality, revision: state.revision + 1);
    _completeHydration(state);
  }

  Future<void> setScrimOpacity(double value) async {
    _epoch++;
    final clamped = clampWallpaperScrim(value);
    await preferences.setWallpaperScrimOpacity(clamped);
    if (_disposed) return;
    state = state.copyWith(scrimOpacity: clamped);
    _completeHydration(state);
  }

  Future<void> clearWallpaper() async {
    _epoch++;
    final currentPath = state.path;
    await preferences.setWallpaperPath(null);
    if (currentPath != null && currentPath.isNotEmpty) {
      await File(currentPath).safeDelete();
      evictWallpaperImageCache(currentPath);
    }
    if (_disposed) return;
    state = state.copyWith(clearPath: true, revision: state.revision + 1);
    _completeHydration(state);
  }
}

final wallpaperProvider = NotifierProvider<WallpaperNotifier, WallpaperState>(
  WallpaperNotifier.new,
);
