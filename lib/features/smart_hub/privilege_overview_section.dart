import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

enum ActivePrivilegeTier { root, adb, shizuku, basic }

enum TetherShareMode { autoTesttun, rootIptables, proxyLan }

enum TetherModeReadiness { ready, needsPermission, unsupportedSdk }

class TetherModeAccess {
  const TetherModeAccess({
    required this.readiness,
    this.isAdbReady = false,
    this.isShizukuReady = false,
    this.isRootReady = false,
  });

  final TetherModeReadiness readiness;
  final bool isAdbReady;
  final bool isShizukuReady;
  final bool isRootReady;

  bool get isReady => readiness == TetherModeReadiness.ready;
}

/// Always lists all 3 sharing modes without hiding locked ones. Modes missing
/// privileges or Android 11+ support stay visible (dimmed) with an explicit
/// permission label and inline setup guide when selected.
List<TetherShareMode> availableTetherShareModes({
  required bool hasRoot,
  required int sdkInt,
}) => const [
  TetherShareMode.autoTesttun,
  TetherShareMode.rootIptables,
  TetherShareMode.proxyLan,
];

bool isAdbBackendConnected(ShizukuTetherStatus status) =>
    status.effectiveAdbConnected;

bool isShizukuBackendReady(ShizukuTetherStatus status) =>
    status.privilegeMode == 'shizuku' ||
    (status.privilegeMode == 'none' &&
        (status.state == ShizukuState.ready ||
            status.state == ShizukuState.active));

bool isPrivilegedHotspotBackendReady(
  ShizukuTetherStatus status, {
  required bool hasRoot,
}) =>
    hasRoot ||
    status.active ||
    isAdbBackendConnected(status) ||
    isShizukuBackendReady(status);

bool isAdbPairedButDisconnected(
  ShizukuTetherStatus status, {
  bool hasRoot = false,
}) =>
    status.adbPaired &&
    !isPrivilegedHotspotBackendReady(status, hasRoot: hasRoot);

TetherModeAccess resolveTetherModeAccess(
  TetherShareMode mode, {
  required ShizukuTetherStatus status,
  required bool hasRoot,
  bool lanPermissionDenied = false,
}) {
  final isLegacyAndroid10 = status.sdkInt > 0 && status.sdkInt < 30;
  final adbReady = isAdbBackendConnected(status);
  final shizukuReady = isShizukuBackendReady(status);
  return switch (mode) {
    TetherShareMode.proxyLan => TetherModeAccess(
      readiness: lanPermissionDenied
          ? TetherModeReadiness.needsPermission
          : TetherModeReadiness.ready,
    ),
    TetherShareMode.rootIptables => TetherModeAccess(
      readiness: hasRoot
          ? TetherModeReadiness.ready
          : TetherModeReadiness.needsPermission,
      isRootReady: hasRoot,
    ),
    TetherShareMode.autoTesttun =>
      isLegacyAndroid10
          ? const TetherModeAccess(
              readiness: TetherModeReadiness.unsupportedSdk,
            )
          : TetherModeAccess(
              readiness:
                  isPrivilegedHotspotBackendReady(status, hasRoot: hasRoot)
                  ? TetherModeReadiness.ready
                  : TetherModeReadiness.needsPermission,
              isAdbReady: adbReady,
              isShizukuReady: shizukuReady,
              isRootReady: hasRoot,
            ),
  };
}

TetherShareMode? parseTetherShareMode(String? raw) {
  for (final mode in TetherShareMode.values) {
    if (mode.name == raw) return mode;
  }
  return null;
}

