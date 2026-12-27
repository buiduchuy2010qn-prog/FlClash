import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;

import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_icon.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _maxTrackedConnIds = 20000;
const _systemAppKey = '__system__';
const _coreSelfNames = {
  'mihomo',
  'flclashcore',
  'flclashcore.exe',
  'concord',
  'concord.exe',
  'flclash-core',
  'flclash-core.exe',
};

const _friendlyAppNames = <String, String>{
  'mihomo': 'FlClash Core',
  'flclashcore': 'FlClash Core',
  'flclashcore.exe': 'FlClash Core',
  'concord': 'FlClash Core',
  'concord.exe': 'FlClash Core',
  'flclash-core': 'FlClash Core',
  'flclash-core.exe': 'FlClash Core',
  'flclash.exe': 'FlClash',
  'com.follow.clash': 'FlClash',
  'android': 'Android System',
  ':system': 'Windows System',
  ':system idle process': 'Windows System',
  'system': 'Windows System',
  'svchost.exe': 'Windows Services (svchost.exe)',
  'lsass.exe': 'Windows Security (lsass)',
  'msmpeng.exe': 'Windows Defender',
  'smartscreen.exe': 'Windows SmartScreen',
  'explorer.exe': 'Windows Explorer',
  'searchhost.exe': 'Windows Search',
  'searchapp.exe': 'Windows Search',
  'widgets.exe': 'Windows Widgets',
  'backgroundtaskhost.exe': 'Windows Background Tasks',
  'runtimebroker.exe': 'Windows Runtime Broker',
  'sihost.exe': 'Windows ShellHost',
  'taskhostw.exe': 'Windows Task Host',
  'wuauclt.exe': 'Windows Update',
  'usoclient.exe': 'Windows Update',
  'spoolsv.exe': 'Print Spooler',
  'chrome.exe': 'Google Chrome',
  'msedge.exe': 'Microsoft Edge',
  'msedgewebview2.exe': 'Microsoft Edge WebView2',
  'firefox.exe': 'Mozilla Firefox',
  'brave.exe': 'Brave',
  'opera.exe': 'Opera',
  'vivaldi.exe': 'Vivaldi',
  'coccoc.exe': 'Cốc Cốc',
  'zalo.exe': 'Zalo',
  'zac.exe': 'Zalo',
  'telegram.exe': 'Telegram',
  'discord.exe': 'Discord',
  'messenger.exe': 'Messenger',
  'whatsapp.exe': 'WhatsApp',
  'whatsapp.root.exe': 'WhatsApp',
  'viber.exe': 'Viber',
  'skype.exe': 'Skype',
  'teams.exe': 'Microsoft Teams',
  'ms-teams.exe': 'Microsoft Teams',
  'zoom.exe': 'Zoom',
  'spotify.exe': 'Spotify',
  'vlc.exe': 'VLC Media Player',
  'capcut.exe': 'CapCut',
  'obs64.exe': 'OBS Studio',
  'idman.exe': 'Internet Download Manager',
  'qbittorrent.exe': 'qBittorrent',
  'onedrive.exe': 'Microsoft OneDrive',
  'dropbox.exe': 'Dropbox',
  'googledrivesync.exe': 'Google Drive',
  'steam.exe': 'Steam',
  'steamwebhelper.exe': 'Steam',
  'epicgameslauncher.exe': 'Epic Games',
  'riotclientservices.exe': 'Riot Client',
  'hd-player.exe': 'BlueStacks',
  'dnplayer.exe': 'LDPlayer',
  'code.exe': 'VS Code',
  'cursor.exe': 'Cursor',
  'windsurf.exe': 'Windsurf',
  'antigravity.exe': 'Antigravity',
  'chatgpt.exe': 'ChatGPT',
  'claude.exe': 'Claude',
  'powershell.exe': 'PowerShell',
  'pwsh.exe': 'PowerShell',
  'cmd.exe': 'Command Prompt',
  'windowsterminal.exe': 'Windows Terminal',
  'curl.exe': 'curl.exe',
  'git.exe': 'Git',
  'git-remote-https.exe': 'Git',
  'node.exe': 'Node.js',
  'python.exe': 'Python',
  'java.exe': 'Java',
  'javaw.exe': 'Java',
  'com.android.chrome': 'Google Chrome',
  'com.google.android.youtube': 'YouTube',
  'com.zing.zalo': 'Zalo',
  'org.telegram.messenger': 'Telegram',
  'com.facebook.katana': 'Facebook',
  'com.facebook.orca': 'Messenger',
  'com.ss.android.ugc.trill': 'TikTok',
  'com.google.android.gms': 'Google Play Services',
  'com.android.vending': 'Google Play Store',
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
    final directMatch = _friendlyAppNames[proc.toLowerCase()];
    if (directMatch != null) {
      return directMatch;
    }
  }
  final executable = proc.isNotEmpty ? _basenameAny(proc) : _basenameAny(path);
  if (executable.isEmpty) {
    return systemFallback;
  }
  return _friendlyAppNames[executable.toLowerCase()] ?? executable;
}

