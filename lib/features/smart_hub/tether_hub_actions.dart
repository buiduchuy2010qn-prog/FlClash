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
  bool lanDenied,
});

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

Future<void> syncPreferredShareMode(
  MobileAppPlugin? plugin,
  String mode,
) async {
  if (plugin == null) return;
  try {
    await plugin.setPreferredShareMode(mode);
  } catch (_) {}
}

Future<AndroidTetherSnapshot> fetchAndroidTetherSnapshot({
  required MobileAppPlugin plugin,
  required SystemAction actions,
  required AdbPairingStatus fallbackPairing,
  required bool isVpnStarted,
}) async {
  final (next, bank, gatewayIp, rootActive) = await (
    plugin.getShizukuTetherStatus(),
    actions.getBankPrivacyStatus(),
    plugin.getHotspotLanGatewayIp(),
    actions.isRootHotspotActive(),
  ).wait;
  AdbPairingStatus pairing = fallbackPairing;
  try {
    pairing = await actions.getAdbPairingStatus();
  } catch (_) {}
  bool? vpnReady = next.vpnReady;
  if (isVpnStarted) {
    try {
      vpnReady = await plugin.isVpnReadyForTether();
    } catch (_) {
      vpnReady = next.vpnReady;
    }
  } else {
    vpnReady = false;
  }
  var lanDenied = false;
  if (next.sdkInt >= 37) {
    try {
      lanDenied = !await plugin.hasLocalNetworkPermission();
    } catch (_) {}
  }
  return (
    status: next,
    bankPrivacy: bank,
    gatewayIp: gatewayIp,
    rootActive: rootActive,
    pairingStatus: pairing,
    vpnReady: vpnReady,
    lanDenied: lanDenied,
  );
}

/// Polls native Android VPN readiness until the tunnel is live (not starting
/// or in Standby). Fails closed if the bridge throws or times out. Uses an
/// elapsed step budget instead of wall-clock `DateTime.now()` so FakeAsync
/// widget tests terminate deterministically.
Future<bool> waitForVpnReadyForTether({
  required MobileAppPlugin plugin,
  required bool Function() isVpnStarted,
  required bool Function() isCancelled,
  Duration timeout = const Duration(seconds: 8),
  Duration pollInterval = const Duration(milliseconds: 250),
  Future<void> Function(Duration)? delay,
}) async {
  final wait = delay ?? Future<void>.delayed;
  var elapsed = Duration.zero;
  while (true) {
    if (isCancelled()) return false;
    if (isVpnStarted()) {
      try {
        final ready = await plugin.isVpnReadyForTether();
        if (isCancelled()) return false;
        if (ready) return true;
      } catch (_) {
        return false;
      }
    }
    if (elapsed >= timeout) return false;
    final remaining = timeout - elapsed;
    final step = pollInterval <= remaining ? pollInterval : remaining;
    await wait(step);
    elapsed += step;
  }
}

Future<bool> handleLocalNetworkFix({
  required MobileAppPlugin? plugin,
  required AppLocalizations l,
  required bool Function() isMounted,
}) async {
  if (plugin == null) return false;
  var granted = false;
  try {
    granted = await plugin.requestLocalNetworkPermission(userInitiated: true);
  } catch (_) {
    granted = false;
  }
  if (!granted && isMounted()) {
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
  Duration vpnReadyTimeout = const Duration(seconds: 8),
  Duration vpnReadyPollInterval = const Duration(milliseconds: 250),
  Future<void> Function(Duration)? delay,
}) async {
  if (lanPermissionDenied) {
    await onFixLocalNetwork();
    return false;
  }
  if (sdkInt >= 37) {
    final hasPerm = await plugin.hasLocalNetworkPermission();
    if (!hasPerm) {
      onMarkLanDenied();
      await onFixLocalNetwork();
      return false;
    }
  }
  if (!await ensureVpnStarted()) return false;
  final ready = await waitForVpnReadyForTether(
    plugin: plugin,
    isVpnStarted: isVpnStarted,
    isCancelled: isCancelled,
    timeout: vpnReadyTimeout,
    pollInterval: vpnReadyPollInterval,
    delay: delay,
  );
  if (!ready) {
    if (!isCancelled()) {
      onVpnReady(false);
      dialogs.showBanner(l.tetherVpnNotReadyTip, level: BannerLevel.warning);
    }
    return false;
  }
  onVpnReady(true);
  persistProxyLanPreference();
  await syncPreferredShareMode(plugin, TetherShareMode.proxyLan.name);
  await disarmConflictingModes();
  return !isCancelled();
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
  if (!await ensureVpnStarted()) return;
  final next = await plugin.startSystemHotspotNow();
  if (!isMounted()) return;
  onStatus(next);
  if (!next.wifiHotspotActive && next.lastError.isNotEmpty) {
    dialogs.showBanner(next.lastError, level: BannerLevel.error);
  }
  onRefresh();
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
}) {
  final effectiveVpnReady =
      isVpnRunning &&
      (!isAndroidWithPlugin ||
          (vpnReadyConfirmed ?? (status.vpnReady ?? runningVpnEnable)));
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
    allowLan: allowLan,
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
}) async {
  final wasVpnEnabled = ref.read(vpnSettingProvider).enable;
  if (!wasVpnEnabled) {
    ref
        .read(vpnSettingProvider.notifier)
        .update((state) => state.copyWith(enable: true));
    final shared = ref.read(sharedStateProvider);
    await preferences.saveShareState(shared);
    await service?.syncState(shared.needSyncSharedState);
    if (!isMounted()) return false;
  }
  if (!ref.read(isStartProvider) ||
      ref.read(coreStatusProvider) != CoreStatus.connected) {
    await ref.read(setupActionProvider.notifier).setRunning(true);
  } else if (!wasVpnEnabled) {
    await ref.read(setupActionProvider.notifier).restartVpn();
  }
  return isMounted();
}

void focusTetherPermissionGuide({
  required BuildContext context,
  required GlobalKey guideKey,
  required TetherShareMode mode,
  required int sdkInt,
  required bool hasRoot,
  bool requiresAndroid11 = false,
}) {
  if (guideKey.currentContext case final guideCtx?) {
    unawaited(
      Scrollable.ensureVisible(
        guideCtx,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      ),
    );
  }
  dialogs.showBanner(
    resolveTetherPermissionHint(
      context.appLocalizations,
      mode: mode,
      sdkInt: sdkInt,
      hasRoot: hasRoot,
      requiresAndroid11: requiresAndroid11,
    ),
    level: BannerLevel.warning,
  );
}

int _activeSharingSheetCount = 0;
DateTime? _sharingSheetOpeningAt;

@visibleForTesting
int get activeSharingSheetCount => _activeSharingSheetCount;

@visibleForTesting
void resetSharingSheetMountStateForTest() {
  _activeSharingSheetCount = 0;
  _sharingSheetOpeningAt = null;
}

bool canOpenSharingSheet() {
  if (_activeSharingSheetCount > 0) return false;
  final openingAt = _sharingSheetOpeningAt;
  if (openingAt != null &&
      DateTime.now().difference(openingAt) <
          const Duration(milliseconds: 400)) {
    return false;
  }
  return true;
}

void markSharingSheetOpening() {
  _sharingSheetOpeningAt = DateTime.now();
}

void finishSharingSheetOpenAttempt() {
  _sharingSheetOpeningAt = null;
}

void beginSharingSheetMount() {
  _activeSharingSheetCount++;
  _sharingSheetOpeningAt = null;
}

void endSharingSheetMount() {
  if (_activeSharingSheetCount > 0) {
    _activeSharingSheetCount--;
  }
}
