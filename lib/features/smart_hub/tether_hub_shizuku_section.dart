import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_diagnostic_sheet.dart';
import 'bank_privacy_adb_section.dart';
import 'bank_privacy_sheet.dart';
import 'hotspot_client_sheet.dart';

class TetherHubShizukuClientsSection extends ConsumerWidget {
  const TetherHubShizukuClientsSection({
    super.key,
    required this.status,
    required this.liveExtraSecondsNotifier,
    required this.liveClientExtraSeconds,
    required this.isClientOnlineNow,
    required this.onStatusUpdated,
  });

  final ShizukuTetherStatus status;
  final ValueNotifier<int> liveExtraSecondsNotifier;
  final int Function(TetherConnectedClient client, int extraSeconds)
  liveClientExtraSeconds;
  final bool Function(TetherConnectedClient device) isClientOnlineNow;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  Widget _buildConnectedSection(BuildContext context, AppLocalizations l) {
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
                valueListenable: liveExtraSecondsNotifier,
                builder: (_, extraSeconds, _) => Text(
                  '${buildHotspotClientSummaryLine(client, l, live: true, extraSeconds: liveClientExtraSeconds(client, extraSeconds))}'
                  '${client.ip.isNotEmpty ? ' · ${client.ip}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(
                HotspotClientLimitSheet.show(
                  context,
                  client: client,
                  clientBlockingSupported: status.clientBlockingSupported,
                  onStatusUpdated: onStatusUpdated,
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildBlockedSection(BuildContext context, AppLocalizations l) {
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
            onTap: () => unawaited(
              HotspotClientLimitSheet.show(
                context,
                client: client,
                clientBlockingSupported: status.clientBlockingSupported,
                onStatusUpdated: onStatusUpdated,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHistorySection(BuildContext context, AppLocalizations l) {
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
                        valueListenable: liveExtraSecondsNotifier,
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : Text(
                        buildHotspotClientSummaryLine(device, l),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => unawaited(
                  HotspotClientLimitSheet.show(
                    context,
                    client: device,
                    clientBlockingSupported: status.clientBlockingSupported,
                    onStatusUpdated: onStatusUpdated,
                  ),
                ),
              ),
          ],
          ListItem(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(
              l.tetherClientHistoryViewAll(status.dailyClientHistory.length),
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(
              showHotspotClientHistorySheet(
                context,
                initialStatus: status,
                onStatusUpdated: onStatusUpdated,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status.active) _buildConnectedSection(context, l),
        if (status.blockedClients.isNotEmpty) _buildBlockedSection(context, l),
        _buildHistorySection(context, l),
      ],
    );
  }
}

class TetherHubPrivilegeSection extends ConsumerStatefulWidget {
  const TetherHubPrivilegeSection({
    super.key,
    required this.status,
    required this.bankPrivacy,
    required this.adbStatus,
    required this.busy,
    required this.rootShare,
    required this.onToggleRoot,
    required this.onStatusUpdated,
    required this.onRefreshAll,
    required this.onStartAdbPairing,
    required this.onCancelAdbPairing,
    required this.onSubmitAdbCode,
  });

  final ShizukuTetherStatus status;
  final DeveloperPrivacyStatus? bankPrivacy;
  final AdbPairingStatus adbStatus;
  final bool busy;
  final bool rootShare;
  final ValueChanged<bool> onToggleRoot;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;
  final Future<void> Function() onRefreshAll;
  final Future<void> Function() onStartAdbPairing;
  final Future<void> Function() onCancelAdbPairing;
  final AdbCodeSubmitter onSubmitAdbCode;

  @override
  ConsumerState<TetherHubPrivilegeSection> createState() =>
      _TetherHubPrivilegeSectionState();
}

class _TetherHubPrivilegeSectionState
    extends ConsumerState<TetherHubPrivilegeSection> {
  String _shizukuLabel(AppLocalizations l, ColorScheme colors) {
    return switch (widget.status.state) {
      ShizukuState.notInstalled => l.shizukuStateNotInstalled,
      ShizukuState.notRunning => l.shizukuStateNotRunning,
      ShizukuState.noPermission => l.shizukuStateNoPermission,
      ShizukuState.ready => l.shizukuStateReady,
      ShizukuState.active => l.shizukuStateActive,
    };
  }

  Color _shizukuColor(ColorScheme colors) {
    return switch (widget.status.state) {
      ShizukuState.notInstalled => colors.onSurfaceVariant,
      ShizukuState.notRunning || ShizukuState.noPermission => colors.warning,
      ShizukuState.ready => colors.primary,
      ShizukuState.active => colors.success,
    };
  }

  Future<void> _requestShizukuPermission() async {
    final l = context.appLocalizations;
    final granted = await ref
        .read(systemActionProvider.notifier)
        .requestShizukuPermission();
    await widget.onRefreshAll();
    if (!mounted) return;
    if (!granted) {
      dialogs.showBanner(
        l.shizukuStateNoPermission,
        level: BannerLevel.warning,
      );
    }
  }

  Widget _buildBankWarningSection(
    BuildContext context,
    AppLocalizations l,
    DeveloperPrivacyStatus bank,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      items: [
        ListItem(
          leading: GlyphIcon(
            AppGlyphs.lock,
            color: bank.debugExposedCount > 0 ? colors.warning : colors.success,
          ),
          title: Text(l.bankPrivacyHotspotShortcutTitle),
          subtitle: Text(
            bank.debugExposedCount > 0
                ? l.bankPrivacyHotspotShortcutDescExposed(
                    bank.debugExposedCount,
                  )
                : l.bankPrivacyHotspotShortcutDescSafe,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(() async {
            await showBankPrivacySheet(context);
            if (mounted) unawaited(widget.onRefreshAll());
          }()),
        ),
      ],
    );
  }

  Widget _buildAdbSection(BuildContext context, AppLocalizations l) {
    final colors = context.colorScheme;
    final actions = ref.read(systemActionProvider.notifier);
    final status = widget.status;
    return generateSection(
      title: l.adbPairTitle,
      items: [
        if (status.lastError.isNotEmpty)
          DetailRow(
            title: l.error,
            value: Text(
              status.lastError,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.error),
            ),
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.radar),
          title: Text(l.adbDiagTitle),
          subtitle: Text(l.adbDiagDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(AdbDiagnosticSheet.show(context)),
        ),
        ListItem.toggle(
          title: Text(l.adbTcpModeTitle),
          subtitle: Text(l.adbTcpModeDesc),
          value: status.adbTcpMode,
          onChanged: (value) => unawaited(() async {
            final next = await actions.setAdbTcpMode(enabled: value);
            if (mounted) widget.onStatusUpdated(next);
          }()),
        ),
        if (!status.rootAvailable &&
            status.adbTcpMode &&
            !status.usbDebuggingEnabled)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.adbUsbDebugOfflineWarnTitle),
            subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: () => unawaited(actions.openDeveloperOptions()),
          ),
      ],
    );
  }

  Widget _buildFallbackSection(BuildContext context, AppLocalizations l) {
    final colors = context.colorScheme;
    final actions = ref.read(systemActionProvider.notifier);
    final status = widget.status;
    return generateSection(
      title: l.tetherFallbackSection,
      items: [
        if (status.shizukuInstalled) ...[
          DetailRow(
            title: l.tetherBackendShizuku,
            value: Text(
              _shizukuLabel(l, colors),
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: _shizukuColor(colors)),
            ),
          ),
          if (status.state == ShizukuState.noPermission)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.verified),
              title: Text(l.shizukuRequestPermission),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(_requestShizukuPermission()),
            ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.openExternal),
            title: Text(l.shizukuOpenApp),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(actions.openShizukuApp()),
          ),
        ] else
          ListItem(
            title: Text(l.tetherBackendShizuku),
            subtitle: Text(l.shizukuOptionalNote),
          ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.bolt,
            color: widget.rootShare ? colors.success : null,
          ),
          title: Text(l.hotspotRootShare),
          subtitle: Text(l.hotspotRootShareDesc),
          value: widget.rootShare,
          onChanged: widget.onToggleRoot,
        ),
      ],
      footer: l.hotspotSectionDesc,
    );
  }

  Widget _buildInlineAdbSection(
    BuildContext context,
    DeveloperPrivacyStatus bank,
  ) {
    final actions = ref.read(systemActionProvider.notifier);
    final status = widget.status;
    return BankPrivacyAdbSection(
      bankStatus: BankPrivacyStatus(
        supported: true,
        sdkInt: status.sdkInt,
        hasWriteSecureSettings: bank.hasWriteSecureSettings,
        developerOptionsEnabled: bank.developerOptionsEnabled,
        usbDebuggingEnabled: bank.usbDebuggingEnabled,
        wirelessDebuggingEnabled: bank.wirelessDebuggingEnabled,
        exposedCount: bank.exposedCount,
        isBankSafe: bank.isBankSafe,
        debugOnlyHidden: bank.debugOnlyHidden,
        stealthMode: bank.stealthMode,
        stealthActive: bank.stealthActive,
        grantCommand: bank.adbGrantCommand.replaceFirst('adb shell ', ''),
        adbGrantCommand: bank.adbGrantCommand,
        adbPaired: status.adbPaired,
        canAutoGrant: bank.canAutoGrant,
        oem: status.oem,
      ),
      adbStatus: widget.adbStatus,
      busy: widget.busy,
      onAutoGrant: () async => widget.onRefreshAll(),
      onStartPairing: widget.onStartAdbPairing,
      onCancelPairing: widget.onCancelAdbPairing,
      onOpenWirelessDebugging: () => actions.openWirelessDebuggingSettings(),
      onSubmitCode: widget.onSubmitAdbCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isLegacyAndroid =
        widget.status.sdkInt > 0 && widget.status.sdkInt < 30;
    final bank = widget.bankPrivacy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bank != null && bank.usbDebuggingEnabled && !bank.isKeepHotspotMode)
          _buildBankWarningSection(context, l, bank),
        if (!isLegacyAndroid) _buildAdbSection(context, l),
        if (isLegacyAndroid)
          generateSection(
            title: l.tetherLegacyAndroidTitle,
            items: [
              ListItem(
                leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
                title: Text(l.tetherLegacyAndroidTitle),
                subtitle: Text(l.tetherLegacyAndroidDesc),
              ),
            ],
          )
        else if (bank != null &&
            !widget.status.adbPaired &&
            !widget.status.rootAvailable)
          _buildInlineAdbSection(context, bank),
        _buildFallbackSection(context, l),
      ],
    );
  }
}
