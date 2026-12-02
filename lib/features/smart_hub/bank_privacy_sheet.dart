import 'dart:async';

import 'package:fl_clash/common/common.dart';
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
  bool _launchingApp = false;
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

  Future<void> _launchBankApp(Package pkg) async {
    if (!system.isAndroid || app == null || _busy || _launchingApp) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _launchingApp = true);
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
        setState(() => _launchingApp = false);
      }
    }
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
    final bypassedCount = countBypassedEssentialApps(
      accessProps,
      packages.map((item) => item.packageName),
    );
    final isBypassed = bypassedCount > 0;
    final seenBankPackages = <String>{};
    final installedBankApps =
        [
          for (final pkg in packages)
            if (isEssentialBypassPackage(pkg.packageName) &&
                seenBankPackages.add(pkg.packageName))
              pkg,
        ]..sort(
          (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
        );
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
        builder: (context) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page(
            top: context.contentTopPadding,
            bottom: 20 + context.bottomInset,
          ),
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
                              : (isHidden ? AppGlyphs.wifi : AppGlyphs.lock),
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
                      leading: _launchingApp
                          ? const ActivityIndicator(size: 18)
                          : GlyphIcon(
                              AppGlyphs.verified,
                              color: _status.isBankReady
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
                      trailing: const GlyphIcon(AppGlyphs.openExternal),
                      onTap: (_busy || _launchingApp)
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
                        .of(context, emphasized: _status.autoRestoreMinutes > 0)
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
                    color: _status.isDebugOnlyMode ? colors.primary : null,
                  ),
                  title: Text(l.bankPrivacyModeDebugOnlyTitle),
                  subtitle: Text(l.bankPrivacyModeDebugOnlyDesc),
                  trailing: _status.isDebugOnlyMode
                      ? GlyphIcon(AppGlyphs.checkCircle, color: colors.primary)
                      : null,
                  onTap: (_busy || _loading)
                      ? null
                      : () => unawaited(_selectStealthMode('debug_only')),
                ),
                ListItem(
                  leading: GlyphIcon(
                    _status.isFullMode ? AppGlyphs.checkCircle : AppGlyphs.lock,
                    color: _status.isFullMode ? colors.primary : null,
                  ),
                  title: Text(l.bankPrivacyModeFullTitle),
                  subtitle: Text(l.bankPrivacyModeFullDesc),
                  trailing: _status.isFullMode
                      ? GlyphIcon(AppGlyphs.checkCircle, color: colors.primary)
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
                    color: _status.isKeepHotspotMode ? colors.primary : null,
                  ),
                  title: Text(l.bankPrivacyModeKeepHotspotTitle),
                  subtitle: Text(l.bankPrivacyModeKeepHotspotDesc),
                  trailing: _status.isKeepHotspotMode
                      ? GlyphIcon(AppGlyphs.checkCircle, color: colors.primary)
                      : null,
                  onTap: (_busy || _loading)
                      ? null
                      : () => unawaited(_selectStealthMode('keep_hotspot')),
                ),
                if (!_status.hasWriteSecureSettings) ...[
                  ListItem(
                    leading: GlyphIcon(AppGlyphs.key, color: colors.primary),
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
    );
  }
}
