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
  var _pathSeq = 0;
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
    _pathSeq = 0;
    final completer = Completer<WallpaperState>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(const WallpaperState());
      }
    });
    unawaited(_hydrate(completer));
    return const WallpaperState();
  }

  Future<void> _hydrate(Completer<WallpaperState> completer) async {
    var result = const WallpaperState();
    try {
      final storedPath = await preferences.getWallpaperPath();
      final qualityKey = await preferences.getWallpaperQuality();
      final scrim = await preferences.getWallpaperScrimOpacity();
      if (_disposed) return;

      var resolvedPath = storedPath;
      if (resolvedPath != null && resolvedPath.isNotEmpty) {
        final exists = await File(resolvedPath).exists();
        if (_disposed) return;
        if (!exists) {
          resolvedPath = null;
          await preferences.setWallpaperPath(null);
          if (_disposed) return;
        }
      }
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
    await ensureHydrated();
    if (_disposed) return;
    final seq = ++_pathSeq;
    final homeDir = await appPath.homeDirPath;
    if (_disposed || seq != _pathSeq) return;
    final targetPath = p.join(homeDir, _wallpaperFileName);
    await File(targetPath).safeWriteAsBytes(bytes);
    if (_disposed || seq != _pathSeq) return;
    evictWallpaperImageCache(targetPath);
    await preferences.setWallpaperPath(targetPath);
    if (_disposed || seq != _pathSeq) return;
    state = state.copyWith(path: targetPath, revision: state.revision + 1);
  }

  Future<void> setQuality(WallpaperQuality quality) async {
    await ensureHydrated();
    if (_disposed) return;
    await preferences.setWallpaperQuality(quality.key);
    if (_disposed) return;
    state = state.copyWith(quality: quality, revision: state.revision + 1);
  }

  Future<void> setScrimOpacity(double value) async {
    await ensureHydrated();
    if (_disposed) return;
    final clamped = clampWallpaperScrim(value);
    await preferences.setWallpaperScrimOpacity(clamped);
    if (_disposed) return;
    state = state.copyWith(scrimOpacity: clamped);
  }

  Future<void> clearWallpaper() async {
    await ensureHydrated();
    if (_disposed) return;
    final seq = ++_pathSeq;
    final currentPath = state.path ?? await preferences.getWallpaperPath();
    if (_disposed || seq != _pathSeq) return;
    await preferences.setWallpaperPath(null);
    if (currentPath != null && currentPath.isNotEmpty) {
      await File(currentPath).safeDelete();
      evictWallpaperImageCache(currentPath);
    }
    if (_disposed || seq != _pathSeq) return;
    state = state.copyWith(clearPath: true, revision: state.revision + 1);
  }
}

final wallpaperProvider = NotifierProvider<WallpaperNotifier, WallpaperState>(
  WallpaperNotifier.new,
);
