import 'package:flutter/foundation.dart' show immutable;

enum ShizukuState { notInstalled, notRunning, noPermission, ready, active }

@immutable
class TetherConnectedClient {
  const TetherConnectedClient({
    required this.ip,
    required this.mac,
    required this.hostname,
    this.nickname = '',
    this.onlineSeconds = 0,
    this.rxBytes = 0,
    this.txBytes = 0,
    this.estimatedTraffic = false,
    this.timeLimitMinutes = 0,
    this.dataLimitMb = 0,
    this.blocked = false,
    this.blockReason = '',
    this.firstSeenMs = 0,
    this.lastSeenMs = 0,
    this.sessionCount = 1,
  });

  factory TetherConnectedClient.fromMap(Map<Object?, Object?> raw) {
    return TetherConnectedClient(
      ip: raw['ip']?.toString().trim() ?? '',
      mac: raw['mac']?.toString().trim() ?? '',
      hostname: raw['hostname']?.toString().trim() ?? '',
      nickname: raw['nickname']?.toString().trim() ?? '',
      onlineSeconds: (raw['onlineSeconds'] as num?)?.toInt() ?? 0,
      rxBytes: (raw['rxBytes'] as num?)?.toInt() ?? 0,
      txBytes: (raw['txBytes'] as num?)?.toInt() ?? 0,
      estimatedTraffic: raw['estimatedTraffic'] == true,
      timeLimitMinutes: (raw['timeLimitMinutes'] as num?)?.toInt() ?? 0,
      dataLimitMb: (raw['dataLimitMb'] as num?)?.toInt() ?? 0,
      blocked: raw['blocked'] == true,
      blockReason: raw['blockReason']?.toString().trim() ?? '',
      firstSeenMs: (raw['firstSeenMs'] as num?)?.toInt() ?? 0,
      lastSeenMs: (raw['lastSeenMs'] as num?)?.toInt() ?? 0,
      sessionCount: (raw['sessionCount'] as num?)?.toInt() ?? 1,
    );
  }

  final String ip;
  final String mac;
  final String hostname;
  final String nickname;
  final int onlineSeconds;
  final int rxBytes;
  final int txBytes;
  final bool estimatedTraffic;
  final int timeLimitMinutes;
  final int dataLimitMb;
  final bool blocked;
  final String blockReason;
  final int firstSeenMs;
  final int lastSeenMs;
  final int sessionCount;

  int get totalBytes => rxBytes + txBytes;

  bool get hasLimits => timeLimitMinutes > 0 || dataLimitMb > 0;

  String get normalizedMac => mac.trim().toLowerCase();

  bool get canControlByMac =>
      normalizedMac.isNotEmpty && !normalizedMac.startsWith('ip:');

  String get displayTitle {
    if (nickname.isNotEmpty) return nickname;
    if (hostname.isNotEmpty) return hostname;
    if (ip.isNotEmpty) return ip;
    return mac.toUpperCase();
  }
}

@immutable
class HotspotDailyHistory {
  const HotspotDailyHistory({
    required this.dayKey,
    required this.deviceCount,
    required this.totalBytes,
    required this.totalOnlineSeconds,
    this.devices = const [],
  });

  factory HotspotDailyHistory.fromMap(Map<Object?, Object?> raw) {
    final devices = _parseClients(raw['devices']);
    return HotspotDailyHistory(
      dayKey: raw['dayKey']?.toString().trim() ?? '',
      deviceCount: (raw['deviceCount'] as num?)?.toInt() ?? devices.length,
      totalBytes: (raw['totalBytes'] as num?)?.toInt() ?? 0,
      totalOnlineSeconds: (raw['totalOnlineSeconds'] as num?)?.toInt() ?? 0,
      devices: devices,
    );
  }

  final String dayKey;
  final int deviceCount;
  final int totalBytes;
  final int totalOnlineSeconds;
  final List<TetherConnectedClient> devices;
}

typedef TetherDailyHistoryDay = HotspotDailyHistory;

@immutable
class HotspotAutomationConfig {
  const HotspotAutomationConfig({
    this.notifyNewClient = true,
    this.guestTimeLimitMinutes = 0,
    this.guestDataLimitMb = 0,
    this.warnAt80Percent = true,
    this.batteryGuardPercent = 0,
    this.sleepTimerEndMs = 0,
    this.idleAutoStopMinutes = 0,
  });