/// Unified priority for displaying the active privileged Wi-Fi hotspot backend
/// across Block 1 (mode selector), Block 2 (guide card), and Block 3 (hero).
String resolveActiveTetherBackendLabel(
  AppLocalizations l, {
  required ShizukuTetherStatus status,
  required TetherModeAccess access,
  bool includeTcpPort = true,
}) {
  if (status.privilegeMode == 'root') return l.tetherBackendRoot;
  if (status.privilegeMode == 'shizuku') return l.tetherBackendShizuku;
  if (status.privilegeMode == 'adb') {
    if (includeTcpPort && status.adbTcpActivePort > 0) {
      return 'ADB TCP ${status.adbTcpActivePort}';
    }
    return l.tetherBackendAdb;
  }
  if (access.isRootReady) return l.tetherBackendRoot;
  if (status.adbTcpActivePort > 0) {
    return includeTcpPort
        ? 'ADB TCP ${status.adbTcpActivePort}'
        : l.tetherBackendAdb;
  }
  if (access.isShizukuReady) return l.tetherBackendShizuku;
  return l.tetherBackendAdb;
}

String resolveTetherPermissionHint(
  AppLocalizations l, {
  required TetherShareMode mode,
  required int sdkInt,
  required bool hasRoot,
  bool requiresAndroid11 = false,
}) {
  final isLegacySdk = sdkInt > 0 && sdkInt < 30;
  if (isLegacySdk &&
      (requiresAndroid11 || mode == TetherShareMode.autoTesttun || hasRoot)) {
    return l.tetherGuideLegacyTitle;
  }
  return mode == TetherShareMode.rootIptables
      ? l.tetherGuideRootLockedTitle
      : l.tetherGuideAdbLockedTitle;
}

TetherShareMode resolveDefaultTetherShareMode({
  required bool hasRoot,
  required int sdkInt,
  required bool testtunActive,
  required bool rootIptablesActive,
  TetherShareMode? preferredMode,
}) {
  if (preferredMode != null) {
    return preferredMode;
  }
  final isLegacyAndroid10 = sdkInt > 0 && sdkInt < 30;
  if (testtunActive && !isLegacyAndroid10) {
    return TetherShareMode.autoTesttun;
  }
  if (rootIptablesActive) {
    return TetherShareMode.rootIptables;
  }
  if (isLegacyAndroid10) {
    return hasRoot ? TetherShareMode.rootIptables : TetherShareMode.proxyLan;
  }
  return TetherShareMode.autoTesttun;
}

