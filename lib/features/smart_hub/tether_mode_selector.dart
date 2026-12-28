import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'privilege_overview_section.dart';

/// Block 1 of the redesigned Sharing Hub: always displays all 3 sharing modes
/// (Wi-Fi ADB/Shizuku, Wi-Fi Root, Proxy LAN). Locked modes stay visible
/// (dimmed) with an explicit badge naming the required permission and remain
/// selectable so the contextual guide opens right below.
class TetherModeSelectorSection extends StatelessWidget {
  const TetherModeSelectorSection({
    super.key,
    required this.status,
    required this.selectedMode,
    required this.hasRoot,
    required this.rootIptablesActive,
    required this.allowLan,
    required this.isVpnRunning,
    required this.onSelectMode,
    this.hasDetectedProxyAddress = true,
    this.lanPermissionDenied = false,
    this.lanPermissionVerified = true,
  });

  final ShizukuTetherStatus status;
  final TetherShareMode selectedMode;
  final bool hasRoot;
  final bool rootIptablesActive;
  final bool allowLan;
  final bool isVpnRunning;
  final bool hasDetectedProxyAddress;
  final bool lanPermissionDenied;
  final bool lanPermissionVerified;
  final ValueChanged<TetherShareMode> onSelectMode;

  bool _isModeActive(TetherShareMode mode) => switch (mode) {
    TetherShareMode.autoTesttun => status.active,
    TetherShareMode.rootIptables => rootIptablesActive && isVpnRunning,
    TetherShareMode.proxyLan =>
      allowLan &&
          isVpnRunning &&
          hasDetectedProxyAddress &&
          !lanPermissionDenied &&
          lanPermissionVerified,
  };

  (String title, String desc, Glyph glyph) _modeCopy(
    AppLocalizations l,
    TetherShareMode mode,
  ) => switch (mode) {
    TetherShareMode.autoTesttun => (
      l.tetherModeWifiTransparentTitle,
      l.tetherModeWifiTransparentDesc,
      AppGlyphs.wifi,
    ),
    TetherShareMode.rootIptables => (
      l.tetherModeWifiRootTitle,
      l.tetherModeWifiRootDesc,
      AppGlyphs.bolt,
    ),
    TetherShareMode.proxyLan => (
      l.tetherModeProxyTitle,
      l.tetherModeProxyDesc,
      AppGlyphs.link,
    ),
  };

  String _expectedWaitMode(TetherShareMode mode) => switch (mode) {
    TetherShareMode.autoTesttun => 'auto_testtun',
    TetherShareMode.rootIptables => 'root_iptables',
    TetherShareMode.proxyLan => '',
  };

  (String label, Color color) _statusBadge(
    BuildContext context,
    TetherShareMode mode,
    TetherModeAccess access,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (_isModeActive(mode)) {
      return (l.tetherBadgeActive, colors.success);
    }
    final waitMode = _expectedWaitMode(mode);
    if (waitMode.isNotEmpty && status.waitHotspotMode == waitMode) {
      if (status.waitHotspotPausedByBank) {
        return (l.tetherBadgePausedBank, colors.primary);
      }
      if (status.waitHotspotArmed) {
        if (status.waitHotspotState == 'waiting_permission') {
          return (
            mode == TetherShareMode.rootIptables
                ? l.tetherBadgeNeedRoot
                : l.tetherBadgeNeedAdb,
            colors.warning,
          );
        }
        if (mode == TetherShareMode.autoTesttun &&
            isAdbPairedButDisconnected(status, hasRoot: hasRoot)) {
          return (l.adbPairedReconnectStatus, colors.warning);
        }
        return (l.tetherBadgeWaiting, colors.primary);
      }
    }
    if (mode == TetherShareMode.proxyLan) {
      if (lanPermissionDenied) {
        return (l.tetherBadgeNeedLocalNet, colors.warning);
      }
      if (!lanPermissionVerified) {
        return (l.tetherReqLocalNetTitle, colors.warning);
      }
      if (allowLan && !isVpnRunning) {
        return (l.tetherProxyNeedsVpnBadge, colors.warning);
      }
      if (allowLan && isVpnRunning && !hasDetectedProxyAddress) {
        return (l.tetherStatusWaitingLanIp, colors.warning);
      }
    }
    return switch (access.readiness) {
      TetherModeReadiness.unsupportedSdk => (
        l.tetherBadgeNeedAndroid11,
        colors.warning,
      ),
      TetherModeReadiness.needsPermission => switch (mode) {
        TetherShareMode.rootIptables => (l.tetherBadgeNeedRoot, colors.warning),
        TetherShareMode.autoTesttun => (
          isAdbPairedButDisconnected(status, hasRoot: hasRoot)
              ? l.adbPairedReconnectStatus
              : l.tetherBadgeNeedAdb,
          colors.warning,
        ),
        TetherShareMode.proxyLan => (l.tetherBadgeNeedLocalNet, colors.warning),
      },
      TetherModeReadiness.ready => switch (mode) {
        TetherShareMode.proxyLan => (l.tetherBadgeAlwaysReady, colors.success),
        TetherShareMode.rootIptables => (l.tetherBadgeReady, colors.success),
        TetherShareMode.autoTesttun => (
          '${l.tetherBadgeReady} · '
              '${resolveActiveTetherBackendLabel(l, status: status, access: access)}',
          colors.success,
        ),
      },
    };
  }

  Widget _buildModeRow(BuildContext context, TetherShareMode mode) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final access = resolveTetherModeAccess(
      mode,
      status: status,
      hasRoot: hasRoot,
      lanPermissionDenied: lanPermissionDenied,
    );
    final isSelected = mode == selectedMode;
    final isActive = _isModeActive(mode);
    final (title, desc, glyph) = _modeCopy(l, mode);
    final (badgeLabel, badgeColor) = _statusBadge(context, mode, access);
    final dimOpacity = access.isReady ? 1.0 : (isSelected ? 0.85 : 0.58);
    final proxyNeedsAttention =
        mode == TetherShareMode.proxyLan &&
        (lanPermissionDenied ||
            !lanPermissionVerified ||
            (allowLan && (!isVpnRunning || !hasDetectedProxyAddress)));

    return Opacity(
      opacity: dimOpacity,
      child: ListItem(
        leading: GlyphIcon(
          glyph,
          color: isActive
              ? colors.success
              : proxyNeedsAttention
              ? colors.warning
              : isSelected
              ? (access.isReady ? colors.primary : colors.warning)
              : (access.isReady ? null : colors.onSurfaceVariant),
        ),
        title: Text(
          title,
          style: isSelected
              ? AppTextStyle.body.of(context, emphasized: true)
              : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(
              badgeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: badgeColor),
            ),
          ],
        ),
        trailing: GlyphIcon(
          isSelected ? AppGlyphs.checkCircle : AppGlyphs.chevronForward,
          color: isSelected
              ? (access.isReady ? colors.primary : colors.warning)
              : colors.onSurfaceVariant,
          fill: isSelected ? 1 : 0,
        ),
        onTap: () => onSelectMode(mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final modes = availableTetherShareModes(
      hasRoot: hasRoot,
      sdkInt: status.sdkInt,
    );
    return generateSection(
      title: l.tetherModeSelectorTitle,
      atTop: true,
      items: [for (final mode in modes) _buildModeRow(context, mode)],
    );
  }
}