  factory HotspotAutomationConfig.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const HotspotAutomationConfig();
    return HotspotAutomationConfig(
      notifyNewClient: raw['notifyNewClient'] != false,
      guestTimeLimitMinutes:
          (raw['guestTimeLimitMinutes'] as num?)?.toInt() ?? 0,
      guestDataLimitMb: (raw['guestDataLimitMb'] as num?)?.toInt() ?? 0,
      warnAt80Percent: raw['warnAt80Percent'] != false,
      batteryGuardPercent: (raw['batteryGuardPercent'] as num?)?.toInt() ?? 0,
      sleepTimerEndMs: (raw['sleepTimerEndMs'] as num?)?.toInt() ?? 0,
      idleAutoStopMinutes: (raw['idleAutoStopMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  final bool notifyNewClient;
  final int guestTimeLimitMinutes;
  final int guestDataLimitMb;
  final bool warnAt80Percent;
  final int batteryGuardPercent;
  final int sleepTimerEndMs;
  final int idleAutoStopMinutes;

  HotspotAutomationConfig copyWith({
    bool? notifyNewClient,
    int? guestTimeLimitMinutes,
    int? guestDataLimitMb,
    bool? warnAt80Percent,
    int? batteryGuardPercent,
    int? sleepTimerEndMs,
    int? idleAutoStopMinutes,
  }) {
    return HotspotAutomationConfig(
      notifyNewClient: notifyNewClient ?? this.notifyNewClient,
      guestTimeLimitMinutes:
          guestTimeLimitMinutes ?? this.guestTimeLimitMinutes,
      guestDataLimitMb: guestDataLimitMb ?? this.guestDataLimitMb,
      warnAt80Percent: warnAt80Percent ?? this.warnAt80Percent,
      batteryGuardPercent: batteryGuardPercent ?? this.batteryGuardPercent,
      sleepTimerEndMs: sleepTimerEndMs ?? this.sleepTimerEndMs,
      idleAutoStopMinutes: idleAutoStopMinutes ?? this.idleAutoStopMinutes,
    );
  }

  Map<String, Object?> toMap() => {
    'notifyNewClient': notifyNewClient,
    'guestTimeLimitMinutes': guestTimeLimitMinutes,
    'guestDataLimitMb': guestDataLimitMb,
    'warnAt80Percent': warnAt80Percent,
    'batteryGuardPercent': batteryGuardPercent,
    'sleepTimerEndMs': sleepTimerEndMs,
    'idleAutoStopMinutes': idleAutoStopMinutes,
  };
}

@immutable
class SoftApConfigData {
  const SoftApConfigData({
    required this.supported,
    this.ok = false,
    this.ssid = '',
    this.passphrase = '',
    this.hidden = false,
    this.securityType = 1,
    this.band = 1,
    this.wifi6Enabled = false,
    this.supports5Ghz = false,
    this.supports6Ghz = false,
    this.supportsDualBand = false,
    this.supportsWifi6 = false,
    this.supportsWpa3 = false,
    this.qrPayload = '',
    this.active = false,
    this.error = '',
  });

  const SoftApConfigData.unsupported({this.error = ''})
    : supported = false,
      ok = false,
      ssid = '',
      passphrase = '',
      hidden = false,
      securityType = 1,
      band = 1,
      wifi6Enabled = false,
      supports5Ghz = false,
      supports6Ghz = false,
      supportsDualBand = false,
      supportsWifi6 = false,
      supportsWpa3 = false,
      qrPayload = '',
      active = false;

  factory SoftApConfigData.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const SoftApConfigData.unsupported();
    return SoftApConfigData(
      supported: raw['supported'] == true,
      ok: raw['ok'] == true,
      ssid: raw['ssid']?.toString() ?? '',
      passphrase: raw['passphrase']?.toString() ?? '',
      hidden: raw['hidden'] == true,
      securityType: (raw['securityType'] as num?)?.toInt() ?? 1,
      band: (raw['band'] as num?)?.toInt() ?? 1,
      wifi6Enabled: raw['wifi6Enabled'] == true,
      supports5Ghz: raw['supports5Ghz'] == true,
      supports6Ghz: raw['supports6Ghz'] == true,
      supportsDualBand: raw['supportsDualBand'] == true,
      supportsWifi6: raw['supportsWifi6'] == true,
      supportsWpa3: raw['supportsWpa3'] == true,
      qrPayload: raw['qrPayload']?.toString() ?? '',
      active: raw['active'] == true,
      error: raw['error']?.toString() ?? '',
    );
  }

  final bool supported;
  final bool ok;
  final String ssid;
  final String passphrase;
  final bool hidden;
  final int securityType;
  final int band;
  final bool wifi6Enabled;
  final bool supports5Ghz;
  final bool supports6Ghz;
  final bool supportsDualBand;
  final bool supportsWifi6;
  final bool supportsWpa3;
  final String qrPayload;
  final bool active;
  final String error;
}

typedef SoftApConfigInfo = SoftApConfigData;

@immutable
class AdbDiagnosticReport {
  const AdbDiagnosticReport({
    required this.sdkInt,
    required this.wifiConnected,
    required this.adbPaired,
    required this.daemonAlive,
    required this.contractVersion,
    required this.expectedContractVersion,
    required this.tcpModeEnabled,
    required this.tcpPort,
    required this.tcpPortListening,
    required this.wirelessPort,
    this.wirelessHost = '',
    required this.shizukuInstalled,
    required this.shizukuRunning,
    required this.shizukuGranted,
    required this.rootAvailable,
    this.usbDebuggingEnabled = true,
    this.recommendation = '',
  });

  const AdbDiagnosticReport.unsupported()
    : sdkInt = 0,
      wifiConnected = false,
      adbPaired = false,
      daemonAlive = false,
      contractVersion = 0,
      expectedContractVersion = 0,
      tcpModeEnabled = false,
      tcpPort = 5555,
      tcpPortListening = false,
      wirelessPort = -1,
      wirelessHost = '',
      shizukuInstalled = false,
      shizukuRunning = false,
      shizukuGranted = false,
      rootAvailable = false,
      usbDebuggingEnabled = true,
      recommendation = '';

  factory AdbDiagnosticReport.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const AdbDiagnosticReport.unsupported();
    return AdbDiagnosticReport(
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      wifiConnected: raw['wifiConnected'] == true,
      adbPaired: raw['adbPaired'] == true,
      daemonAlive: raw['daemonAlive'] == true,
      contractVersion: (raw['contractVersion'] as num?)?.toInt() ?? 0,
      expectedContractVersion:
          (raw['expectedContractVersion'] as num?)?.toInt() ?? 0,
      tcpModeEnabled: raw['tcpModeEnabled'] == true,
      tcpPort: (raw['tcpPort'] as num?)?.toInt() ?? 5555,
      tcpPortListening: raw['tcpPortListening'] == true,
      wirelessPort: (raw['wirelessPort'] as num?)?.toInt() ?? -1,
      wirelessHost: raw['wirelessHost']?.toString() ?? '',
      shizukuInstalled: raw['shizukuInstalled'] == true,
      shizukuRunning: raw['shizukuRunning'] == true,
      shizukuGranted: raw['shizukuGranted'] == true,
      rootAvailable: raw['rootAvailable'] == true,
      usbDebuggingEnabled: raw.containsKey('usbDebuggingEnabled')
          ? raw['usbDebuggingEnabled'] == true
          : true,
      recommendation: raw['recommendation']?.toString() ?? '',
    );
  }

  final int sdkInt;
  final bool wifiConnected;
  final bool adbPaired;
  final bool daemonAlive;
  final int contractVersion;
  final int expectedContractVersion;
  final bool tcpModeEnabled;
  final int tcpPort;
  final bool tcpPortListening;
  final int wirelessPort;
  final String wirelessHost;
  final bool shizukuInstalled;
  final bool shizukuRunning;
  final bool shizukuGranted;
  final bool rootAvailable;
  final bool usbDebuggingEnabled;
  final String recommendation;
}

typedef AdbDiagnosticResult = AdbDiagnosticReport;

@immutable
class ShizukuTetherStatus {
  const ShizukuTetherStatus({
    required this.state,
    required this.active,
    required this.wifiHotspotActive,
    required this.autoShareOnVpn,
    required this.includeUsb,
    required this.lastError,
    this.privilegeMode = 'none',
    this.shizukuInstalled = false,
    this.rootAvailable = false,
    this.rootGranted,
    this.adbPaired = false,
    this.adbHelperRunning = false,
    this.adbDaemonAlive = false,
    this.adbConnected,
    this.vpnReady,
    this.adbTcpMode = true,
    this.adbTcpPort = 5555,
    this.adbTcpActivePort = 0,
    this.usbDebuggingEnabled = true,
    this.oem = 'standard',
    this.sdkInt = 0,
    this.batteryUnrestricted = true,
    this.upstreamStatus = 'off',
    this.upstreamIface = '',
    this.sessionStartedAtMs = 0,
    this.serverNowMs = 0,
    this.shizukuVersion,
    this.connectedClients = const [],
    this.connectedClientCount = 0,
    this.strictKillSwitch = false,
    this.clientBlockingSupported = true,
    this.todayHotspotBytes = 0,
    this.blockedClients = const [],
    this.dailyClientHistory = const [],
    this.automationConfig = const HotspotAutomationConfig(),
    this.waitHotspotArmed = false,
    this.waitHotspotMode = '',
    this.waitHotspotState = 'off',
    this.waitHotspotPausedByBank = false,
  });

