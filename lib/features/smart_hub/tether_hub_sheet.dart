import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_setup_sheet.dart';
import 'hotspot_automation_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_extras.dart';
import 'tether_hub_sections.dart';
import 'tether_mode_selector.dart';
import 'tether_permission_guide.dart';

typedef LanAddressesLoader = Future<List<String>> Function();

typedef _AndroidHubViewData = ({
  TetherShareMode shareMode,
  TetherModeAccess modeAccess,
  bool hasRoot,
  bool rootShare,
  bool allowLan,
  bool isVpnRunning,
  List<String> proxyAddresses,
  bool hasDetectedProxyAddress,
  String host,
  int mixedPort,
  bool hideIp,
});

Future<void> showTetherHubSheet(
  BuildContext context, {
  LanAddressesLoader? loadLanAddresses,
  bool? showAndroidControls,
  WindowsHotspotBackend? windowsHotspotBackend,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => TetherHubSheet(
      loadLanAddresses: loadLanAddresses,
      showAndroidControls: showAndroidControls,
      windowsHotspotBackend: windowsHotspotBackend,
    ),
  );
}

class TetherHubSheet extends ConsumerStatefulWidget {
  const TetherHubSheet({
    super.key,
    this.loadLanAddresses,
    this.showAndroidControls,
    this.windowsHotspotBackend,
  });

  final LanAddressesLoader? loadLanAddresses;
  final bool? showAndroidControls;
  final WindowsHotspotBackend? windowsHotspotBackend;

  @override
  ConsumerState<TetherHubSheet> createState() => _TetherHubSheetState();
}

class _TetherHubSheetState extends ConsumerState<TetherHubSheet> {
  static ShizukuTetherStatus? _cachedAndroidStatus;

  late final ScrollController _controller;
  final _guideKey = GlobalKey();
  final _liveExtraSecondsNotifier = ValueNotifier<int>(0);
  final TetherClientClockTracker _clientClock = TetherClientClockTracker();

  late ShizukuTetherStatus _status =
      _cachedAndroidStatus ?? const ShizukuTetherStatus.unsupported();
  AdbPairingStatus _pairingStatus = const AdbPairingStatus.unsupported();
  BankPrivacyStatus? _bankPrivacy;
  String _lanGatewayIp = '';
  List<String> _addresses = const [];
  String? _selectedAddress;

  late var _loadingAndroid = _cachedAndroidStatus == null;
  var _loadingAddresses = true;
  var _refreshingAndroid = false;
  var _toggling = false;
  ({TetherShareMode mode, bool active})? _pendingToggle;
  var _applyingLan = false;
  String? _applyError;
  var _busyRoot = false;
  var _checkingRoot = false;
  var _rootConfirmed = false;
  bool? _liveRootActive;
  TetherShareMode? _selectedShareMode;

  DateTime _statusSyncedAt = DateTime.now();
  Timer? _clientPollTimer;
  Timer? _liveClockTimer;

