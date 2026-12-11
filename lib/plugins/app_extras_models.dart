class DeveloperPrivacyStatus {
  const DeveloperPrivacyStatus({
    required this.sdkInt,
    required this.developerOptionsEnabled,
    required this.usbDebuggingEnabled,
    required this.wirelessDebuggingEnabled,
    required this.waitForDebuggerEnabled,
    required this.exposedCount,
    required this.isBankSafe,
    required this.hasWriteSecureSettings,
    required this.stealthActive,
    required this.hasSnapshot,
    required this.savedUsbDebugging,
    required this.savedWirelessDebugging,
    required this.hotspotActive,
    required this.canAutoGrant,
    required this.oem,
    required this.adbGrantCommand,
    this.stealthMode = 'debug_only',
    this.debugOnlyHidden = false,
    this.hotspotSafeHidden = false,
    this.hasWifi = false,
    this.adbPaired = false,
    this.autoRestoreMinutes = 0,
    this.autoRestoreDeadlineMs = 0,
    this.enabledAccessibilityServices = const [],
    this.customSafeApps = const [],
    this.canPinShortcuts = false,
    this.persistentGuardEnabled = false,
    this.hasUsageStatsPermission = false,
    this.hasNotificationPermission = true,
  });

  const DeveloperPrivacyStatus.unsupported()
    : sdkInt = 0,
      developerOptionsEnabled = false,
      usbDebuggingEnabled = false,
      wirelessDebuggingEnabled = false,
      waitForDebuggerEnabled = false,
      exposedCount = 0,
      isBankSafe = true,
      hasWriteSecureSettings = false,
      stealthActive = false,
      hasSnapshot = false,
      savedUsbDebugging = true,
      savedWirelessDebugging = false,
      hotspotActive = false,
      canAutoGrant = false,
      oem = 'standard',
      adbGrantCommand =
          'adb shell pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS',
      stealthMode = 'debug_only',
      debugOnlyHidden = false,
      hotspotSafeHidden = false,
      hasWifi = false,
      adbPaired = false,
      autoRestoreMinutes = 0,
      autoRestoreDeadlineMs = 0,
      enabledAccessibilityServices = const [],
      customSafeApps = const [],
      canPinShortcuts = false,
      persistentGuardEnabled = false,
      hasUsageStatsPermission = false,
      hasNotificationPermission = true;

  factory DeveloperPrivacyStatus.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const DeveloperPrivacyStatus.unsupported();
    final dev = raw['developerOptionsEnabled'] == true;
    final usb = raw['usbDebuggingEnabled'] == true;
    final wifi = raw['wirelessDebuggingEnabled'] == true;
    final waitDbg = raw['waitForDebuggerEnabled'] == true;
    final exposed =
        (raw['exposedCount'] as num?)?.toInt() ??
        ((dev ? 1 : 0) + (usb ? 1 : 0) + (wifi ? 1 : 0) + (waitDbg ? 1 : 0));
    final rawA11y = raw['enabledAccessibilityServices'];
    final a11y = <({String packageName, String label})>[];
    if (rawA11y is List) {
      for (final item in rawA11y) {
        if (item is Map) {
          final pkg = item['package']?.toString().trim() ?? '';
          final lbl = item['label']?.toString().trim() ?? '';
          if (pkg.isNotEmpty) {
            a11y.add((packageName: pkg, label: lbl.isEmpty ? pkg : lbl));
          }
        }
      }
    }
    final rawCustom = raw['customSafeApps'];
    final customApps = <String>[
      if (rawCustom is List)
        for (final item in rawCustom)
          if (item.toString().trim().isNotEmpty) item.toString().trim(),
    ];
    return DeveloperPrivacyStatus(
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
      developerOptionsEnabled: dev,
      usbDebuggingEnabled: usb,
      wirelessDebuggingEnabled: wifi,
      waitForDebuggerEnabled: waitDbg,
      exposedCount: exposed,
      isBankSafe: raw['isBankSafe'] == true || exposed == 0,
      hasWriteSecureSettings: raw['hasWriteSecureSettings'] == true,
      stealthActive: raw['stealthActive'] == true,
      hasSnapshot: raw['hasSnapshot'] == true,
      savedUsbDebugging: raw['savedUsbDebugging'] != false,
      savedWirelessDebugging: raw['savedWirelessDebugging'] == true,
      hotspotActive: raw['hotspotActive'] == true,
      canAutoGrant: raw['canAutoGrant'] == true,
      oem: raw['oem']?.toString() ?? 'standard',
      adbGrantCommand:
          raw['adbGrantCommand']?.toString() ??
          'adb shell pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS',
      stealthMode: raw['stealthMode']?.toString() ?? 'debug_only',
      debugOnlyHidden:
          raw['debugOnlyHidden'] == true || (!usb && !wifi && !waitDbg),
      hotspotSafeHidden: raw['hotspotSafeHidden'] == true,
      hasWifi: raw['hasWifi'] == true,
      adbPaired: raw['adbPaired'] == true,
      autoRestoreMinutes: (raw['autoRestoreMinutes'] as num?)?.toInt() ?? 0,
      autoRestoreDeadlineMs:
          (raw['autoRestoreDeadlineMs'] as num?)?.toInt() ?? 0,
      enabledAccessibilityServices: a11y,
      customSafeApps: customApps,
      canPinShortcuts: raw['canPinShortcuts'] == true,
      persistentGuardEnabled: raw['persistentGuardEnabled'] == true,
      hasUsageStatsPermission: raw['hasUsageStatsPermission'] == true,
      hasNotificationPermission: raw['hasNotificationPermission'] != false,
    );
  }

  final int sdkInt;
  final bool developerOptionsEnabled;
  final bool usbDebuggingEnabled;
  final bool wirelessDebuggingEnabled;
  final bool waitForDebuggerEnabled;
  final int exposedCount;
  final bool isBankSafe;
  final bool hasWriteSecureSettings;
  final bool stealthActive;
  final bool hasSnapshot;
  final bool savedUsbDebugging;
  final bool savedWirelessDebugging;
  final bool hotspotActive;
  final bool canAutoGrant;
  final String oem;
  final String adbGrantCommand;
  final String stealthMode;
  final bool debugOnlyHidden;
  final bool hotspotSafeHidden;
  final bool hasWifi;
  final bool adbPaired;
  final int autoRestoreMinutes;
  final int autoRestoreDeadlineMs;
  final List<({String packageName, String label})> enabledAccessibilityServices;
  final List<String> customSafeApps;
  final bool canPinShortcuts;
  final bool persistentGuardEnabled;
  final bool hasUsageStatsPermission;
  final bool hasNotificationPermission;

  bool get isDebugOnlyMode => stealthMode == 'debug_only';

  bool get isKeepHotspotMode => stealthMode == 'keep_hotspot';

  bool get isFullMode => stealthMode == 'full';

  int get debugExposedCount =>
      (usbDebuggingEnabled ? 1 : 0) +
      (wirelessDebuggingEnabled ? 1 : 0) +
      (waitForDebuggerEnabled ? 1 : 0);

  bool get isBankReady => isBankSafe || debugOnlyHidden;

  bool get isHiddenForCurrentMode => switch (stealthMode) {
    'keep_hotspot' => isBankSafe || hotspotSafeHidden,
    'debug_only' => debugOnlyHidden,
    _ => isBankSafe,
  };
}