  const ShizukuTetherStatus.unsupported()
    : state = ShizukuState.notInstalled,
      active = false,
      wifiHotspotActive = false,
      autoShareOnVpn = false,
      includeUsb = false,
      lastError = '',
      privilegeMode = 'none',
      shizukuInstalled = false,
      rootAvailable = false,
      rootGranted = false,
      adbPaired = false,
      adbHelperRunning = false,
      adbDaemonAlive = false,
      adbConnected = null,
      vpnReady = null,
      adbTcpMode = true,
      adbTcpPort = 5555,
      adbTcpActivePort = 0,
      usbDebuggingEnabled = true,
      oem = 'standard',
      sdkInt = 0,
      batteryUnrestricted = true,
      upstreamStatus = 'off',
      upstreamIface = '',
      sessionStartedAtMs = 0,
      serverNowMs = 0,
      shizukuVersion = null,
      connectedClients = const [],
      connectedClientCount = 0,
      strictKillSwitch = false,
      clientBlockingSupported = true,
      todayHotspotBytes = 0,
      blockedClients = const [],
      dailyClientHistory = const [],
      automationConfig = const HotspotAutomationConfig(),
      waitHotspotArmed = false,
      waitHotspotMode = '',
      waitHotspotState = 'off',
      waitHotspotPausedByBank = false;

