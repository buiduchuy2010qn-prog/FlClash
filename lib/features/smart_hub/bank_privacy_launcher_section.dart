import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BankPrivacyLauncherSection extends ConsumerStatefulWidget {
  const BankPrivacyLauncherSection({
    super.key,
    required this.status,
    required this.busy,
    required this.onStatusUpdated,
  });

  final DeveloperPrivacyStatus status;
  final bool busy;
  final ValueChanged<DeveloperPrivacyStatus> onStatusUpdated;

  @override
  ConsumerState<BankPrivacyLauncherSection> createState() =>
      _BankPrivacyLauncherSectionState();
}

class _BankPrivacyLauncherSectionState
    extends ConsumerState<BankPrivacyLauncherSection> {
  var _bypassingBanks = false;
  var _guardBusy = false;
  var _showAllBankApps = false;
  String? _launchingPackage;

  Future<void> _toggleBankingBypass(bool enable) async {
    if (_bypassingBanks) return;
    final l = context.appLocalizations;
    setState(() => _bypassingBanks = true);
    try {
      var packages = ref.read(packagesProvider);
      if (packages.isEmpty) {
        await ref.read(systemActionProvider.notifier).getPackages();
        if (!mounted) return;
        packages = ref.read(packagesProvider);
      }
      final pkgNames = [for (final pkg in packages) pkg.packageName];
      final currentAccess = ref.read(vpnSettingProvider).accessControlProps;
      if (enable) {
        final res = applyEssentialAppsBypass(currentAccess, pkgNames);
        if (res.matchedCount > 0) {
          ref
              .read(vpnSettingProvider.notifier)
              .update((s) => s.copyWith(accessControlProps: res.props));
        }
        dialogs.showBanner(
          l.bypassEssentialAppsTip(res.matchedCount),
          level: res.matchedCount > 0 ? BannerLevel.success : BannerLevel.info,
        );
      } else {
        final res = removeEssentialAppsBypass(currentAccess, pkgNames);
        if (res.removedCount > 0) {
          ref
              .read(vpnSettingProvider.notifier)
              .update((s) => s.copyWith(accessControlProps: res.props));
        }
        dialogs.showBanner(l.bankPrivacyBypassBankRemovedTip(res.removedCount));
      }
    } finally {
      if (mounted) setState(() => _bypassingBanks = false);
    }
  }

  Future<void> _togglePersistentGuard(bool enable) async {
    if (widget.busy || _guardBusy) return;
    final actions = ref.read(systemActionProvider.notifier);
    setState(() => _guardBusy = true);
    try {
      final res = await actions.setBankPersistentGuard(enabled: enable);
      if (!mounted) return;
      if (res.status case final next?) {
        widget.onStatusUpdated(next);
      }
      final banner = res.ok
          ? res.message
          : (res.error.isNotEmpty ? res.error : res.message);
      if (banner.isNotEmpty) {
        dialogs.showBanner(
          banner,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) setState(() => _guardBusy = false);
    }
  }

  Future<void> _grantUsageAccess() async {
    if (widget.busy || _guardBusy) return;
    final actions = ref.read(systemActionProvider.notifier);
    setState(() => _guardBusy = true);
    try {
      final res = await actions.grantBankUsageAccess();
      if (!mounted) return;
      if (res.status case final next?) {
        widget.onStatusUpdated(next);
      }
      final banner = res.ok ? res.message : res.error;
      if (banner.isNotEmpty) {
        dialogs.showBanner(
          banner,
          level: res.ok ? BannerLevel.success : BannerLevel.info,
        );
      }
    } finally {
      if (mounted) setState(() => _guardBusy = false);
    }
  }

  Future<void> _launchBankApp(Package pkg) async {
    if (widget.busy || _launchingPackage != null) return;
    final actions = ref.read(systemActionProvider.notifier);
    final l = context.appLocalizations;
    setState(() => _launchingPackage = pkg.packageName);
    try {
      final res = await actions.launchBankAppWithStealth(
        packageName: pkg.packageName,
        label: pkg.label,
      );
      if (!mounted) return;
      if (res.status case final next?) {
        widget.onStatusUpdated(next);
      }
      if (res.ok) {
        dialogs.showBanner(
          l.bankPrivacyLaunchedTip(
            pkg.label.isNotEmpty ? pkg.label : pkg.packageName,
          ),
          level: BannerLevel.success,
        );
      } else if (res.error.isNotEmpty) {
        dialogs.showBanner(res.error, level: BannerLevel.warning);
      }
    } finally {
      if (mounted) setState(() => _launchingPackage = null);
    }
  }

  Future<void> _pinBankShortcut(Package pkg) async {
    if (widget.busy) return;
    final res = await ref
        .read(systemActionProvider.notifier)
        .pinSafeBankShortcut(packageName: pkg.packageName, label: pkg.label);
    if (!mounted) return;
    if (res.status case final next?) {
      widget.onStatusUpdated(next);
    }
    final banner = res.ok ? res.message : res.error;
    if (banner.isNotEmpty) {
      dialogs.showBanner(
        banner,
        level: res.ok ? BannerLevel.success : BannerLevel.warning,
      );
    }
  }

  Future<void> _openCustomSafeAppsPicker() async {
    if (ref.read(packagesProvider).isEmpty) {
      await ref.read(systemActionProvider.notifier).getPackages();
      if (!mounted) return;
    }
    await showNestedSheet<void>(
      context,
      builder: (_) => CustomSafeAppsPickerSheet(
        packages: ref.read(packagesProvider),
        initialSelected: widget.status.customSafeApps.toSet(),
        onStatusUpdated: widget.onStatusUpdated,
      ),
    );
  }

  Widget _buildGuardSection(
    BuildContext context,
    AppLocalizations l,
    DeveloperPrivacyStatus status,
  ) {
    final colors = context.colorScheme;
    final actions = ref.read(systemActionProvider.notifier);
    return generateSection(
      title: l.bankPrivacyGuardSection,
      items: [
        ListItem.toggle(
          leading: _guardBusy
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.verified,
                  color: status.persistentGuardEnabled ? colors.success : null,
                ),
          title: Text(l.bankPrivacyGuardTitle),
          subtitle: Text(
            status.hasWriteSecureSettings
                ? l.bankPrivacyGuardDesc
                : l.bankPrivacyGuardNeedSecureDesc,
          ),
          value: status.persistentGuardEnabled,
          onChanged: (widget.busy || _guardBusy)
              ? null
              : (next) => unawaited(_togglePersistentGuard(next)),
        ),
        ListItem(
          leading: GlyphIcon(
            status.hasUsageStatsPermission
                ? AppGlyphs.checkCircle
                : AppGlyphs.warning,
            color: status.hasUsageStatsPermission
                ? colors.success
                : colors.warning,
          ),
          title: Text(l.bankPrivacyGuardUsageTitle),
          subtitle: Text(
            status.hasUsageStatsPermission
                ? l.bankPrivacyGuardUsageReady
                : l.bankPrivacyGuardUsageNeed,
          ),
          trailing: status.hasUsageStatsPermission
              ? null
              : const GlyphIcon(AppGlyphs.openExternal),
          onTap: status.hasUsageStatsPermission || _guardBusy
              ? null
              : () => unawaited(_grantUsageAccess()),
        ),
        if (status.persistentGuardEnabled && !status.hasNotificationPermission)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
            title: Text(l.bankPrivacyGuardNotifPermTitle),
            subtitle: Text(l.bankPrivacyGuardNotifPermDesc),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: () => unawaited(actions.openAppSettings()),
          ),
      ],
    );
  }

  Widget _buildQuickLaunchSection(
    BuildContext context,
    AppLocalizations l,
    DeveloperPrivacyStatus status,
    List<Package> installedBankApps,
  ) {
    final colors = context.colorScheme;
    final visibleBankApps = _showAllBankApps
        ? installedBankApps
        : installedBankApps.take(6).toList();
    return generateSection(
      title: l.bankPrivacyQuickLaunchSection,
      footer: installedBankApps.isEmpty ? null : l.bankPrivacyQuickLaunchHint,
      items: [
        if (installedBankApps.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.appsList),
            title: Text(l.bankPrivacyQuickLaunchEmpty),
          )
        else ...[
          for (final pkg in visibleBankApps)
            ListItem(
              leading: _launchingPackage == pkg.packageName
                  ? const ActivityIndicator(size: 18)
                  : GlyphIcon(
                      AppGlyphs.lockOpen,
                      color: status.isHiddenForCurrentMode
                          ? colors.success
                          : colors.primary,
                    ),
              title: Text(
                pkg.label.isNotEmpty ? pkg.label : pkg.packageName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                pkg.packageName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: status.canPinShortcuts
                  ? IconButton(
                      tooltip: l.bankPrivacyPinShortcutTooltip,
                      icon: const GlyphIcon(AppGlyphs.customize),
                      onPressed: widget.busy
                          ? null
                          : () => unawaited(_pinBankShortcut(pkg)),
                    )
                  : const GlyphIcon(AppGlyphs.openExternal),
              onTap: widget.busy ? null : () => unawaited(_launchBankApp(pkg)),
            ),
          if (installedBankApps.length > 6)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.appsList),
              title: Text(
                _showAllBankApps
                    ? l.bankPrivacyQuickLaunchLess
                    : l.bankPrivacyQuickLaunchMore(
                        installedBankApps.length - 6,
                      ),
              ),
              onTap: () => setState(() => _showAllBankApps = !_showAllBankApps),
            ),
        ],
        ListItem(
          leading: const GlyphIcon(AppGlyphs.customize),
          title: Text(l.bankPrivacyManageCustomAppsTitle),
          subtitle: Text(l.bankPrivacyManageCustomAppsDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(_openCustomSafeAppsPicker()),
        ),
      ],
    );
  }

  Widget _buildAuditAndToolsSection(
    BuildContext context,
    AppLocalizations l,
    DeveloperPrivacyStatus status,
    int bypassedCount,
    int installedKnownBankCount,
  ) {
    final colors = context.colorScheme;
    final a11yServices = status.enabledAccessibilityServices;
    final bypassAuditOk =
        installedKnownBankCount == 0 ||
        bypassedCount >= installedKnownBankCount;
    final a11yAuditOk = a11yServices.isEmpty;
    final isBypassed = bypassedCount > 0;
    return generateSection(
      last: true,
      title: l.bankPrivacyBankToolsSection,
      items: [
        ListItem(
          leading: GlyphIcon(
            bypassAuditOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
            color: bypassAuditOk ? colors.success : colors.warning,
          ),
          title: Text(l.bankPrivacyAuditBypassTitle),
          subtitle: Text(
            installedKnownBankCount == 0
                ? l.bankPrivacyAuditBypassNone
                : bypassAuditOk
                ? l.bankPrivacyAuditBypassOk(bypassedCount)
                : l.bankPrivacyAuditBypassWarn(
                    bypassedCount,
                    installedKnownBankCount,
                  ),
          ),
        ),
        ListItem(
          leading: GlyphIcon(
            a11yAuditOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
            color: a11yAuditOk ? colors.success : colors.warning,
          ),
          title: Text(l.bankPrivacyAuditA11yTitle),
          subtitle: Text(
            a11yAuditOk
                ? l.bankPrivacyAuditA11yOk
                : l.bankPrivacyAuditA11yWarn(
                    a11yServices.length,
                    a11yServices.take(2).map((e) => e.label).join(', '),
                  ),
          ),
          trailing: a11yAuditOk
              ? null
              : const GlyphIcon(AppGlyphs.openExternal),
          onTap: a11yAuditOk
              ? null
              : () => unawaited(
                  ref
                      .read(systemActionProvider.notifier)
                      .openAccessibilitySettings(),
                ),
        ),
        ListItem.toggle(
          leading: _bypassingBanks
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.verified,
                  color: isBypassed ? colors.success : null,
                ),
          title: Text(l.bankPrivacyBypassBankTitle),
          subtitle: Text(
            isBypassed
                ? '${l.bankPrivacyBypassBankActiveDesc(bypassedCount)}\n${l.bankPrivacyBypassBankZeroDongNote}'
                : '${l.bankPrivacyBypassBankDesc}\n${l.bankPrivacyBypassBankZeroDongNote}',
          ),
          value: isBypassed,
          onChanged: _bypassingBanks
              ? null
              : (value) => unawaited(_toggleBankingBypass(value)),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.appsList),
          title: Text(l.bankPrivacyManageAccessTitle),
          widget: const AccessView(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final status = widget.status;
    final accessProps = ref.watch(
      vpnSettingProvider.select((s) => s.accessControlProps),
    );
    final packages = ref.watch(packagesProvider);
    final installedKnownBankCount = {
      for (final pkg in packages)
        if (isEssentialBypassPackage(pkg.packageName)) pkg.packageName,
    }.length;
    final bypassedCount = countBypassedEssentialApps(
      accessProps,
      packages.map((item) => item.packageName),
    );
    final customSafeSet = status.customSafeApps.toSet();
    final seenBankPackages = <String>{};
    final installedBankApps = [
      for (final pkg in packages)
        if ((isEssentialBypassPackage(pkg.packageName) ||
                customSafeSet.contains(pkg.packageName)) &&
            seenBankPackages.add(pkg.packageName))
          pkg,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildGuardSection(context, l, status),
        _buildQuickLaunchSection(context, l, status, installedBankApps),
        _buildAuditAndToolsSection(
          context,
          l,
          status,
          bypassedCount,
          installedKnownBankCount,
        ),
      ],
    );
  }
}

