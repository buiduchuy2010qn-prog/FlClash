import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'hotspot_automation_sheet.dart';
import 'hotspot_client_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';

class TetherHotspotHeroSection extends StatelessWidget {
  const TetherHotspotHeroSection({
    super.key,
    required this.status,
    required this.shareMode,
    required this.modeAccess,
    required this.hasRoot,
    required this.rootIptablesActive,
    required this.allowLan,
    required this.proxyHost,
    required this.mixedPort,
    required this.hideIp,
    required this.toggling,
    required this.pendingActive,
    required this.autoShare,
    required this.includeUsb,
    required this.liveExtraSeconds,
    required this.onToggleHotspot,
    required this.onRequestModePermission,
    required this.onToggleAutoShare,
    required this.onToggleIncludeUsb,
    required this.onToggleKillSwitch,
    required this.onOpenHotspotQr,
    required this.onOpenSystemTethering,
    required this.onOpenAutomation,
  });

  final ShizukuTetherStatus status;
  final TetherShareMode shareMode;
  final TetherModeAccess modeAccess;
  final bool hasRoot;
  final bool rootIptablesActive;
  final bool allowLan;
  final String proxyHost;
  final int mixedPort;
  final bool hideIp;
  final bool toggling;
  final bool? pendingActive;
  final bool autoShare;
  final bool includeUsb;
  final ValueListenable<int> liveExtraSeconds;
  final ValueChanged<bool> onToggleHotspot;
  final VoidCallback onRequestModePermission;
  final ValueChanged<bool> onToggleAutoShare;
  final ValueChanged<bool> onToggleIncludeUsb;
  final ValueChanged<bool> onToggleKillSwitch;
  final VoidCallback onOpenHotspotQr;
  final VoidCallback onOpenSystemTethering;
  final VoidCallback onOpenAutomation;

  bool get _isSelectedModeActive => switch (shareMode) {
    TetherShareMode.autoTesttun => status.active,
    TetherShareMode.rootIptables => rootIptablesActive,
    TetherShareMode.proxyLan => allowLan,
  };

  String _heroTitle(AppLocalizations l) => switch (shareMode) {
    TetherShareMode.autoTesttun => l.tetherHotspotToggle,
    TetherShareMode.rootIptables => l.tetherRootToggleTitle,
    TetherShareMode.proxyLan => l.tetherProxyToggleTitle,
  };

  String _lockedToggleHint(AppLocalizations l) =>
      switch (modeAccess.readiness) {
        TetherModeReadiness.unsupportedSdk => l.tetherLockedToggleLegacy,
        TetherModeReadiness.needsPermission =>
          shareMode == TetherShareMode.rootIptables
              ? l.tetherLockedToggleRoot
              : l.tetherLockedToggleAdb,
        TetherModeReadiness.ready => l.tetherHotspotToggleDesc,
      };