  factory ShizukuTetherStatus.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const ShizukuTetherStatus.unsupported();
    final state = switch (raw['state']?.toString()) {
      'not_running' => ShizukuState.notRunning,
      'no_permission' => ShizukuState.noPermission,
      'ready' => ShizukuState.ready,
      'active' => ShizukuState.active,
      _ => ShizukuState.notInstalled,
    };
    final clients = _parseClients(raw['connectedClients']);
    final blocked = _parseClients(raw['blockedClients']);
    final history = _parseHistory(raw['dailyClientHistory']);
    final autoRaw = raw['automationConfig'];
    return ShizukuTetherStatus(
      state: state,
      active: raw['active'] == true,
      wifiHotspotActive: raw['wifiHotspotActive'] == true,
      autoShareOnVpn: raw['autoShareOnVpn'] == true,
      includeUsb: raw['includeUsb'] == true,
      lastError: raw['lastError']?.toString() ?? '',
      privilegeMode: raw['privilegeMode']?.toString() ?? 'none',
      shizukuInstalled: raw['shizukuInstalled'] == true,
      rootAvailable: raw['rootAvailable'] == true,
      rootGranted: raw.containsKey('rootGranted')
          ? raw['rootGranted'] == true
          : null,
      adbPaired: raw['adbPaired'] == true,
      adbHelperRunning: raw['adbHelperRunning'] == true,
      adbDaemonAlive: raw['adbDaemonAlive'] == true,
      adbConnected: raw.containsKey('adbConnected')
          ? raw['adbConnected'] == true
          : null,
      vpnReady: raw.containsKey('vpnReady') ? raw['vpnReady'] == true : null,
      adbTcpMode: raw['adbTcpMode'] != false,
      adbTcpPort: (raw['adbTcpPort'] as num?)?.toInt() ?? 5555,
      adbTcpActivePort: (raw['adbTcpActivePort'] as num?)?.toInt() ?? 0,
      usbDebuggingEnabled: raw.containsKey('usbDebuggingEnabled')
          ? raw['usbDebuggingEnabled'] == true
          : true,
      oem: raw['oem']?.toString() ?? 'standard',
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      batteryUnrestricted: raw['batteryUnrestricted'] != false,
      upstreamStatus: raw['upstreamStatus']?.toString() ?? 'off',
      upstreamIface: raw['upstreamIface']?.toString() ?? '',
      sessionStartedAtMs: (raw['sessionStartedAtMs'] as num?)?.toInt() ?? 0,
      serverNowMs: (raw['serverNowMs'] as num?)?.toInt() ?? 0,
      shizukuVersion: (raw['shizukuVersion'] as num?)?.toInt(),
      connectedClients: clients,
      connectedClientCount:
          (raw['connectedClientCount'] as num?)?.toInt() ?? clients.length,
      strictKillSwitch: raw['strictKillSwitch'] == true,
      clientBlockingSupported: raw['clientBlockingSupported'] != false,
      todayHotspotBytes: (raw['todayHotspotBytes'] as num?)?.toInt() ?? 0,
      blockedClients: blocked,
      dailyClientHistory: history,
      automationConfig: autoRaw is Map
          ? HotspotAutomationConfig.fromMap(autoRaw)
          : const HotspotAutomationConfig(),
      waitHotspotArmed: raw['waitHotspotArmed'] == true,
      waitHotspotMode: raw['waitHotspotMode']?.toString() ?? '',
      waitHotspotState: raw['waitHotspotState']?.toString() ?? 'off',
      waitHotspotPausedByBank: raw['waitHotspotPausedByBank'] == true,
    );
  }

