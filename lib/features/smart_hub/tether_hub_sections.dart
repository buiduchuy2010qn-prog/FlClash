import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/battery.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_setup_sheet.dart';
import 'bank_privacy_sheet.dart';
import 'hotspot_automation_sheet.dart';
import 'hotspot_client_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hotspot_hero_section.dart';
import 'tether_hub_actions.dart';
import 'tether_hub_extras.dart';
import 'tether_mode_selector.dart';
import 'tether_permission_guide.dart';
import 'tether_prerequisites_section.dart';
import 'tether_proxy_config_section.dart';

export 'tether_adb_pairing_section.dart';
export 'tether_hotspot_hero_section.dart';
export 'tether_prerequisites_section.dart';

class TetherBankShortcutSection extends StatelessWidget {
  const TetherBankShortcutSection({
    super.key,
    required this.bankPrivacy,
    required this.onOpenBankPrivacy,
  });

  final BankPrivacyStatus? bankPrivacy;
  final VoidCallback onOpenBankPrivacy;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final bp = bankPrivacy;
    final glyph = bp?.isBankReady == true
        ? AppGlyphs.verified
        : (bp?.hotspotSafeHidden == true ? AppGlyphs.wifi : AppGlyphs.lock);
    final color = bp == null
        ? null
        : (bp.isBankReady
              ? colors.success
              : (bp.hotspotSafeHidden ? colors.primary : null));
    final desc = bp == null
        ? l.bankPrivacySubtitle
        : (bp.isBankSafe
              ? l.bankPrivacyHotspotShortcutDescSafe
              : (bp.debugOnlyHidden
                    ? l.bankPrivacyHeroDebugOnlyTitle
                    : (bp.hotspotSafeHidden
                          ? l.bankPrivacyHeroHotspotSafeTitle
                          : l.bankPrivacyHotspotShortcutDescExposed(
                              bp.debugExposedCount > 0
                                  ? bp.debugExposedCount
                                  : bp.exposedCount,
                            ))));
    return generateSection(
      title: l.bankPrivacyTitle,
      last: true,
      items: [
        ListItem(
          leading: GlyphIcon(glyph, color: color),
          title: Text(l.bankPrivacyHotspotShortcutTitle),
          subtitle: Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: onOpenBankPrivacy,
        ),
      ],
    );
  }
}

class TetherClientsAndHistorySections extends StatelessWidget {
  const TetherClientsAndHistorySections({
    super.key,
    required this.status,
    required this.liveExtraSeconds,
    required this.liveClientExtraSeconds,
    required this.isClientOnlineNow,
    required this.onStatusUpdated,
    this.showConnectedSection,
  });

  final ShizukuTetherStatus status;
  final ValueListenable<int> liveExtraSeconds;
  final int Function(TetherConnectedClient client, int extraSeconds)
  liveClientExtraSeconds;
  final bool Function(TetherConnectedClient device) isClientOnlineNow;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;
  final bool? showConnectedSection;

  void _openClientLimit(BuildContext context, TetherConnectedClient client) {
    unawaited(
      showNestedSheet<void>(
        context,
        builder: (_) => HotspotClientLimitSheet(
          client: client,
          clientBlockingSupported: status.clientBlockingSupported,
          onStatusUpdated: onStatusUpdated,
        ),
      ),
    );
  }

  Widget _buildConnectedSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.tetherConnectedClientsTitle(status.connectedClientCount),
      items: [
        if (status.connectedClients.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.devices),
            title: Text(l.tetherConnectedClientsEmpty),
          )
        else
          for (final client in status.connectedClients)
            ListItem(
              leading: GlyphIcon(
                client.blocked ? AppGlyphs.block : AppGlyphs.devices,
                color: client.blocked ? colors.error : colors.success,
              ),
              title: Text(
                client.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: ValueListenableBuilder<int>(
                valueListenable: liveExtraSeconds,
                builder: (_, extraSeconds, _) => Text(
                  '${buildHotspotClientSummaryLine(client, l, live: true, extraSeconds: liveClientExtraSeconds(client, extraSeconds))}'
                  '${client.ip.isNotEmpty && client.displayTitle != client.ip ? ' · ${client.ip}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => _openClientLimit(context, client),
            ),
      ],
    );
  }