  bool get _isAndroidMode =>
      widget.showAndroidControls ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    if (_isAndroidMode) {
      ref.listenManual(isStartProvider, (prev, next) {
        if (prev == true && !next && mounted) {
          setState(() {
            _liveRootActive = false;
            _clientClock.syncWithStatus(_status, rootActive: false);
          });
          unawaited(_refreshAndroidStatus());
        }
      });
      unawaited(_refreshAndroidStatus());
      unawaited(_refreshAddresses());
      _clientPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (mounted &&
            !_toggling &&
            !_refreshingAndroid &&
            ref.read(appVisibleProvider) &&
            (ModalRoute.of(context)?.isCurrent ?? true)) {
          unawaited(_refreshAndroidStatus());
        }
      });
      _liveClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted ||
            (!_status.active &&
                (!ref.read(isStartProvider) || _liveRootActive != true)) ||
            _toggling ||
            !ref.read(appVisibleProvider) ||
            ModalRoute.of(context)?.isCurrent == false) {
          return;
        }
        final elapsed = DateTime.now()
            .difference(_statusSyncedAt)
            .inSeconds
            .clamp(0, 60);
        if (elapsed != _liveExtraSecondsNotifier.value) {
          _liveExtraSecondsNotifier.value = elapsed;
        }
      });
    } else {
      _loadingAndroid = false;
      unawaited(_refreshAddresses());
    }
  }

  @override
  void dispose() {
    _clientPollTimer?.cancel();
    _liveClockTimer?.cancel();
    _liveExtraSecondsNotifier.dispose();
    _controller.dispose();
    super.dispose();
  }

  bool get _hasRootBase =>
      _rootConfirmed ||
      _status.rootAvailable ||
      _status.privilegeMode == 'root';

  void _finishModeToggle(TetherShareMode mode) {
    if (!mounted) return;
    setState(() {
      switch (mode) {
        case TetherShareMode.autoTesttun:
          _toggling = false;
        case TetherShareMode.rootIptables:
          _busyRoot = false;
        case TetherShareMode.proxyLan:
          _applyingLan = false;
      }
      if (_pendingToggle?.mode == mode) _pendingToggle = null;
    });
  }

  void _applyAndroidStatus(ShizukuTetherStatus next, {bool? rootActive}) {
    _cachedAndroidStatus = next;
    _status = next;
    _loadingAndroid = false;
    _statusSyncedAt = DateTime.now();
    _liveExtraSecondsNotifier.value = 0;
    if (rootActive != null) _liveRootActive = rootActive;
    if (next.rootAvailable || next.privilegeMode == 'root') {
      _rootConfirmed = true;
    }
    _clientClock.syncWithStatus(next, rootActive: _liveRootActive == true);
  }

  Future<void> _refreshAndroidStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _refreshingAndroid) {
      if (mounted && _loadingAndroid) {
        setState(() => _loadingAndroid = false);
      }
      return;
    }
    _refreshingAndroid = true;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final (next, bank, gatewayIp, rootActive) = await (
        plugin.getShizukuTetherStatus(),
        actions.getBankPrivacyStatus(),
        plugin.getHotspotLanGatewayIp(),
        actions.isRootHotspotActive(),
      ).wait;
      AdbPairingStatus pairing = _pairingStatus;
      try {
        pairing = await actions.getAdbPairingStatus();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _applyAndroidStatus(next, rootActive: rootActive);
        _pairingStatus = pairing;
        _bankPrivacy = bank;
        _lanGatewayIp = gatewayIp;
      });
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: next.active, rootActive: rootActive);
    } catch (_) {
      if (mounted && _loadingAndroid) {
        setState(() => _loadingAndroid = false);
      }
    } finally {
      _refreshingAndroid = false;
    }
  }

  Future<void> _refreshAddresses({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() => _loadingAddresses = true);
    }
    final loader = widget.loadLanAddresses ?? getLocalLanIpv4Addresses;
    List<String> raw;
    try {
      raw = await loader();
    } catch (_) {
      raw = const [];
    }
    if (!mounted) return;
    final cleaned = normalizeLanAddressList(raw);
    final current = _selectedAddress;
    setState(() {
      _addresses = cleaned;
      _selectedAddress = (current != null && cleaned.contains(current))
          ? current
          : cleaned.firstOrNull;
      _loadingAddresses = false;
    });
  }

  Future<bool> _ensureVpnStartedForHotspot() async {
    final wasVpnEnabled = ref.read(vpnSettingProvider).enable;
    if (!wasVpnEnabled) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(enable: true));
      final shared = ref.read(sharedStateProvider);
      await preferences.saveShareState(shared);
      await service?.syncState(shared.needSyncSharedState);
      if (!mounted) return false;
    }
    if (!ref.read(isStartProvider) ||
        ref.read(coreStatusProvider) != CoreStatus.connected) {
      await ref.read(setupActionProvider.notifier).setRunning(true);
    } else if (!wasVpnEnabled) {
      await ref.read(setupActionProvider.notifier).restartVpn();
    }
    return mounted;
  }

  Future<void> _toggleHotspot(bool enable) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_toggling || plugin == null) return;
    final l = context.appLocalizations;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _toggling = true;
      _pendingToggle = (mode: TetherShareMode.autoTesttun, active: enable);
    });
    try {
      if (!enable) {
        final stopped = await plugin.stopShizukuTether();
        if (mounted) {
          setState(() => _applyAndroidStatus(stopped));
          ref
              .read(tetherHotspotLiveStateProvider.notifier)
              .update(testtunActive: stopped.active);
        }
        return;
      }
      final includeUsb = ref.read(tetherIncludeUsbProvider);
      if (!await _ensureVpnStartedForHotspot()) return;
      final res = await plugin.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
        setState(() => _applyAndroidStatus(res.status!, rootActive: false));
        ref
            .read(tetherHotspotLiveStateProvider.notifier)
            .update(testtunActive: res.status!.active, rootActive: false);
      } else {
        await _refreshAndroidStatus();
        if (!mounted) return;
        final msg = res.error == 'vpn_not_running'
            ? l.tetherVpnRequired
            : (res.message.isNotEmpty ? res.message : l.hotspotRootFailed);
        dialogs.showBanner(msg, level: BannerLevel.error);
      }
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      _finishModeToggle(TetherShareMode.autoTesttun);
    }
  }

  Future<void> _toggleAllowLan(bool enable) async {
    if (_applyingLan) return;
    final l = context.appLocalizations;
    final configNotifier = ref.read(patchClashConfigProvider.notifier);
    final setupNotifier = ref.read(setupActionProvider.notifier);
    final previous = ref.read(patchClashConfigProvider).allowLan;
    void rollback() {
      if (configNotifier.isMounted) {
        configNotifier.update((state) => state.copyWith(allowLan: previous));
      }
    }

    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _applyingLan = true;
      _pendingToggle = (mode: TetherShareMode.proxyLan, active: enable);
      _applyError = null;
    });
    try {
      configNotifier.update((state) => state.copyWith(allowLan: enable));
      final applied = await setupNotifier.applyProfile(
        force: true,
        silence: true,
      );
      if (!applied) {
        rollback();
        if (!mounted) return;
        setState(() => _applyError = l.tetherAllowLanApplyError);
        return;
      }
      if (!mounted) return;
      if (enable && !ref.read(isStartProvider)) {
        if (_isAndroidMode) {
          if (!await _ensureVpnStartedForHotspot()) return;
        } else {
          await setupNotifier.setRunning(true);
          if (!mounted) return;
        }
      }
      final vpnUp = ref.read(isStartProvider);
      if (enable && !vpnUp) {
        final port = ref.read(patchClashConfigProvider).mixedPort;
        dialogs.showBanner(
          l.tetherProxyVpnOffSubtitle(port),
          level: BannerLevel.warning,
        );
      } else {
        dialogs.showBanner(
          enable ? l.tetherAllowLanEnabledTip : l.tetherAllowLanDisabledTip,
          level: enable ? BannerLevel.success : BannerLevel.info,
        );
      }
      if (_isAndroidMode) unawaited(_refreshAndroidStatus());
    } catch (error) {
      rollback();
      if (!mounted) return;
      final detail = compactError(error);
      setState(
        () =>
            _applyError = detail.isEmpty ? l.tetherAllowLanApplyError : detail,
      );
    } finally {
      _finishModeToggle(TetherShareMode.proxyLan);
    }
  }

  Future<void> _toggleRootHotspot(bool enable) async {
    if (_busyRoot) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _busyRoot = true;
      _pendingToggle = (mode: TetherShareMode.rootIptables, active: enable);
    });
    try {
      if (!enable) {
        await actions.setRootHotspotShare(false);
        rootNotifier.value = false;
        if (mounted) {
          setState(() {
            _liveRootActive = false;
            _clientClock.syncWithStatus(_status, rootActive: false);
          });
          ref
              .read(tetherHotspotLiveStateProvider.notifier)
              .update(rootActive: false);
        }
        return;
      }
      if (!await _ensureVpnStartedForHotspot()) return;
      final ok = await actions.setRootHotspotShare(true);
      rootNotifier.value = ok;
      if (!mounted) return;
      setState(() => _liveRootActive = ok);
      ref.read(tetherHotspotLiveStateProvider.notifier).update(rootActive: ok);
      unawaited(_refreshAndroidStatus());
      dialogs.showBanner(
        ok ? l.hotspotRootEnabledTip : l.hotspotRootFailed,
        level: ok ? BannerLevel.success : BannerLevel.error,
      );
    } finally {
      _finishModeToggle(TetherShareMode.rootIptables);
    }
  }

  Future<void> _setAdbTcpMode(bool enable) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    final next = await plugin.setAdbTcpMode(enabled: enable);
    if (mounted) setState(() => _applyAndroidStatus(next));
  }

  Future<void> _checkRootAccess() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _checkingRoot) return;
    final l = context.appLocalizations;
    setState(() => _checkingRoot = true);
    try {
      final granted = await plugin.hasRootAccess();
      if (!mounted) return;
      setState(() => _rootConfirmed = granted);
      dialogs.showBanner(
        granted ? l.privilegeCheckRootGranted : l.privilegeCheckRootDenied,
        level: granted ? BannerLevel.success : BannerLevel.warning,
      );
      if (granted) unawaited(_refreshAndroidStatus());
    } finally {
      if (mounted) setState(() => _checkingRoot = false);
    }
  }

  Future<void> _hideDebugNow() async {
    final res = await ref
        .read(systemActionProvider.notifier)
        .enableBankPrivacy(mode: 'debug_only', persistMode: false);
    if (!mounted) return;
    unawaited(_refreshAndroidStatus());
    final msg = res.ok ? res.message : res.error;
    if (msg.isNotEmpty) {
      dialogs.showBanner(
        msg,
        level: res.ok ? BannerLevel.success : BannerLevel.warning,
      );
    }
  }

  Future<void> _requestShizukuPermission() async {
    final plugin = ref.read(mobileAppPluginProvider);
    final l = context.appLocalizations;
    final granted = await plugin?.requestShizukuPermission() ?? false;
    await _refreshAndroidStatus();
    if (mounted && !granted) {
      dialogs.showBanner(
        l.shizukuStateNoPermission,
        level: BannerLevel.warning,
      );
    }
  }

  Future<void> _setKillSwitch(bool enabled) async {
    final next = await ref
        .read(mobileAppPluginProvider)
        ?.setTetherStrictKillSwitch(enabled: enabled);
    if (mounted && next != null) setState(() => _applyAndroidStatus(next));
  }

  void _onStatusUpdated(ShizukuTetherStatus next) {
    if (mounted) setState(() => _applyAndroidStatus(next));
  }

  void _selectShareMode(TetherShareMode next) {
    setState(() => _selectedShareMode = next);
    ref.read(tetherPreferredShareModeProvider.notifier).value = next.name;
  }

  void _focusPermissionGuide(
    TetherShareMode mode, {
    bool requiresAndroid11 = false,
  }) {
    if (_guideKey.currentContext case final guideCtx?) {
      unawaited(
        Scrollable.ensureVisible(
          guideCtx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
      );
    }
    dialogs.showBanner(
      resolveTetherPermissionHint(
        context.appLocalizations,
        mode: mode,
        sdkInt: _status.sdkInt,
        hasRoot: _hasRootBase,
        requiresAndroid11: requiresAndroid11,
      ),
      level: BannerLevel.warning,
    );
  }

  Future<void> _toggleSelectedMode(TetherShareMode mode, bool enable) =>
      switch (mode) {
        TetherShareMode.autoTesttun => _toggleHotspot(enable),
        TetherShareMode.rootIptables => _toggleRootHotspot(enable),
        TetherShareMode.proxyLan => _toggleAllowLan(enable),
      };

  Widget _buildAndroidGuideWidget(
    BuildContext context,
    _AndroidHubViewData data,
  ) {
    final plugin = ref.read(mobileAppPluginProvider);
    return KeyedSubtree(
      key: _guideKey,
      child: TetherContextualGuideCard(
        shareMode: data.shareMode,
        status: _status,
        pairingStatus: _pairingStatus,
        hasRoot: data.hasRoot,
        checkingRoot: _checkingRoot,
        loadingStatus: _loadingAndroid && _cachedAndroidStatus == null,
        proxyHost: data.host,
        mixedPort: data.mixedPort,
        hideIp: data.hideIp,
        onSelectMode: _selectShareMode,
        onPairingStatusChanged: (next) => setState(() => _pairingStatus = next),
        onRefreshStatus: _refreshAndroidStatus,
        onToggleTcpMode: (v) => unawaited(_setAdbTcpMode(v)),
        onRequestShizukuPermission: () =>
            unawaited(_requestShizukuPermission()),
        onOpenShizukuApp: () => unawaited(plugin?.openShizukuApp()),
        onCheckRoot: () => unawaited(_checkRootAccess()),
        onOpenFullPermissions: () => unawaited(() async {
          await showAdbSetupSheet(context);
          if (mounted) unawaited(_refreshAndroidStatus());
        }()),
        onOpenSystemTethering: () => unawaited(plugin?.openTetheringSettings()),
      ),
    );
  }

  List<Widget> _buildAndroidHeroAndFooter(
    BuildContext context,
    _AndroidHubViewData data,
  ) {
    final autoShare = ref.watch(autoShareOnVpnProvider);
    final includeUsb = ref.watch(tetherIncludeUsbProvider);
    final actions = ref.read(systemActionProvider.notifier);
    final plugin = ref.read(mobileAppPluginProvider);
    final isBusy = switch (data.shareMode) {
      TetherShareMode.autoTesttun => _toggling,
      TetherShareMode.rootIptables => _busyRoot,
      TetherShareMode.proxyLan => _applyingLan,
    };
    final modePending = _pendingToggle?.mode == data.shareMode
        ? _pendingToggle?.active
        : null;

    return [
      TetherHotspotHeroSection(
        status: _status,
        shareMode: data.shareMode,
        modeAccess: data.modeAccess,
        hasRoot: data.hasRoot,
        rootIptablesActive: data.rootShare,
        allowLan: data.allowLan,
        isVpnRunning: data.isVpnRunning,
        proxyHost: data.host,
        mixedPort: data.mixedPort,
        hideIp: data.hideIp,
        toggling: isBusy,
        pendingActive: modePending,
        autoShare: autoShare,
        includeUsb: includeUsb,
        liveExtraSeconds: _liveExtraSecondsNotifier,
        onToggleHotspot: (v) =>
            unawaited(_toggleSelectedMode(data.shareMode, v)),
        onRequestModePermission: ({bool requiresAndroid11 = false}) =>
            _focusPermissionGuide(
              data.shareMode,
              requiresAndroid11: requiresAndroid11,
            ),
        onToggleAutoShare: (v) =>
            ref.read(autoShareOnVpnProvider.notifier).value = v,
        onToggleIncludeUsb: (v) =>
            ref.read(tetherIncludeUsbProvider.notifier).value = v,
        onToggleKillSwitch: (v) => unawaited(_setKillSwitch(v)),
        onOpenHotspotQr: () => unawaited(showHotspotQrSheet(context)),
        onOpenSystemTethering: () => unawaited(plugin?.openTetheringSettings()),
        onOpenAutomation: () => unawaited(
          showNestedSheet<void>(
            context,
            builder: (_) => HotspotAutomationSheet(
              initialConfig: _status.automationConfig,
              onStatusUpdated: _onStatusUpdated,
            ),
          ),
        ),
      ),
      TetherAndroidFooterSections(
        shareMode: data.shareMode,
        status: _status,
        allowLan: data.allowLan,
        isVpnRunning: data.isVpnRunning,
        rootShare: data.rootShare,
        liveRootActive: data.isVpnRunning && _liveRootActive == true,
        hasDetectedProxyAddress: data.hasDetectedProxyAddress,
        applyError: _applyError,
        proxyAddresses: data.proxyAddresses,
        host: data.host,
        mixedPort: data.mixedPort,
        hideIp: data.hideIp,
        bankPrivacy: _bankPrivacy,
        liveExtraSeconds: _liveExtraSecondsNotifier,
        liveClientExtraSeconds: _clientClock.extraSecondsFor,
        onSelectAddress: (ip) => setState(() => _selectedAddress = ip),
        onOpenSystemTethering: () => unawaited(plugin?.openTetheringSettings()),
        onHideDebugNow: () => unawaited(_hideDebugNow()),
        onStartVpn: () => unawaited(_ensureVpnStartedForHotspot()),
        onStatusUpdated: _onStatusUpdated,
        onRefreshAndroidStatus: _refreshAndroidStatus,
        onOpenDeveloperOptions: () => unawaited(actions.openDeveloperOptions()),
        onOpenOemBackgroundSettings: actions.openOemBackgroundSettings,
      ),
    ];
  }

  List<Widget> _buildAndroidSlivers(
    BuildContext context, {
    required bool allowLan,
    required bool isVpnRunning,
    required int mixedPort,
    required bool hideIp,
  }) {
    final savedRoot = ref.watch(rootHotspotShareProvider);
    final preferredRaw = ref.watch(tetherPreferredShareModeProvider);
    final rootShare = isVpnRunning && (_liveRootActive ?? savedRoot);
    final proxyAddresses = mergeAndroidProxyAddresses(
      lanGatewayIp: _lanGatewayIp,
      localIp: ref.watch(localIpProvider),
      addresses: _addresses,
    );
    final host =
        (_selectedAddress != null && proxyAddresses.contains(_selectedAddress))
        ? _selectedAddress!
        : (proxyAddresses.firstOrNull ?? '192.168.43.1');
    final hasRoot = _hasRootBase || rootShare;
    final shareMode =
        _selectedShareMode ??
        resolveDefaultTetherShareMode(
          hasRoot: hasRoot,
          sdkInt: _status.sdkInt,
          testtunActive: _status.active,
          rootIptablesActive: rootShare,
          preferredMode: parseTetherShareMode(preferredRaw),
        );
    final data = (
      shareMode: shareMode,
      modeAccess: resolveTetherModeAccess(
        shareMode,
        status: _status,
        hasRoot: hasRoot,
      ),
      hasRoot: hasRoot,
      rootShare: rootShare,
      allowLan: allowLan,
      isVpnRunning: isVpnRunning,
      proxyAddresses: proxyAddresses,
      hasDetectedProxyAddress: proxyAddresses.isNotEmpty,
      host: host,
      mixedPort: mixedPort,
      hideIp: hideIp,
    );

    return [
      TetherModeSelectorSection(
        status: _status,
        selectedMode: shareMode,
        hasRoot: hasRoot,
        rootIptablesActive: rootShare,
        allowLan: allowLan,
        isVpnRunning: isVpnRunning,
        onSelectMode: _selectShareMode,
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildAndroidGuideWidget(context, data),
      const SizedBox(height: infoSectionSpacing),
      ..._buildAndroidHeroAndFooter(context, data),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final isVpnRunning = ref.watch(isStartProvider);
    final allowLan = ref.watch(
      patchClashConfigProvider.select((state) => state.allowLan),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final androidMode =
        widget.showAndroidControls ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    final isLoading = androidMode ? _loadingAndroid : _loadingAddresses;
    final activeIp = _selectedAddress ?? _addresses.firstOrNull;

    return Scaffold(
      title: l.tetherHubTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: androidMode ? l.appTrafficRefresh : l.tetherRefreshIp,
          isLoading: isLoading,
          onPressed: isLoading
              ? null
              : () => unawaited(
                  androidMode
                      ? Future.wait([
                          _refreshAndroidStatus(),
                          _refreshAddresses(),
                        ])
                      : _refreshAddresses(showLoading: true),
                ),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: androidMode
                    ? context.sectionsTopPadding
                    : context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: androidMode
                    ? _buildAndroidSlivers(
                        context,
                        allowLan: allowLan,
                        isVpnRunning: isVpnRunning,
                        mixedPort: mixedPort,
                        hideIp: hideIp,
                      )
                    : [
                        TetherHubWindowsSection(
                          backend: widget.windowsHotspotBackend,
                        ),
                        TetherDesktopLanSections(
                          loadingAddresses: _loadingAddresses,
                          allowLan: allowLan,
                          isVpnRunning: isVpnRunning,
                          applyingLan: _applyingLan,
                          applyError: _applyError,
                          addresses: _addresses,
                          activeIp: activeIp,
                          mixedPort: mixedPort,
                          onToggleAllowLan: (v) =>
                              unawaited(_toggleAllowLan(v)),
                          onSelectAddress: (ip) =>
                              setState(() => _selectedAddress = ip),
                          onOpenQr: (host, port) => unawaited(
                            showHotspotQrSheet(context, host: host, port: port),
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
