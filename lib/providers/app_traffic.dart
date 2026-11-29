import 'dart:collection';
import 'dart:math' as math;

import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_icon.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _maxTrackedConnIds = 20000;
const _systemAppKey = '__system__';

const _friendlyAppNames = <String, String>{
  'chrome.exe': 'Google Chrome',
  'msedge.exe': 'Microsoft Edge',
  'firefox.exe': 'Mozilla Firefox',
  'brave.exe': 'Brave',
  'opera.exe': 'Opera',
  'coccoc.exe': 'Cốc Cốc',
  'zalo.exe': 'Zalo',
  'telegram.exe': 'Telegram',
  'discord.exe': 'Discord',
  'spotify.exe': 'Spotify',
  'steam.exe': 'Steam',
  'code.exe': 'VS Code',
  'antigravity.exe': 'Antigravity',
  'flclash.exe': 'FlClash',
  'flclashcore.exe': 'FlClash Core',
  'powershell.exe': 'PowerShell',
  'pwsh.exe': 'PowerShell',
  'curl.exe': 'curl.exe',
  'svchost.exe': 'Windows Services (svchost.exe)',
};

class AppTrafficEntry {
  final String appKey;
  final String displayName;
  final String rawProcess;
  final String iconId;
  final int totalUpload;
  final int totalDownload;
  final int uploadSpeed;
  final int downloadSpeed;
  final int activeConnections;
  final DateTime lastActiveAt;

  const AppTrafficEntry({
    required this.appKey,
    required this.displayName,
    required this.rawProcess,
    required this.iconId,
    required this.totalUpload,
    required this.totalDownload,
    required this.uploadSpeed,
    required this.downloadSpeed,
    required this.activeConnections,
    required this.lastActiveAt,
  });

  int get totalBytes => totalUpload + totalDownload;

  int get totalSpeed => uploadSpeed + downloadSpeed;
}

String _basenameAny(String rawPath) {
  final parts = rawPath.split(RegExp(r'[\\/]+'));
  for (var i = parts.length - 1; i >= 0; i--) {
    final segment = parts[i].trim();
    if (segment.isNotEmpty) {
      return segment;
    }
  }
  return '';
}

String resolveAppDisplayName({
  required String process,
  required String processPath,
  required Map<String, String> androidLabels,
  required String systemFallback,
}) {
  final proc = process.trim();
  final path = processPath.trim();
  if (proc.isEmpty && path.isEmpty) {
    return systemFallback;
  }
  if (proc.isNotEmpty) {
    final androidLabel = androidLabels[proc];
    if (androidLabel != null && androidLabel.trim().isNotEmpty) {
      return androidLabel.trim();
    }
  }
  final executable = proc.isNotEmpty ? _basenameAny(proc) : _basenameAny(path);
  if (executable.isEmpty) {
    return systemFallback;
  }
  return _friendlyAppNames[executable.toLowerCase()] ?? executable;
}

String _appKeyOf(Metadata metadata) {
  final path = metadata.processPath.trim();
  if (path.isNotEmpty) {
    return path.toLowerCase();
  }
  final proc = metadata.process.trim();
  if (proc.isNotEmpty) {
    return proc.toLowerCase();
  }
  return _systemAppKey;
}

class _SeenConn {
  final String appKey;
  int upload;
  int download;

  _SeenConn({
    required this.appKey,
    required this.upload,
    required this.download,
  });
}

class _AppTotals {
  final String appKey;
  String rawProcess;
  String processPath;
  String iconId;
  int upload = 0;
  int download = 0;
  DateTime lastActiveAt;

  _AppTotals({
    required this.appKey,
    required this.rawProcess,
    required this.processPath,
    required this.iconId,
    required this.lastActiveAt,
  });
}

class _ActiveStats {
  String rawProcess;
  String processPath;
  String iconId;
  int uploadSpeed = 0;
  int downloadSpeed = 0;
  int activeConnections = 0;
  DateTime lastActiveAt;

  _ActiveStats({
    required this.rawProcess,
    required this.processPath,
    required this.iconId,
    required this.lastActiveAt,
  });
}

