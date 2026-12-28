import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'privilege_overview_section.dart';

enum TetherRequirementId {
  sdk11,
  privilege,
  rootAccess,
  bankPrivacy,
  vpnRunning,
  localNetwork,
  lanOrHotspot,
}

class TetherRequirementItem {
  const TetherRequirementItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.met,
    required this.blocking,
    this.actionLabel,
  });

  final TetherRequirementId id;
  final String title;
  final String subtitle;
  final bool met;
  final bool blocking;
  final String? actionLabel;
}

class TetherModePrerequisites {
  const TetherModePrerequisites({required this.items});

  final List<TetherRequirementItem> items;

  int get metCount => items.where((item) => item.met).length;

  int get totalCount => items.length;

  bool get allMet => items.every((item) => item.met);

  TetherRequirementItem? get firstBlocker {
    for (final item in items) {
      if (item.blocking && !item.met) return item;
    }
    return null;
  }

  bool get canEnable => firstBlocker == null;
}

String formatProxyEndpointLabel({
  required String host,
  required int port,
  required bool hideIp,
}) {
  if (hideIp) return '$maskedSensitiveValue:$port';
  final hostPart = host.contains(':') && !host.startsWith('[')
      ? '[$host]'
      : host;
  return '$hostPart:$port';
}

TetherModePrerequisites _evaluateAdbPrerequisites(
  AppLocalizations l, {
  required ShizukuTetherStatus status,
  required TetherModeAccess access,
  required bool hasRoot,
  required bool isVpnRunning,
  BankPrivacyStatus? bankPrivacy,
}) {
  final sdkOk = status.sdkInt == 0 || status.sdkInt >= 30;
  final privOk =
      isPrivilegedHotspotBackendReady(status, hasRoot: hasRoot) ||
      access.isAdbReady ||
      access.isShizukuReady;
  final adbPairedReconnectable =
      !privOk && isAdbPairedButDisconnected(status, hasRoot: hasRoot);
  final backend = resolveActiveTetherBackendLabel(
    l,
    status: status,
    access: access,
  );
  final activeBankMode =
      bankPrivacy?.activeStealthMode ?? bankPrivacy?.stealthMode;
  final bankHidingDebug =
      status.waitHotspotPausedByBank ||
      (bankPrivacy != null &&
          bankPrivacy.supported &&
          bankPrivacy.stealthActive &&
          activeBankMode != 'keep_hotspot');
  final bankOk = hasRoot || !bankHidingDebug;
  return TetherModePrerequisites(
    items: [
      TetherRequirementItem(
        id: TetherRequirementId.sdk11,
        title: l.tetherReqSdkTitle,
        subtitle: sdkOk ? l.tetherReqSdkMet : l.tetherReqSdkUnmet,
        met: sdkOk,
        blocking: true,
        actionLabel: sdkOk ? null : l.tetherReqActionFix,
      ),
      TetherRequirementItem(
        id: TetherRequirementId.privilege,
        title: l.tetherReqPrivTitle,
        subtitle: privOk
            ? l.tetherReqPrivMet(backend)
            : (adbPairedReconnectable
                  ? l.adbPairedReconnectStatus
                  : l.tetherReqPrivUnmet),
        met: privOk,
        blocking: !adbPairedReconnectable,
        actionLabel: privOk ? null : l.tetherReqActionFix,
      ),
      TetherRequirementItem(
        id: TetherRequirementId.bankPrivacy,
        title: l.tetherReqBankTitle,
        subtitle: bankOk ? l.tetherReqBankMet : l.tetherReqBankUnmet,
        met: bankOk,
        blocking: true,
        actionLabel: bankOk ? null : l.tetherReqActionFix,
      ),
      TetherRequirementItem(
        id: TetherRequirementId.vpnRunning,
        title: l.tetherReqVpnTitle,
        subtitle: isVpnRunning ? l.tetherReqVpnMet : l.tetherReqVpnUnmet,
        met: isVpnRunning,
        blocking: true,
        actionLabel: isVpnRunning ? null : l.tetherReqActionStartVpn,
      ),
    ],
  );
}

