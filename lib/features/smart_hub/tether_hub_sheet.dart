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

import 'bank_privacy_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_extras.dart';
import 'tether_hub_sections.dart';

typedef LanAddressesLoader = Future<List<String>> Function();

bool _sharingSheetOpen = false;

Future<void> showTetherHubSheet(
  BuildContext context, {
  LanAddressesLoader? loadLanAddresses,
  bool? showAndroidControls,
  WindowsHotspotBackend? windowsHotspotBackend,
}) async {
  if (_sharingSheetOpen) return;
  _sharingSheetOpen = true;
  try {
    await showNestedSheet<void>(
      context,
      builder: (_) => TetherHubSheet(
        loadLanAddresses: loadLanAddresses,
        showAndroidControls: showAndroidControls,
        windowsHotspotBackend: windowsHotspotBackend,
      ),
    );
  } finally {
    _sharingSheetOpen = false;
  }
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
  var _lanPermissionDenied = false;
  String? _applyError;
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
      ref.listenManual(appVisibleProvider, (prev, next) {
        if (prev == false && next && !_toggling && !_applyingLan) {
          unawaited(_refreshAndroidStatus());
          unawaited(_refreshAddresses());
        }
      });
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
      _status.effectiveRootGranted ||
      _status.privilegeMode == 'root';

  void _finishModeToggle(TetherShareMode mode) {
    if (!mounted) return;
    setState(() {
      if (mode == TetherShareMode.proxyLan) {
        _applyingLan = false;
      } else {
        _toggling = false;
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
    if (next.rootGranted == true) {
      _rootConfirmed = true;
    } else if (next.rootGranted == false) {
      _rootConfirmed = false;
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
      var lanDenied = false;
      if (next.sdkInt >= 37) {
        try {
          lanDenied = !await plugin.hasLocalNetworkPermission();
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _applyAndroidStatus(next, rootActive: rootActive);
        _pairingStatus = pairing;
        _bankPrivacy = bank;
        _lanGatewayIp = gatewayIp;
        _lanPermissionDenied = lanDenied;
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

  bool get _hasConflictingHotspotHook =>
      _status.waitHotspotArmed ||
      _status.waitHotspotPausedByBank ||
      _status.active ||
      _liveRootActive == true;

  Future<bool> _disarmConflictingHotspotModesForProxy({
    bool showTip = true,
  }) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (!_isAndroidMode || plugin == null) return false;
    if (ref.read(autoShareOnVpnProvider)) {
      ref.read(autoShareOnVpnProvider.notifier).value = false;
    }
    if (!_hasConflictingHotspotHook) return false;
    try {
      final next = await plugin.setWaitHotspotMode(enabled: false, mode: '');
      if (!mounted) return true;
      ref.read(rootHotspotShareProvider.notifier).value = false;
      setState(() => _applyAndroidStatus(next, rootActive: false));
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: next.active, rootActive: false);
      if (showTip) {
        dialogs.showBanner(
          context.appLocalizations.tetherSwitchedToProxyDisarmedTip,
          level: BannerLevel.info,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _toggleWaitHotspotMode(TetherShareMode mode, bool enable) async {
    final plugin = ref.read(mobileAppPluginProvider);
    final isRoot = mode == TetherShareMode.rootIptables;
    if (_toggling || plugin == null) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _toggling = true;
      _pendingToggle = (mode: mode, active: enable);
    });
    try {
      if (enable) {
        ref.read(tetherPreferredShareModeProvider.notifier).value = mode.name;
      }
      final nativeMode = isRoot ? 'root_iptables' : 'auto_testtun';
      final next = await plugin.setWaitHotspotMode(
        enabled: enable,
        mode: nativeMode,
      );
      final armed = next.waitHotspotArmed && next.waitHotspotMode == nativeMode;
      if (enable && !armed && next.lastError.isNotEmpty) {
        if (!mounted) return;
        setState(() => _applyAndroidStatus(next));
        dialogs.showBanner(next.lastError, level: BannerLevel.error);
        return;
      }
      final liveRoot = isRoot && enable
          ? await actions.isRootHotspotActive()
          : false;
      if (isRoot) {
        rootNotifier.value = enable;
      } else if (enable) {
        rootNotifier.value = false;
      }
      if (!mounted) return;
      setState(() => _applyAndroidStatus(next, rootActive: liveRoot));
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: next.active, rootActive: liveRoot);
      final isSharingNow = isRoot ? liveRoot : next.active;
      dialogs.showBanner(
        !enable
            ? l.tetherWaitHotspotDisabledTip
            : (isSharingNow
                  ? l.tetherWaitHotspotSharingTip
                  : l.tetherWaitHotspotArmedTip),
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      _finishModeToggle(mode);
    }
  }

  Future<void> _startSystemHotspotNow() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_toggling || plugin == null) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _toggling = true);
    try {
      if (!await _ensureVpnStartedForHotspot()) return;
      final next = await plugin.startSystemHotspotNow();
      if (!mounted) return;
      setState(() => _applyAndroidStatus(next));
      if (!next.wifiHotspotActive && next.lastError.isNotEmpty) {
        dialogs.showBanner(next.lastError, level: BannerLevel.error);
      }
      unawaited(_refreshAndroidStatus());
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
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
      if (enable && _isAndroidMode) {
        ref.read(tetherPreferredShareModeProvider.notifier).value =
            TetherShareMode.proxyLan.name;
        await _disarmConflictingHotspotModesForProxy(showTip: false);
        if (!mounted) return;
      }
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
    if (next == TetherShareMode.proxyLan) {
      unawaited(_disarmConflictingHotspotModesForProxy());
    }
  }

  void _handleFixRequirement(TetherRequirementId id, TetherShareMode mode) {
    final plugin = ref.read(mobileAppPluginProvider);
    switch (id) {
      case TetherRequirementId.sdk11:
        _focusPermissionGuide(mode, requiresAndroid11: true);
      case TetherRequirementId.privilege:
        _focusPermissionGuide(mode);
      case TetherRequirementId.rootAccess:
        _focusPermissionGuide(mode);
        unawaited(_checkRootAccess());
      case TetherRequirementId.bankPrivacy:
        unawaited(() async {
          await showBankPrivacySheet(context);
          if (mounted) unawaited(_refreshAndroidStatus());
        }());
      case TetherRequirementId.vpnRunning:
        unawaited(_ensureVpnStartedForHotspot());
      case TetherRequirementId.lanOrHotspot:
        if (_lanPermissionDenied) {
          unawaited(() async {
            final granted =
                await plugin?.requestLocalNetworkPermission() ?? false;
            if (mounted) {
              setState(() => _lanPermissionDenied = !granted);
              if (granted) unawaited(_refreshAndroidStatus());
            }
          }());
        } else {
          unawaited(plugin?.openTetheringSettings());
        }
    }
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
        TetherShareMode.autoTesttun ||
        TetherShareMode.rootIptables => _toggleWaitHotspotMode(mode, enable),
        TetherShareMode.proxyLan => _toggleAllowLan(enable),
      };

  List<Widget> _buildAndroidSlivers(
    BuildContext context, {
    required bool allowLan,
    required bool isVpnRunning,
    required int mixedPort,
    required bool hideIp,
  }) {
    final data = resolveTetherAndroidHubViewData(
      status: _status,
      hasRootBase: _hasRootBase,
      liveRootActive: _liveRootActive,
      savedRoot: ref.watch(rootHotspotShareProvider),
      preferredRaw: ref.watch(tetherPreferredShareModeProvider),
      selectedShareMode: _selectedShareMode,
      lanGatewayIp: _lanGatewayIp,
      localIp: ref.watch(localIpProvider),
      addresses: _addresses,
      selectedAddress: _selectedAddress,
      allowLan: allowLan,
      isVpnRunning: isVpnRunning,
      mixedPort: mixedPort,
      hideIp: hideIp,
    );
    final actions = ref.read(systemActionProvider.notifier);
    final plugin = ref.read(mobileAppPluginProvider);
    final isBusy = data.shareMode == TetherShareMode.proxyLan
        ? _applyingLan
        : _toggling;
    final prerequisites = evaluateTetherModePrerequisites(
      context.appLocalizations,
      mode: data.shareMode,
      status: _status,
      access: data.modeAccess,
      hasRoot: data.hasRoot,
      isVpnRunning: data.isVpnRunning,
      bankPrivacy: _bankPrivacy,
      proxyEndpoint: formatProxyEndpointLabel(
        host: data.host,
        port: data.mixedPort,
        hideIp: data.hideIp,
      ),
      hasDetectedProxyAddress: data.hasDetectedProxyAddress,
      lanPermissionDenied: _lanPermissionDenied,
    );

    return [
      TetherAndroidHubContent(
        guideKey: _guideKey,
        data: data,
        status: _status,
        pairingStatus: _pairingStatus,
        bankPrivacy: _bankPrivacy,
        prerequisites: prerequisites,
        checkingRoot: _checkingRoot,
        loadingStatus: _loadingAndroid && _cachedAndroidStatus == null,
        isBusy: isBusy,
        pendingActive: _pendingToggle?.mode == data.shareMode
            ? _pendingToggle?.active
            : null,
        autoShare: ref.watch(autoShareOnVpnProvider),
        includeUsb: ref.watch(tetherIncludeUsbProvider),
        liveRootActive: data.isVpnRunning && _liveRootActive == true,
        applyError: _applyError,
        liveExtraSeconds: _liveExtraSecondsNotifier,
        liveClientExtraSeconds: _clientClock.extraSecondsFor,
        onSelectMode: _selectShareMode,
        onPairingStatusChanged: (next) => setState(() => _pairingStatus = next),
        onRefreshAndroidStatus: _refreshAndroidStatus,
        onToggleTcpMode: (v) => unawaited(_setAdbTcpMode(v)),
        onRequestShizukuPermission: () =>
            unawaited(_requestShizukuPermission()),
        onOpenShizukuApp: () => unawaited(plugin?.openShizukuApp()),
        onCheckRoot: () => unawaited(_checkRootAccess()),
        onOpenSystemTethering: () => unawaited(plugin?.openTetheringSettings()),
        onFixRequirement: (id) => _handleFixRequirement(id, data.shareMode),
        onToggleHotspot: (v) =>
            unawaited(_toggleSelectedMode(data.shareMode, v)),
        onStartSystemHotspotNow: () => unawaited(_startSystemHotspotNow()),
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
        onSelectAddress: (ip) => setState(() => _selectedAddress = ip),
        onHideDebugNow: () => unawaited(_hideDebugNow()),
        onStartVpn: () => unawaited(_ensureVpnStartedForHotspot()),
        onStatusUpdated: _onStatusUpdated,
        onOpenDeveloperOptions: () => unawaited(actions.openDeveloperOptions()),
        onOpenOemBackgroundSettings: actions.openOemBackgroundSettings,
      ),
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
                top: context.contentTopPadding,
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
