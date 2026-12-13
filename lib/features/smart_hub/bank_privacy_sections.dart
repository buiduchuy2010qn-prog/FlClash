import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class BankPrivacyGuardSection extends StatelessWidget {
  const BankPrivacyGuardSection({
    super.key,
    required this.status,
    required this.loading,
    required this.busy,
    required this.onToggleGuard,
    required this.onOpenAppSettings,
    required this.onGrantUsageAccess,
  });

  final BankPrivacyStatus status;
  final bool loading;
  final bool busy;
  final ValueChanged<bool> onToggleGuard;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onGrantUsageAccess;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final autoAlertActive =
        status.hasUsageStatsPermission &&
        status.persistentGuardEnabled &&
        status.hasNotificationPermission;
    final needGuardToggle =
        status.hasUsageStatsPermission && !status.persistentGuardEnabled;
    return generateSection(
      title: l.bankPrivacyGuardSection,
      items: [
        ListItem.toggle(
          leading: GlyphIcon(
            status.persistentGuardEnabled ? AppGlyphs.verified : AppGlyphs.info,
            color: status.persistentGuardEnabled
                ? colors.success
                : colors.primary,
          ),
          title: Text(l.bankPrivacyGuardTitle),
          subtitle: Text(l.bankPrivacyGuardDesc),
          value: status.persistentGuardEnabled,
          onChanged: (busy || loading) ? null : onToggleGuard,
        ),
        if (!status.hasNotificationPermission)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.bankPrivacyGuardNotifPermTitle),
            subtitle: Text(l.bankPrivacyGuardNotifPermDesc),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: onOpenAppSettings,
          ),
        ListItem(
          leading: GlyphIcon(
            autoAlertActive
                ? AppGlyphs.checkCircle
                : (needGuardToggle ? AppGlyphs.info : AppGlyphs.key),
            color: autoAlertActive ? colors.success : colors.primary,
          ),
          title: Text(l.bankPrivacyGuardUsageTitle),
          subtitle: Text(
            autoAlertActive
                ? l.bankPrivacyGuardUsageReady
                : (needGuardToggle
                      ? l.bankPrivacyGuardUsageNeedGuard
                      : l.bankPrivacyGuardUsageNeed),
          ),
          trailing: autoAlertActive
              ? null
              : const GlyphIcon(AppGlyphs.chevronForward),
          onTap: (autoAlertActive || busy || loading)
              ? null
              : (needGuardToggle
                    ? () => onToggleGuard(true)
                    : onGrantUsageAccess),
        ),
      ],
    );
  }
}

class BankPrivacyFlagsSection extends StatelessWidget {
  const BankPrivacyFlagsSection({
    super.key,
    required this.status,
    required this.busy,
    required this.busyFlag,
    required this.onToggleFlag,
    required this.onOpenDevSettings,
  });

  final BankPrivacyStatus status;
  final bool busy;
  final String? busyFlag;
  final void Function(String flag, bool enabled, String label) onToggleFlag;
  final VoidCallback onOpenDevSettings;

