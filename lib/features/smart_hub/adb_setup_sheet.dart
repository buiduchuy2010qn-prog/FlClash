import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/battery.dart';
import 'package:fl_clash/plugins/wifi_ssid.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_privacy_adb_section.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_sections.dart';

Future<void> showAdbSetupSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const AdbSetupSheet());
}

class AdbSetupSheet extends ConsumerStatefulWidget {
  const AdbSetupSheet({super.key});

  @override
  ConsumerState<AdbSetupSheet> createState() => _AdbSetupSheetState();
}

class _AdbSetupSheetState extends ConsumerState<AdbSetupSheet> {
  late final ScrollController _controller;
  late final TextEditingController _codeController;
  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  ShizukuTetherStatus _tetherStatus = const ShizukuTetherStatus.unsupported();
  AdbPairingStatus _pairingStatus = const AdbPairingStatus.unsupported();
  BankPrivacyStatus _bankStatus = const BankPrivacyStatus.unsupported();
  var _loading = true;
  var _busy = false;
  var _checkingRoot = false;
  var _rootConfirmed = false;
  var _showAdbWhenRooted = false;
  bool? _hasLocationPermission;
  bool? _canInstallOta;
  var _pairing = false;
  var _showManualPair = false;
  String? _pairFeedback;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    _codeController = TextEditingController();
    _hostController = TextEditingController(text: '127.0.0.1');
    _portController = TextEditingController();
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _controller.dispose();
    _codeController.dispose();
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final plugin = ref.read(mobileAppPluginProvider);
    final actions = ref.read(systemActionProvider.notifier);
    if (plugin == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait<Object>([
        plugin.getShizukuTetherStatus(),
        actions.getAdbPairingStatus(),
        plugin.getBankPrivacyStatus(),
      ]);
      bool? canInstall;
      try {
        canInstall = await plugin.canRequestPackageInstalls();
      } catch (_) {}
      bool? hasLocation;
      if (system.isAndroid) {
        try {
          final perm = await wifiSsidManager.checkPermission();
          hasLocation = perm == WifiSsidPermission.granted;
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _tetherStatus = results[0] as ShizukuTetherStatus;
        _pairingStatus = results[1] as AdbPairingStatus;
        _bankStatus = results[2] as BankPrivacyStatus;
        _canInstallOta = canInstall;
        _hasLocationPermission = hasLocation;
        if (_tetherStatus.effectiveRootGranted ||
            _tetherStatus.privilegeMode == 'root') {
          _rootConfirmed = true;
        } else if (_tetherStatus.rootGranted == false) {
          _rootConfirmed = false;
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _togglePairingNotification() async {
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    if (_pairingStatus.pairingServiceRunning) {
      await actions.cancelAdbPairing();
      if (mounted) await _refresh();
      return;
    }
    final res = await actions.startAdbPairing();
    if (!mounted) return;
    setState(() => _pairingStatus = res);
    if (res.hasDiscoveredPort) {
      final host = res.discoveredHost.isNotEmpty
          ? res.discoveredHost
          : '127.0.0.1';
      _hostController.text = host;
      _portController.text = '${res.discoveredPort}';
      dialogs.showBanner(
        l.adbPairNotificationDetected(host, res.discoveredPort),
        level: BannerLevel.success,
      );
    } else if (res.shown) {
      dialogs.showBanner(l.adbPairNotificationShown);
    }
  }

  Future<void> _setAdbTcpMode(bool enable) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    setState(() => _busy = true);
    try {
      final next = await plugin.setAdbTcpMode(enabled: enable);
      if (mounted) setState(() => _tetherStatus = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _submitCode({
    required String code,
    String? host,
    int? port,
  }) async {
    final l = context.appLocalizations;
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => _pairFeedback = l.adbPairInvalidCode);
      return false;
    }
    final actions = ref.read(systemActionProvider.notifier);
    setState(() {
      _pairing = true;
      _pairFeedback = null;
    });
    try {
      final res = await actions.submitAdbPairingCode(
        code: code,
        host: host,
        port: port,
      );
      if (!mounted) return false;
      setState(() {
        _pairFeedback = res.message.isNotEmpty ? res.message : null;
        if (res.status case final updated?) {
          _pairingStatus = updated;
        }
      });
      if (res.message.isNotEmpty) {
        dialogs.showBanner(
          res.message,
          level: res.ok ? BannerLevel.success : BannerLevel.error,
        );
      }
      if (res.ok) {
        _codeController.clear();
        await _refresh();
      }
      return res.ok;
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  Future<void> _checkRootAccess() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _checkingRoot) return;
    final l = context.appLocalizations;
    setState(() => _checkingRoot = true);
    try {
      final granted = await plugin.requestTetherRootAccess();
      if (!mounted) return;
      setState(() => _rootConfirmed = granted);
      dialogs.showBanner(
        granted ? l.privilegeCheckRootGranted : l.privilegeCheckRootDenied,
        level: granted ? BannerLevel.success : BannerLevel.warning,
      );
      if (granted) await _refresh();
    } finally {
      if (mounted) setState(() => _checkingRoot = false);
    }
  }

  Future<void> _autoGrantBankPermission() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _busy) return;
    setState(() => _busy = true);
    try {
      final res = await plugin.autoGrantBankPermissionViaAdb();
      if (!_bankStatus.hasUsageStatsPermission) {
        try {
          await plugin.grantBankUsageAccess();
        } catch (_) {}
      }
      if (!mounted) return;
      final msg = res.ok ? res.message : res.error;
      if (msg.isNotEmpty) {
        dialogs.showBanner(
          msg,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestLocationPermission() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (!system.isAndroid) {
      await plugin?.openAppSettings();
      return;
    }
    try {
      final res = await wifiSsidManager.requestPermission();
      if (res == WifiSsidPermission.permanentlyDenied) {
        await plugin?.openAppSettings();
      }
    } catch (_) {
      await plugin?.openAppSettings();
    }
    if (mounted) await _refresh();
  }

  List<Widget> _buildAdbBlocks(BuildContext context, bool hasRoot) {
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final adbSection = TetherAdbPairingSection(
      status: _tetherStatus,
      pairingStatus: _pairingStatus,
      pairing: _pairing,
      showManualPair: _showManualPair,
      pairFeedback: _pairFeedback,
      codeController: _codeController,
      hostController: _hostController,
      portController: _portController,
      onTogglePairingNotification: () =>
          unawaited(_togglePairingNotification()),
      onOpenWirelessDebugging: () =>
          unawaited(actions.openWirelessDebuggingSettings()),
      onToggleTcpMode: (v) => unawaited(_setAdbTcpMode(v)),
      onOpenDeveloperOptions: () => unawaited(actions.openDeveloperOptions()),
      onToggleManualPair: (v) => setState(() => _showManualPair = v),
      onSubmitManualPair: () => unawaited(
        _submitCode(
          code: _codeController.text.trim(),
          host: _hostController.text.trim(),
          port: int.tryParse(_portController.text.trim()),
        ),
      ),
    );
    if (!hasRoot) return [adbSection];
    return [
      generateSection(
        items: [
          ListItem(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(l.privilegeAdbCollapsedTitle),
            subtitle: Text(l.privilegeAdbCollapsedDesc),
            trailing: GlyphIcon(
              _showAdbWhenRooted ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
            ),
            onTap: () =>
                setState(() => _showAdbWhenRooted = !_showAdbWhenRooted),
          ),
        ],
      ),
      if (_showAdbWhenRooted) ...[
        const SizedBox(height: infoSectionSpacing),
        adbSection,
      ],
    ];
  }

  Widget _buildPrivilegeOverview() {
    final plugin = ref.read(mobileAppPluginProvider);
    Future<void> runAndRefresh(Future<Object?> Function() action) async {
      await action();
      if (mounted) await _refresh();
    }

    return SystemPrivilegeOverviewSection(
      tetherStatus: _tetherStatus,
      bankStatus: _bankStatus,
      rootConfirmed: _rootConfirmed,
      checkingRoot: _checkingRoot,
      grantingSpecial: _busy,
      hasLocationPermission: _hasLocationPermission,
      canInstallOta: _canInstallOta,
      onCheckRoot: () => unawaited(_checkRootAccess()),
      onAutoGrantSpecial: () => unawaited(_autoGrantBankPermission()),
      onRequestBattery: () => unawaited(
        runAndRefresh(() async => batteryOptimization?.requestIgnore()),
      ),
      onOpenNotifications: () =>
          unawaited(runAndRefresh(() async => plugin?.openAppSettings())),
      onOpenUsageAccess: () => unawaited(
        runAndRefresh(() async => plugin?.openUsageAccessSettings()),
      ),
      onRequestLocation: () => unawaited(_requestLocationPermission()),
      onOpenInstallOta: () => unawaited(
        runAndRefresh(() async => plugin?.openInstallPermissionSettings()),
      ),
      onOpenOemBg: () => unawaited(
        runAndRefresh(() async => plugin?.openOemBackgroundSettings()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final plugin = ref.read(mobileAppPluginProvider);
    final hasRoot =
        _rootConfirmed ||
        _tetherStatus.effectiveRootGranted ||
        _tetherStatus.privilegeMode == 'root';
    return Scaffold(
      title: l.adbSetupTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.update,
          isLoading: _loading,
          onPressed: _loading ? null : () => unawaited(_refresh()),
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
              sliver: SliverList.list(
                children: [
                  _buildPrivilegeOverview(),
                  const SizedBox(height: infoSectionSpacing),
                  ..._buildAdbBlocks(context, hasRoot),
                  if (!_bankStatus.hasWriteSecureSettings) ...[
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: l.bankPrivacyTitle,
                      items: [
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.key,
                            color: colors.warning,
                          ),
                          title: Text(l.bankPrivacyPermissionMissing),
                          subtitle: Text(l.adbSetupDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: _busy
                              ? null
                              : () => unawaited(_autoGrantBankPermission()),
                        ),
                      ],
                    ),
                    BankPrivacySetupSection(
                      status: _bankStatus,
                      disabled: _busy || _loading,
                      onRecheck: () => unawaited(_refresh()),
                    ),
                  ],
                  if (plugin != null) ...[
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: 'Shizuku',
                      last: true,
                      items: [
                        DetailRow(
                          title: l.status,
                          value: Text(
                            _tetherStatus.state.name,
                            style: AppTextStyle.subheadline.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                        ),
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.openExternal),
                          title: Text(l.shizukuOpenApp),
                          onTap: () => unawaited(plugin.openShizukuApp()),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
