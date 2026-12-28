import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'privilege_overview_section.dart';
import 'tether_hub_extras.dart';
import 'tether_prerequisites_section.dart';

export 'tether_hub_extras.dart'
    show
        activeSharingSheetCount,
        beginSharingSheetMount,
        canOpenSharingSheet,
        endSharingSheetMount,
        finishSharingSheetOpenAttempt,
        markSharingSheetOpening,
        resetSharingSheetMountStateForTest;

typedef TetherAndroidHubViewData = ({
  TetherShareMode shareMode,
  TetherModeAccess modeAccess,
  bool hasRoot,
  bool rootShare,
  bool allowLan,
  bool isVpnRunning,
  List<String> proxyAddresses,
  bool hasDetectedProxyAddress,
  String host,
  int mixedPort,
  bool hideIp,
});

typedef AndroidTetherSnapshot = ({
  ShizukuTetherStatus status,
  BankPrivacyStatus bankPrivacy,
  String gatewayIp,
  bool rootActive,
  AdbPairingStatus pairingStatus,
  bool? vpnReady,
  bool? lanGranted,
});

const _periodicBridgeProbeTimeout = Duration(seconds: 2);

Future<T?> probeBridgeBounded<T>(
  Future<T> Function() call, {
  Duration timeout = _periodicBridgeProbeTimeout,
}) async {
  try {
    return await call().timeout(timeout);
  } catch (_) {
    return null;
  }
}

bool isAndroidLanPermissionVerified({
  required bool isAndroidMode,
  required bool hasPlugin,
  required int sdkInt,
  required bool? lanGranted,
}) =>
    !isAndroidMode ||
    !hasPlugin ||
    (sdkInt > 0 && sdkInt < 37) ||
    lanGranted == true;

TetherAndroidHubViewData resolveTetherAndroidHubViewData({
  required ShizukuTetherStatus status,
  required bool hasRootBase,
  required bool? liveRootActive,
  required bool savedRoot,
  required String? preferredRaw,
  required TetherShareMode? selectedShareMode,
  required String lanGatewayIp,
  required String? localIp,
  required List<String> addresses,
  required String? selectedAddress,
  required bool allowLan,
  required bool isVpnRunning,
  required int mixedPort,
  required bool hideIp,
  bool lanPermissionDenied = false,
}) {
  // Never flash Root as active from persisted preference before live check.
  final rootShare = isVpnRunning && liveRootActive == true;
  final proxyAddresses = mergeAndroidProxyAddresses(
    lanGatewayIp: lanGatewayIp,
    localIp: localIp,
    addresses: addresses,
  );
  final host =
      (selectedAddress != null && proxyAddresses.contains(selectedAddress))
      ? selectedAddress
      : (proxyAddresses.firstOrNull ?? '');
  final hasRoot = hasRootBase || rootShare;
  final shareMode =
      selectedShareMode ??
      resolveDefaultTetherShareMode(
        hasRoot: hasRoot,
        sdkInt: status.sdkInt,
        testtunActive: status.active,
        rootIptablesActive: rootShare,
        preferredMode: parseTetherShareMode(preferredRaw),
      );
  return (
    shareMode: shareMode,
    modeAccess: resolveTetherModeAccess(
      shareMode,
      status: status,
      hasRoot: hasRoot,
      lanPermissionDenied: lanPermissionDenied,
    ),
    hasRoot: hasRoot,
    rootShare: rootShare,
    allowLan: allowLan,
    isVpnRunning: isVpnRunning,
    proxyAddresses: proxyAddresses,
    hasDetectedProxyAddress: proxyAddresses.isNotEmpty,
    host: host,
    mixedPort: mixedPort,
    hideIp: hideIp,
  );
}

String expectedNativeWaitMode(TetherShareMode mode) => switch (mode) {
  TetherShareMode.autoTesttun => 'auto_testtun',
  TetherShareMode.rootIptables => 'root_iptables',
  TetherShareMode.proxyLan => '',
};

Future<bool> syncPreferredShareMode(
  MobileAppPlugin? plugin,
  String mode, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  if (plugin == null) return true;
  try {
    await plugin.setPreferredShareMode(mode).timeout(timeout);
    return true;
  } on TimeoutException {
    return false;
  } catch (_) {
    return true;
  }
}