  Widget _buildHeroSubtitle(BuildContext context, String backendLabel) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (toggling && pendingActive != null) {
      return Text(
        pendingActive! ? l.tetherHotspotStarting : l.tetherHotspotStopping,
      );
    }
    if (!modeAccess.isReady && !_isSelectedModeActive) {
      return Text(
        _lockedToggleHint(l),
        style: TextStyle(color: colors.warning),
      );
    }
    if (shareMode == TetherShareMode.rootIptables) {
      return Text(
        rootIptablesActive
            ? '${l.shizukuStateActive} · ${l.tetherModeRootIptables}'
            : l.tetherModeRootIptablesDesc,
      );
    }
    if (shareMode == TetherShareMode.proxyLan) {
      final addr = hideIp
          ? '$maskedSensitiveValue:$mixedPort'
          : '$proxyHost:$mixedPort';
      return Text(
        allowLan ? '${l.tetherStatusReady} · $addr' : l.tetherModeProxyLanDesc,
      );
    }
    if (!status.active) {
      return Text(l.tetherHotspotToggleDesc);
    }
    if (status.sessionStartedAtMs <= 0) {
      return Text('${l.shizukuStateActive} · $backendLabel');
    }
    final baseSeconds = status.serverNowMs >= status.sessionStartedAtMs
        ? (status.serverNowMs - status.sessionStartedAtMs) ~/ 1000
        : 0;
    return ValueListenableBuilder<int>(
      valueListenable: liveExtraSeconds,
      builder: (_, extraSeconds, _) => Text(
        '${l.shizukuStateActive} · '
        '${formatHotspotSessionClock(baseSeconds + extraSeconds)} · '
        '$backendLabel',
      ),
    );
  }

  Widget _dimmedWrap(bool unlocked, Widget child) =>
      unlocked ? child : Opacity(opacity: 0.58, child: child);

  Widget _buildWifiConfigSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final hasAndroid11 = status.sdkInt == 0 || status.sdkInt >= 30;
    final hotspotUnlocked = modeAccess.isReady;
    final softApUnlocked =
        hasAndroid11 &&
        (hasRoot ||
            status.adbDaemonAlive ||
            status.adbTcpActivePort > 0 ||
            status.state == ShizukuState.ready ||
            status.state == ShizukuState.active);
    final lockedSoftApDesc = hasAndroid11
        ? l.tetherLockedFeatureNeedPriv
        : l.tetherLockedFeatureNeedAndroid11;
    final lockedFeatureDesc = l.tetherLockedFeatureNeedPriv;

    return generateSection(
      title: l.tetherConfigSectionTitle,
      items: [
        _dimmedWrap(
          softApUnlocked,
          ListItem(
            leading: GlyphIcon(
              AppGlyphs.qrCode,
              color: softApUnlocked ? colors.primary : colors.warning,
            ),
            title: Text(l.tetherSoftApConfigTitle),
            subtitle: Text(
              softApUnlocked ? l.tetherSoftApConfigDesc : lockedSoftApDesc,
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: softApUnlocked ? onOpenHotspotQr : onRequestModePermission,
          ),
        ),
        if (shareMode == TetherShareMode.rootIptables)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.settings),
            title: Text(l.tetherBankProxyOpenSystemHotspot),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: onOpenSystemTethering,
          ),
        if (shareMode == TetherShareMode.autoTesttun) ...[
          _dimmedWrap(
            hotspotUnlocked,
            ListItem.toggle(
              title: Text(l.tetherAutoShareOnVpn),
              subtitle: Text(
                hotspotUnlocked
                    ? l.tetherAutoShareOnVpnDesc
                    : lockedFeatureDesc,
              ),
              value: autoShare,
              onChanged: hotspotUnlocked
                  ? onToggleAutoShare
                  : (_) => onRequestModePermission(),
            ),
          ),
          _dimmedWrap(
            hotspotUnlocked,
            ListItem.toggle(
              title: Text(l.tetherIncludeUsb),
              subtitle: Text(
                hotspotUnlocked ? l.tetherIncludeUsbDesc : lockedFeatureDesc,
              ),
              value: includeUsb,
              onChanged: hotspotUnlocked
                  ? onToggleIncludeUsb
                  : (_) => onRequestModePermission(),
            ),
          ),
          _dimmedWrap(
            hotspotUnlocked,
            ListItem.toggle(
              title: Text(l.tetherStrictKillSwitch),
              subtitle: Text(
                hotspotUnlocked
                    ? l.tetherStrictKillSwitchDesc
                    : lockedFeatureDesc,
              ),
              value: status.strictKillSwitch,
              onChanged: hotspotUnlocked
                  ? onToggleKillSwitch
                  : (_) => onRequestModePermission(),
            ),
          ),
          _dimmedWrap(
            hotspotUnlocked,
            ListItem(
              leading: const GlyphIcon(AppGlyphs.customize),
              title: Text(l.hotspotAutoTitle),
              subtitle: Text(
                hotspotUnlocked ? l.hotspotAutoDesc : lockedFeatureDesc,
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: hotspotUnlocked
                  ? onOpenAutomation
                  : onRequestModePermission,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final effectiveActive = pendingActive ?? _isSelectedModeActive;
    final backendLabel = switch (status.privilegeMode) {
      'root' => l.tetherBackendRoot,
      'shizuku' => l.tetherBackendShizuku,
      _ => l.tetherBackendAdb,
    };
    final canOperate = modeAccess.isReady || effectiveActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.tetherHotspotSection,
          items: [
            _dimmedWrap(
              canOperate,
              ListItem.toggle(
                leading: toggling
                    ? const ActivityIndicator(size: 18)
                    : GlyphIcon(
                        effectiveActive ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                        color: effectiveActive
                            ? colors.success
                            : (canOperate ? null : colors.warning),
                      ),
                title: Text(_heroTitle(l)),
                subtitle: _buildHeroSubtitle(context, backendLabel),
                value: effectiveActive,
                onChanged: toggling
                    ? null
                    : (v) {
                        if (v && !modeAccess.isReady) {
                          onRequestModePermission();
                          return;
                        }
                        onToggleHotspot(v);
                      },
              ),
            ),
            if (shareMode == TetherShareMode.autoTesttun &&
                status.active &&
                !toggling)
              DetailRow.stacked(
                title: l.tetherUpstreamRouteLabel,
                value: switch (status.upstreamStatus) {
                  'vpn_locked' => l.tetherUpstreamVpnLocked(
                    status.upstreamIface.isNotEmpty
                        ? status.upstreamIface
                        : 'VPN',
                  ),
                  'healing' || 'leaked' => l.tetherUpstreamHealing,
                  _ => l.tetherUpstreamVerifying,
                },
              ),
            if (shareMode == TetherShareMode.autoTesttun &&
                !toggling &&
                !status.active &&
                status.wifiHotspotActive &&
                modeAccess.isReady)
              ListItem(
                leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
                title: Text(l.tetherSystemHotspotOnWarnTitle),
                subtitle: Text(l.tetherSystemHotspotOnWarnDesc),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => onToggleHotspot(true),
              ),
          ],
        ),
        if (shareMode != TetherShareMode.proxyLan) ...[
          const SizedBox(height: infoSectionSpacing),
          _buildWifiConfigSection(context),
        ],
      ],
    );
  }
}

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