class AppTrafficLedgerNotifier extends Notifier<int> {
  final LinkedHashMap<String, _SeenConn> _connSeen = LinkedHashMap();
  final Map<String, _AppTotals> _totals = {};

  @override
  int build() {
    _connSeen.clear();
    _totals.clear();
    final initial = ref.read(requestsProvider).list;
    if (initial.isNotEmpty) {
      _syncConnections(initial);
    }
    return 0;
  }

  void _touchSeen(String id, _SeenConn seen) {
    _connSeen.remove(id);
    _connSeen[id] = seen;
    if (_connSeen.length > _maxTrackedConnIds) {
      _connSeen.remove(_connSeen.keys.first);
    }
  }

  _AppTotals _ensureTotals(
    String key,
    Metadata? metadata,
    DateTime activityTime,
  ) {
    final existing = _totals[key];
    final proc = metadata?.process.trim() ?? '';
    final path = metadata?.processPath.trim() ?? '';
    final iconId = metadata == null ? '' : appIconIdOf(metadata);
    if (existing != null) {
      if (existing.rawProcess.isEmpty && proc.isNotEmpty) {
        existing.rawProcess = proc;
      }
      if (existing.processPath.isEmpty && path.isNotEmpty) {
        existing.processPath = path;
      }
      if (existing.iconId.isEmpty && iconId.isNotEmpty) {
        existing.iconId = iconId;
      }
      if (activityTime.isAfter(existing.lastActiveAt)) {
        existing.lastActiveAt = activityTime;
      }
      return existing;
    }
    return _totals[key] = _AppTotals(
      appKey: key,
      rawProcess: proc,
      processPath: path,
      iconId: iconId,
      lastActiveAt: activityTime,
    );
  }

  bool _syncConnections(Iterable<TrackerInfo> items) {
    var changed = false;
    for (final item in items) {
      final key = _appKeyOf(item.metadata);
      final isNewApp = !_totals.containsKey(key);
      final activityTime = item.endedAt ?? item.start;
      final totals = _ensureTotals(key, item.metadata, activityTime);
      final prev = _connSeen[item.id];
      final deltaUp = math.max(0, item.upload - (prev?.upload ?? 0));
      final deltaDown = math.max(0, item.download - (prev?.download ?? 0));
      if (deltaUp > 0 || deltaDown > 0 || isNewApp) {
        totals.upload += deltaUp;
        totals.download += deltaDown;
        changed = true;
      }
      _touchSeen(
        item.id,
        _SeenConn(appKey: key, upload: item.upload, download: item.download),
      );
    }
    return changed;
  }

  void ingestConnections(Iterable<TrackerInfo> items) {
    if (_syncConnections(items)) {
      state++;
    }
  }

  void ingestTrafficUpdate(
    Map<String, RequestTraffic> traffic,
    ConnectionLog log,
  ) {
    if (traffic.isEmpty) return;
    final now = DateTime.now();
    var changed = false;
    for (final MapEntry(key: id, value: rt) in traffic.entries) {
      final tracked = log[id] ?? log.lastOf(id);
      final prev = _connSeen[id];
      final key =
          prev?.appKey ??
          (tracked == null ? _systemAppKey : _appKeyOf(tracked.metadata));
      final isNewApp = !_totals.containsKey(key);
      final totals = _ensureTotals(key, tracked?.metadata, now);
      final deltaUp = math.max(0, rt.upload - (prev?.upload ?? 0));
      final deltaDown = math.max(0, rt.download - (prev?.download ?? 0));
      if (deltaUp > 0 || deltaDown > 0 || isNewApp) {
        totals.upload += deltaUp;
        totals.download += deltaDown;
        changed = true;
      }
      _touchSeen(
        id,
        _SeenConn(appKey: key, upload: rt.upload, download: rt.download),
      );
    }
    if (changed) {
      state++;
    }
  }

  void reset(Iterable<TrackerInfo> currentConnections) {
    _totals.clear();
    _connSeen.clear();
    for (final item in currentConnections) {
      _touchSeen(
        item.id,
        _SeenConn(
          appKey: _appKeyOf(item.metadata),
          upload: item.upload,
          download: item.download,
        ),
      );
    }
    state++;
  }