  Widget _buildFlagRow(
    BuildContext context, {
    required String flagKey,
    required String title,
    required bool value,
    required String activeSubtitle,
    required Glyph activeIcon,
    required Color activeColor,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final iconColor = value ? activeColor : colors.success;
    final iconGlyph = value ? activeIcon : AppGlyphs.checkCircle;
    final stateSubtitle = value ? activeSubtitle : l.bankPrivacyFlagHiddenDesc;
    final stateWord = value ? l.bankPrivacyChipOn : l.bankPrivacyChipHidden;
    if (status.hasWriteSecureSettings) {
      return ListItem.toggle(
        leading: busyFlag == flagKey
            ? const ActivityIndicator(size: 18)
            : GlyphIcon(iconGlyph, color: iconColor),
        title: Text(title),
        subtitle: Text(stateSubtitle),
        value: value,
        onChanged: (busy || busyFlag != null)
            ? null
            : (next) => onToggleFlag(flagKey, next, title),
      );
    }
    return ListItem(
      leading: GlyphIcon(iconGlyph, color: iconColor),
      title: Text(title),
      subtitle: Text(stateSubtitle),
      trailing: Text(
        stateWord,
        style: AppTextStyle.subheadline
            .of(context, emphasized: true)
            .copyWith(color: value ? colors.onSurfaceVariant : colors.success),
      ),
      onTap: onOpenDevSettings,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final supportsWirelessAdb = status.sdkInt == 0 || status.sdkInt >= 30;
    return generateSection(
      title: l.bankPrivacyFlagsSection,
      items: [
        _buildFlagRow(
          context,
          flagKey: 'usb_debugging',
          title: l.bankPrivacyFlagUsbTitle,
          value: status.usbDebuggingEnabled,
          activeSubtitle: l.bankPrivacyFlagUsbDescOn,
          activeIcon: AppGlyphs.wifi,
          activeColor: colors.primary,
        ),
        if (supportsWirelessAdb)
          _buildFlagRow(
            context,
            flagKey: 'wireless_debugging',
            title: l.bankPrivacyFlagWifiTitle,
            value: status.wirelessDebuggingEnabled,
            activeSubtitle: l.bankPrivacyFlagWifiDescOn,
            activeIcon: AppGlyphs.radar,
            activeColor: colors.primary,
          ),
        _buildFlagRow(
          context,
          flagKey: 'developer_options',
          title: l.bankPrivacyFlagDevTitle,
          value: status.developerOptionsEnabled,
          activeSubtitle: l.bankPrivacyFlagDevDescOn,
          activeIcon: AppGlyphs.settings,
          activeColor: colors.onSurfaceVariant,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.bankPrivacyOpenDevSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenDevSettings,
        ),
      ],
    );
  }
}

class BankPrivacyAuditSection extends StatelessWidget {
  const BankPrivacyAuditSection({
    super.key,
    required this.status,
    required this.hasPackages,
    required this.installedKnownBankCount,
    required this.bypassedCount,
    required this.busy,
    required this.bypassingBanks,
    required this.onHideDebug,
    required this.onBypassBanks,
    required this.onOpenAccessibility,
  });

  final BankPrivacyStatus status;
  final bool hasPackages;
  final int installedKnownBankCount;
  final int bypassedCount;
  final bool busy;
  final bool bypassingBanks;
  final VoidCallback onHideDebug;
  final VoidCallback onBypassBanks;
  final VoidCallback onOpenAccessibility;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final a11yServices = status.enabledAccessibilityServices;
    final debugAuditOk = status.debugExposedCount == 0;
    final bypassAuditOk =
        installedKnownBankCount == 0 ||
        bypassedCount >= installedKnownBankCount;
    final a11yAuditOk = a11yServices.isEmpty;

    return generateSection(
      title: l.bankPrivacyAuditSection,
      items: [
        ListItem(
          leading: GlyphIcon(
            debugAuditOk ? AppGlyphs.checkCircle : AppGlyphs.lock,
            color: debugAuditOk ? colors.success : colors.primary,
          ),
          title: Text(l.bankPrivacyAuditFlagsTitle),
          subtitle: Text(
            debugAuditOk
                ? l.bankPrivacyAuditFlagsOk
                : l.bankPrivacyAuditFlagsWarn(status.debugExposedCount),
          ),
          trailing: debugAuditOk
              ? null
              : const GlyphIcon(AppGlyphs.chevronForward),
          onTap: (debugAuditOk || busy) ? null : onHideDebug,
        ),
        ListItem(
          leading: GlyphIcon(
            bypassAuditOk ? AppGlyphs.checkCircle : AppGlyphs.appsList,
            color: !hasPackages
                ? colors.onSurfaceVariant
                : (bypassAuditOk ? colors.success : colors.primary),
          ),
          title: Text(l.bankPrivacyAuditBypassTitle),
          subtitle: Text(
            !hasPackages
                ? l.bankPrivacyBypassBankDesc
                : (installedKnownBankCount == 0
                      ? l.bankPrivacyAuditBypassNone
                      : (bypassAuditOk
                            ? l.bankPrivacyAuditBypassOk(bypassedCount)
                            : l.bankPrivacyAuditBypassWarn(
                                bypassedCount,
                                installedKnownBankCount,
                              ))),
          ),
          trailing: (!hasPackages || bypassAuditOk || bypassingBanks)
              ? null
              : const GlyphIcon(AppGlyphs.chevronForward),
          onTap: (!hasPackages || bypassAuditOk || bypassingBanks)
              ? null
              : onBypassBanks,
        ),
        ListItem(
          leading: GlyphIcon(
            a11yAuditOk ? AppGlyphs.checkCircle : AppGlyphs.settings,
            color: a11yAuditOk ? colors.success : colors.primary,
          ),
          title: Text(l.bankPrivacyAuditA11yTitle),
          subtitle: Text(
            a11yAuditOk
                ? l.bankPrivacyAuditA11yOk
                : l.bankPrivacyAuditA11yWarn(
                    a11yServices.length,
                    a11yServices.take(3).map((e) => e.label).join(', '),
                  ),
          ),
          trailing: a11yAuditOk
              ? null
              : const GlyphIcon(AppGlyphs.openExternal),
          onTap: a11yAuditOk ? null : onOpenAccessibility,
        ),
      ],
    );
  }
}

class BankPrivacyQuickLaunchSection extends StatelessWidget {
  const BankPrivacyQuickLaunchSection({
    super.key,
    required this.status,
    required this.installedBankApps,
    required this.showAllBankApps,
    required this.busy,
    required this.launchingPackage,
    required this.onLaunchApp,
    required this.onPinShortcut,
    required this.onToggleShowAll,
    required this.onManageCustomApps,
  });

