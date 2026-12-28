import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'hotspot_client_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_prerequisites_section.dart';

class TetherHotspotHeroSection extends StatelessWidget {
  const TetherHotspotHeroSection({
    super.key,
    required this.status,
    required this.shareMode,
    required this.modeAccess,
    required this.hasRoot,
    required this.rootIptablesActive,
    required this.allowLan,
    required this.isVpnRunning,
    required this.proxyHost,
    required this.mixedPort,
    required this.hideIp,
    required this.toggling,
    required this.pendingActive,
    required this.autoShare,
    required this.includeUsb,
    required this.liveExtraSeconds,
    required this.onToggleHotspot,
    this.onStartSystemHotspotNow,
    this.prerequisites,
    this.onFixRequirement,
    required this.onRequestModePermission,
    required this.onToggleAutoShare,
    required this.onToggleIncludeUsb,
    required this.onToggleKillSwitch,
    required this.onOpenHotspotQr,
    required this.onOpenSystemTethering,
    required this.onOpenAutomation,
    this.hasDetectedProxyAddress = true,
    this.lanPermissionDenied = false,
    this.lanPermissionVerified = true,
  });

  final ShizukuTetherStatus status;
  final TetherShareMode shareMode;
  final TetherModeAccess modeAccess;
  final bool hasRoot;
  final bool rootIptablesActive;
  final bool allowLan;
  final bool isVpnRunning;
  final bool hasDetectedProxyAddress;
  final bool lanPermissionDenied;
  final bool lanPermissionVerified;
  final String proxyHost;
  final int mixedPort;
  final bool hideIp;
  final bool toggling;
  final bool? pendingActive;
  final bool autoShare;
  final bool includeUsb;
  final ValueListenable<int> liveExtraSeconds;
  final ValueChanged<bool> onToggleHotspot;
  final VoidCallback? onStartSystemHotspotNow;
  final TetherModePrerequisites? prerequisites;
  final ValueChanged<TetherRequirementId>? onFixRequirement;
  final void Function({bool requiresAndroid11}) onRequestModePermission;
  final ValueChanged<bool> onToggleAutoShare;
  final ValueChanged<bool> onToggleIncludeUsb;
  final ValueChanged<bool> onToggleKillSwitch;
  final VoidCallback onOpenHotspotQr;
  final VoidCallback onOpenSystemTethering;
  final VoidCallback onOpenAutomation;

  String get _expectedWaitMode => switch (shareMode) {
    TetherShareMode.autoTesttun => 'auto_testtun',
    TetherShareMode.rootIptables => 'root_iptables',
    TetherShareMode.proxyLan => '',
  };

  bool get _isWaitArmedForMode =>
      _expectedWaitMode.isNotEmpty &&
      status.waitHotspotArmed &&
      status.waitHotspotMode == _expectedWaitMode;

  bool get _isPausedByBankForMode =>
      _expectedWaitMode.isNotEmpty &&
      status.waitHotspotPausedByBank &&
      status.waitHotspotMode == _expectedWaitMode;

  bool get _isActivelySharingForMode => switch (shareMode) {
    TetherShareMode.autoTesttun => status.active,
    TetherShareMode.rootIptables => rootIptablesActive && isVpnRunning,
    TetherShareMode.proxyLan =>
      allowLan &&
          isVpnRunning &&
          hasDetectedProxyAddress &&
          !lanPermissionDenied &&
          lanPermissionVerified,
  };

