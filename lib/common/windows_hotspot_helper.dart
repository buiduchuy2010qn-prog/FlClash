import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

@immutable
class WindowsHotspotClient {
  const WindowsHotspotClient({
    required this.ip,
    required this.mac,
    this.hostname = '',
  });

  factory WindowsHotspotClient.fromMap(Map<Object?, Object?> raw) {
    return WindowsHotspotClient(
      ip: raw['ip']?.toString().trim() ?? '',
      mac: raw['mac']?.toString().trim().toLowerCase() ?? '',
      hostname: raw['hostname']?.toString().trim() ?? '',
    );
  }

  final String ip;
  final String mac;
  final String hostname;

  String get displayName =>
      hostname.isNotEmpty ? hostname : (ip.isNotEmpty ? ip : mac);
}

@immutable
class WindowsHotspotStatus {
  const WindowsHotspotStatus({
    required this.supported,
    required this.active,
    required this.state,
    required this.ssid,
    required this.clientCount,
    required this.maxClients,
    this.clients = const [],
    this.error = '',
  });

  const WindowsHotspotStatus.unsupported([this.error = ''])
    : supported = false,
      active = false,
      state = 'Unsupported',
      ssid = '',
      clientCount = 0,
      maxClients = 8,
      clients = const [];

  final bool supported;
  final bool active;
  final String state;
  final String ssid;
  final int clientCount;
  final int maxClients;
  final List<WindowsHotspotClient> clients;
  final String error;
}

WindowsHotspotStatus parseWindowsHotspotJson(String rawOutput) {
  final lines = rawOutput
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.startsWith('{') && line.endsWith('}'))
      .toList();
  if (lines.isEmpty) {
    return WindowsHotspotStatus.unsupported(rawOutput.trim());
  }
  try {
    final decoded = jsonDecode(lines.last);
    if (decoded is! Map) {
      return const WindowsHotspotStatus.unsupported('invalid_json');
    }
    final map = Map<String, Object?>.from(decoded);
    final rawClients = map['clients'];
    final clients = <WindowsHotspotClient>[
      if (rawClients is List)
        for (final entry in rawClients)
          if (entry is Map) WindowsHotspotClient.fromMap(entry),
    ];
    final state = map['state']?.toString() ?? 'Off';
    final active = map['active'] == true || state.toLowerCase() == 'on';
    final reportedCount = (map['clientCount'] as num?)?.toInt() ?? 0;
    return WindowsHotspotStatus(
      supported: map['supported'] != false,
      active: active,
      state: state,
      ssid: map['ssid']?.toString() ?? '',
      clientCount: reportedCount > 0 ? reportedCount : clients.length,
      maxClients: (map['maxClients'] as num?)?.toInt() ?? 8,
      clients: clients,
      error: map['error']?.toString() ?? '',
    );
  } catch (e) {
    return WindowsHotspotStatus.unsupported(e.toString());
  }
}

String _encodePowerShellCommand(String script) {
  final units = script.codeUnits;
  final bytes = Uint8List(units.length * 2);
  for (var i = 0; i < units.length; i++) {
    bytes[i * 2] = units[i] & 0xff;
    bytes[i * 2 + 1] = (units[i] >> 8) & 0xff;
  }
  return base64Encode(bytes);
}