  final BankPrivacyStatus status;
  final List<Package> installedBankApps;
  final bool showAllBankApps;
  final bool busy;
  final String? launchingPackage;
  final ValueChanged<Package> onLaunchApp;
  final ValueChanged<Package> onPinShortcut;
  final VoidCallback onToggleShowAll;
  final VoidCallback onManageCustomApps;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final visible = showAllBankApps
        ? installedBankApps
        : installedBankApps.take(6).toList();
    final disabled = busy || launchingPackage != null;

    return generateSection(
      title: l.bankPrivacyQuickLaunchSection,
      items: [
        if (installedBankApps.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.info),
            title: Text(l.bankPrivacyQuickLaunchEmpty),
          )
        else ...[
          for (final pkg in visible)
            ListItem(
              leading: launchingPackage == pkg.packageName
                  ? const ActivityIndicator(size: 18)
                  : GlyphIcon(
                      AppGlyphs.verified,
                      color: status.isBankReady
                          ? colors.success
                          : colors.primary,
                    ),
              title: Text(
                pkg.label.isNotEmpty ? pkg.label : pkg.packageName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                l.bankPrivacyQuickLaunchHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: status.canPinShortcuts
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l.bankPrivacyPinShortcutTooltip,
                          onPressed: disabled ? null : () => onPinShortcut(pkg),
                          icon: const GlyphIcon(AppGlyphs.pin, size: 18),
                        ),
                        const GlyphIcon(AppGlyphs.openExternal),
                      ],
                    )
                  : const GlyphIcon(AppGlyphs.openExternal),
              onTap: disabled ? null : () => onLaunchApp(pkg),
            ),
          if (installedBankApps.length > 6)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.appsList),
              title: Text(
                showAllBankApps
                    ? l.bankPrivacyQuickLaunchLess
                    : l.bankPrivacyQuickLaunchMore(
                        installedBankApps.length - 6,
                      ),
              ),
              onTap: onToggleShowAll,
            ),
        ],
        ListItem(
          leading: const GlyphIcon(AppGlyphs.add),
          title: Text(l.bankPrivacyManageCustomAppsTitle),
          subtitle: Text(l.bankPrivacyManageCustomAppsDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: onManageCustomApps,
        ),
      ],
    );
  }
}

class BankPrivacyControlSection extends StatelessWidget {
  const BankPrivacyControlSection({
    super.key,
    required this.status,
    required this.loading,
    required this.busy,
    required this.onCycleAutoRestore,
    required this.onSelectMode,
  });

  final BankPrivacyStatus status;
  final bool loading;
  final bool busy;
  final VoidCallback onCycleAutoRestore;
  final ValueChanged<String> onSelectMode;

