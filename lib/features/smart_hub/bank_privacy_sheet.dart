import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  AdbPairingStatus _adbStatus = const AdbPairingStatus.unsupported();
  var _loading = true;
  var _busy = false;
  String? _busyFlag;
  var _bypassingBanks = false;
  String? _launchingPackage;
  var _showAllBankApps = false;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(packagesProvider).isEmpty) {
        unawaited(ref.read(systemActionProvider.notifier).getPackages());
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

  Future<void> _refresh() async {
    final actions = ref.read(systemActionProvider.notifier);
    final (next, adb) = await (
      actions.getBankPrivacyStatus(),
      actions.getAdbPairingStatus(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _applyStatus(next);
      _adbStatus = adb;
      _loading = false;
    });
  }

  Future<void> _runAutoGrantCore() async {
    final actions = ref.read(systemActionProvider.notifier);
    final result = await actions.autoGrantBankPermissionViaAdb();
    if (!mounted) return;
    if (result.status case final updated?) {
      setState(() => _applyStatus(updated));
    }
    if (result.needsPairing) {
      final started = await actions.startAdbPairing();
      if (mounted) setState(() => _adbStatus = started);
    } else {
      await _refresh();
    }
    if (!mounted) return;
    _showResultBanner(result);
  }

  Future<void> _autoGrantViaAdb() async {
    if (_busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      await _runAutoGrantCore();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startAdbPairing() async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(systemActionProvider.notifier)
          .startAdbPairing();
      if (!mounted) return;
      setState(() => _adbStatus = next);
      if (next.hasDiscoveredPort) {
        dialogs.showBanner(
          l.adbPairNotificationDetected(
            next.discoveredHost.isNotEmpty ? next.discoveredHost : '127.0.0.1',
            next.discoveredPort,
          ),
          level: BannerLevel.success,
        );
      } else if (next.shown) {
        dialogs.showBanner(l.adbPairNotificationShown);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelAdbPairing() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(systemActionProvider.notifier).cancelAdbPairing();
      if (mounted) await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _submitAdbCode({
    required String code,
    String? host,
    int? port,
  }) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final result = await actions.submitAdbPairingCode(
        code: code,
        host: host,
        port: port,
      );
      if (!mounted) return false;
      if (result.status case final updated?) {
        setState(() => _adbStatus = updated);
      }
      if (result.message.isNotEmpty) {
        dialogs.showBanner(
          result.message,
          level: result.ok ? BannerLevel.success : BannerLevel.error,
        );
      }
      if (result.ok) {
        if (result.permissionGranted) {
          await _refresh();
        } else {
          await _runAutoGrantCore();
        }
      }
      return result.ok;
    } finally {
      if (mounted) setState(() => _busy = false);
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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectStealthMode(String mode) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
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
    } finally {
      if (mounted) setState(() => _busyFlag = null);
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
        ref
            .read(vpnSettingProvider.notifier)
            .update((state) => state.copyWith(accessControlProps: nextProps));
        if (ref.read(isStartProvider)) {
          await ref.read(setupActionProvider.notifier).restartVpn();
          if (!mounted) return;
        }
      }
      dialogs.showBanner(
        msg,
        level: count > 0 ? BannerLevel.success : BannerLevel.info,
      );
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
    } finally {
      if (mounted) setState(() => _launchingPackage = null);
    }
  }

  Future<void> _pinBankShortcut(Package pkg) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    final res = await plugin.pinSafeBankShortcut(
      packageName: pkg.packageName,
      label: pkg.label,
    );
    if (!mounted) return;
    if (res.status case final updated?) {
      setState(() => _applyStatus(updated));
    }
    _showResultBanner(res);
  }

  Future<void> _openCustomSafeAppsPicker() async {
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
  }

  List<Widget> _buildSections(BuildContext context) {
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
    final plugin = ref.read(mobileAppPluginProvider);

    return [
      BankPrivacyOverviewSection(
        status: _status,
        loading: _loading,
        busy: _busy,
        onToggleStealth: (v) => unawaited(_toggleBankPrivacy(v)),
      ),
      if (!_loading && !_status.hasWriteSecureSettings) ...[
        BankPrivacyAdbSection(
          bankStatus: _status,
          adbStatus: _adbStatus,
          busy: _busy,
          onAutoGrant: _autoGrantViaAdb,
          onStartPairing: _startAdbPairing,
          onCancelPairing: _cancelAdbPairing,
          onOpenWirelessDebugging: () =>
              actions.openWirelessDebuggingSettings(),
          onSubmitCode: _submitAdbCode,
        ),
        BankPrivacySetupSection(
          status: _status,
          disabled: _busy || _loading,
          onRecheck: () => unawaited(_refresh()),
        ),
      ],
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
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyQuickLaunchSection(
        status: _status,
        installedBankApps: installedBankApps,
        showAllBankApps: _showAllBankApps,
        busy: _busy,
        launchingPackage: _launchingPackage,
        onLaunchApp: (pkg) => unawaited(_launchBankApp(pkg)),
        onPinShortcut: (pkg) => unawaited(_pinBankShortcut(pkg)),
        onToggleShowAll: () =>
            setState(() => _showAllBankApps = !_showAllBankApps),
        onManageCustomApps: () => unawaited(_openCustomSafeAppsPicker()),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyControlSection(
        status: _status,
        loading: _loading,
        busy: _busy,
        onCycleAutoRestore: () => unawaited(_cycleAutoRestore()),
        onSelectMode: (mode) => unawaited(_selectStealthMode(mode)),
      ),
      const SizedBox(height: infoSectionSpacing),
      BankPrivacyToolsSection(
        isBypassed: bypassedCount > 0,
        bypassedCount: bypassedCount,
        bypassingBanks: _bypassingBanks,
        onToggleBypass: (v) => unawaited(_toggleBankingBypass(v)),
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