String _buildHotspotScript(String action) {
  return '''
\$ErrorActionPreference = 'Stop'
try {
  [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime] | Out-Null
  [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime] | Out-Null
  \$prof = [Windows.Networking.Connectivity.NetworkInformation]::GetInternetConnectionProfile()
  if (\$null -eq \$prof) {
    \$prof = [Windows.Networking.Connectivity.NetworkInformation]::GetConnectionProfiles() | Where-Object { \$_.GetNetworkConnectivityLevel().ToString() -ne 'None' } | Select-Object -First 1
  }
  if (\$null -eq \$prof) {
    [PSCustomObject]@{ supported = \$false; active = \$false; state = 'NoProfile'; ssid = ''; clientCount = 0; maxClients = 8; clients = @(); error = 'No active network connection profile' } | ConvertTo-Json -Compress
    exit 0
  }
  \$mgr = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager]::CreateFromConnectionProfile(\$prof)
  \$opError = ''
  if ('$action' -eq 'start' -and \$mgr.TetheringOperationalState.ToString() -ne 'On') {
    \$op = \$mgr.StartTetheringAsync()
    for (\$i = 0; \$i -lt 95 -and \$op.Status.ToString() -eq 'Started'; \$i++) { Start-Sleep -Milliseconds 120 }
    if (\$op.Status.ToString() -eq 'Completed') {
      \$res = \$op.GetResults()
      if (\$res.Status.ToString() -ne 'Success') { \$opError = \$res.Status.ToString() }
    } elseif (\$op.Status.ToString() -eq 'Error') {
      \$opError = \$op.ErrorCode.Message
    }
  } elseif ('$action' -eq 'stop' -and \$mgr.TetheringOperationalState.ToString() -ne 'Off') {
    \$op = \$mgr.StopTetheringAsync()
    for (\$i = 0; \$i -lt 80 -and \$op.Status.ToString() -eq 'Started'; \$i++) { Start-Sleep -Milliseconds 120 }
    if (\$op.Status.ToString() -eq 'Completed') {
      \$res = \$op.GetResults()
      if (\$res.Status.ToString() -ne 'Success') { \$opError = \$res.Status.ToString() }
    }
  }
  \$cfg = \$mgr.GetCurrentAccessPointConfiguration()
  \$state = \$mgr.TetheringOperationalState.ToString()
  \$isActive = (\$state -eq 'On')
  \$clientList = @()
  if (\$isActive) {
    \$neigh = Get-NetNeighbor -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
      \$_.IPAddress -like '192.168.137.*' -and
      \$_.IPAddress -ne '192.168.137.1' -and
      \$_.IPAddress -ne '192.168.137.255' -and
      \$_.LinkLayerAddress -and
      \$_.LinkLayerAddress -ne '00-00-00-00-00-00' -and
      \$_.State.ToString() -in @('Reachable','Stale','Delay','Probe','Permanent')
    }
    foreach (\$n in \$neigh) {
      \$mac = (\$n.LinkLayerAddress -replace '-', ':').ToLower()
      \$clientList += [PSCustomObject]@{ ip = \$n.IPAddress; mac = \$mac; hostname = '' }
    }
  }
  [PSCustomObject]@{
    supported = \$true
    active = \$isActive
    state = \$state
    ssid = \$cfg.Ssid
    clientCount = [int]\$mgr.ClientCount
    maxClients = [int]\$mgr.MaxClientCount
    clients = @(\$clientList)
    error = \$opError
  } | ConvertTo-Json -Depth 4 -Compress
} catch {
  [PSCustomObject]@{ supported = \$false; active = \$false; state = 'Error'; ssid = ''; clientCount = 0; maxClients = 8; clients = @(); error = \$_.Exception.Message } | ConvertTo-Json -Compress
}
''';
}

abstract final class WindowsHotspotHelper {
  static Future<WindowsHotspotStatus> _run(String action) async {
    if (!Platform.isWindows) {
      return const WindowsHotspotStatus.unsupported();
    }
    Process? process;
    try {
      final encoded = _encodePowerShellCommand(_buildHotspotScript(action));
      process = await Process.start('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-WindowStyle',
        'Hidden',
        '-EncodedCommand',
        encoded,
      ]);
      final stdoutFuture = process.stdout
          .transform(utf8.decoder)
          .join()
          .catchError((Object _) => '');
      final stderrFuture = process.stderr
          .transform(utf8.decoder)
          .join()
          .catchError((Object _) => '');
      await process.exitCode.timeout(
        const Duration(seconds: 16),
        onTimeout: () {
          process?.kill();
          throw TimeoutException('Windows hotspot helper timed out');
        },
      );
      final stdoutText = await stdoutFuture;
      if (stdoutText.trim().isEmpty) {
        return WindowsHotspotStatus.unsupported((await stderrFuture).trim());
      }
      return parseWindowsHotspotJson(stdoutText);
    } catch (e) {
      process?.kill();
      return WindowsHotspotStatus.unsupported(e.toString());
    }
  }

  static Future<WindowsHotspotStatus> getStatus() => _run('status');

  static Future<WindowsHotspotStatus> startHotspot() => _run('start');

  static Future<WindowsHotspotStatus> stopHotspot() => _run('stop');

  static Future<bool> openSettings() async {
    if (!Platform.isWindows) return false;
    try {
      await Process.start('cmd.exe', [
        '/c',
        'start',
        '',
        'ms-settings:network-mobilehotspot',
      ], runInShell: false);
      return true;
    } catch (_) {
      return false;
    }
  }
}