Future<AndroidTetherSnapshot> fetchAndroidTetherSnapshot({
  required MobileAppPlugin plugin,
  required SystemAction actions,
  required AdbPairingStatus fallbackPairing,
  required bool isVpnStarted,
  int previousSdkInt = 0,
  bool? previousLanGranted,
}) async {
  final shouldProbePermEarly = previousSdkInt == 0 || previousSdkInt >= 37;
  final (
    nextOpt,
    bankOpt,
    gatewayOpt,
    rootOpt,
    pairingOpt,
    vpnOpt,
    permEarly,
  ) = await (
    probeBridgeBounded(plugin.getShizukuTetherStatus),
    probeBridgeBounded(actions.getBankPrivacyStatus),
    probeBridgeBounded(plugin.getHotspotLanGatewayIp),
    probeBridgeBounded(actions.isRootHotspotActive),
    probeBridgeBounded(actions.getAdbPairingStatus),
    isVpnStarted
        ? probeBridgeBounded(plugin.isVpnReadyForTether)
        : Future<bool?>.value(false),
    shouldProbePermEarly
        ? probeBridgeBounded(plugin.hasLocalNetworkPermission)
        : Future<bool?>.value(null),
  ).wait;
  final next = nextOpt ?? const ShizukuTetherStatus.unsupported();
  final bank = bankOpt ?? const BankPrivacyStatus.unsupported();
  final gatewayIp = gatewayOpt ?? '';
  final rootActive = rootOpt ?? false;
  final pairing = pairingOpt ?? fallbackPairing;
  final vpnReady = isVpnStarted ? (vpnOpt ?? false) : false;
  bool? lanGranted;
  if (next.sdkInt > 0 && next.sdkInt < 37) {
    lanGranted = true;
  } else {
    final probed = shouldProbePermEarly
        ? permEarly
        : await probeBridgeBounded(plugin.hasLocalNetworkPermission);
    lanGranted = probed ?? (previousLanGranted == false ? false : null);
  }
  return (
    status: next,
    bankPrivacy: bank,
    gatewayIp: gatewayIp,
    rootActive: rootActive,
    pairingStatus: pairing,
    vpnReady: vpnReady,
    lanGranted: lanGranted,
  );
}

/// Polls native Android VPN readiness until the tunnel is live (not starting
/// or in Standby). Fails closed if the bridge throws, times out, or VPN stops.
Future<bool> waitForVpnReadyForTether({
  required MobileAppPlugin plugin,
  required bool Function() isVpnStarted,
  required bool Function() isCancelled,
  Duration timeout = const Duration(seconds: 8),
  Duration pollInterval = const Duration(milliseconds: 250),
  Future<void> Function(Duration)? delay,
  DateTime Function()? now,
}) async {
  final wait = delay ?? Future<void>.delayed;
  final readNow = now ?? DateTime.now;
  var elapsed = Duration.zero;
  while (true) {
    if (isCancelled()) return false;
    final remaining = timeout - elapsed;
    if (isVpnStarted()) {
      if (remaining <= Duration.zero) return false;
      final startedAt = readNow();
      try {
        final ready = await plugin.isVpnReadyForTether().timeout(remaining);
        final callElapsed = readNow().difference(startedAt);
        if (callElapsed > Duration.zero) elapsed += callElapsed;
        if (isCancelled() || !isVpnStarted() || elapsed > timeout) {
          return false;
        }
        if (ready) return true;
      } on TimeoutException {
        return false;
      } catch (_) {
        return false;
      }
    }
    if (elapsed >= timeout) return false;
    final left = timeout - elapsed;
    final step = pollInterval <= left ? pollInterval : left;
    final waitStart = readNow();
    await wait(step);
    final waitElapsed = readNow().difference(waitStart);
    elapsed += waitElapsed > step ? waitElapsed : step;
  }
}

Future<void> startVpnWithErrorBanner({
  required WidgetRef ref,
  required bool Function() isMounted,
}) async {
  try {
    await ensureVpnStartedForHotspot(ref: ref, isMounted: isMounted);
  } catch (e) {
    if (isMounted()) {
      dialogs.showBanner(compactError(e), level: BannerLevel.error);
    }
  }
}

