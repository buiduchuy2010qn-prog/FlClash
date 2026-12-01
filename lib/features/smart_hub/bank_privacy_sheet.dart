import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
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
    if (_status.stealthMode == mode &&
        !_status.isBankSafe &&
        !_status.hotspotSafeHidden) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final currentlyHidden = _status.isBankSafe || _status.hotspotSafeHidden;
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

  Future<void> _toggleSingleFlag(String flag, bool enabled) async {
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
      if (!res.ok && res.error.isNotEmpty) {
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

  Widget _buildHeroCard(BuildContext context, AppLocalizations l) {
    final colors = context.colorScheme;
    final isFullySafe = _status.isBankSafe;
    final isHotspotSafe = _status.hotspotSafeHidden;
    final isSafe = isFullySafe || isHotspotSafe;
    final accent = _loading
        ? colors.primary
        : (isSafe ? colors.success : colors.warning);
    final heroTitle = isFullySafe
        ? l.bankPrivacyHeroSafeTitle
        : (isHotspotSafe
              ? l.bankPrivacyHeroHotspotSafeTitle
              : l.bankPrivacyHeroExposedTitle(_status.exposedCount));
    final heroDesc = isFullySafe
        ? l.bankPrivacyHeroSafeDesc
        : (isHotspotSafe
              ? l.bankPrivacyHeroHotspotSafeDesc
              : l.bankPrivacyHeroExposedDesc);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: accent.withValues(alpha: 0.10),
        shape: AppShape.lg.copyWith(
          side: BorderSide(color: accent.withValues(alpha: 0.30)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: GlyphIcon(
                      isSafe ? AppGlyphs.verified : AppGlyphs.warning,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_loading)
                        const SkeletonText(width: 170)
                      else
                        Text(
                          heroTitle,
                          style: AppTextStyle.headline
                              .of(context)
                              .copyWith(color: accent),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        heroDesc,
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FlagStatusChip(
                  label: l.bankPrivacyChipDev,
                  active: _status.developerOptionsEnabled,
                  hiddenLabel: l.bankPrivacyChipHidden,
                  activeLabel: l.bankPrivacyChipOn,
                ),
                _FlagStatusChip(
                  label: l.bankPrivacyChipUsb,
                  active: _status.usbDebuggingEnabled,
                  hiddenLabel: l.bankPrivacyChipHidden,
                  activeLabel: l.bankPrivacyChipOn,
                ),
                if (_status.sdkInt == 0 || _status.sdkInt >= 30)
                  _FlagStatusChip(
                    label: l.bankPrivacyChipWifi,
                    active: _status.wirelessDebuggingEnabled,
                    hiddenLabel: l.bankPrivacyChipHidden,
                    activeLabel: l.bankPrivacyChipOn,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlagRow(
    BuildContext context,
    AppLocalizations l, {
    required String flagKey,
    required String title,
    required bool value,
  }) {
    final colors = context.colorScheme;
    final accent = value ? colors.warning : colors.success;
    final stateText = value ? l.bankPrivacyChipOn : l.bankPrivacyChipHidden;
    if (_status.hasWriteSecureSettings) {
      return ListItem.toggle(
        leading: _busyFlag == flagKey
            ? const ActivityIndicator(size: 18)
            : GlyphIcon(
                value ? AppGlyphs.warning : AppGlyphs.checkCircle,
                color: accent,
              ),
        title: Text(title),
        subtitle: Text(stateText),
        value: value,
        onChanged: (_busy || _busyFlag != null)
            ? null
            : (next) => unawaited(_toggleSingleFlag(flagKey, next)),
      );
    }
    return ListItem(
      leading: GlyphIcon(
        value ? AppGlyphs.warning : AppGlyphs.checkCircle,
        color: accent,
      ),
      title: Text(title),
      trailing: Text(
        stateText,
        style: AppTextStyle.subheadline
            .of(context, emphasized: true)
            .copyWith(color: accent),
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
    final isHidden = _status.isHiddenForCurrentMode;
    final masterSubtitle = _status.isBankSafe
        ? l.bankPrivacyMasterToggleDescOn
        : (_status.hotspotSafeHidden
              ? l.bankPrivacyMasterToggleDescKeepHotspot
              : l.bankPrivacyMasterToggleDescOff);
    final showOfflineFullWarn =
        !_status.isKeepHotspotMode &&
        (_status.hotspotActive || _status.adbPaired) &&
        !_status.hasWifi &&
        !_status.isBankSafe;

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
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            _buildHeroCard(context, l),
            const SizedBox(height: infoSectionSpacing),
            generateSection(
              title: l.bankPrivacyControlSection,
              items: [
                ListItem.toggle(
                  leading: _busy
                      ? const ActivityIndicator(size: 18)
                      : GlyphIcon(
                          isHidden ? AppGlyphs.lock : AppGlyphs.lockOpen,
                          color: isHidden ? colors.success : colors.warning,
                        ),
                  title: Text(l.bankPrivacyMasterToggleTitle),
                  subtitle: Text(masterSubtitle),
                  value: isHidden,
                  onChanged: (_busy || _loading)
                      ? null
                      : (value) => unawaited(_toggleStealth(value)),
                ),
                ListItem(
                  leading: GlyphIcon(
                    _status.isKeepHotspotMode
                        ? AppGlyphs.checkCircle
                        : AppGlyphs.wifi,
                    color: _status.isKeepHotspotMode ? colors.success : null,
                  ),
                  title: Text(l.bankPrivacyModeKeepHotspotTitle),
                  subtitle: Text(l.bankPrivacyModeKeepHotspotDesc),
                  trailing: _status.isKeepHotspotMode
                      ? GlyphIcon(AppGlyphs.checkCircle, color: colors.success)
                      : null,
                  onTap: (_busy || _loading)
                      ? null
                      : () => unawaited(_selectStealthMode('keep_hotspot')),
                ),
                ListItem(
                  leading: GlyphIcon(
                    !_status.isKeepHotspotMode
                        ? AppGlyphs.checkCircle
                        : AppGlyphs.lock,
                    color: !_status.isKeepHotspotMode ? colors.success : null,
                  ),
                  title: Text(l.bankPrivacyModeFullTitle),
                  subtitle: Text(l.bankPrivacyModeFullDesc),
                  trailing: !_status.isKeepHotspotMode
                      ? GlyphIcon(AppGlyphs.checkCircle, color: colors.success)
                      : null,
                  onTap: (_busy || _loading)
                      ? null
                      : () => unawaited(_selectStealthMode('full')),
                ),
                if (!_status.hasWriteSecureSettings) ...[
                  ListItem(
                    leading: GlyphIcon(AppGlyphs.key, color: colors.warning),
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
                    !_status.isBankSafe)
                  ListItem(
                    leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
                    title: Text(l.bankPrivacyHotspotWarnTitle),
                    subtitle: Text(l.bankPrivacyHotspotWarnDesc),
                  ),
                if (showOfflineFullWarn)
                  ListItem(
                    leading: GlyphIcon(
                      AppGlyphs.warning,
                      color: colors.warning,
                    ),
                    title: Text(l.bankPrivacyOfflineFullWarnTitle),
                    subtitle: Text(l.bankPrivacyOfflineFullWarnDesc),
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
                  flagKey: 'developer_options',
                  title: l.bankPrivacyFlagDevTitle,
                  value: _status.developerOptionsEnabled,
                ),
                _buildFlagRow(
                  context,
                  l,
                  flagKey: 'usb_debugging',
                  title: l.bankPrivacyFlagUsbTitle,
                  value: _status.usbDebuggingEnabled,
                ),
                if (supportsWirelessAdb)
                  _buildFlagRow(
                    context,
                    l,
                    flagKey: 'wireless_debugging',
                    title: l.bankPrivacyFlagWifiTitle,
                    value: _status.wirelessDebuggingEnabled,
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

class _FlagStatusChip extends StatelessWidget {
  const _FlagStatusChip({
    required this.label,
    required this.active,
    required this.hiddenLabel,
    required this.activeLabel,
  });

  final String label;
  final bool active;
  final String hiddenLabel;
  final String activeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final accent = active ? colors.warning : colors.success;
    final statusWord = active ? activeLabel : hiddenLabel;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.72),
        shape: AppShape.full.copyWith(
          side: BorderSide(color: accent.withValues(alpha: 0.35)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 7,
              height: 7,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$label · $statusWord',
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
