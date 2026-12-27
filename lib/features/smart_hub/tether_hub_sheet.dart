import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_privacy_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_actions.dart';
import 'tether_hub_extras.dart';
import 'tether_hub_sections.dart';

typedef LanAddressesLoader = Future<List<String>> Function();

Future<void> showTetherHubSheet(
  BuildContext context, {
  LanAddressesLoader? loadLanAddresses,
  bool? showAndroidControls,
  WindowsHotspotBackend? windowsHotspotBackend,
  TetherShareMode? initialMode,
}) async {
  if (!canOpenSharingSheet()) return;
  markSharingSheetOpening();
  try {
    await showNestedSheet<void>(
      context,
      builder: (_) => TetherHubSheet(
        loadLanAddresses: loadLanAddresses,
        showAndroidControls: showAndroidControls,
        windowsHotspotBackend: windowsHotspotBackend,
        initialMode: initialMode,
      ),
    );
  } finally {
    finishSharingSheetOpenAttempt();
  }
}

class TetherHubSheet extends ConsumerStatefulWidget {
  const TetherHubSheet({
    super.key,
    this.loadLanAddresses,
    this.showAndroidControls,
    this.windowsHotspotBackend,
    this.initialMode,
  });

  final LanAddressesLoader? loadLanAddresses;
  final bool? showAndroidControls;
  final WindowsHotspotBackend? windowsHotspotBackend;
  final TetherShareMode? initialMode;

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
  var _queuedRefresh = false;
  var _toggling = false;
  ({TetherShareMode mode, bool active})? _pendingToggle;
  var _applyingLan = false;
  var _lanPermissionDenied = false;
  String? _applyError;
  var _checkingRoot = false;
  var _rootConfirmed = false;
  var _rootCheckEpoch = 0;
  var _lanToggleSeq = 0;
  bool? _vpnReadyConfirmed;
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
    beginSharingSheetMount();
    _selectedShareMode = widget.initialMode;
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
            _vpnReadyConfirmed = false;
            _clientClock.syncWithStatus(_status, rootActive: false);
          });
          unawaited(_refreshAndroidStatus());
        } else if (prev == false && next && mounted) {
          setState(() => _vpnReadyConfirmed = null);
          unawaited(_refreshAndroidStatus());
        }
      });
      ref.listenManual(runningVpnOptionsProvider, (prev, next) {
        if (prev?.enable != next?.enable && mounted) {
          setState(() => _vpnReadyConfirmed = null);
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
    _lanToggleSeq++;
    endSharingSheetMount();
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

  void _applyAndroidStatus(
    ShizukuTetherStatus next, {
    bool? rootActive,
    bool applyRootGranted = true,
  }) {
    _cachedAndroidStatus = next;
    _status = next;
    _loadingAndroid = false;
    _statusSyncedAt = DateTime.now();
    _liveExtraSecondsNotifier.value = 0;
    if (rootActive != null) _liveRootActive = rootActive;
    if (applyRootGranted) {
      if (next.rootGranted == true) {
        _rootConfirmed = true;
      } else if (next.rootGranted == false) {
        _rootConfirmed = false;
      }
    }
    _clientClock.syncWithStatus(next, rootActive: _liveRootActive == true);
  }

  Future<void> _refreshAndroidStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) {
      if (mounted && _loadingAndroid) {
        setState(() => _loadingAndroid = false);
      }
      return;
    }
    if (_refreshingAndroid) {
      _queuedRefresh = true;
      return;
    }
    _refreshingAndroid = true;
    final rootEpoch = _rootCheckEpoch;
    try {
      final snap = await fetchAndroidTetherSnapshot(
        plugin: plugin,
        actions: ref.read(systemActionProvider.notifier),
        fallbackPairing: _pairingStatus,
        isVpnStarted: ref.read(isStartProvider),
      );
      if (!mounted) return;
      setState(() {
        _applyAndroidStatus(
          snap.status,
          rootActive: snap.rootActive,
          applyRootGranted: rootEpoch == _rootCheckEpoch,
        );
        _vpnReadyConfirmed = snap.vpnReady;
        _pairingStatus = snap.pairingStatus;
        _bankPrivacy = snap.bankPrivacy;
        _lanGatewayIp = snap.gatewayIp;
        _lanPermissionDenied = snap.lanDenied;
      });
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(
            testtunActive: snap.status.active,
            rootActive: snap.rootActive,
          );
    } catch (_) {
      if (mounted && _loadingAndroid) {
        setState(() => _loadingAndroid = false);
      }
    } finally {
      _refreshingAndroid = false;
      if (_queuedRefresh && mounted) {
        _queuedRefresh = false;
        unawaited(_refreshAndroidStatus());
      }
    }
  }

  Future<void> _refreshAddresses({bool showLoading = false}) async {
    if (showLoading && mounted) setState(() => _loadingAddresses = true);
    final cleaned = await loadNormalizedLanAddresses(
      widget.loadLanAddresses ?? getLocalLanIpv4Addresses,
    );
    if (!mounted) return;
    final current = _selectedAddress;
    setState(() {
      _addresses = cleaned;
      _selectedAddress = (current != null && cleaned.contains(current))
          ? current
          : cleaned.firstOrNull;
      _loadingAddresses = false;
    });
  }

  Future<bool> _ensureVpnStartedForHotspot() =>
      ensureVpnStartedForHotspot(ref: ref, isMounted: () => mounted);

  Future<void> _startVpnWithErrorBanner() async {
    try {
      await _ensureVpnStartedForHotspot();
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    }
  }

  Future<void> _fixLocalNetworkPermission() async {
    final granted = await handleLocalNetworkFix(
      plugin: ref.read(mobileAppPluginProvider),
      l: context.appLocalizations,
      isMounted: () => mounted,
    );
    if (!mounted) return;
    setState(() => _lanPermissionDenied = !granted);
    if (granted) unawaited(_refreshAndroidStatus());
  }

  bool get _hasConflictingHotspotHook =>
      _status.waitHotspotArmed ||
      _status.waitHotspotPausedByBank ||
      _status.active ||
      _liveRootActive == true;

  Future<void> _disarmConflictingHotspotModesForProxy({
    bool showTip = true,
    bool clearAutoShare = true,
  }) => disarmConflictingHotspotModes(
    plugin: ref.read(mobileAppPluginProvider),
    isAndroidMode: _isAndroidMode,
    hasConflictingHook: _hasConflictingHotspotHook,
    clearAutoShare: clearAutoShare,
    autoShareEnabled: ref.read(autoShareOnVpnProvider),
    disableAutoShare: () =>
        ref.read(autoShareOnVpnProvider.notifier).value = false,
    disableRootShare: () {
      if (mounted) ref.read(rootHotspotShareProvider.notifier).value = false;
    },
    onDisarmed: (next) {
      if (!mounted) return;
      setState(() => _applyAndroidStatus(next, rootActive: false));
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: next.active, rootActive: false);
    },
    infoBanner: showTip && mounted
        ? context.appLocalizations.tetherSwitchedToProxyDisarmedTip
        : null,
  );

  Future<void> _toggleWaitHotspotMode(TetherShareMode mode, bool enable) async {
    final plugin = ref.read(mobileAppPluginProvider);
    final isRoot = mode == TetherShareMode.rootIptables;
    if (_toggling || plugin == null) return;
    final l = context.appLocalizations;
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _toggling = true;
      _pendingToggle = (mode: mode, active: enable);
    });
    try {
      final outcome = await executeWaitHotspotModeToggle(
        plugin: plugin,
        actions: ref.read(systemActionProvider.notifier),
        l: l,
        mode: mode,
        enable: enable,
        persistPreferredMode: () =>
            ref.read(tetherPreferredShareModeProvider.notifier).value =
                mode.name,
        isMounted: () => mounted,
      );
      if (outcome == null || !mounted) return;
      if (!outcome.armedOk) {
        setState(() => _applyAndroidStatus(outcome.status));
        dialogs.showBanner(outcome.errorMessage, level: BannerLevel.error);
        return;
      }
      if (isRoot) {
        rootNotifier.value = enable;
      } else if (enable) {
        rootNotifier.value = false;
      }
      setState(
        () => _applyAndroidStatus(outcome.status, rootActive: outcome.liveRoot),
      );
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(
            testtunActive: outcome.status.active,
            rootActive: outcome.liveRoot,
          );
      showWaitHotspotToggleBanner(
        l,
        enable: enable,
        isSharingNow: isRoot ? outcome.liveRoot : outcome.status.active,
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
      await executeStartSystemHotspotNow(
        plugin: plugin,
        ensureVpnStarted: _ensureVpnStartedForHotspot,
        isMounted: () => mounted,
        onStatus: (next) => setState(() => _applyAndroidStatus(next)),
        onRefresh: () => unawaited(_refreshAndroidStatus()),
      );
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  Future<bool> _prepareAndroidProxyLan(int mySeq) {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return Future.value(true);
    return prepareAndroidProxyLanToggle(
      plugin: plugin,
      l: context.appLocalizations,
      sdkInt: _status.sdkInt,
      lanPermissionDenied: _lanPermissionDenied,
      onFixLocalNetwork: _fixLocalNetworkPermission,
      onMarkLanDenied: () {
        if (mounted) setState(() => _lanPermissionDenied = true);
      },
      ensureVpnStarted: _ensureVpnStartedForHotspot,
      isVpnStarted: () => ref.read(isStartProvider),
      isCancelled: () =>
          !mounted ||
          mySeq != _lanToggleSeq ||
          (_selectedShareMode != null &&
              _selectedShareMode != TetherShareMode.proxyLan),
      onVpnReady: (ready) {
        if (mounted) setState(() => _vpnReadyConfirmed = ready);
      },
      persistProxyLanPreference: () =>
          ref.read(tetherPreferredShareModeProvider.notifier).value =
              TetherShareMode.proxyLan.name,
      disarmConflictingModes: () =>
          _disarmConflictingHotspotModesForProxy(showTip: false),
    );
  }

  Future<void> _toggleAllowLan(bool enable) async {
    if (_applyingLan) return;
    final configNotifier = ref.read(patchClashConfigProvider.notifier);
    final setupNotifier = ref.read(setupActionProvider.notifier);
    final mySeq = ++_lanToggleSeq;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _applyingLan = true;
      _pendingToggle = (mode: TetherShareMode.proxyLan, active: enable);
      _applyError = null;
    });
    try {
      await executeAllowLanToggle(
        l: context.appLocalizations,
        enable: enable,
        isAndroidMode: _isAndroidMode,
        previousAllowLan: ref.read(patchClashConfigProvider).allowLan,
        prepareAndroid: () => _prepareAndroidProxyLan(mySeq),
        setAllowLan: (v) =>
            configNotifier.update((state) => state.copyWith(allowLan: v)),
        isConfigMounted: () => configNotifier.isMounted,
        applyProfile: () =>
            setupNotifier.applyProfile(force: true, silence: true),
        startDesktopVpn: () => setupNotifier.setRunning(true),
        isVpnUpAfterApply: () => _isAndroidMode
            ? ref.read(isStartProvider) && _vpnReadyConfirmed == true
            : ref.read(isStartProvider),
        mixedPort: () => ref.read(patchClashConfigProvider).mixedPort,
        isMounted: () => mounted,
        onApplyError: (msg) => setState(() => _applyError = msg),
        onRefreshAndroid: () => unawaited(_refreshAndroidStatus()),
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
    setState(() => _checkingRoot = true);
    try {
      await executeRootAccessCheck(
        plugin: plugin,
        l: context.appLocalizations,
        isMounted: () => mounted,
        onResult: (granted) {
          _rootCheckEpoch++;
          setState(() => _rootConfirmed = granted);
        },
        onRefresh: () => unawaited(_refreshAndroidStatus()),
      );
    } finally {
      if (mounted) setState(() => _checkingRoot = false);
    }
  }

  Future<void> _hideDebugNow() => executeHideDebugNow(
    actions: ref.read(systemActionProvider.notifier),
    isMounted: () => mounted,
    onRefresh: () => unawaited(_refreshAndroidStatus()),
  );

  Future<void> _requestShizukuPermission() => executeShizukuPermissionRequest(
    plugin: ref.read(mobileAppPluginProvider),
    l: context.appLocalizations,
    refreshStatus: _refreshAndroidStatus,
    isMounted: () => mounted,
  );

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
    if (next != TetherShareMode.proxyLan) _lanToggleSeq++;
    setState(() => _selectedShareMode = next);
    ref.read(tetherPreferredShareModeProvider.notifier).value = next.name;
    unawaited(
      syncPreferredShareMode(ref.read(mobileAppPluginProvider), next.name),
    );
    final isProxy = next == TetherShareMode.proxyLan;
    final needsDisarm =
        isProxy ||
        (_status.waitHotspotArmed &&
            _status.waitHotspotMode != expectedNativeWaitMode(next)) ||
        _status.waitHotspotPausedByBank ||
        (next == TetherShareMode.rootIptables && _status.active) ||
        (next == TetherShareMode.autoTesttun && _liveRootActive == true);
    if (needsDisarm) {
      unawaited(
        _disarmConflictingHotspotModesForProxy(
          showTip: isProxy,
          clearAutoShare: isProxy,
        ),
      );
    }
  }

  void _handleFixRequirement(TetherRequirementId id, TetherShareMode mode) =>
      dispatchTetherRequirementFix(
        id: id,
        mode: mode,
        lanPermissionDenied: _lanPermissionDenied,
        plugin: ref.read(mobileAppPluginProvider),
        onFocusGuide: ({bool requiresAndroid11 = false}) =>
            _focusPermissionGuide(mode, requiresAndroid11: requiresAndroid11),
        onCheckRoot: () => unawaited(_checkRootAccess()),
        onOpenBankPrivacy: () => unawaited(() async {
          await showBankPrivacySheet(context);
          if (mounted) unawaited(_refreshAndroidStatus());
        }()),
        onStartVpn: () => unawaited(_startVpnWithErrorBanner()),
        onFixLocalNetwork: () => unawaited(_fixLocalNetworkPermission()),
      );

  void _focusPermissionGuide(
    TetherShareMode mode, {
    bool requiresAndroid11 = false,
  }) => focusTetherPermissionGuide(
    context: context,
    guideKey: _guideKey,
    mode: mode,
    sdkInt: _status.sdkInt,
    hasRoot: _hasRootBase,
    requiresAndroid11: requiresAndroid11,
  );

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
    final plugin = ref.watch(mobileAppPluginProvider);
    final data = buildTetherAndroidHubData(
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
      isAndroidWithPlugin: _isAndroidMode && plugin != null,
      vpnReadyConfirmed: _vpnReadyConfirmed,
      runningVpnEnable: ref.watch(runningVpnOptionsProvider)?.enable == true,
      mixedPort: mixedPort,
      hideIp: hideIp,
      lanPermissionDenied: _lanPermissionDenied,
    );
    final actions = ref.read(systemActionProvider.notifier);
    final isBusy = data.shareMode == TetherShareMode.proxyLan
        ? _applyingLan
        : _toggling;
    final prerequisites = buildTetherHubPrerequisites(
      context.appLocalizations,
      data: data,
      status: _status,
      bankPrivacy: _bankPrivacy,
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
        lanPermissionDenied: _lanPermissionDenied,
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
        onStartVpn: () => unawaited(_startVpnWithErrorBanner()),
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