bool shouldDisarmOnModeSelect(
  TetherShareMode next, {
  required ShizukuTetherStatus status,
  required bool? liveRootActive,
}) =>
    next == TetherShareMode.proxyLan ||
    (status.waitHotspotArmed &&
        status.waitHotspotMode != expectedNativeWaitMode(next)) ||
    status.waitHotspotPausedByBank ||
    (next == TetherShareMode.rootIptables && status.active) ||
    (next == TetherShareMode.autoTesttun && liveRootActive == true);

int? nextLiveExtraSeconds({
  required ShizukuTetherStatus status,
  required bool isVpnStarted,
  required bool? liveRootActive,
  required DateTime syncedAt,
  required int currentExtra,
}) {
  if (!status.active && (!isVpnStarted || liveRootActive != true)) return null;
  final elapsed = DateTime.now().difference(syncedAt).inSeconds.clamp(0, 60);
  return elapsed == currentExtra ? null : elapsed;
}

Future<bool> handleLocalNetworkFix({
  required MobileAppPlugin? plugin,
  required AppLocalizations l,
  required bool Function() isMounted,
  bool Function()? isCancelled,
}) async {
  if (plugin == null || !isMounted() || isCancelled?.call() == true) {
    return false;
  }
  var granted = false;
  try {
    granted = await plugin.requestLocalNetworkPermission(userInitiated: true);
  } catch (_) {
    granted = false;
  }
  if (!granted && isMounted() && isCancelled?.call() != true) {
    dialogs.showBanner(
      l.tetherLocalNetOpenSettingsTip,
      level: BannerLevel.warning,
    );
    try {
      await plugin.openAppSettings();
    } catch (_) {}
  }
  return granted;
}

Future<bool> prepareAndroidProxyLanToggle({
  required MobileAppPlugin plugin,
  required AppLocalizations l,
  required int sdkInt,
  required bool lanPermissionDenied,
  required Future<void> Function() onFixLocalNetwork,
  required void Function() onMarkLanDenied,
  required Future<bool> Function() ensureVpnStarted,
  required bool Function() isVpnStarted,
  required bool Function() isCancelled,
  required void Function(bool ready) onVpnReady,
  required void Function() persistProxyLanPreference,
  required Future<void> Function() disarmConflictingModes,
  bool Function()? isLanDeniedNow,
  bool Function()? needsLanReverify,
  bool Function()? isVpnStillReady,
  String? previousPreferredMode,
  bool Function()? shouldRestorePreferredMode,
  Duration vpnReadyTimeout = const Duration(seconds: 8),
  Duration vpnReadyPollInterval = const Duration(milliseconds: 250),
  Duration saveModeTimeout = const Duration(seconds: 4),
  Future<void> Function(Duration)? delay,
}) async {
  bool lanDenied() => isLanDeniedNow?.call() ?? false;
  bool vpnReadyNow() => isVpnStillReady?.call() ?? true;
  if (lanPermissionDenied) {
    if (!isCancelled()) await onFixLocalNetwork();
    return false;
  }
  if (sdkInt == 0 || sdkInt >= 37) {
    final hasPerm = await probeBridgeBounded(plugin.hasLocalNetworkPermission);
    if (isCancelled()) return false;
    if (hasPerm != true) {
      if (hasPerm == false) onMarkLanDenied();
      if (!isCancelled()) await onFixLocalNetwork();
      return false;
    }
  }
  if (isCancelled()) return false;
  if (!await ensureVpnStarted()) return false;
  if (isCancelled() || !isVpnStarted() || lanDenied()) return false;
  final ready = await waitForVpnReadyForTether(
    plugin: plugin,
    isVpnStarted: isVpnStarted,
    isCancelled: isCancelled,
    timeout: vpnReadyTimeout,
    pollInterval: vpnReadyPollInterval,
    delay: delay,
  );
  if (!ready || isCancelled() || !isVpnStarted() || lanDenied()) {
    if (!ready && !isCancelled()) {
      onVpnReady(false);
      dialogs.showBanner(l.tetherVpnNotReadyTip, level: BannerLevel.warning);
    }
    return false;
  }
  onVpnReady(true);
  void restoreNativeMode() {
    final prev = previousPreferredMode;
    if (prev != null &&
        prev != TetherShareMode.proxyLan.name &&
        (shouldRestorePreferredMode?.call() ?? true)) {
      unawaited(syncPreferredShareMode(plugin, prev));
    }
  }

  final synced = await syncPreferredShareMode(
    plugin,
    TetherShareMode.proxyLan.name,
    timeout: saveModeTimeout,
  );
  if (!synced ||
      isCancelled() ||
      !isVpnStarted() ||
      !vpnReadyNow() ||
      lanDenied()) {
    restoreNativeMode();
    return false;
  }
  if ((sdkInt == 0 || sdkInt >= 37) && (needsLanReverify?.call() ?? false)) {
    final rechecked = await probeBridgeBounded(
      plugin.hasLocalNetworkPermission,
    );
    if (rechecked != true) {
      if (rechecked == false) onMarkLanDenied();
      restoreNativeMode();
      return false;
    }
    if (isCancelled() || !isVpnStarted() || !vpnReadyNow()) {
      restoreNativeMode();
      return false;
    }
  }
  await disarmConflictingModes();
  if (isCancelled() || !isVpnStarted() || !vpnReadyNow() || lanDenied()) {
    restoreNativeMode();
    return false;
  }
  persistProxyLanPreference();
  return true;
}

