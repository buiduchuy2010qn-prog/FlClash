import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_setup_sheet.dart';
import 'bank_privacy_adb_section.dart';
import 'bank_privacy_sections.dart';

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
  late final ScrollController _controller;
  BankPrivacyStatus _status = const BankPrivacyStatus.unsupported();
  var _loading = true;
  var _loadingPackages = false;
  var _busy = false;
  String? _busyFlag;
  var _bypassingBanks = false;
  String? _launchingPackage;
  var _showAllBankApps = false;
  var _showAdvancedFlags = false;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(packagesProvider).isEmpty) {
        setState(() => _loadingPackages = true);
        unawaited(
          ref
              .read(systemActionProvider.notifier)
              .getPackages()
              .catchError((Object _) => const <Package>[])
              .whenComplete(() {
                if (mounted) setState(() => _loadingPackages = false);
              }),
        );
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) {
      unawaited(_refresh());
    }
  }

  void _syncCountdownTimer(BankPrivacyStatus next) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (next.autoRestoreDeadlineMs <= nowMs) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      return;
    }
    _countdownTimer ??= Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_status.autoRestoreDeadlineMs <= now) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        unawaited(_refresh());
      } else {
        setState(() {});
      }
    });
  }

  void _applyStatus(BankPrivacyStatus next) {
    _status = next;
    _syncCountdownTimer(next);
  }

  void _showResultBanner(BankPrivacyResult res) {
    final text = res.ok
        ? res.message
        : (res.error.isNotEmpty ? res.error : res.message);
    if (text.isNotEmpty) {
      dialogs.showBanner(
        text,
        level: res.ok ? BannerLevel.success : BannerLevel.warning,
      );
    }
  }

  void _showError(Object error) {
    if (mounted) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    }
  }

  Future<void> _refresh() async {
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final next = await actions.getBankPrivacyStatus();
      if (!mounted) return;
      setState(() => _applyStatus(next));
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  Future<void> _toggleBankPrivacy(bool enable) async {
    if (_busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final mode = _status.stealthMode;
      var result = enable
          ? await actions.enableBankPrivacy(mode: mode)
          : await actions.disableBankPrivacy();
      if (!mounted) return;
      if (!result.ok &&
          result.status != null &&
          !result.status!.hasWriteSecureSettings &&
          result.status!.canAutoGrant) {
        final grantRes = await actions.autoGrantBankPermissionViaAdb();
        if (!mounted) return;
        result = grantRes.ok
            ? (enable
                  ? await actions.enableBankPrivacy(mode: mode)
                  : await actions.disableBankPrivacy())
            : grantRes;
        if (!mounted) return;
      }
      if (result.status case final updated?) {
        setState(() => _applyStatus(updated));
      } else {
        await _refresh();
      }
      if (!mounted) return;
      _showResultBanner(result);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectStealthMode(String mode) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    final currentlyHidden =
        _status.stealthActive &&
        (_status.isBankSafe ||
            _status.debugOnlyHidden ||
            _status.hotspotSafeHidden);
    if (_status.stealthMode == mode &&
        (!currentlyHidden || _status.isHiddenForCurrentMode)) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      BankPrivacyResult res;
      if (!currentlyHidden) {
        res = await plugin.setBankStealthModePreference(mode);
      } else if (mode == 'keep_hotspot' && !_status.usbDebuggingEnabled) {
        final restoreRes = await plugin.disableBankPrivacy();
        if (!mounted) return;
        res = restoreRes.ok
            ? await plugin.enableBankPrivacy(mode: 'keep_hotspot')
            : restoreRes;
      } else {
        res = await plugin.enableBankPrivacy(mode: mode);
      }
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
      } else {
        await _refresh();
      }
      if (!mounted) return;
      _showResultBanner(res);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSingleFlag(
    String flag,
    bool enabled,
    String flagLabel,
  ) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy || _busyFlag != null) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busyFlag = flag);
    try {
      final res = await plugin.setDeveloperPrivacyFlag(
        flag: flag,
        enabled: enabled,
      );
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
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
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busyFlag = null);
    }
  }

  Future<void> _toggleBankingBypass(bool enable) async {
    if (_bypassingBanks) return;
    final l = context.appLocalizations;
    final vpnNotifier = ref.read(vpnSettingProvider.notifier);
    AccessControlProps? previousAccess;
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
      final (nextProps, count, msg) = enable
          ? (() {
              final r = applyEssentialAppsBypass(currentAccess, pkgNames);
              return (
                r.props,
                r.matchedCount,
                l.bypassEssentialAppsTip(r.matchedCount),
              );
            })()
          : (() {
              final r = removeEssentialAppsBypass(currentAccess, pkgNames);
              return (
                r.props,
                r.removedCount,
                l.bankPrivacyBypassBankRemovedTip(r.removedCount),
              );
            })();
      if (count > 0) {
        previousAccess = currentAccess;
        vpnNotifier.update(
          (state) => state.copyWith(accessControlProps: nextProps),
        );
        if (ref.read(isStartProvider)) {
          await ref.read(setupActionProvider.notifier).restartVpn();
          if (!mounted) return;
        }
        previousAccess = null;
      }
      dialogs.showBanner(
        msg,
        level: count > 0 ? BannerLevel.success : BannerLevel.info,
      );
    } catch (e) {
      if (previousAccess case final prev?) {
        try {
          vpnNotifier.update(
            (state) => state.copyWith(accessControlProps: prev),
          );
        } on StateError catch (_) {}
      }
      _showError(e);
    } finally {
      if (mounted) setState(() => _bypassingBanks = false);
    }
  }

  Future<void> _cycleAutoRestore() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    const options = [0, 5, 10, 15];
    final next =
        options[(options.indexOf(_status.autoRestoreMinutes) + 1) %
            options.length];
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await plugin.setBankAutoRestoreMinutes(next);
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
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
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePersistentGuard(bool enabled) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await plugin.setBankPersistentGuard(enabled);
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
      } else {
        await _refresh();
      }
      if (!mounted) return;
      _showResultBanner(res);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _grantUsageAccess() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final res = await plugin.grantBankUsageAccess();
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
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
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _launchBankApp(Package pkg) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy || _launchingPackage != null) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _launchingPackage = pkg.packageName);
    try {
      var res = await plugin.launchBankAppWithStealth(
        packageName: pkg.packageName,
        label: pkg.label,
      );
      if (!mounted) return;
      if (!res.ok &&
          res.status != null &&
          !res.status!.hasWriteSecureSettings &&
          res.status!.canAutoGrant) {
        final grantRes = await plugin.autoGrantBankPermissionViaAdb();
        if (!mounted) return;
        res = grantRes.ok
            ? await plugin.launchBankAppWithStealth(
                packageName: pkg.packageName,
                label: pkg.label,
              )
            : grantRes;
        if (!mounted) return;
      }
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
      } else {
        await _refresh();
      }
      if (!mounted) return;
      if (res.ok) {
        final name = pkg.label.isNotEmpty ? pkg.label : pkg.packageName;
        dialogs.showBanner(
          context.appLocalizations.bankPrivacyLaunchedTip(name),
          level: BannerLevel.success,
        );
      } else if (res.error.isNotEmpty) {
        dialogs.showBanner(res.error, level: BannerLevel.warning);
      }
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _launchingPackage = null);
    }
  }

  Future<void> _pinBankShortcut(Package pkg) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    try {
      final res = await plugin.pinSafeBankShortcut(
        packageName: pkg.packageName,
        label: pkg.label,
      );
      if (!mounted) return;
      if (res.status case final updated?) {
        setState(() => _applyStatus(updated));
      }
      _showResultBanner(res);
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _openCustomSafeAppsPicker() async {
    try {
      if (ref.read(packagesProvider).isEmpty) {
        await ref.read(systemActionProvider.notifier).getPackages();
        if (!mounted) return;
      }
      await showNestedSheet<void>(
        context,
        builder: (_) => BankCustomSafeAppsPickerSheet(
          packages: ref.read(packagesProvider),
          initialSelected: _status.customSafeApps.toSet(),
          onStatusUpdated: (next) {
            if (mounted) setState(() => _applyStatus(next));
          },
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }

  List<Widget> _buildSections(BuildContext context) {
    final l = context.appLocalizations;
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
    final customSafeSet = _status.customSafeApps.toSet();
    final seenBankPackages = <String>{};
    final installedBankApps = [
      for (final pkg in packages)
        if ((isEssentialBypassPackage(pkg.packageName) ||
                customSafeSet.contains(pkg.packageName)) &&
            seenBankPackages.add(pkg.packageName))
          pkg,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final actions = ref.read(systemActionProvider.notifier);

    return [
      BankPrivacyOverviewSection(
        status: _status,
        loading: _loading,
        busy: _busy,
        onToggleStealth: (v) => unawaited(_toggleBankPrivacy(v)),
      ),
      if (!_loading && !_status.hasWriteSecureSettings)
        _buildPermissionMissingSection(l),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyQuickLaunchSection(
        status: _status,
        installedBankApps: installedBankApps,
        loadingPackages: _loadingPackages && installedBankApps.isEmpty,
        showAllBankApps: _showAllBankApps,
        busy: _busy,
        launchingPackage: _launchingPackage,
        onLaunchApp: (pkg) => unawaited(_launchBankApp(pkg)),
        onPinShortcut: (pkg) => unawaited(_pinBankShortcut(pkg)),
        onToggleShowAll: () =>
            setState(() => _showAllBankApps = !_showAllBankApps),
        onManageCustomApps: () => unawaited(_openCustomSafeAppsPicker()),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Text(
          l.bankQuickTileHint,
          style: AppTextStyle.caption1
              .of(context)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyGuardSection(
        status: _status,
        loading: _loading,
        busy: _busy,
        onToggleGuard: (v) => unawaited(_togglePersistentGuard(v)),
        onOpenAppSettings: () => unawaited(actions.openAppSettings()),
        onGrantUsageAccess: () => unawaited(_grantUsageAccess()),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyToolsSection(
        isBypassed: bypassedCount > 0,
        bypassedCount: bypassedCount,
        bypassingBanks: _bypassingBanks,
        onToggleBypass: (v) => unawaited(_toggleBankingBypass(v)),
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildAdvancedToggleSection(l),
      if (_showAdvancedFlags)
        ..._buildAdvancedFlagSections(
          context,
          packages: packages,
          installedKnownBankCount: installedKnownBankCount,
          bypassedCount: bypassedCount,
        ),
    ];
  }

  Widget _buildPermissionMissingSection(AppLocalizations l) {
    return generateSection(
      title: l.adbSetupTitle,
      items: [
        ListItem(
          leading: GlyphIcon(AppGlyphs.key, color: context.colorScheme.warning),
          title: Text(l.bankPrivacyPermissionMissing),
          subtitle: Text(l.adbSetupDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(() async {
            await showAdbSetupSheet(context);
            if (mounted) unawaited(_refresh());
          }()),
        ),
      ],
    );
  }

  Widget _buildAdvancedToggleSection(AppLocalizations l) {
    return generateSection(
      title: l.bankAdvancedFlagsSection,
      last: !_showAdvancedFlags,
      items: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.sliders),
          title: Text(l.bankAdvancedFlagsSection),
          subtitle: Text(l.adbSetupTitle),
          trailing: GlyphIcon(
            _showAdvancedFlags ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
          ),
          onTap: () => setState(() => _showAdvancedFlags = !_showAdvancedFlags),
        ),
        if (_showAdvancedFlags)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(l.adbSetupTitle),
            subtitle: Text(l.adbSetupDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(() async {
              await showAdbSetupSheet(context);
              if (mounted) unawaited(_refresh());
            }()),
          ),
      ],
    );
  }

  List<Widget> _buildAdvancedFlagSections(
    BuildContext context, {
    required List<Package> packages,
    required int installedKnownBankCount,
    required int bypassedCount,
  }) {
    final actions = ref.read(systemActionProvider.notifier);
    final plugin = ref.read(mobileAppPluginProvider);
    return [
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyControlSection(
        status: _status,
        loading: _loading,
        busy: _busy,
        onCycleAutoRestore: () => unawaited(_cycleAutoRestore()),
        onSelectMode: (mode) => unawaited(_selectStealthMode(mode)),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyFlagsSection(
        status: _status,
        busy: _busy,
        busyFlag: _busyFlag,
        onToggleFlag: (flag, enabled, label) =>
            unawaited(_toggleSingleFlag(flag, enabled, label)),
        onOpenDevSettings: () => unawaited(actions.openDeveloperOptions()),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyAuditSection(
        status: _status,
        hasPackages: packages.isNotEmpty,
        installedKnownBankCount: installedKnownBankCount,
        bypassedCount: bypassedCount,
        busy: _busy,
        bypassingBanks: _bypassingBanks,
        onHideDebug: () => unawaited(_toggleBankPrivacy(true)),
        onBypassBanks: () => unawaited(_toggleBankingBypass(true)),
        onOpenAccessibility: () =>
            unawaited(plugin?.openAccessibilitySettings()),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.bankPrivacyTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.bankPrivacyRecheckPermission,
          isLoading: _loading || _busy,
          onPressed: (_loading || _busy) ? null : () => unawaited(_refresh()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(children: _buildSections(context)),
            ),
          ],
        ),
      ),
    );
  }
}
