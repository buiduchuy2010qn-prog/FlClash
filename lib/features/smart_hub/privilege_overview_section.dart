import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

enum ActivePrivilegeTier { root, adb, shizuku, basic }

enum TetherShareMode { autoTesttun, rootIptables, proxyLan }

List<TetherShareMode> availableTetherShareModes({
  required bool hasRoot,
  required int sdkInt,
}) {
  final isLegacyAndroid10 = sdkInt > 0 && sdkInt < 30;
  if (isLegacyAndroid10) {
    return hasRoot
        ? const [TetherShareMode.rootIptables, TetherShareMode.proxyLan]
        : const [TetherShareMode.proxyLan];
  }
  return hasRoot
      ? const [
          TetherShareMode.autoTesttun,
          TetherShareMode.rootIptables,
          TetherShareMode.proxyLan,
        ]
      : const [TetherShareMode.autoTesttun, TetherShareMode.proxyLan];
}

TetherShareMode resolveDefaultTetherShareMode({
  required bool hasRoot,
  required int sdkInt,
  required bool testtunActive,
  required bool rootIptablesActive,
}) {
  final modes = availableTetherShareModes(hasRoot: hasRoot, sdkInt: sdkInt);
  if (testtunActive && modes.contains(TetherShareMode.autoTesttun)) {
    return TetherShareMode.autoTesttun;
  }
  if (rootIptablesActive && modes.contains(TetherShareMode.rootIptables)) {
    return TetherShareMode.rootIptables;
  }
  return modes.first;
}

ActivePrivilegeTier resolveActivePrivilegeTier(
  ShizukuTetherStatus status, {
  bool rootConfirmed = false,
}) {
  if (rootConfirmed || status.rootAvailable || status.privilegeMode == 'root') {
    return ActivePrivilegeTier.root;
  }
  if (status.privilegeMode == 'adb' ||
      status.adbDaemonAlive ||
      status.adbTcpActivePort > 0 ||
      status.adbPaired) {
    return ActivePrivilegeTier.adb;
  }
  if (status.privilegeMode == 'shizuku' ||
      status.state == ShizukuState.ready ||
      status.state == ShizukuState.active) {
    return ActivePrivilegeTier.shizuku;
  }
  return ActivePrivilegeTier.basic;
}

class SystemPrivilegeOverviewSection extends StatelessWidget {
  const SystemPrivilegeOverviewSection({
    super.key,
    required this.tetherStatus,
    required this.bankStatus,
    required this.rootConfirmed,
    required this.checkingRoot,
    required this.onCheckRoot,
  });

  final ShizukuTetherStatus tetherStatus;
  final BankPrivacyStatus bankStatus;
  final bool rootConfirmed;
  final bool checkingRoot;
  final VoidCallback onCheckRoot;

  (String, String, Glyph, Color) _tierPresentation(
    BuildContext context,
    ActivePrivilegeTier tier,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return switch (tier) {
      ActivePrivilegeTier.root => (
        l.privilegeModeRoot,
        l.privilegeModeRootDesc,
        AppGlyphs.verified,
        colors.success,
      ),
      ActivePrivilegeTier.adb => (
        l.privilegeModeAdb,
        l.privilegeModeAdbDesc,
        AppGlyphs.checkCircle,
        colors.primary,
      ),
      ActivePrivilegeTier.shizuku => (
        l.privilegeModeShizuku,
        l.privilegeModeShizukuDesc,
        AppGlyphs.checkCircle,
        colors.primary,
      ),
      ActivePrivilegeTier.basic => (
        l.privilegeModeBasic,
        l.privilegeModeBasicDesc,
        AppGlyphs.info,
        colors.onSurfaceVariant,
      ),
    };
  }

  Widget _capabilityRow(
    BuildContext context, {
    required bool unlocked,
    required String title,
    required String subtitle,
  }) {
    final colors = context.colorScheme;
    return ListItem(
      leading: GlyphIcon(
        unlocked ? AppGlyphs.checkCircle : AppGlyphs.lock,
        color: unlocked ? colors.success : colors.onSurfaceVariant,
      ),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }

  List<Widget> _buildCapabilityRows(
    BuildContext context,
    ActivePrivilegeTier tier,
    AppLocalizations l,
  ) {
    final isRoot = tier == ActivePrivilegeTier.root;
    final isPrivileged = tier != ActivePrivilegeTier.basic;
    final hasAndroid11 = tetherStatus.sdkInt == 0 || tetherStatus.sdkInt >= 30;
    final hotspotUnlocked = isRoot || (isPrivileged && hasAndroid11);
    final bankUnlocked =
        bankStatus.hasWriteSecureSettings ||
        isPrivileged ||
        bankStatus.canAutoGrant;

    return [
      _capabilityRow(
        context,
        unlocked: hotspotUnlocked,
        title: l.privilegeCapHotspotTitle,
        subtitle: isRoot
            ? l.privilegeCapHotspotRoot
            : hotspotUnlocked
            ? l.privilegeCapHotspotAdb
            : l.privilegeCapHotspotLocked,
      ),
      _capabilityRow(
        context,
        unlocked: isPrivileged,
        title: l.privilegeCapIpResetTitle,
        subtitle: isRoot
            ? l.privilegeCapIpResetRoot
            : isPrivileged
            ? l.privilegeCapIpResetAdb
            : l.privilegeCapIpResetLocked,
      ),
      _capabilityRow(
        context,
        unlocked: bankUnlocked,
        title: l.privilegeCapBankTitle,
        subtitle: bankStatus.hasWriteSecureSettings
            ? l.privilegeCapBankReady
            : bankUnlocked
            ? l.privilegeCapBankAutoGrant
            : l.privilegeCapBankLocked,
      ),
      _capabilityRow(
        context,
        unlocked: hotspotUnlocked,
        title: l.privilegeCapClientsTitle,
        subtitle: isRoot
            ? l.privilegeCapClientsRoot
            : hotspotUnlocked
            ? l.privilegeCapClientsAdb
            : l.privilegeCapClientsLocked,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tier = resolveActivePrivilegeTier(
      tetherStatus,
      rootConfirmed: rootConfirmed,
    );
    final (tierTitle, tierDesc, tierGlyph, tierColor) = _tierPresentation(
      context,
      tier,
    );
    final isRoot = tier == ActivePrivilegeTier.root;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.privilegeOverviewSection,
          atTop: true,
          items: [
            ListItem(
              leading: GlyphIcon(tierGlyph, color: tierColor),
              title: Text(tierTitle),
              subtitle: Text(
                tierDesc,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ListItem(
              leading: checkingRoot
                  ? const ActivityIndicator(size: 18)
                  : GlyphIcon(
                      isRoot ? AppGlyphs.verified : AppGlyphs.bolt,
                      color: isRoot ? colors.success : colors.primary,
                    ),
              title: Text(l.privilegeCheckRootTitle),
              subtitle: Text(
                isRoot ? l.privilegeCheckRootGranted : l.hotspotRootShareDesc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: checkingRoot ? null : onCheckRoot,
            ),
          ],
        ),
        const SizedBox(height: infoSectionSpacing),
        generateSection(
          title: l.privilegeUnlocksSection,
          items: _buildCapabilityRows(context, tier, l),
        ),
      ],
    );
  }
}