  final ShizukuState state;
  final bool active;
  final bool wifiHotspotActive;
  final bool waitHotspotArmed;
  final String waitHotspotMode;
  final String waitHotspotState;
  final bool waitHotspotPausedByBank;
  final bool autoShareOnVpn;
  final bool includeUsb;
  final String lastError;
  final String privilegeMode;
  final bool shizukuInstalled;
  final bool rootAvailable;
  final bool? rootGranted;
  final bool adbPaired;

  bool get effectiveRootGranted => rootGranted ?? rootAvailable;
  final bool adbHelperRunning;
  final bool adbDaemonAlive;
  final bool? adbConnected;
  final bool? vpnReady;
  final bool adbTcpMode;

  bool get effectiveAdbConnected =>
      adbConnected ?? (adbDaemonAlive || adbTcpActivePort > 0);
  final int adbTcpPort;
  final int adbTcpActivePort;
  final bool usbDebuggingEnabled;
  final String oem;
  final int sdkInt;
  final bool batteryUnrestricted;
  final String upstreamStatus;
  final String upstreamIface;
  final int sessionStartedAtMs;
  final int serverNowMs;
  final int? shizukuVersion;
  final List<TetherConnectedClient> connectedClients;
  final int connectedClientCount;
  final bool strictKillSwitch;
  final bool clientBlockingSupported;
  final int todayHotspotBytes;
  final List<TetherConnectedClient> blockedClients;
  final List<HotspotDailyHistory> dailyClientHistory;
  final HotspotAutomationConfig automationConfig;
}

@immutable
class ShizukuTetherActionResult {
  const ShizukuTetherActionResult({
    required this.ok,
    this.error = '',
    this.message = '',
    this.status,
  });

  factory ShizukuTetherActionResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) {
      return const ShizukuTetherActionResult(ok: false, error: 'unsupported');
    }
    final statusRaw = raw['status'];
    return ShizukuTetherActionResult(
      ok: raw['ok'] == true,
      error: raw['error']?.toString() ?? '',
      message: raw['message']?.toString() ?? '',
      status: statusRaw is Map ? ShizukuTetherStatus.fromMap(statusRaw) : null,
    );
  }

  final bool ok;
  final String error;
  final String message;
  final ShizukuTetherStatus? status;
}

@immutable
class CellularIpResetResult {
  const CellularIpResetResult({
    required this.ok,
    this.mode = 'none',
    this.downgraded = false,
    this.beforeIp = '',
    this.afterIp = '',
    this.ipChanged = false,
    this.onWifi = false,
    this.needPrivilege = false,
    this.error = '',
  });

  factory CellularIpResetResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) {
      return const CellularIpResetResult(ok: false);
    }
    return CellularIpResetResult(
      ok: raw['ok'] == true,
      mode: raw['mode']?.toString().trim() ?? 'none',
      downgraded: raw['downgraded'] == true,
      beforeIp: raw['beforeIp']?.toString().trim() ?? '',
      afterIp: raw['afterIp']?.toString().trim() ?? '',
      ipChanged: raw['ipChanged'] == true,
      onWifi: raw['onWifi'] == true,
      needPrivilege: raw['needPrivilege'] == true,
      error: raw['error']?.toString().trim() ?? '',
    );
  }

  final bool ok;
  final String mode;
  final bool downgraded;
  final String beforeIp;
  final String afterIp;
  final bool ipChanged;
  final bool onWifi;
  final bool needPrivilege;
  final String error;
}

List<TetherConnectedClient> _parseClients(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final entry in raw)
      if (entry is Map) TetherConnectedClient.fromMap(entry),
  ];
}

List<HotspotDailyHistory> _parseHistory(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final entry in raw)
      if (entry is Map) HotspotDailyHistory.fromMap(entry),
  ];
}