class CustomSafeAppsPickerSheet extends ConsumerStatefulWidget {
  const CustomSafeAppsPickerSheet({
    super.key,
    required this.packages,
    required this.initialSelected,
    required this.onStatusUpdated,
  });

  final List<Package> packages;
  final Set<String> initialSelected;
  final ValueChanged<DeveloperPrivacyStatus> onStatusUpdated;

  @override
  ConsumerState<CustomSafeAppsPickerSheet> createState() =>
      _CustomSafeAppsPickerSheetState();
}

class _CustomSafeAppsPickerSheetState
    extends ConsumerState<CustomSafeAppsPickerSheet> {
  late final ScrollController _scrollController;
  final _searchController = TextEditingController();
  late Set<String> _selected = Set<String>.from(widget.initialSelected);
  String? _updatingPkg;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _togglePackage(Package pkg, bool added) async {
    if (_updatingPkg != null) return;
    setState(() => _updatingPkg = pkg.packageName);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .setBankCustomSafeApp(packageName: pkg.packageName, added: added);
      if (!mounted) return;
      final nextStatus = res.status;
      if (nextStatus != null) {
        _selected = nextStatus.customSafeApps.toSet();
        widget.onStatusUpdated(nextStatus);
      } else if (res.ok) {
        if (added) {
          _selected.add(pkg.packageName);
        } else {
          _selected.remove(pkg.packageName);
        }
      }
      setState(() {});
    } finally {
      if (mounted) setState(() => _updatingPkg = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final query = _searchController.text.trim().toLowerCase();
    final filtered =
        [
          for (final pkg in widget.packages)
            if (!pkg.system &&
                !isEssentialBypassPackage(pkg.packageName) &&
                (query.isEmpty ||
                    pkg.label.toLowerCase().contains(query) ||
                    pkg.packageName.toLowerCase().contains(query)))
              pkg,
        ]..sort((a, b) {
          final aSel = _selected.contains(a.packageName);
          final bSel = _selected.contains(b.packageName);
          if (aSel != bSel) return aSel ? -1 : 1;
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });

    return Scaffold(
      title: l.bankPrivacyManageCustomAppsTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: generateSection(
                      atTop: true,
                      items: [
                        FormRow(
                          title: l.search,
                          trailing: FormRowTextField(
                            controller: _searchController,
                            hintText: l.bankPrivacyManageCustomAppsSearchHint,
                            autocorrect: false,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: infoSectionSpacing),
                  ),
                  if (filtered.isEmpty)
                    SliverToBoxAdapter(
                      child: generateSection(
                        last: true,
                        items: [
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.info,
                              color: colors.onSurfaceVariant,
                            ),
                            title: Text(l.bankPrivacyManageCustomAppsEmpty),
                          ),
                        ],
                      ),
                    )
                  else
                    generateSliverSection<Package>(
                      items: filtered,
                      itemBuilder: (pkg) => ListItem.toggle(
                        leading: _updatingPkg == pkg.packageName
                            ? const ActivityIndicator(size: 18)
                            : GlyphIcon(
                                AppGlyphs.appsList,
                                color: _selected.contains(pkg.packageName)
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                        title: Text(
                          pkg.label.isNotEmpty ? pkg.label : pkg.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          pkg.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: _selected.contains(pkg.packageName),
                        onChanged: _updatingPkg != null
                            ? null
                            : (next) => unawaited(_togglePackage(pkg, next)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