  List<AppTrafficEntry> buildEntries({
    required Iterable<TrackerInfo> allConnections,
    required Map<String, String> androidLabels,
    required String systemFallback,
    required bool sortBySpeed,
  }) {
    _syncConnections(allConnections);

    final activeStats = <String, _ActiveStats>{};
    for (final conn in allConnections) {
      if (!conn.isActive) continue;
      final key = _appKeyOf(conn.metadata);
      final existing = activeStats[key];
      final upSpeed = math.max(0, conn.uploadSpeed ?? 0);
      final downSpeed = math.max(0, conn.downloadSpeed ?? 0);
      if (existing != null) {
        existing.uploadSpeed += upSpeed;
        existing.downloadSpeed += downSpeed;
        existing.activeConnections++;
        if (existing.rawProcess.isEmpty && conn.metadata.process.isNotEmpty) {
          existing.rawProcess = conn.metadata.process.trim();
        }
        if (existing.processPath.isEmpty &&
            conn.metadata.processPath.isNotEmpty) {
          existing.processPath = conn.metadata.processPath.trim();
        }
        if (existing.iconId.isEmpty) {
          existing.iconId = appIconIdOf(conn.metadata);
        }
        if (conn.start.isAfter(existing.lastActiveAt)) {
          existing.lastActiveAt = conn.start;
        }
      } else {
        activeStats[key] =
            _ActiveStats(
                rawProcess: conn.metadata.process.trim(),
                processPath: conn.metadata.processPath.trim(),
                iconId: appIconIdOf(conn.metadata),
                lastActiveAt: conn.start,
              )
              ..uploadSpeed = upSpeed
              ..downloadSpeed = downSpeed
              ..activeConnections = 1;
      }
    }

    final keys = <String>{..._totals.keys, ...activeStats.keys};
    final entries = <AppTrafficEntry>[];
    for (final key in keys) {
      final total = _totals[key];
      final active = activeStats[key];
      final up = total?.upload ?? 0;
      final down = total?.download ?? 0;
      final conns = active?.activeConnections ?? 0;
      if (up + down <= 0 && conns <= 0) {
        continue;
      }
      final rawProcess = (total?.rawProcess.isNotEmpty == true)
          ? total!.rawProcess
          : (active?.rawProcess ?? '');
      final processPath = (total?.processPath.isNotEmpty == true)
          ? total!.processPath
          : (active?.processPath ?? '');
      final iconId = (total?.iconId.isNotEmpty == true)
          ? total!.iconId
          : (active?.iconId ?? '');
      final lastAt =
          active?.lastActiveAt ?? total?.lastActiveAt ?? DateTime.now();
      entries.add(
        AppTrafficEntry(
          appKey: key,
          displayName: resolveAppDisplayName(
            process: rawProcess,
            processPath: processPath,
            androidLabels: androidLabels,
            systemFallback: systemFallback,
          ),
          rawProcess: rawProcess,
          iconId: iconId,
          totalUpload: up,
          totalDownload: down,
          uploadSpeed: active?.uploadSpeed ?? 0,
          downloadSpeed: active?.downloadSpeed ?? 0,
          activeConnections: conns,
          lastActiveAt: lastAt,
        ),
      );
    }

    entries.sort((a, b) {
      if (sortBySpeed) {
        final speedCmp = b.totalSpeed.compareTo(a.totalSpeed);
        if (speedCmp != 0) return speedCmp;
        final connCmp = b.activeConnections.compareTo(a.activeConnections);
        if (connCmp != 0) return connCmp;
        final totalCmp = b.totalBytes.compareTo(a.totalBytes);
        if (totalCmp != 0) return totalCmp;
      } else {
        final totalCmp = b.totalBytes.compareTo(a.totalBytes);
        if (totalCmp != 0) return totalCmp;
        final speedCmp = b.totalSpeed.compareTo(a.totalSpeed);
        if (speedCmp != 0) return speedCmp;
      }
      return b.lastActiveAt.compareTo(a.lastActiveAt);
    });
    return entries;
  }
}

final appTrafficLedgerProvider =
    NotifierProvider<AppTrafficLedgerNotifier, int>(
      AppTrafficLedgerNotifier.new,
    );