ActivePrivilegeTier resolveActivePrivilegeTier(
  ShizukuTetherStatus status, {
  bool rootConfirmed = false,
}) {
  if (rootConfirmed ||
      status.effectiveRootGranted ||
      status.privilegeMode == 'root') {
    return ActivePrivilegeTier.root;
  }
  if (isAdbBackendConnected(status)) {
    return ActivePrivilegeTier.adb;
  }
  if (isShizukuBackendReady(status)) {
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
    this.grantingSpecial = false,
    this.hasLocationPermission,
    this.canInstallOta,
    this.onAutoGrantSpecial,
    this.onRequestBattery,
    this.onOpenNotifications,
    this.onOpenUsageAccess,
    this.onRequestLocation,
    this.onOpenInstallOta,
    this.onOpenOemBg,
  });

  final ShizukuTetherStatus tetherStatus;
  final BankPrivacyStatus bankStatus;
  final bool rootConfirmed;
  final bool checkingRoot;
  final VoidCallback onCheckRoot;
  final bool grantingSpecial;
  final bool? hasLocationPermission;
  final bool? canInstallOta;
  final VoidCallback? onAutoGrantSpecial;
  final VoidCallback? onRequestBattery;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenUsageAccess;
  final VoidCallback? onRequestLocation;
  final VoidCallback? onOpenInstallOta;
  final VoidCallback? onOpenOemBg;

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

  Widget _androidPermRow(
    BuildContext context, {
    required bool? granted,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ok = granted == true;
    final badgeText = granted == null
        ? '—'
        : (ok ? l.privilegePermGranted : l.privilegePermMissing);
    final badgeColor = granted == null
        ? colors.onSurfaceVariant
        : (ok ? colors.success : colors.warning);
    return ListItem(
      leading: GlyphIcon(
        ok ? AppGlyphs.checkCircle : AppGlyphs.info,
        color: badgeColor,
      ),
      title: Text(title),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              badgeText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: badgeColor),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            const GlyphIcon(AppGlyphs.chevronForward),
          ],
        ],
      ),
      onTap: onTap,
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
    final softApUnlocked = isPrivileged && hasAndroid11;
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
        unlocked: softApUnlocked,
        title: l.privilegeCapSoftApTitle,
        subtitle: softApUnlocked
            ? l.privilegeCapSoftApReady
            : l.privilegeCapSoftApLocked,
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
        unlocked: isRoot,
        title: l.privilegeCapMitmCaTitle,
        subtitle: isRoot
            ? l.privilegeCapMitmCaRoot
            : l.privilegeCapMitmCaLocked,
      ),
    ];
  }

  List<Widget> _buildAndroidPermissionRows(
    BuildContext context,
    AppLocalizations l,
  ) {
    return [
      _androidPermRow(
        context,
        granted: tetherStatus.batteryUnrestricted,
        title: l.privilegePermBatteryTitle,
        subtitle: l.privilegePermBatteryDesc,
        onTap: onRequestBattery,
      ),
      _androidPermRow(
        context,
        granted: bankStatus.hasNotificationPermission,
        title: l.privilegePermNotifTitle,
        subtitle: l.privilegePermNotifDesc,
        onTap: onOpenNotifications,
      ),
      _androidPermRow(
        context,
        granted: bankStatus.hasUsageStatsPermission,
        title: l.privilegePermUsageTitle,
        subtitle: l.privilegePermUsageDesc,
        onTap: onOpenUsageAccess,
      ),
      _androidPermRow(
        context,
        granted: hasLocationPermission,
        title: l.privilegePermLocationTitle,
        subtitle: l.privilegePermLocationDesc,
        onTap: onRequestLocation,
      ),
      _androidPermRow(
        context,
        granted: canInstallOta,
        title: l.privilegePermOtaTitle,
        subtitle: l.privilegePermOtaDesc,
        onTap: onOpenInstallOta,
      ),
      if (tetherStatus.oem != 'standard' && onOpenOemBg != null)
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.privilegePermOemBgTitle),
          subtitle: Text(
            l.privilegePermOemBgDesc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenOemBg,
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
    final isPrivileged = tier != ActivePrivilegeTier.basic;
    final allSpecialGranted =
        bankStatus.hasWriteSecureSettings && bankStatus.hasUsageStatsPermission;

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
            if (isPrivileged && onAutoGrantSpecial != null)
              ListItem(
                leading: grantingSpecial
                    ? const ActivityIndicator(size: 18)
                    : GlyphIcon(
                        allSpecialGranted
                            ? AppGlyphs.checkCircle
                            : AppGlyphs.key,
                        color: allSpecialGranted
                            ? colors.success
                            : colors.primary,
                      ),
                title: Text(l.privilegeAutoGrantAllTitle),
                subtitle: Text(
                  allSpecialGranted
                      ? l.privilegeAutoGrantDone
                      : l.privilegeAutoGrantAllDesc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: grantingSpecial ? null : onAutoGrantSpecial,
              ),
          ],
        ),
        const SizedBox(height: infoSectionSpacing),
        generateSection(
          title: l.privilegeUnlocksSection,
          items: _buildCapabilityRows(context, tier, l),
        ),
        const SizedBox(height: infoSectionSpacing),
        generateSection(
          title: l.privilegeAndroidPermsSection,
          items: _buildAndroidPermissionRows(context, l),
        ),
      ],
    );
  }
}

String expectedNativeWaitMode(TetherShareMode mode) => switch (mode) {
  TetherShareMode.autoTesttun => 'auto_testtun',
  TetherShareMode.rootIptables => 'root_iptables',
  TetherShareMode.proxyLan => '',
};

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