String resolveAppIconId(Metadata metadata) {
  final proc = metadata.process.trim();
  if (proc.startsWith(':')) {
    return '';
  }
  final path = metadata.processPath.trim();
  if (path.isNotEmpty) {
    return path;
  }
  if (_coreSelfNames.contains(proc.toLowerCase())) {
    if (Platform.isAndroid) {
      return 'com.follow.clash';
    }
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      final hostExe = _basenameAny(Platform.resolvedExecutable).toLowerCase();
      if (hostExe.startsWith('flclash') || hostExe.startsWith('fl_clash')) {
        return Platform.resolvedExecutable;
      }
    }
    return '';
  }
  return appIconIdOf(metadata);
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
  int creditedUpload;
  int creditedDownload;

  _SeenConn({
    required this.appKey,
    required this.upload,
    required this.download,
    required this.creditedUpload,
    required this.creditedDownload,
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
  final LinkedHashMap<int, _SeenConn> _connSeen = LinkedHashMap();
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

  void _touchSeen(int id, _SeenConn seen) {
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
    final iconId = metadata == null ? '' : resolveAppIconId(metadata);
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

  bool _recordConnSample({
    required int id,
    required Metadata? metadata,
    required int upload,
    required int download,
    required DateTime activityTime,
  }) {
    final prev = _connSeen[id];
    final newKey = metadata != null
        ? _appKeyOf(metadata)
        : (prev?.appKey ?? _systemAppKey);
    final deltaUp = math.max(0, upload - (prev?.upload ?? 0));
    final deltaDown = math.max(0, download - (prev?.download ?? 0));

    if (prev != null &&
        prev.appKey == _systemAppKey &&
        newKey != _systemAppKey) {
      return _reattributeFromSystem(
        id: id,
        prev: prev,
        newKey: newKey,
        metadata: metadata,
        upload: upload,
        download: download,
        deltaUp: deltaUp,
        deltaDown: deltaDown,
        activityTime: activityTime,
      );
    }

    final effectiveKey = metadata != null
        ? newKey
        : (prev?.appKey ?? _systemAppKey);
    final isNewApp = !_totals.containsKey(effectiveKey);
    final totals = _ensureTotals(effectiveKey, metadata, activityTime);
    var changed = false;
    if (deltaUp > 0 || deltaDown > 0 || isNewApp) {
      totals.upload += deltaUp;
      totals.download += deltaDown;
      changed = true;
    }
    _touchSeen(
      id,
      _SeenConn(
        appKey: effectiveKey,
        upload: upload,
        download: download,
        creditedUpload: (prev?.creditedUpload ?? 0) + deltaUp,
        creditedDownload: (prev?.creditedDownload ?? 0) + deltaDown,
      ),
    );
    return changed;
  }

  bool _reattributeFromSystem({
    required int id,
    required _SeenConn prev,
    required String newKey,
    required Metadata? metadata,
    required int upload,
    required int download,
    required int deltaUp,
    required int deltaDown,
    required DateTime activityTime,
  }) {
    final movedUp = prev.creditedUpload;
    final movedDown = prev.creditedDownload;
    final sysTotals = _totals[_systemAppKey];
    if (sysTotals != null) {
      sysTotals.upload = math.max(0, sysTotals.upload - movedUp);
      sysTotals.download = math.max(0, sysTotals.download - movedDown);
      if (sysTotals.upload == 0 && sysTotals.download == 0) {
        _totals.remove(_systemAppKey);
      }
    }
    final isNewApp = !_totals.containsKey(newKey);
    final targetTotals = _ensureTotals(newKey, metadata, activityTime);
    final totalMovedUp = movedUp + deltaUp;
    final totalMovedDown = movedDown + deltaDown;
    targetTotals.upload += totalMovedUp;
    targetTotals.download += totalMovedDown;
    _touchSeen(
      id,
      _SeenConn(
        appKey: newKey,
        upload: upload,
        download: download,
        creditedUpload: totalMovedUp,
        creditedDownload: totalMovedDown,
      ),
    );
    return totalMovedUp > 0 || totalMovedDown > 0 || isNewApp;
  }

  bool _syncConnections(Iterable<TrackerInfo> items) {
    var changed = false;
    for (final item in items) {
      final activityTime = item.endedAt ?? item.start;
      if (_recordConnSample(
        id: item.id,
        metadata: item.metadata,
        upload: item.upload,
        download: item.download,
        activityTime: activityTime,
      )) {
        changed = true;
      }
    }
    return changed;
  }

  void ingestConnections(Iterable<TrackerInfo> items) {
    if (_syncConnections(items)) {
      state++;
    }
  }

  void ingestTrafficUpdate(
    Map<int, RequestTraffic> traffic,
    ConnectionLog log,
  ) {
    if (traffic.isEmpty) return;
    final now = DateTime.now();
    var changed = false;
    for (final MapEntry(key: id, value: rt) in traffic.entries) {
      final tracked = log.lastOf(id);
      if (_recordConnSample(
        id: id,
        metadata: tracked?.metadata,
        upload: rt.upload,
        download: rt.download,
        activityTime: now,
      )) {
        changed = true;
      }
    }
    if (changed) {
      state++;
    }
  }

  void resetConnectionIds() {
    _connSeen.clear();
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
          creditedUpload: 0,
          creditedDownload: 0,
        ),
      );
    }
    state++;
  }

  Map<String, _ActiveStats> _collectActiveStats(
    Iterable<TrackerInfo> allConnections,
  ) {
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
          existing.iconId = resolveAppIconId(conn.metadata);
        }
        if (conn.start.isAfter(existing.lastActiveAt)) {
          existing.lastActiveAt = conn.start;
        }
      } else {
        activeStats[key] =
            _ActiveStats(
                rawProcess: conn.metadata.process.trim(),
                processPath: conn.metadata.processPath.trim(),
                iconId: resolveAppIconId(conn.metadata),
                lastActiveAt: conn.start,
              )
              ..uploadSpeed = upSpeed
              ..downloadSpeed = downSpeed
              ..activeConnections = 1;
      }
    }
    return activeStats;
  }

  List<AppTrafficEntry> buildEntries({
    required Iterable<TrackerInfo> allConnections,
    required Map<String, String> androidLabels,
    required String systemFallback,
    required bool sortBySpeed,
  }) {
    final activeStats = _collectActiveStats(allConnections);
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

    entries.sort((a, b) => _compareEntries(a, b, sortBySpeed: sortBySpeed));
    return entries;
  }

  static int _compareEntries(
    AppTrafficEntry a,
    AppTrafficEntry b, {
    required bool sortBySpeed,
  }) {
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
  }
}

final appTrafficLedgerProvider =
    NotifierProvider<AppTrafficLedgerNotifier, int>(
      AppTrafficLedgerNotifier.new,
    );

class LiveUsageForceFindProcessCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void acquire() => state++;

  void release() {
    if (state > 0) state--;
  }
}

final liveUsageForceFindProcessCountProvider =
    NotifierProvider<LiveUsageForceFindProcessCountNotifier, int>(
      LiveUsageForceFindProcessCountNotifier.new,
    );

final liveUsageForceFindProcessProvider = Provider<bool>(
  (ref) => ref.watch(liveUsageForceFindProcessCountProvider) > 0,
);