TetherModePrerequisites evaluateTetherModePrerequisites(
  AppLocalizations l, {
  required TetherShareMode mode,
  required ShizukuTetherStatus status,
  required TetherModeAccess access,
  required bool hasRoot,
  required bool isVpnRunning,
  BankPrivacyStatus? bankPrivacy,
  String proxyEndpoint = '',
  bool hasDetectedProxyAddress = false,
  bool lanPermissionDenied = false,
  bool lanPermissionVerified = true,
}) {
  switch (mode) {
    case TetherShareMode.autoTesttun:
      return _evaluateAdbPrerequisites(
        l,
        status: status,
        access: access,
        hasRoot: hasRoot,
        isVpnRunning: isVpnRunning,
        bankPrivacy: bankPrivacy,
      );
    case TetherShareMode.rootIptables:
      return TetherModePrerequisites(
        items: [
          TetherRequirementItem(
            id: TetherRequirementId.rootAccess,
            title: l.tetherReqRootTitle,
            subtitle: hasRoot ? l.tetherReqRootMet : l.tetherReqRootUnmet,
            met: hasRoot,
            blocking: true,
            actionLabel: hasRoot ? null : l.tetherReqActionFix,
          ),
          TetherRequirementItem(
            id: TetherRequirementId.vpnRunning,
            title: l.tetherReqVpnTitle,
            subtitle: isVpnRunning ? l.tetherReqVpnMet : l.tetherReqVpnUnmet,
            met: isVpnRunning,
            blocking: true,
            actionLabel: isVpnRunning ? null : l.tetherReqActionStartVpn,
          ),
        ],
      );
    case TetherShareMode.proxyLan:
      final lanOk = hasDetectedProxyAddress;
      final showLocalNetItem =
          status.sdkInt >= 37 || lanPermissionDenied || !lanPermissionVerified;
      final localNetMet = !lanPermissionDenied && lanPermissionVerified;
      return TetherModePrerequisites(
        items: [
          TetherRequirementItem(
            id: TetherRequirementId.vpnRunning,
            title: l.tetherReqVpnTitle,
            subtitle: isVpnRunning ? l.tetherReqVpnMet : l.tetherReqVpnUnmet,
            met: isVpnRunning,
            blocking: false,
            actionLabel: isVpnRunning ? null : l.tetherReqActionStartVpn,
          ),
          if (showLocalNetItem)
            TetherRequirementItem(
              id: TetherRequirementId.localNetwork,
              title: l.tetherReqLocalNetTitle,
              subtitle: lanPermissionDenied
                  ? l.tetherReqLocalNetUnmet
                  : (lanPermissionVerified
                        ? l.tetherReqLocalNetMet
                        : l.tetherReqLocalNetTitle),
              met: localNetMet,
              blocking: lanPermissionDenied,
              actionLabel: lanPermissionDenied ? l.tetherReqActionFix : null,
            ),
          TetherRequirementItem(
            id: TetherRequirementId.lanOrHotspot,
            title: l.tetherReqLanTitle,
            subtitle: lanOk && proxyEndpoint.isNotEmpty
                ? l.tetherReqLanMet(proxyEndpoint)
                : l.tetherReqLanUnmet,
            met: lanOk,
            blocking: false,
            actionLabel: lanOk ? null : l.tetherReqActionOpenHotspot,
          ),
        ],
      );
  }
}

class TetherPrerequisitesSection extends StatelessWidget {
  const TetherPrerequisitesSection({
    super.key,
    required this.prerequisites,
    required this.collapseWhenReady,
    required this.onFixRequirement,
  });

  final TetherModePrerequisites prerequisites;
  final bool collapseWhenReady;
  final ValueChanged<TetherRequirementId> onFixRequirement;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (prerequisites.allMet && collapseWhenReady) {
      return generateSection(
        items: [
          ListItem(
            leading: GlyphIcon(
              AppGlyphs.checkCircle,
              color: colors.success,
              fill: 1,
            ),
            title: Text(
              l.tetherReqAllReady(
                prerequisites.metCount,
                prerequisites.totalCount,
              ),
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: colors.success),
            ),
          ),
        ],
      );
    }

    return generateSection(
      title: l.tetherReqSectionTitle(
        prerequisites.metCount,
        prerequisites.totalCount,
      ),
      items: [
        for (final item in prerequisites.items)
          ListItem(
            leading: GlyphIcon(
              item.met ? AppGlyphs.checkCircle : AppGlyphs.info,
              color: item.met ? colors.success : colors.warning,
              fill: item.met ? 1 : 0,
            ),
            title: Text(item.title),
            subtitle: Text(
              item.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: !item.met && item.actionLabel != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          item.actionLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.caption1
                              .of(context, emphasized: true)
                              .copyWith(color: colors.primary),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const GlyphIcon(AppGlyphs.chevronForward),
                    ],
                  )
                : null,
            onTap: item.met ? null : () => onFixRequirement(item.id),
          ),
      ],
    );
  }
}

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