class DeveloperPrivacyActionResult {
  const DeveloperPrivacyActionResult({
    required this.ok,
    this.error = '',
    this.message = '',
    this.status,
  });

  final bool ok;
  final String error;
  final String message;
  final DeveloperPrivacyStatus? status;
}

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

class TetherDailyHistoryDay {
  const TetherDailyHistoryDay({
    required this.dayKey,
    required this.deviceCount,
    required this.totalBytes,
    required this.totalOnlineSeconds,
    this.devices = const [],
  });

  factory TetherDailyHistoryDay.fromMap(Map<Object?, Object?> raw) {
    final devicesRaw = raw['devices'];
    final devices = <TetherConnectedClient>[
      if (devicesRaw is List)
        for (final entry in devicesRaw)
          if (entry is Map) TetherConnectedClient.fromMap(entry),
    ];
    return TetherDailyHistoryDay(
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

  Map<String, dynamic> toMap() => {
    'notifyNewClient': notifyNewClient,
    'guestTimeLimitMinutes': guestTimeLimitMinutes,
    'guestDataLimitMb': guestDataLimitMb,
    'warnAt80Percent': warnAt80Percent,
    'batteryGuardPercent': batteryGuardPercent,
    'sleepTimerEndMs': sleepTimerEndMs,
    'idleAutoStopMinutes': idleAutoStopMinutes,
  };
}

class SoftApConfigInfo {
  const SoftApConfigInfo({
    required this.supported,
    this.ok = false,
    this.ssid = '',
    this.passphrase = '',
    this.hidden = false,
    this.securityType = 1,
    this.qrPayload = '',
    this.active = false,
    this.error = '',
  });

  const SoftApConfigInfo.unsupported({this.error = ''})
    : supported = false,
      ok = false,
      ssid = '',
      passphrase = '',
      hidden = false,
      securityType = 1,
      qrPayload = '',
      active = false;

  factory SoftApConfigInfo.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const SoftApConfigInfo.unsupported();
    return SoftApConfigInfo(
      supported: raw['supported'] == true,
      ok: raw['ok'] == true,
      ssid: raw['ssid']?.toString() ?? '',
      passphrase: raw['passphrase']?.toString() ?? '',
      hidden: raw['hidden'] == true,
      securityType: (raw['securityType'] as num?)?.toInt() ?? 1,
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
  final String qrPayload;
  final bool active;
  final String error;
}

class AdbDiagnosticResult {
  const AdbDiagnosticResult({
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

  const AdbDiagnosticResult.unsupported()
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

  factory AdbDiagnosticResult.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const AdbDiagnosticResult.unsupported();
    return AdbDiagnosticResult(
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

enum ShizukuState { notInstalled, notRunning, noPermission, ready, active }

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
    this.adbPaired = false,
    this.adbHelperRunning = false,
    this.adbDaemonAlive = false,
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
      adbPaired = false,
      adbHelperRunning = false,
      adbDaemonAlive = false,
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
      automationConfig = const HotspotAutomationConfig();

  factory ShizukuTetherStatus.fromMap(Map<Object?, Object?>? raw) {
    if (raw == null) return const ShizukuTetherStatus.unsupported();
    final state = switch (raw['state']?.toString()) {
      'not_running' => ShizukuState.notRunning,
      'no_permission' => ShizukuState.noPermission,
      'ready' => ShizukuState.ready,
      'active' => ShizukuState.active,
      _ => ShizukuState.notInstalled,
    };
    final clientsRaw = raw['connectedClients'];
    final clients = <TetherConnectedClient>[
      if (clientsRaw is List)
        for (final entry in clientsRaw)
          if (entry is Map) TetherConnectedClient.fromMap(entry),
    ];
    final blockedRaw = raw['blockedClients'];
    final blocked = <TetherConnectedClient>[
      if (blockedRaw is List)
        for (final entry in blockedRaw)
          if (entry is Map) TetherConnectedClient.fromMap(entry),
    ];
    final historyRaw = raw['dailyClientHistory'];
    final history = <TetherDailyHistoryDay>[
      if (historyRaw is List)
        for (final entry in historyRaw)
          if (entry is Map) TetherDailyHistoryDay.fromMap(entry),
    ];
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
      adbPaired: raw['adbPaired'] == true,
      adbHelperRunning: raw['adbHelperRunning'] == true,
      adbDaemonAlive: raw['adbDaemonAlive'] == true,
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
    );
  }

  final ShizukuState state;
  final bool active;
  final bool wifiHotspotActive;
  final bool autoShareOnVpn;
  final bool includeUsb;
  final String lastError;
  final String privilegeMode;
  final bool shizukuInstalled;
  final bool rootAvailable;
  final bool adbPaired;
  final bool adbHelperRunning;
  final bool adbDaemonAlive;
  final bool adbTcpMode;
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
  final List<TetherDailyHistoryDay> dailyClientHistory;
  final HotspotAutomationConfig automationConfig;
}

class ShizukuTetherActionResult {
  const ShizukuTetherActionResult({
    required this.ok,
    this.error = '',
    this.message = '',
    this.status,
  });

  final bool ok;
  final String error;
  final String message;
  final ShizukuTetherStatus? status;
}

class CellularIpResetResult {
  const CellularIpResetResult({
    required this.ok,
    this.mode = 'none',
    this.downgraded = false,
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
      needPrivilege: raw['needPrivilege'] == true,
      error: raw['error']?.toString().trim() ?? '',
    );
  }

  final bool ok;
  final String mode;
  final bool downgraded;
  final bool needPrivilege;
  final String error;
}
