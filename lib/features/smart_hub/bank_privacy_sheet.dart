import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showBankPrivacySheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const BankPrivacySheet(),
  );
}

class BankPrivacySheet extends ConsumerStatefulWidget {
  const BankPrivacySheet({super.key});

  @override
  ConsumerState<BankPrivacySheet> createState() => _BankPrivacySheetState();
}

class _BankPrivacySheetState extends ConsumerState<BankPrivacySheet>
    with WidgetsBindingObserver {
  DeveloperPrivacyStatus _status = const DeveloperPrivacyStatus.unsupported();
  bool _loading = system.isAndroid;
  bool _busy = false;
  String? _busyFlag;
  bool _bypassingBanks = false;
  String? _launchingPackage;
  bool _showAllBankApps = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (system.isAndroid) {
      unawaited(_refresh());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(packagesProvider).isEmpty) {
          unawaited(ref.read(systemActionProvider.notifier).getPackages());
        }
      });
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && system.isAndroid && !_busy) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    if (!system.isAndroid || app == null) return;
    final next = await app!.getDeveloperPrivacyStatus();
    if (!mounted) return;
    setState(() {
      _status = next;
      _loading = false;
    });
  }

  Future<void> _toggleStealth(bool hide) async {
    if (!system.isAndroid || app == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final mode = _status.stealthMode;
      var res = await app!.setBankStealthMode(hide, mode: mode);
      if (!mounted) return;
      if (!res.ok &&
          res.status != null &&
          !res.status!.hasWriteSecureSettings &&
          res.status!.canAutoGrant) {
        final grantRes = await app!.grantDeveloperPrivacyPermission();
        if (!mounted) return;
        if (grantRes.ok) {
          res = await app!.setBankStealthMode(hide, mode: mode);
          if (!mounted) return;
        } else {
          res = grantRes;
        }
      }
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final bannerText = res.ok
          ? res.message
          : (res.error.isNotEmpty ? res.error : res.message);
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _selectStealthMode(String mode) async {
    if (!system.isAndroid || app == null || _busy) return;
    final currentlyHidden =
        _status.isBankSafe ||
        _status.debugOnlyHidden ||
        _status.hotspotSafeHidden;
    if (_status.stealthMode == mode &&
        (!currentlyHidden || _status.isHiddenForCurrentMode)) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      DeveloperPrivacyActionResult res;
      if (!currentlyHidden) {
        res = await app!.setBankStealthModePreference(mode);
      } else if (mode == 'keep_hotspot' && !_status.usbDebuggingEnabled) {
        final restoreRes = await app!.setBankStealthMode(false);
        if (!mounted) return;
        if (restoreRes.ok) {
          res = await app!.setBankStealthMode(true, mode: 'keep_hotspot');
        } else {
          res = restoreRes;
        }
      } else {
        res = await app!.setBankStealthMode(true, mode: mode);
      }
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final bannerText = res.ok
          ? res.message
          : (res.error.isNotEmpty ? res.error : res.message);
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _grantPermission() async {
    if (!system.isAndroid || app == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await app!.grantDeveloperPrivacyPermission();
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final bannerText = res.ok ? res.message : res.error;
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _toggleSingleFlag(
    String flag,
    bool enabled,
    String flagLabel,
  ) async {
    if (!system.isAndroid || app == null || _busy || _busyFlag != null) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busyFlag = flag);
    try {
      final res = await app!.setDeveloperPrivacyFlag(
        flag: flag,
        enabled: enabled,
      );
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final l = context.appLocalizations;
      if (res.ok) {
        dialogs.showBanner(
          enabled
              ? l.bankPrivacyFlagToggledOnTip(flagLabel)
              : l.bankPrivacyFlagToggledOffTip(flagLabel),
          level: BannerLevel.success,
        );
      } else if (res.error.isNotEmpty) {
        dialogs.showBanner(res.error, level: BannerLevel.warning);
      }
    } finally {
      if (mounted) {
        setState(() => _busyFlag = null);
      }
    }
  }

  Future<void> _toggleBankingBypass(bool enable) async {
    if (_bypassingBanks) return;
    final l = context.appLocalizations;
    setState(() => _bypassingBanks = true);
    try {
      var packages = ref.read(packagesProvider);
      if (packages.isEmpty) {
        packages = await ref.read(systemActionProvider.notifier).getPackages();
      }
      if (!mounted) return;
      final pkgNames = packages.map((item) => item.packageName);
      final currentAccess = ref.read(
        vpnSettingProvider.select((s) => s.accessControlProps),
      );
      if (enable) {
        final res = applyEssentialAppsBypass(currentAccess, pkgNames);
        if (res.matchedCount > 0) {
          ref
              .read(vpnSettingProvider.notifier)
              .update((state) => state.copyWith(accessControlProps: res.props));
          if (ref.read(isStartProvider)) {
            await ref.read(setupActionProvider.notifier).restartVpn();
            if (!mounted) return;
          }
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
              .update((state) => state.copyWith(accessControlProps: res.props));
          if (ref.read(isStartProvider)) {
            await ref.read(setupActionProvider.notifier).restartVpn();
            if (!mounted) return;
          }
        }
        dialogs.showBanner(
          l.bankPrivacyBypassBankRemovedTip(res.removedCount),
          level: res.removedCount > 0 ? BannerLevel.success : BannerLevel.info,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _bypassingBanks = false);
      }
    }
  }

  Future<void> _cycleAutoRestore() async {
    if (!system.isAndroid || app == null || _busy) return;
    const options = [0, 5, 10, 15];
    final currentIdx = options.indexOf(_status.autoRestoreMinutes);
    final next = options[(currentIdx + 1) % options.length];
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await app!.setBankAutoRestoreMinutes(next);
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final l = context.appLocalizations;
      final label = next > 0
          ? l.bankPrivacyAutoRestoreMinutes(next)
          : l.bankPrivacyAutoRestoreOff;
      if (res.ok) {
        dialogs.showBanner(
          l.bankPrivacyAutoRestoreSetTip(label),
          level: BannerLevel.success,
        );
      } else if (res.error.isNotEmpty) {
        dialogs.showBanner(res.error, level: BannerLevel.warning);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _togglePersistentGuard(bool enabled) async {
    if (!system.isAndroid || app == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await app!.setBankPersistentGuard(enabled);
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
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
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _grantUsageAccess() async {
    if (!system.isAndroid || app == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await app!.grantBankUsageAccess();
      if (!mounted) return;
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final banner = res.ok ? res.message : res.error;
      if (banner.isNotEmpty) {
        dialogs.showBanner(
          banner,
          level: res.ok ? BannerLevel.success : BannerLevel.info,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _launchBankApp(Package pkg) async {
    if (!system.isAndroid ||
        app == null ||
        _busy ||
        _launchingPackage != null) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() => _launchingPackage = pkg.packageName);
    try {
      var res = await app!.launchBankAppWithStealth(
        packageName: pkg.packageName,
        label: pkg.label,
      );
      if (!mounted) return;
      if (!res.ok &&
          res.status != null &&
          !res.status!.hasWriteSecureSettings &&
          res.status!.canAutoGrant) {
        final grantRes = await app!.grantDeveloperPrivacyPermission();
        if (!mounted) return;
        if (grantRes.ok) {
          res = await app!.launchBankAppWithStealth(
            packageName: pkg.packageName,
            label: pkg.label,
          );
          if (!mounted) return;
        } else {
          res = grantRes;
        }
      }
      if (res.status != null) {
        setState(() => _status = res.status!);
      } else {
        await _refresh();
      }
      if (!mounted) return;
      final l = context.appLocalizations;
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
      if (mounted) {
        setState(() => _launchingPackage = null);
      }
    }
  }

  Future<void> _pinBankShortcut(Package pkg) async {
    if (!system.isAndroid || app == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    final res = await app!.pinSafeBankShortcut(
      packageName: pkg.packageName,
      label: pkg.label,
    );
    if (!mounted) return;
    if (res.status != null) {
      setState(() => _status = res.status!);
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
    if (!system.isAndroid || app == null) return;
    if (ref.read(packagesProvider).isEmpty) {
      await ref.read(systemActionProvider.notifier).getPackages();
      if (!mounted) return;
    }
    await showNestedSheet<void>(
      context,
      builder: (_) => _CustomSafeAppsPickerSheet(
        packages: ref.read(packagesProvider),
        initialSelected: _status.customSafeApps.toSet(),
        onStatusUpdated: (next) {
          if (mounted) {
            setState(() => _status = next);
          }
        },
      ),
    );
  }

  Widget _buildFlagRow(
    BuildContext context,
    AppLocalizations l, {
    required String flagKey,
    required String title,
    required bool value,
    required String activeSubtitle,
    required Glyph activeIcon,
    required Color activeColor,
  }) {
    final colors = context.colorScheme;
    final iconColor = value ? activeColor : colors.success;
    final iconGlyph = value ? activeIcon : AppGlyphs.checkCircle;
    final stateSubtitle = value ? activeSubtitle : l.bankPrivacyFlagHiddenDesc;
    final stateWord = value ? l.bankPrivacyChipOn : l.bankPrivacyChipHidden;
    if (_status.hasWriteSecureSettings) {
      return ListItem.toggle(
        leading: _busyFlag == flagKey
            ? const ActivityIndicator(size: 18)
            : GlyphIcon(iconGlyph, color: iconColor),
        title: Text(title),
        subtitle: Text(stateSubtitle),
        value: value,
        onChanged: (_busy || _busyFlag != null)
            ? null
            : (next) => unawaited(_toggleSingleFlag(flagKey, next, title)),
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
      onTap: () => unawaited(app?.openDeveloperOptions()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final supportsWirelessAdb = _status.sdkInt == 0 || _status.sdkInt >= 30;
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
    final isBypassed = bypassedCount > 0;
    final customSafeSet = _status.customSafeApps.toSet();
    final seenBankPackages = <String>{};
    final installedBankApps = [
      for (final pkg in packages)
        if ((isEssentialBypassPackage(pkg.packageName) ||
                customSafeSet.contains(pkg.packageName)) &&
            seenBankPackages.add(pkg.packageName))
          pkg,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final a11yServices = _status.enabledAccessibilityServices;
    final debugAuditOk = _status.debugExposedCount == 0;
    final bypassAuditOk =
        installedKnownBankCount == 0 ||
        bypassedCount >= installedKnownBankCount;
    final a11yAuditOk = a11yServices.isEmpty;
    final visibleBankApps = _showAllBankApps
        ? installedBankApps
        : installedBankApps.take(6).toList();
    final remainingAutoMin =
        _status.autoRestoreDeadlineMs > DateTime.now().millisecondsSinceEpoch
        ? ((_status.autoRestoreDeadlineMs -
                      DateTime.now().millisecondsSinceEpoch +
                      59999) ~/
                  60000)
              .clamp(1, 60)
        : 0;
    final autoRestoreSubtitle = remainingAutoMin > 0
        ? l.bankPrivacyAutoRestoreActiveDesc(remainingAutoMin)
        : l.bankPrivacyAutoRestoreDesc;
    final autoRestoreValue = _status.autoRestoreMinutes > 0
        ? l.bankPrivacyAutoRestoreMinutes(_status.autoRestoreMinutes)
        : l.bankPrivacyAutoRestoreOff;
    final isHidden = _status.isHiddenForCurrentMode;
    final (statusTitle, statusColor) = switch ((
      _status.isBankSafe,
      _status.debugOnlyHidden,
      _status.hotspotSafeHidden,
    )) {
      (true, _, _) => (l.bankPrivacyHeroSafeTitle, colors.success),
      (_, true, _) => (l.bankPrivacyHeroDebugOnlyTitle, colors.success),
      (_, _, true) => (l.bankPrivacyHeroHotspotSafeTitle, colors.primary),
      _ => (
        l.bankPrivacyHeroExposedTitle(
          _status.debugExposedCount > 0
              ? _status.debugExposedCount
              : _status.exposedCount,
        ),
        colors.onSurface,
      ),
    };
    final masterSubtitle = _status.isBankSafe
        ? l.bankPrivacyMasterToggleDescOn
        : (_status.debugOnlyHidden
              ? l.bankPrivacyMasterToggleDescDebugOnly
              : (_status.hotspotSafeHidden
                    ? l.bankPrivacyMasterToggleDescKeepHotspot
                    : l.bankPrivacyMasterToggleDescOff));
    final showOfflineFullWarn =
        !_status.isKeepHotspotMode &&
        (_status.hotspotActive || _status.adbPaired) &&
        !_status.hasWifi &&
        !_status.isBankReady;

    return Scaffold(
      title: l.bankPrivacyTitle,
      iconActions: [
        if (system.isAndroid)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.appTrafficRefresh,
            isLoading: _loading || _busy,
            onPressed: (_loading || _busy) ? null : () => unawaited(_refresh()),
          ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    atTop: true,
                    items: [
                      DetailRow(
                        title: l.status,
                        value: _loading
                            ? const SkeletonText(width: 140)
                            : Text(
                                statusTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.subheadline
                                    .of(context, emphasized: true)
                                    .copyWith(color: statusColor),
                              ),
                      ),
                      DetailRow(
                        title: l.bankPrivacyHotspotCompatLabel,
                        value: _loading
                            ? const SkeletonText(width: 130)
                            : Text(
                                _status.usbDebuggingEnabled
                                    ? l.bankPrivacyHotspotCompatReady
                                    : l.bankPrivacyHotspotCompatPaused,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.subheadline
                                    .of(
                                      context,
                                      emphasized: _status.usbDebuggingEnabled,
                                    )
                                    .copyWith(
                                      color: _status.usbDebuggingEnabled
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                              ),
                      ),
                      ListItem.toggle(
                        leading: _busy
                            ? const ActivityIndicator(size: 18)
                            : GlyphIcon(
                                _status.isBankReady
                                    ? AppGlyphs.verified
                                    : (isHidden
                                          ? AppGlyphs.wifi
                                          : AppGlyphs.lock),
                                color: _status.isBankReady
                                    ? colors.success
                                    : colors.primary,
                              ),
                        title: Text(l.bankPrivacyMasterToggleTitle),
                        subtitle: Text(masterSubtitle),
                        value: isHidden,
                        onChanged: (_busy || _loading)
                            ? null
                            : (value) => unawaited(_toggleStealth(value)),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.bankPrivacyGuardSection,
                    items: [
                      ListItem.toggle(
                        leading: GlyphIcon(
                          _status.persistentGuardEnabled
                              ? AppGlyphs.verified
                              : AppGlyphs.info,
                          color: _status.persistentGuardEnabled
                              ? colors.success
                              : colors.primary,
                        ),
                        title: Text(l.bankPrivacyGuardTitle),
                        subtitle: Text(l.bankPrivacyGuardDesc),
                        value: _status.persistentGuardEnabled,
                        onChanged: (_busy || _loading)
                            ? null
                            : (value) =>
                                  unawaited(_togglePersistentGuard(value)),
                      ),
                      if (!_status.hasNotificationPermission)
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.primary,
                          ),
                          title: Text(l.bankPrivacyGuardNotifPermTitle),
                          subtitle: Text(l.bankPrivacyGuardNotifPermDesc),
                          trailing: const GlyphIcon(AppGlyphs.openExternal),
                          onTap: () => unawaited(app?.openAppSettings()),
                        ),
                      ListItem(
                        leading: GlyphIcon(
                          _status.hasUsageStatsPermission
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.key,
                          color: _status.hasUsageStatsPermission
                              ? colors.success
                              : colors.primary,
                        ),
                        title: Text(l.bankPrivacyGuardUsageTitle),
                        subtitle: Text(
                          _status.hasUsageStatsPermission
                              ? l.bankPrivacyGuardUsageReady
                              : l.bankPrivacyGuardUsageNeed,
                        ),
                        trailing: _status.hasUsageStatsPermission
                            ? null
                            : const GlyphIcon(AppGlyphs.chevronForward),
                        onTap:
                            (_status.hasUsageStatsPermission ||
                                _busy ||
                                _loading)
                            ? null
                            : () => unawaited(_grantUsageAccess()),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.bankPrivacyFlagsSection,
                    items: [
                      _buildFlagRow(
                        context,
                        l,
                        flagKey: 'usb_debugging',
                        title: l.bankPrivacyFlagUsbTitle,
                        value: _status.usbDebuggingEnabled,
                        activeSubtitle: l.bankPrivacyFlagUsbDescOn,
                        activeIcon: AppGlyphs.wifi,
                        activeColor: colors.primary,
                      ),
                      if (supportsWirelessAdb)
                        _buildFlagRow(
                          context,
                          l,
                          flagKey: 'wireless_debugging',
                          title: l.bankPrivacyFlagWifiTitle,
                          value: _status.wirelessDebuggingEnabled,
                          activeSubtitle: l.bankPrivacyFlagWifiDescOn,
                          activeIcon: AppGlyphs.radar,
                          activeColor: colors.primary,
                        ),
                      _buildFlagRow(
                        context,
                        l,
                        flagKey: 'developer_options',
                        title: l.bankPrivacyFlagDevTitle,
                        value: _status.developerOptionsEnabled,
                        activeSubtitle: l.bankPrivacyFlagDevDescOn,
                        activeIcon: AppGlyphs.settings,
                        activeColor: colors.onSurfaceVariant,
                      ),
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.settings),
                        title: Text(l.bankPrivacyOpenDevSettings),
                        trailing: const GlyphIcon(AppGlyphs.openExternal),
                        onTap: () => unawaited(app?.openDeveloperOptions()),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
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
                              : l.bankPrivacyAuditFlagsWarn(
                                  _status.debugExposedCount,
                                ),
                        ),
                        trailing: debugAuditOk
                            ? null
                            : const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: debugAuditOk || _busy
                            ? null
                            : () => unawaited(_toggleStealth(true)),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          bypassAuditOk
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.appsList,
                          color: packages.isEmpty
                              ? colors.onSurfaceVariant
                              : (bypassAuditOk
                                    ? colors.success
                                    : colors.primary),
                        ),
                        title: Text(l.bankPrivacyAuditBypassTitle),
                        subtitle: Text(
                          packages.isEmpty
                              ? l.bankPrivacyBypassBankDesc
                              : (installedKnownBankCount == 0
                                    ? l.bankPrivacyAuditBypassNone
                                    : (bypassAuditOk
                                          ? l.bankPrivacyAuditBypassOk(
                                              bypassedCount,
                                            )
                                          : l.bankPrivacyAuditBypassWarn(
                                              bypassedCount,
                                              installedKnownBankCount,
                                            ))),
                        ),
                        trailing:
                            (packages.isEmpty ||
                                bypassAuditOk ||
                                _bypassingBanks)
                            ? null
                            : const GlyphIcon(AppGlyphs.chevronForward),
                        onTap:
                            (packages.isEmpty ||
                                bypassAuditOk ||
                                _bypassingBanks)
                            ? null
                            : () => unawaited(_toggleBankingBypass(true)),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          a11yAuditOk
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.settings,
                          color: a11yAuditOk ? colors.success : colors.primary,
                        ),
                        title: Text(l.bankPrivacyAuditA11yTitle),
                        subtitle: Text(
                          a11yAuditOk
                              ? l.bankPrivacyAuditA11yOk
                              : l.bankPrivacyAuditA11yWarn(
                                  a11yServices.length,
                                  a11yServices
                                      .take(3)
                                      .map((e) => e.label)
                                      .join(', '),
                                ),
                        ),
                        trailing: a11yAuditOk
                            ? null
                            : const GlyphIcon(AppGlyphs.openExternal),
                        onTap: a11yAuditOk
                            ? null
                            : () => unawaited(app?.openAccessibilitySettings()),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.bankPrivacyQuickLaunchSection,
                    items: [
                      if (installedBankApps.isEmpty)
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.info),
                          title: Text(l.bankPrivacyQuickLaunchEmpty),
                        )
                      else ...[
                        for (final pkg in visibleBankApps)
                          ListItem(
                            leading: _launchingPackage == pkg.packageName
                                ? const ActivityIndicator(size: 18)
                                : GlyphIcon(
                                    AppGlyphs.verified,
                                    color: _status.isBankReady
                                        ? colors.success
                                        : colors.primary,
                                  ),
                            title: Text(
                              pkg.label.isNotEmpty
                                  ? pkg.label
                                  : pkg.packageName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              l.bankPrivacyQuickLaunchHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: _status.canPinShortcuts
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      MinIconButtonTheme(
                                        child: IconButton(
                                          tooltip:
                                              l.bankPrivacyPinShortcutTooltip,
                                          onPressed:
                                              (_busy ||
                                                  _launchingPackage != null)
                                              ? null
                                              : () => unawaited(
                                                  _pinBankShortcut(pkg),
                                                ),
                                          icon: const GlyphIcon(
                                            AppGlyphs.pin,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      const GlyphIcon(AppGlyphs.openExternal),
                                    ],
                                  )
                                : const GlyphIcon(AppGlyphs.openExternal),
                            onTap: (_busy || _launchingPackage != null)
                                ? null
                                : () => unawaited(_launchBankApp(pkg)),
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
                            onTap: () => setState(
                              () => _showAllBankApps = !_showAllBankApps,
                            ),
                          ),
                      ],
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.add),
                        title: Text(l.bankPrivacyManageCustomAppsTitle),
                        subtitle: Text(l.bankPrivacyManageCustomAppsDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(_openCustomSafeAppsPicker()),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.bankPrivacyControlSection,
                    items: [
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.clock,
                          color: _status.autoRestoreMinutes > 0
                              ? colors.primary
                              : null,
                        ),
                        title: Text(l.bankPrivacyAutoRestoreTitle),
                        subtitle: Text(autoRestoreSubtitle),
                        trailing: Text(
                          autoRestoreValue,
                          style: AppTextStyle.subheadline
                              .of(
                                context,
                                emphasized: _status.autoRestoreMinutes > 0,
                              )
                              .copyWith(
                                color: _status.autoRestoreMinutes > 0
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                        ),
                        onTap: (_busy || _loading)
                            ? null
                            : () => unawaited(_cycleAutoRestore()),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          _status.isDebugOnlyMode
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.verified,
                          color: _status.isDebugOnlyMode
                              ? colors.primary
                              : null,
                        ),
                        title: Text(l.bankPrivacyModeDebugOnlyTitle),
                        subtitle: Text(l.bankPrivacyModeDebugOnlyDesc),
                        trailing: _status.isDebugOnlyMode
                            ? GlyphIcon(
                                AppGlyphs.checkCircle,
                                color: colors.primary,
                              )
                            : null,
                        onTap: (_busy || _loading)
                            ? null
                            : () => unawaited(_selectStealthMode('debug_only')),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          _status.isFullMode
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.lock,
                          color: _status.isFullMode ? colors.primary : null,
                        ),
                        title: Text(l.bankPrivacyModeFullTitle),
                        subtitle: Text(l.bankPrivacyModeFullDesc),
                        trailing: _status.isFullMode
                            ? GlyphIcon(
                                AppGlyphs.checkCircle,
                                color: colors.primary,
                              )
                            : null,
                        onTap: (_busy || _loading)
                            ? null
                            : () => unawaited(_selectStealthMode('full')),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          _status.isKeepHotspotMode
                              ? AppGlyphs.checkCircle
                              : AppGlyphs.wifi,
                          color: _status.isKeepHotspotMode
                              ? colors.primary
                              : null,
                        ),
                        title: Text(l.bankPrivacyModeKeepHotspotTitle),
                        subtitle: Text(l.bankPrivacyModeKeepHotspotDesc),
                        trailing: _status.isKeepHotspotMode
                            ? GlyphIcon(
                                AppGlyphs.checkCircle,
                                color: colors.primary,
                              )
                            : null,
                        onTap: (_busy || _loading)
                            ? null
                            : () =>
                                  unawaited(_selectStealthMode('keep_hotspot')),
                      ),
                      if (!_status.hasWriteSecureSettings) ...[
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.key,
                            color: colors.primary,
                          ),
                          title: Text(l.bankPrivacyGrantAutoTitle),
                          subtitle: Text(
                            _status.canAutoGrant
                                ? l.bankPrivacyGrantAutoDescReady
                                : l.bankPrivacyGrantAutoDescPairFirst,
                          ),
                          trailing: _busy
                              ? const ActivityIndicator(size: 18)
                              : const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: _busy
                              ? null
                              : () => unawaited(() async {
                                  if (_status.canAutoGrant) {
                                    await _grantPermission();
                                  } else {
                                    await showTetherHubSheet(context);
                                    if (mounted) await _refresh();
                                  }
                                }()),
                        ),
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.copy),
                          title: Text(l.bankPrivacyCopyAdbTitle),
                          subtitle: Text(
                            _status.adbGrantCommand,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(() async {
                            await Clipboard.setData(
                              ClipboardData(text: _status.adbGrantCommand),
                            );
                            if (!mounted) return;
                            dialogs.showBanner(
                              l.bankPrivacyCopyAdbCopied,
                              level: BannerLevel.success,
                            );
                          }()),
                        ),
                      ],
                      if (_status.hotspotActive &&
                          !_status.isKeepHotspotMode &&
                          !_status.isBankReady)
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.primary,
                          ),
                          title: Text(l.bankPrivacyHotspotWarnTitle),
                          subtitle: Text(l.bankPrivacyHotspotWarnDesc),
                        ),
                      if (showOfflineFullWarn)
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.primary,
                          ),
                          title: Text(l.bankPrivacyOfflineFullWarnTitle),
                          subtitle: Text(l.bankPrivacyOfflineFullWarnDesc),
                        ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.bankPrivacyBankToolsSection,
                    items: [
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
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.customize),
                        title: Text(l.bankPrivacyTileTipTitle),
                        subtitle: Text(l.bankPrivacyTileTipDesc),
                      ),
                    ],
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

class _CustomSafeAppsPickerSheet extends StatefulWidget {
  const _CustomSafeAppsPickerSheet({
    required this.packages,
    required this.initialSelected,
    required this.onStatusUpdated,
  });

  final List<Package> packages;
  final Set<String> initialSelected;
  final ValueChanged<DeveloperPrivacyStatus> onStatusUpdated;

  @override
  State<_CustomSafeAppsPickerSheet> createState() =>
      _CustomSafeAppsPickerSheetState();
}

class _CustomSafeAppsPickerSheetState
    extends State<_CustomSafeAppsPickerSheet> {
  final _searchController = TextEditingController();
  late Set<String> _selected = Set<String>.from(widget.initialSelected);
  String? _updatingPkg;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _togglePackage(Package pkg, bool added) async {
    if (app == null || _updatingPkg != null) return;
    setState(() => _updatingPkg = pkg.packageName);
    try {
      final res = await app!.setBankCustomSafeApp(
        packageName: pkg.packageName,
        added: added,
      );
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
      if (mounted) {
        setState(() => _updatingPkg = null);
      }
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