typedef WaitToggleOutcome = ({
  ShizukuTetherStatus status,
  bool armedOk,
  bool liveRoot,
  String errorMessage,
});

Future<WaitToggleOutcome?> executeWaitHotspotModeToggle({
  required MobileAppPlugin plugin,
  required SystemAction actions,
  required AppLocalizations l,
  required TetherShareMode mode,
  required bool enable,
  required void Function() persistPreferredMode,
  required bool Function() isMounted,
}) async {
  final isRoot = mode == TetherShareMode.rootIptables;
  if (enable) {
    persistPreferredMode();
    await syncPreferredShareMode(plugin, mode.name);
    if (!isMounted()) return null;
  }
  final nativeMode = expectedNativeWaitMode(mode);
  final next = await plugin.setWaitHotspotMode(
    enabled: enable,
    mode: nativeMode,
  );
  final armed = next.waitHotspotArmed && next.waitHotspotMode == nativeMode;
  if (enable && !armed) {
    return (
      status: next,
      armedOk: false,
      liveRoot: false,
      errorMessage: next.lastError.isNotEmpty
          ? next.lastError
          : l.tetherWaitHotspotArmFailedTip,
    );
  }
  final liveRoot = isRoot && enable
      ? await actions.isRootHotspotActive()
      : false;
  return (status: next, armedOk: true, liveRoot: liveRoot, errorMessage: '');
}

Future<ShizukuTetherStatus?> disarmConflictingHotspotModes({
  required MobileAppPlugin? plugin,
  required bool isAndroidMode,
  required bool hasConflictingHook,
  required bool clearAutoShare,
  required bool autoShareEnabled,
  required VoidCallback disableAutoShare,
  required VoidCallback disableRootShare,
  required void Function(ShizukuTetherStatus next) onDisarmed,
  required String? infoBanner,
}) async {
  if (!isAndroidMode || plugin == null) return null;
  if (clearAutoShare && autoShareEnabled) disableAutoShare();
  if (!hasConflictingHook) return null;
  try {
    final next = await plugin.setWaitHotspotMode(enabled: false, mode: '');
    disableRootShare();
    onDisarmed(next);
    if (infoBanner != null) {
      dialogs.showBanner(infoBanner, level: BannerLevel.info);
    }
    return next;
  } catch (_) {
    return null;
  }
}