  Widget _buildModeItem(
    BuildContext context, {
    required bool selected,
    required Glyph inactiveGlyph,
    required String title,
    required String subtitle,
    required String mode,
  }) {
    final colors = context.colorScheme;
    return ListItem(
      leading: GlyphIcon(
        selected ? AppGlyphs.checkCircle : inactiveGlyph,
        color: selected ? colors.primary : null,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: selected
          ? GlyphIcon(AppGlyphs.checkCircle, color: colors.primary)
          : null,
      onTap: (busy || loading) ? null : () => onSelectMode(mode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final remainingAutoMin = status.autoRestoreDeadlineMs > nowMs
        ? ((status.autoRestoreDeadlineMs - nowMs + 59999) ~/ 60000).clamp(1, 60)
        : 0;
    final autoRestoreSubtitle = remainingAutoMin > 0
        ? l.bankPrivacyAutoRestoreActiveDesc(remainingAutoMin)
        : l.bankPrivacyAutoRestoreDesc;
    final autoRestoreValue = status.autoRestoreMinutes > 0
        ? l.bankPrivacyAutoRestoreMinutes(status.autoRestoreMinutes)
        : l.bankPrivacyAutoRestoreOff;
    final showOfflineFullWarn =
        !status.isKeepHotspotMode &&
        (status.hotspotActive || status.adbPaired) &&
        !status.hasWifi &&
        !status.isBankReady;

    return generateSection(
      title: l.bankPrivacyControlSection,
      items: [
        ListItem(
          leading: GlyphIcon(
            AppGlyphs.clock,
            color: status.autoRestoreMinutes > 0 ? colors.primary : null,
          ),
          title: Text(l.bankPrivacyAutoRestoreTitle),
          subtitle: Text(autoRestoreSubtitle),
          trailing: Text(
            autoRestoreValue,
            style: AppTextStyle.subheadline
                .of(context, emphasized: status.autoRestoreMinutes > 0)
                .copyWith(
                  color: status.autoRestoreMinutes > 0
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
          ),
          onTap: (busy || loading) ? null : onCycleAutoRestore,
        ),
        _buildModeItem(
          context,
          selected: status.isDebugOnlyMode,
          inactiveGlyph: AppGlyphs.verified,
          title: l.bankPrivacyModeDebugOnlyTitle,
          subtitle: l.bankPrivacyModeDebugOnlyDesc,
          mode: 'debug_only',
        ),
        _buildModeItem(
          context,
          selected: status.isFullMode,
          inactiveGlyph: AppGlyphs.lock,
          title: l.bankPrivacyModeFullTitle,
          subtitle: l.bankPrivacyModeFullDesc,
          mode: 'full',
        ),
        _buildModeItem(
          context,
          selected: status.isKeepHotspotMode,
          inactiveGlyph: AppGlyphs.wifi,
          title: l.bankPrivacyModeKeepHotspotTitle,
          subtitle: l.bankPrivacyModeKeepHotspotDesc,
          mode: 'keep_hotspot',
        ),
        if (status.hotspotActive &&
            !status.isKeepHotspotMode &&
            !status.isBankReady)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.bankPrivacyHotspotWarnTitle),
            subtitle: Text(l.bankPrivacyHotspotWarnDesc),
          ),
        if (showOfflineFullWarn)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.bankPrivacyOfflineFullWarnTitle),
            subtitle: Text(l.bankPrivacyOfflineFullWarnDesc),
          ),
      ],
    );
  }
}

class BankPrivacyToolsSection extends StatelessWidget {
  const BankPrivacyToolsSection({
    super.key,
    required this.isBypassed,
    required this.bypassedCount,
    required this.bypassingBanks,
    required this.onToggleBypass,
  });

  final bool isBypassed;
  final int bypassedCount;
  final bool bypassingBanks;
  final ValueChanged<bool> onToggleBypass;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.bankPrivacyBankToolsSection,
      last: true,
      items: [
        ListItem.toggle(
          leading: bypassingBanks
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.verified,
                  color: isBypassed ? colors.success : null,
                ),
          title: Text(l.bankPrivacyBypassBankTitle),
          subtitle: Text(
            isBypassed
                ? '${l.bankPrivacyBypassBankActiveDesc(bypassedCount)}\n'
                      '${l.bankPrivacyBypassBankZeroDongNote}'
                : '${l.bankPrivacyBypassBankDesc}\n'
                      '${l.bankPrivacyBypassBankZeroDongNote}',
          ),
          value: isBypassed,
          onChanged: bypassingBanks ? null : onToggleBypass,
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.appsList),
          title: Text(l.bankPrivacyManageAccessTitle),
          widget: const AccessView(),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.customize),
          title: Text(l.bankPrivacyTileTipTitle),
          subtitle: Text(l.bankPrivacyTileTipDesc),
        ),
      ],
    );
  }
}