  Widget _buildBlockedSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.tetherClientBlockedSection(status.blockedClients.length),
      items: [
        for (final client in status.blockedClients)
          ListItem(
            leading: GlyphIcon(AppGlyphs.block, color: colors.error),
            title: Text(
              client.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${describeBlockReason(client.blockReason, l)} · '
              '${client.mac.toUpperCase()}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => _openClientLimit(context, client),
          ),
      ],
    );
  }

  Widget _buildHistorySection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.tetherClientHistorySection,
      items: [
        if (status.dailyClientHistory.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(l.tetherClientHistoryEmpty),
          )
        else ...[
          for (final day in status.dailyClientHistory.take(1)) ...[
            DetailRow(
              title: formatHotspotDayLabel(day.dayKey, l),
              value: Text(
                '${day.deviceCount} · ${formatHotspotBytes(day.totalBytes)}',
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
            ),
            for (final device in day.devices.take(3))
              ListItem(
                leading: GlyphIcon(
                  device.blocked ? AppGlyphs.block : AppGlyphs.devices,
                  color: device.blocked ? colors.error : colors.primary,
                ),
                title: Text(
                  device.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: isClientOnlineNow(device)
                    ? ValueListenableBuilder<int>(
                        valueListenable: liveExtraSeconds,
                        builder: (_, extraSeconds, _) => Text(
                          buildHotspotClientSummaryLine(
                            device,
                            l,
                            live: true,
                            extraSeconds: liveClientExtraSeconds(
                              device,
                              extraSeconds,
                            ),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : Text(
                        buildHotspotClientSummaryLine(device, l),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => _openClientLimit(context, device),
              ),
          ],
          ListItem(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(
              l.tetherClientHistoryViewAll(status.dailyClientHistory.length),
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(
              showNestedSheet<void>(
                context,
                builder: (_) => HotspotClientHistorySheet(
                  initialStatus: status,
                  onStatusUpdated: onStatusUpdated,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final showConnected = showConnectedSection ?? status.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showConnected) ...[
          const SizedBox(height: infoSectionSpacing),
          _buildConnectedSection(context),
        ],
        if (status.blockedClients.isNotEmpty) ...[
          const SizedBox(height: infoSectionSpacing),
          _buildBlockedSection(context),
        ],
        const SizedBox(height: infoSectionSpacing),
        _buildHistorySection(context),
      ],
    );
  }
}

class TetherAndroidFooterSections extends StatelessWidget {
  const TetherAndroidFooterSections({
    super.key,
    required this.shareMode,
    required this.status,
    required this.allowLan,
    required this.isVpnRunning,
    required this.rootShare,
    required this.liveRootActive,
    required this.hasDetectedProxyAddress,
    this.lanPermissionDenied = false,
    this.lanPermissionVerified = true,
    required this.applyError,
    required this.proxyAddresses,
    required this.host,
    required this.mixedPort,
    required this.hideIp,
    required this.bankPrivacy,
    required this.liveExtraSeconds,
    required this.liveClientExtraSeconds,
    required this.onSelectAddress,
    this.onOpenProxyQr,
    required this.onOpenSystemTethering,
    required this.onHideDebugNow,
    required this.onStartVpn,
    required this.onStatusUpdated,
    required this.onRefreshAndroidStatus,
    required this.onOpenDeveloperOptions,
    required this.onOpenOemBackgroundSettings,
  });

  final TetherShareMode shareMode;
  final ShizukuTetherStatus status;
  final bool allowLan;
  final bool isVpnRunning;
  final bool rootShare;
  final bool liveRootActive;
  final bool hasDetectedProxyAddress;
  final bool lanPermissionDenied;
  final bool lanPermissionVerified;
  final String? applyError;
  final List<String> proxyAddresses;
  final String host;
  final int mixedPort;
  final bool hideIp;
  final BankPrivacyStatus? bankPrivacy;
  final ValueListenable<int> liveExtraSeconds;
  final int Function(TetherConnectedClient client, int extraSeconds)
  liveClientExtraSeconds;
  final ValueChanged<String> onSelectAddress;
  final VoidCallback? onOpenProxyQr;
  final VoidCallback onOpenSystemTethering;
  final VoidCallback onHideDebugNow;
  final VoidCallback onStartVpn;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;
  final Future<void> Function() onRefreshAndroidStatus;
  final VoidCallback onOpenDeveloperOptions;
  final Future<void> Function() onOpenOemBackgroundSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shareMode == TetherShareMode.proxyLan) ...[
          const SizedBox(height: infoSectionSpacing),
          TetherProxyConfigSection(
            allowLan: allowLan,
            isVpnRunning: isVpnRunning,
            hasDetectedAddress: hasDetectedProxyAddress,
            lanPermissionDenied: lanPermissionDenied,
            lanPermissionVerified: lanPermissionVerified,
            applyError: applyError,
            addresses: proxyAddresses,
            activeHost: host,
            mixedPort: mixedPort,
            hideIp: hideIp,
            bankPrivacy: bankPrivacy,
            onSelectAddress: onSelectAddress,
            onOpenProxyQr:
                onOpenProxyQr ??
                () => unawaited(
                  showLanProxyQrSheet(context, host: host, port: mixedPort),
                ),
            onOpenSystemTethering: onOpenSystemTethering,
            onHideDebugNow: onHideDebugNow,
            onStartVpn: onStartVpn,
          ),
        ] else
          TetherClientsAndHistorySections(
            status: status,
            showConnectedSection: status.active || rootShare,
            liveExtraSeconds: liveExtraSeconds,
            liveClientExtraSeconds: liveClientExtraSeconds,
            isClientOnlineNow: (device) => TetherClientClockTracker.isOnlineNow(
              device,
              status: status,
              rootActive: liveRootActive,
            ),
            onStatusUpdated: onStatusUpdated,
          ),
        const SizedBox(height: infoSectionSpacing),
        TetherBankShortcutSection(
          bankPrivacy: bankPrivacy,
          onOpenBankPrivacy: () => unawaited(() async {
            await showBankPrivacySheet(context);
            if (context.mounted) unawaited(onRefreshAndroidStatus());
          }()),
        ),
        TetherOemCompatSection(
          status: status,
          onOpenDeveloperOptions: onOpenDeveloperOptions,
          onRequestUnrestrictedBattery: () => unawaited(() async {
            await batteryOptimization?.requestIgnore();
            await onRefreshAndroidStatus();
          }()),
          onOpenOemBackgroundSettings: () => unawaited(() async {
            await onOpenOemBackgroundSettings();
            await onRefreshAndroidStatus();
          }()),
        ),
      ],
    );
  }
}

class TetherAndroidHubContent extends StatelessWidget {
  const TetherAndroidHubContent({
    super.key,
    required this.guideKey,
    required this.data,
    required this.status,
    required this.pairingStatus,
    required this.bankPrivacy,
    required this.prerequisites,
    required this.checkingRoot,
    required this.loadingStatus,
    required this.isBusy,
    required this.pendingActive,
    required this.autoShare,
    required this.includeUsb,
    required this.liveRootActive,
    required this.applyError,
    required this.liveExtraSeconds,
    required this.liveClientExtraSeconds,
    required this.onSelectMode,
    required this.onPairingStatusChanged,
    required this.onRefreshAndroidStatus,
    required this.onToggleTcpMode,
    required this.onRequestShizukuPermission,
    required this.onOpenShizukuApp,
    required this.onCheckRoot,
    required this.onOpenSystemTethering,
    required this.onFixRequirement,
    required this.onToggleHotspot,
    required this.onStartSystemHotspotNow,
    required this.onRequestModePermission,
    required this.onToggleAutoShare,
    required this.onToggleIncludeUsb,
    required this.onToggleKillSwitch,
    required this.onSelectAddress,
    this.onOpenProxyQr,
    required this.onHideDebugNow,
    required this.onStartVpn,
    required this.onStatusUpdated,
    required this.onOpenDeveloperOptions,
    required this.onOpenOemBackgroundSettings,
    this.lanPermissionDenied = false,
    this.lanPermissionVerified = true,
  });

  final GlobalKey guideKey;
  final TetherAndroidHubViewData data;
  final ShizukuTetherStatus status;
  final AdbPairingStatus pairingStatus;
  final BankPrivacyStatus? bankPrivacy;
  final TetherModePrerequisites prerequisites;
  final bool checkingRoot;
  final bool loadingStatus;
  final bool isBusy;
  final bool? pendingActive;
  final bool autoShare;
  final bool includeUsb;
  final bool liveRootActive;
  final String? applyError;
  final ValueListenable<int> liveExtraSeconds;
  final int Function(TetherConnectedClient client, int extraSeconds)
  liveClientExtraSeconds;
  final ValueChanged<TetherShareMode> onSelectMode;
  final ValueChanged<AdbPairingStatus> onPairingStatusChanged;
  final Future<void> Function() onRefreshAndroidStatus;
  final ValueChanged<bool> onToggleTcpMode;
  final VoidCallback onRequestShizukuPermission;
  final VoidCallback onOpenShizukuApp;
  final VoidCallback onCheckRoot;
  final VoidCallback onOpenSystemTethering;
  final ValueChanged<TetherRequirementId> onFixRequirement;
  final ValueChanged<bool> onToggleHotspot;
  final VoidCallback onStartSystemHotspotNow;
  final void Function({bool requiresAndroid11}) onRequestModePermission;
  final ValueChanged<bool> onToggleAutoShare;
  final ValueChanged<bool> onToggleIncludeUsb;
  final ValueChanged<bool> onToggleKillSwitch;
  final ValueChanged<String> onSelectAddress;
  final VoidCallback? onOpenProxyQr;
  final VoidCallback onHideDebugNow;
  final VoidCallback onStartVpn;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;
  final VoidCallback onOpenDeveloperOptions;
  final Future<void> Function() onOpenOemBackgroundSettings;
  final bool lanPermissionDenied;
  final bool lanPermissionVerified;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TetherModeSelectorSection(
          status: status,
          selectedMode: data.shareMode,
          hasRoot: data.hasRoot,
          rootIptablesActive: data.rootShare,
          allowLan: data.allowLan,
          isVpnRunning: data.isVpnRunning,
          hasDetectedProxyAddress: data.hasDetectedProxyAddress,
          lanPermissionDenied: lanPermissionDenied,
          lanPermissionVerified: lanPermissionVerified,
          onSelectMode: onSelectMode,
        ),
        const SizedBox(height: infoSectionSpacing),
        KeyedSubtree(
          key: guideKey,
          child: TetherContextualGuideCard(
            shareMode: data.shareMode,
            status: status,
            pairingStatus: pairingStatus,
            hasRoot: data.hasRoot,
            checkingRoot: checkingRoot,
            loadingStatus: loadingStatus,
            proxyHost: data.host,
            mixedPort: data.mixedPort,
            hideIp: data.hideIp,
            onSelectMode: onSelectMode,
            onPairingStatusChanged: onPairingStatusChanged,
            onRefreshStatus: onRefreshAndroidStatus,
            onToggleTcpMode: onToggleTcpMode,
            onRequestShizukuPermission: onRequestShizukuPermission,
            onOpenShizukuApp: onOpenShizukuApp,
            onCheckRoot: onCheckRoot,
            onOpenFullPermissions: () => unawaited(() async {
              await showAdbSetupSheet(context);
              if (context.mounted) unawaited(onRefreshAndroidStatus());
            }()),
            onOpenSystemTethering: onOpenSystemTethering,
          ),
        ),
        const SizedBox(height: infoSectionSpacing),
        TetherHotspotHeroSection(
          status: status,
          shareMode: data.shareMode,
          modeAccess: data.modeAccess,
          hasRoot: data.hasRoot,
          rootIptablesActive: data.rootShare,
          allowLan: data.allowLan,
          isVpnRunning: data.isVpnRunning,
          hasDetectedProxyAddress: data.hasDetectedProxyAddress,
          lanPermissionDenied: lanPermissionDenied,
          lanPermissionVerified: lanPermissionVerified,
          proxyHost: data.host,
          mixedPort: data.mixedPort,
          hideIp: data.hideIp,
          toggling: isBusy,
          pendingActive: pendingActive,
          autoShare: autoShare,
          includeUsb: includeUsb,
          liveExtraSeconds: liveExtraSeconds,
          prerequisites: prerequisites,
          onFixRequirement: onFixRequirement,
          onToggleHotspot: onToggleHotspot,
          onStartSystemHotspotNow: onStartSystemHotspotNow,
          onRequestModePermission: onRequestModePermission,
          onToggleAutoShare: onToggleAutoShare,
          onToggleIncludeUsb: onToggleIncludeUsb,
          onToggleKillSwitch: onToggleKillSwitch,
          onOpenHotspotQr: () => unawaited(showHotspotQrSheet(context)),
          onOpenSystemTethering: onOpenSystemTethering,
          onOpenAutomation: () => unawaited(
            showNestedSheet<void>(
              context,
              builder: (_) => HotspotAutomationSheet(
                initialConfig: status.automationConfig,
                onStatusUpdated: onStatusUpdated,
              ),
            ),
          ),
        ),
        TetherAndroidFooterSections(
          shareMode: data.shareMode,
          status: status,
          allowLan: data.allowLan,
          isVpnRunning: data.isVpnRunning,
          rootShare: data.rootShare,
          liveRootActive: liveRootActive,
          hasDetectedProxyAddress: data.hasDetectedProxyAddress,
          lanPermissionDenied: lanPermissionDenied,
          lanPermissionVerified: lanPermissionVerified,
          applyError: applyError,
          proxyAddresses: data.proxyAddresses,
          host: data.host,
          mixedPort: data.mixedPort,
          hideIp: data.hideIp,
          bankPrivacy: bankPrivacy,
          liveExtraSeconds: liveExtraSeconds,
          liveClientExtraSeconds: liveClientExtraSeconds,
          onSelectAddress: onSelectAddress,
          onOpenProxyQr: onOpenProxyQr,
          onOpenSystemTethering: onOpenSystemTethering,
          onHideDebugNow: onHideDebugNow,
          onStartVpn: onStartVpn,
          onStatusUpdated: onStatusUpdated,
          onRefreshAndroidStatus: onRefreshAndroidStatus,
          onOpenDeveloperOptions: onOpenDeveloperOptions,
          onOpenOemBackgroundSettings: onOpenOemBackgroundSettings,
        ),
      ],
    );
  }
}

Widget buildTetherHubScaffold({
  required BuildContext context,
  required ScrollController controller,
  required bool androidMode,
  required bool isLoading,
  required VoidCallback onRefresh,
  required List<Widget> children,
}) {
  final l = context.appLocalizations;
  return Scaffold(
    title: l.tetherHubTitle,
    iconActions: [
      IconButtonData(
        glyph: AppGlyphs.refresh,
        tooltip: androidMode ? l.appTrafficRefresh : l.tetherRefreshIp,
        isLoading: isLoading,
        onPressed: isLoading ? null : onRefresh,
      ),
    ],
    body: Builder(
      builder: (context) => CustomScrollView(
        controller: controller,
        slivers: [
          SliverPadding(
            padding: context.listInsets.page(
              top: context.contentTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            sliver: SliverList.list(children: children),
          ),
        ],
      ),
    ),
  );
}

({
  MobileAppPlugin? plugin,
  TetherAndroidHubViewData data,
  LanProxyQrState qrState,
  TetherModePrerequisites prerequisites,
})
buildTetherAndroidHubBundle(
  BuildContext context,
  WidgetRef ref, {
  required ShizukuTetherStatus status,
  required BankPrivacyStatus? bankPrivacy,
  required bool hasRootBase,
  required bool? liveRootActive,
  required TetherShareMode? selectedShareMode,
  required String lanGatewayIp,
  required List<String> addresses,
  required String? selectedAddress,
  required bool allowLan,
  required bool isVpnRunning,
  required bool isAndroidMode,
  required bool? vpnReadyConfirmed,
  required int mixedPort,
  required bool hideIp,
  required bool lanPermissionDenied,
  required bool lanPermissionVerified,
  bool applyingLan = false,
}) {
  final plugin = ref.watch(mobileAppPluginProvider);
  final data = buildTetherAndroidHubData(
    status: status,
    hasRootBase: hasRootBase,
    liveRootActive: liveRootActive,
    savedRoot: ref.watch(rootHotspotShareProvider),
    preferredRaw: ref.watch(tetherPreferredShareModeProvider),
    selectedShareMode: selectedShareMode,
    lanGatewayIp: lanGatewayIp,
    localIp: ref.watch(localIpProvider),
    addresses: addresses,
    selectedAddress: selectedAddress,
    allowLan: allowLan,
    isVpnRunning: isVpnRunning,
    isAndroidWithPlugin: isAndroidMode && plugin != null,
    vpnReadyConfirmed: vpnReadyConfirmed,
    runningVpnEnable: ref.watch(runningVpnOptionsProvider)?.enable == true,
    mixedPort: mixedPort,
    hideIp: hideIp,
    lanPermissionDenied: lanPermissionDenied,
    applyingLan: applyingLan,
  );
  final qrState = buildAndroidLanQrState(
    data,
    lanPermissionDenied: lanPermissionDenied,
    lanPermissionVerified: lanPermissionVerified,
  );
  final prerequisites = buildTetherHubPrerequisites(
    context.appLocalizations,
    data: data,
    status: status,
    bankPrivacy: bankPrivacy,
    lanPermissionDenied: lanPermissionDenied,
    lanPermissionVerified: lanPermissionVerified,
  );
  return (
    plugin: plugin,
    data: data,
    qrState: qrState,
    prerequisites: prerequisites,
  );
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

Future<void> disarmHubHotspotModes(
  BuildContext context,
  WidgetRef ref, {
  required bool isAndroidMode,
  required ShizukuTetherStatus status,
  required bool? liveRootActive,
  required bool showTip,
  required bool clearAutoShare,
  required bool Function() isMounted,
  required void Function(ShizukuTetherStatus next) onApplyDisarmed,
}) => disarmConflictingHotspotModes(
  plugin: ref.read(mobileAppPluginProvider),
  isAndroidMode: isAndroidMode,
  hasConflictingHook:
      status.waitHotspotArmed ||
      status.waitHotspotPausedByBank ||
      status.active ||
      liveRootActive == true,
  clearAutoShare: clearAutoShare,
  autoShareEnabled: ref.read(autoShareOnVpnProvider),
  disableAutoShare: () =>
      ref.read(autoShareOnVpnProvider.notifier).value = false,
  disableRootShare: () {
    if (isMounted()) ref.read(rootHotspotShareProvider.notifier).value = false;
  },
  onDisarmed: (next) {
    if (!isMounted()) return;
    onApplyDisarmed(next);
    ref
        .read(tetherHotspotLiveStateProvider.notifier)
        .update(testtunActive: next.active, rootActive: false);
  },
  infoBanner: showTip && isMounted()
      ? context.appLocalizations.tetherSwitchedToProxyDisarmedTip
      : null,
);