Future<void> executeAllowLanToggle({
  required AppLocalizations l,
  required bool enable,
  required bool isAndroidMode,
  required bool previousAllowLan,
  required Future<bool> Function() prepareAndroid,
  required void Function(bool value) setAllowLan,
  required bool Function() isConfigMounted,
  required Future<bool> Function() applyProfile,
  required Future<void> Function() startDesktopVpn,
  required bool Function() isVpnUpAfterApply,
  required int Function() mixedPort,
  required bool Function() isMounted,
  required void Function(String message) onApplyError,
  required VoidCallback onRefreshAndroid,
}) async {
  void rollback() {
    if (isConfigMounted()) setAllowLan(previousAllowLan);
  }

  try {
    if (enable && isAndroidMode && !await prepareAndroid()) return;
    setAllowLan(enable);
    if (!await applyProfile()) {
      rollback();
      if (isMounted()) onApplyError(l.tetherAllowLanApplyError);
      return;
    }
    if (!isMounted()) return;
    if (enable && !isAndroidMode && !isVpnUpAfterApply()) {
      await startDesktopVpn();
      if (!isMounted()) return;
    }
    if (enable && !isVpnUpAfterApply()) {
      dialogs.showBanner(
        l.tetherProxyVpnOffSubtitle(mixedPort()),
        level: BannerLevel.warning,
      );
    } else {
      dialogs.showBanner(
        enable ? l.tetherAllowLanEnabledTip : l.tetherAllowLanDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    }
    if (isAndroidMode) onRefreshAndroid();
  } catch (error) {
    rollback();
    if (!isMounted()) return;
    final detail = compactError(error);
    onApplyError(detail.isEmpty ? l.tetherAllowLanApplyError : detail);
  }
}

Future<void> executeStartSystemHotspotNow({
  required MobileAppPlugin plugin,
  required Future<bool> Function() ensureVpnStarted,
  required bool Function() isMounted,
  required void Function(ShizukuTetherStatus next) onStatus,
  required VoidCallback onRefresh,
}) async {
  try {
    if (!await ensureVpnStarted()) return;
    final next = await plugin.startSystemHotspotNow();
    if (!isMounted()) return;
    onStatus(next);
    if (!next.wifiHotspotActive && next.lastError.isNotEmpty) {
      dialogs.showBanner(next.lastError, level: BannerLevel.error);
    }
    onRefresh();
  } catch (e) {
    if (isMounted()) {
      dialogs.showBanner(compactError(e), level: BannerLevel.error);
    }
  }
}

Future<void> executeRootAccessCheck({
  required MobileAppPlugin plugin,
  required AppLocalizations l,
  required bool Function() isMounted,
  required void Function(bool granted) onResult,
  required VoidCallback onRefresh,
}) async {
  final granted = await plugin.requestTetherRootAccess();
  if (!isMounted()) return;
  onResult(granted);
  dialogs.showBanner(
    granted ? l.privilegeCheckRootGranted : l.privilegeCheckRootDenied,
    level: granted ? BannerLevel.success : BannerLevel.warning,
  );
  if (granted) onRefresh();
}

Future<void> executeHideDebugNow({
  required SystemAction actions,
  required bool Function() isMounted,
  required VoidCallback onRefresh,
}) async {
  final res = await actions.enableBankPrivacy(
    mode: 'debug_only',
    persistMode: false,
  );
  if (!isMounted()) return;
  onRefresh();
  final msg = res.ok ? res.message : res.error;
  if (msg.isNotEmpty) {
    dialogs.showBanner(
      msg,
      level: res.ok ? BannerLevel.success : BannerLevel.warning,
    );
  }
}

Future<void> executeShizukuPermissionRequest({
  required MobileAppPlugin? plugin,
  required AppLocalizations l,
  required Future<void> Function() refreshStatus,
  required bool Function() isMounted,
}) async {
  final granted = await plugin?.requestShizukuPermission() ?? false;
  await refreshStatus();
  if (isMounted() && !granted) {
    dialogs.showBanner(l.shizukuStateNoPermission, level: BannerLevel.warning);
  }
}

Future<List<String>> loadNormalizedLanAddresses(
  Future<List<String>> Function() loader,
) async {
  try {
    return normalizeLanAddressList(await loader());
  } catch (_) {
    return const [];
  }
}

TetherAndroidHubViewData buildTetherAndroidHubData({
  required ShizukuTetherStatus status,
  required bool hasRootBase,
  required bool? liveRootActive,
  required bool savedRoot,
  required String? preferredRaw,
  required TetherShareMode? selectedShareMode,
  required String lanGatewayIp,
  required String? localIp,
  required List<String> addresses,
  required String? selectedAddress,
  required bool allowLan,
  required bool isVpnRunning,
  required bool isAndroidWithPlugin,
  required bool? vpnReadyConfirmed,
  required bool runningVpnEnable,
  required int mixedPort,
  required bool hideIp,
  required bool lanPermissionDenied,
  bool applyingLan = false,
}) {
  final effectiveVpnReady =
      isVpnRunning && (!isAndroidWithPlugin || vpnReadyConfirmed == true);
  return resolveTetherAndroidHubViewData(
    status: status,
    hasRootBase: hasRootBase,
    liveRootActive: liveRootActive,
    savedRoot: savedRoot,
    preferredRaw: preferredRaw,
    selectedShareMode: selectedShareMode,
    lanGatewayIp: lanGatewayIp,
    localIp: localIp,
    addresses: addresses,
    selectedAddress: selectedAddress,
    allowLan: allowLan && !applyingLan,
    isVpnRunning: effectiveVpnReady,
    mixedPort: mixedPort,
    hideIp: hideIp,
    lanPermissionDenied: lanPermissionDenied,
  );
}

TetherModePrerequisites buildTetherHubPrerequisites(
  AppLocalizations l, {
  required TetherAndroidHubViewData data,
  required ShizukuTetherStatus status,
  required BankPrivacyStatus? bankPrivacy,
  required bool lanPermissionDenied,
  bool lanPermissionVerified = true,
}) => evaluateTetherModePrerequisites(
  l,
  mode: data.shareMode,
  status: status,
  access: data.modeAccess,
  hasRoot: data.hasRoot,
  isVpnRunning: data.isVpnRunning,
  bankPrivacy: bankPrivacy,
  proxyEndpoint: formatProxyEndpointLabel(
    host: data.host,
    port: data.mixedPort,
    hideIp: data.hideIp,
  ),
  hasDetectedProxyAddress: data.hasDetectedProxyAddress,
  lanPermissionDenied: lanPermissionDenied,
  lanPermissionVerified: lanPermissionVerified,
);

void dispatchTetherRequirementFix({
  required TetherRequirementId id,
  required TetherShareMode mode,
  required bool lanPermissionDenied,
  required MobileAppPlugin? plugin,
  required void Function({bool requiresAndroid11}) onFocusGuide,
  required VoidCallback onCheckRoot,
  required VoidCallback onOpenBankPrivacy,
  required VoidCallback onStartVpn,
  required VoidCallback onFixLocalNetwork,
}) {
  switch (id) {
    case TetherRequirementId.sdk11:
      onFocusGuide(requiresAndroid11: true);
    case TetherRequirementId.privilege:
      onFocusGuide();
    case TetherRequirementId.rootAccess:
      onFocusGuide();
      onCheckRoot();
    case TetherRequirementId.bankPrivacy:
      onOpenBankPrivacy();
    case TetherRequirementId.vpnRunning:
      onStartVpn();
    case TetherRequirementId.localNetwork:
      onFixLocalNetwork();
    case TetherRequirementId.lanOrHotspot:
      if (lanPermissionDenied) {
        onFixLocalNetwork();
      } else {
        unawaited(plugin?.openTetheringSettings());
      }
  }
}

void showWaitHotspotToggleBanner(
  AppLocalizations l, {
  required bool enable,
  required bool isSharingNow,
}) {
  dialogs.showBanner(
    !enable
        ? l.tetherWaitHotspotDisabledTip
        : (isSharingNow
              ? l.tetherWaitHotspotSharingTip
              : l.tetherWaitHotspotArmedTip),
    level: enable ? BannerLevel.success : BannerLevel.info,
  );
}

Future<bool> ensureVpnStartedForHotspot({
  required WidgetRef ref,
  required bool Function() isMounted,
  bool Function()? isCancelled,
}) async {
  bool aborted() => !isMounted() || isCancelled?.call() == true;
  if (aborted()) return false;
  final wasVpnEnabled = ref.read(vpnSettingProvider).enable;
  if (!wasVpnEnabled) {
    ref
        .read(vpnSettingProvider.notifier)
        .update((state) => state.copyWith(enable: true));
    final shared = ref.read(sharedStateProvider);
    await preferences.saveShareState(shared);
    await service?.syncState(shared.needSyncSharedState);
    if (aborted()) return false;
  }
  if (!ref.read(isStartProvider) ||
      ref.read(coreStatusProvider) != CoreStatus.connected) {
    if (aborted()) return false;
    await ref.read(setupActionProvider.notifier).setRunning(true);
  } else if (!wasVpnEnabled) {
    if (aborted()) return false;
    await ref.read(setupActionProvider.notifier).restartVpn();
  }
  return !aborted();
}