class TetherAdbPairingSection extends StatelessWidget {
  const TetherAdbPairingSection({
    super.key,
    required this.status,
    required this.pairingStatus,
    required this.pairing,
    required this.showManualPair,
    required this.pairFeedback,
    required this.codeController,
    required this.hostController,
    required this.portController,
    required this.onTogglePairingNotification,
    required this.onOpenWirelessDebugging,
    required this.onToggleTcpMode,
    required this.onOpenDeveloperOptions,
    required this.onToggleManualPair,
    required this.onSubmitManualPair,
  });

  final ShizukuTetherStatus status;
  final AdbPairingStatus pairingStatus;
  final bool pairing;
  final bool showManualPair;
  final String? pairFeedback;
  final TextEditingController codeController;
  final TextEditingController hostController;
  final TextEditingController portController;
  final VoidCallback onTogglePairingNotification;
  final VoidCallback onOpenWirelessDebugging;
  final ValueChanged<bool> onToggleTcpMode;
  final VoidCallback onOpenDeveloperOptions;
  final ValueChanged<bool> onToggleManualPair;
  final VoidCallback onSubmitManualPair;

  List<Widget> _buildManualForm(BuildContext context) {
    final l = context.appLocalizations;
    return [
      FormRow(
        title: l.adbPairCodeLabel,
        trailing: FormRowTextField(
          controller: codeController,
          hintText: '123456',
          keyboardType: TextInputType.number,
          autocorrect: false,
          inputFormatters: [LengthLimitingTextInputFormatter(6)],
        ),
      ),
      FormRow(
        title: l.adbPairHostLabel,
        trailing: FormRowTextField(
          controller: hostController,
          hintText: '192.168.1.x',
          autocorrect: false,
        ),
      ),
      FormRow(
        title: l.adbPairPortLabel,
        trailing: FormRowTextField(
          controller: portController,
          hintText: '37123',
          keyboardType: TextInputType.number,
          autocorrect: false,
        ),
      ),
      if (pairFeedback != null)
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(pairFeedback!, style: AppTextStyle.caption1.of(context)),
        ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: pairing ? null : onSubmitManualPair,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (pairing)
                  const ActivityIndicator(size: 16)
                else
                  const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l.adbPairSubmit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (status.sdkInt > 0 && status.sdkInt < 30) {
      return generateSection(
        title: l.tetherLegacyAndroidTitle,
        items: [
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.tetherLegacyAndroidTitle),
            subtitle: Text(l.tetherLegacyAndroidDesc),
          ),
        ],
      );
    }

    final (adbLabel, adbColor) =
        status.privilegeMode == 'root' ||
            (status.rootAvailable &&
                !status.adbPaired &&
                !status.adbDaemonAlive &&
                status.adbTcpActivePort <= 0)
        ? (l.tetherBackendRoot, colors.success)
        : status.adbDaemonAlive
        ? (l.adbDaemonReadyBadge, colors.success)
        : status.adbTcpActivePort > 0
        ? (l.adbTcpActiveBadge(status.adbTcpActivePort), colors.success)
        : (status.adbPaired || pairingStatus.paired)
        ? (l.adbPairedStatus, colors.warning)
        : (l.adbNotPairedStatus, colors.warning);
    final runningNotif = pairingStatus.pairingServiceRunning;

    return generateSection(
      title: l.adbPairTitle,
      items: [
        DetailRow(
          title: l.status,
          value: Text(
            adbLabel,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: adbColor),
          ),
        ),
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
          leading: GlyphIcon(
            runningNotif ? AppGlyphs.close : AppGlyphs.bolt,
            color: runningNotif ? colors.warning : null,
          ),
          title: Text(
            runningNotif
                ? l.adbPairNotificationShown
                : l.adbPairShowNotification,
          ),
          subtitle: Text(l.adbPairSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: onTogglePairingNotification,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.adbPairOpenSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenWirelessDebugging,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.radar),
          title: Text(l.adbDiagTitle),
          subtitle: Text(l.adbDiagDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showAdbDiagnosticSheet(context)),
        ),
        ListItem.toggle(
          title: Text(l.adbTcpModeTitle),
          subtitle: Text(l.adbTcpModeDesc),
          value: status.adbTcpMode,
          onChanged: onToggleTcpMode,
        ),
        if (!status.rootAvailable &&
            status.adbTcpMode &&
            !status.usbDebuggingEnabled)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.adbUsbDebugOfflineWarnTitle),
            subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: onOpenDeveloperOptions,
          ),
        ListItem.toggle(
          title: Text(l.adbPairManualToggle),
          value: showManualPair,
          onChanged: onToggleManualPair,
        ),
        if (showManualPair) ..._buildManualForm(context),
      ],
    );
  }
}