  bool get _isSelectedModeActive => switch (shareMode) {
    TetherShareMode.autoTesttun => status.active || _isWaitArmedForMode,
    TetherShareMode.rootIptables => rootIptablesActive || _isWaitArmedForMode,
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
    final blocker = prerequisites?.firstBlocker;
    if (blocker != null && !_isSelectedModeActive) {
      return Text(
        '${l.tetherReqBlockedPrefix}: ${blocker.title}',
        style: TextStyle(color: colors.warning),
      );
    }
    if (!modeAccess.isReady && !_isSelectedModeActive) {
      if (shareMode == TetherShareMode.autoTesttun &&
          isAdbPairedButDisconnected(status, hasRoot: hasRoot)) {
        return Text(
          l.adbPairedReconnectStatus,
          style: TextStyle(color: colors.warning),
        );
      }
      return Text(
        _lockedToggleHint(l),
        style: TextStyle(color: colors.warning),
      );
    }
    if (_isPausedByBankForMode) {
      return Text(
        l.tetherWaitHotspotPausedBankDesc,
        style: TextStyle(color: colors.primary),
      );
    }
    if (_isWaitArmedForMode && !_isActivelySharingForMode) {
      if (status.waitHotspotState == 'waiting_permission') {
        return Text(
          l.tetherWaitHotspotNeedPermDesc,
          style: TextStyle(color: colors.warning),
        );
      }
      if (shareMode == TetherShareMode.autoTesttun &&
          isAdbPairedButDisconnected(status, hasRoot: hasRoot)) {
        return Text(
          l.adbPairedReconnectStatus,
          style: TextStyle(color: colors.warning),
        );
      }
      return Text(
        isVpnRunning
            ? l.tetherWaitHotspotWaitingDesc
            : l.tetherWaitHotspotWaitingVpnDesc,
        style: TextStyle(color: isVpnRunning ? colors.success : colors.warning),
      );
    }
    if (shareMode == TetherShareMode.rootIptables) {
      return Text(
        rootIptablesActive && isVpnRunning
            ? '${l.shizukuStateActive} · ${l.tetherModeRootIptables}'
            : l.tetherWaitHotspotIdleDesc,
      );
    }
    if (shareMode == TetherShareMode.proxyLan) {
      if (allowLan && lanPermissionDenied) {
        return Text(
          l.tetherBadgeNeedLocalNet,
          style: TextStyle(color: colors.warning),
        );
      }
      if (allowLan && !lanPermissionVerified) {
        return Text(
          l.tetherReqLocalNetTitle,
          style: TextStyle(color: colors.warning),
        );
      }
      if (allowLan && !isVpnRunning) {
        return Text(
          l.tetherProxyVpnOffSubtitle(mixedPort),
          style: TextStyle(color: colors.warning),
        );
      }
      if (allowLan && isVpnRunning && !hasDetectedProxyAddress) {
        return Text(
          l.tetherStatusWaitingLanIp,
          style: TextStyle(color: colors.warning),
        );
      }
      final addr = formatProxyEndpointLabel(
        host: proxyHost,
        port: mixedPort,
        hideIp: hideIp,
      );
      return Text(
        allowLan ? '${l.tetherStatusReady} · $addr' : l.tetherModeProxyLanDesc,
      );
    }
    if (!status.active) {
      return Text(l.tetherWaitHotspotIdleDesc);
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
        isPrivilegedHotspotBackendReady(status, hasRoot: hasRoot);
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
            onTap: softApUnlocked
                ? onOpenHotspotQr
                : () => onRequestModePermission(requiresAndroid11: true),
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
                  : () => onRequestModePermission(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeroSection(
    BuildContext context, {
    required bool effectiveActive,
    required bool isLiveActive,
    required bool canEnable,
    required String backendLabel,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final canOperate = canEnable || effectiveActive;
    return generateSection(
      title: shareMode == TetherShareMode.proxyLan
          ? l.tetherProxyHeroSection
          : l.tetherHotspotSection,
      items: [
        _dimmedWrap(
          canOperate,
          ListItem.toggle(
            leading: toggling
                ? const ActivityIndicator(size: 18)
                : GlyphIcon(
                    effectiveActive ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                    color: isLiveActive
                        ? colors.success
                        : (effectiveActive || !canOperate
                              ? colors.warning
                              : null),
                  ),
            title: Text(_heroTitle(l)),
            subtitle: _buildHeroSubtitle(context, backendLabel),
            value: effectiveActive,
            onChanged: toggling
                ? null
                : (v) {
                    if (v && !canEnable) {
                      final blocker = prerequisites?.firstBlocker;
                      if (blocker != null && onFixRequirement != null) {
                        onFixRequirement!(blocker.id);
                      } else {
                        onRequestModePermission();
                      }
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
                status.upstreamIface.isNotEmpty ? status.upstreamIface : 'VPN',
              ),
              'healing' || 'leaked' => l.tetherUpstreamHealing,
              _ => l.tetherUpstreamVerifying,
            },
          ),
        if (_isWaitArmedForMode &&
            !_isActivelySharingForMode &&
            modeAccess.isReady &&
            (status.sdkInt == 0 || status.sdkInt >= 30) &&
            status.waitHotspotState == 'waiting' &&
            !status.wifiHotspotActive &&
            onStartSystemHotspotNow != null)
          ListItem(
            leading: GlyphIcon(AppGlyphs.wifi, color: colors.primary),
            title: Text(l.tetherStartSystemHotspotNowTitle),
            subtitle: Text(l.tetherStartSystemHotspotNowDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: toggling ? null : onStartSystemHotspotNow,
          ),
        if (shareMode == TetherShareMode.autoTesttun &&
            !toggling &&
            !status.active &&
            !_isWaitArmedForMode &&
            status.wifiHotspotActive &&
            canEnable)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.tetherSystemHotspotOnWarnTitle),
            subtitle: Text(l.tetherSystemHotspotOnWarnDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => onToggleHotspot(true),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final effectiveActive = pendingActive ?? _isSelectedModeActive;
    final isLiveActive = switch (shareMode) {
      TetherShareMode.proxyLan =>
        effectiveActive &&
            isVpnRunning &&
            hasDetectedProxyAddress &&
            !lanPermissionDenied &&
            lanPermissionVerified,
      TetherShareMode.rootIptables =>
        (rootIptablesActive && isVpnRunning) ||
            (_isWaitArmedForMode &&
                isVpnRunning &&
                status.waitHotspotState == 'waiting'),
      TetherShareMode.autoTesttun =>
        status.active ||
            (_isWaitArmedForMode &&
                isVpnRunning &&
                modeAccess.isReady &&
                status.waitHotspotState == 'waiting'),
    };
    final backendLabel = resolveActiveTetherBackendLabel(
      l,
      status: status,
      access: modeAccess,
    );
    final canEnable =
        prerequisites?.canEnable ??
        (modeAccess.isReady ||
            (shareMode == TetherShareMode.autoTesttun &&
                isAdbPairedButDisconnected(status, hasRoot: hasRoot)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prerequisites case final reqs?) ...[
          TetherPrerequisitesSection(
            prerequisites: reqs,
            collapseWhenReady: effectiveActive,
            onFixRequirement: (id) {
              if (onFixRequirement case final handler?) {
                handler(id);
              } else {
                onRequestModePermission();
              }
            },
          ),
          const SizedBox(height: infoSectionSpacing),
        ],
        _buildHeroSection(
          context,
          effectiveActive: effectiveActive,
          isLiveActive: isLiveActive,
          canEnable: canEnable,
          backendLabel: backendLabel,
        ),
        if (shareMode != TetherShareMode.proxyLan) ...[
          const SizedBox(height: infoSectionSpacing),
          _buildWifiConfigSection(context),
        ],
      ],
    );
  }
}
