import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/battery.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_setup_sheet.dart';
import 'bank_privacy_sheet.dart';
import 'hotspot_automation_sheet.dart';
import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_extras.dart';
import 'tether_hub_sections.dart';

typedef LanAddressesLoader = Future<List<String>> Function();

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
  final _liveExtraSecondsNotifier = ValueNotifier<int>(0);
  final Map<String, int> _liveClientFloorSec = {};

  late ShizukuTetherStatus _status =
      _cachedAndroidStatus ?? const ShizukuTetherStatus.unsupported();
  BankPrivacyStatus? _bankPrivacy;
  String _lanGatewayIp = '';
  List<String> _addresses = const [];
  String? _selectedAddress;

  late var _loadingAndroid = _cachedAndroidStatus == null;
  var _loadingAddresses = true;
  var _refreshingAndroid = false;
  var _showLanAndPermissions = false;
  var _toggling = false;
  bool? _pendingActive;
  var _applyingLan = false;
  String? _applyError;
  var _busyRoot = false;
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
      unawaited(_refreshAndroidStatus());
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
            (!_status.active && _liveRootActive != true) ||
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

  String _clientLiveKey(TetherConnectedClient client) {
    return client.mac.isNotEmpty ? client.mac.toLowerCase() : client.ip;
  }

  int _liveClientExtraSeconds(TetherConnectedClient client, int extraSeconds) {
    final key = _clientLiveKey(client);
    final raw = client.onlineSeconds + extraSeconds;
    if (key.isEmpty) return extraSeconds;
    final prev = _liveClientFloorSec[key] ?? 0;
    final eff = raw >= prev ? raw : prev;
    _liveClientFloorSec[key] = eff;
    return (eff - client.onlineSeconds).clamp(0, 120);
  }

  bool _isClientOnlineNow(TetherConnectedClient device) {
    if (!_status.active && _liveRootActive != true) return false;
    final mac = device.mac.toLowerCase();
    return _status.connectedClients.any(
      (c) =>
          (mac.isNotEmpty && c.mac.toLowerCase() == mac) ||
          (device.ip.isNotEmpty && c.ip == device.ip),
    );
  }

  void _applyAndroidStatus(ShizukuTetherStatus next) {
    _cachedAndroidStatus = next;
    _status = next;
    _loadingAndroid = false;
    _statusSyncedAt = DateTime.now();
    _liveExtraSecondsNotifier.value = 0;
    if (!next.active) {
      _liveClientFloorSec.clear();
    } else {
      final activeByKey = <String, TetherConnectedClient>{
        for (final client in next.connectedClients)
          if (_clientLiveKey(client).isNotEmpty) _clientLiveKey(client): client,
      };
      _liveClientFloorSec.removeWhere((key, floorSec) {
        final c = activeByKey[key];
        if (c == null) return true;
        return c.onlineSeconds + 5 < floorSec;
      });
    }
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
      if (!mounted) return;
      setState(() {
        _applyAndroidStatus(next);
        _bankPrivacy = bank;
        _lanGatewayIp = gatewayIp;
        _liveRootActive = rootActive;
      });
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
    final cleaned = <String>[];
    final seen = <String>{};
    for (final item in raw) {
      final ip = item.trim();
      if (ip.isEmpty || ip == '0.0.0.0' || !seen.add(ip)) continue;
      cleaned.add(ip);
    }
    final current = _selectedAddress;
    final nextSelected = (current != null && cleaned.contains(current))
        ? current
        : cleaned.firstOrNull;
    setState(() {
      _addresses = cleaned;
      _selectedAddress = nextSelected;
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
      _pendingActive = enable;
    });
    try {
      if (!enable) {
        final stopped = await plugin.stopShizukuTether();
        if (mounted) setState(() => _applyAndroidStatus(stopped));
        return;
      }
      final includeUsb = ref.read(tetherIncludeUsbProvider);
      if (!await _ensureVpnStartedForHotspot()) return;
      final res = await plugin.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
        setState(() {
          _liveRootActive = false;
          _applyAndroidStatus(res.status!);
        });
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
      if (mounted) {
        setState(() {
          _toggling = false;
          _pendingActive = null;
        });
      }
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

    setState(() {
      _applyingLan = true;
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
      dialogs.showBanner(
        enable ? l.tetherAllowLanEnabledTip : l.tetherAllowLanDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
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
      if (mounted) setState(() => _applyingLan = false);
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
      _pendingActive = enable;
    });
    try {
      if (!enable) {
        await actions.setRootHotspotShare(false);
        rootNotifier.value = false;
        if (mounted) setState(() => _liveRootActive = false);
        return;
      }
      if (!await _ensureVpnStartedForHotspot()) return;
      final ok = await actions.setRootHotspotShare(true);
      rootNotifier.value = ok;
      if (!mounted) return;
      setState(() => _liveRootActive = ok);
      if (ok) unawaited(_refreshAndroidStatus());
      dialogs.showBanner(
        ok ? l.hotspotRootEnabledTip : l.hotspotRootFailed,
        level: ok ? BannerLevel.success : BannerLevel.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyRoot = false;
          _pendingActive = null;
        });
      }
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

  Future<void> _toggleSelectedMode(TetherShareMode mode, bool enable) async {
    switch (mode) {
      case TetherShareMode.autoTesttun:
        await _toggleHotspot(enable);
      case TetherShareMode.rootIptables:
        await _toggleRootHotspot(enable);
      case TetherShareMode.proxyLan:
        await _toggleAllowLan(enable);
    }
  }

  List<Widget> _buildAndroidPrimarySections(
    BuildContext context, {
    required bool allowLan,
    required String host,
    required int mixedPort,
    required bool hideIp,
    required bool rootShare,
    required bool hasRoot,
    required List<TetherShareMode> availableModes,
    required TetherShareMode shareMode,
  }) {
    final autoShare = ref.watch(autoShareOnVpnProvider);
    final includeUsb = ref.watch(tetherIncludeUsbProvider);
    final plugin = ref.read(mobileAppPluginProvider);
    final isBusy = _toggling || _busyRoot || _applyingLan;
    return [
      TetherHotspotHeroSection(
        status: _status,
        bankPrivacy: _bankPrivacy,
        shareMode: shareMode,
        availableModes: availableModes,
        hasRoot: hasRoot,
        rootIptablesActive: rootShare,
        allowLan: allowLan,
        proxyHost: host,
        mixedPort: mixedPort,
        hideIp: hideIp,
        toggling: isBusy,
        pendingActive: _pendingActive,
        autoShare: autoShare,
        includeUsb: includeUsb,
        liveExtraSeconds: _liveExtraSecondsNotifier,
        onToggleHotspot: (v) => unawaited(_toggleSelectedMode(shareMode, v)),
        onSelectShareMode: (next) => setState(() => _selectedShareMode = next),
        onToggleAutoShare: (v) =>
            ref.read(autoShareOnVpnProvider.notifier).value = v,
        onToggleIncludeUsb: (v) =>
            ref.read(tetherIncludeUsbProvider.notifier).value = v,
        onToggleKillSwitch: (v) => unawaited(_setKillSwitch(v)),
        onOpenHotspotQr: () => unawaited(showHotspotQrSheet(context)),
        onOpenProxyQr: () => unawaited(
          showLanProxyQrSheet(context, host: host, port: mixedPort),
        ),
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
        onOpenBankPrivacy: () => unawaited(() async {
          await showBankPrivacySheet(context);
          if (mounted) unawaited(_refreshAndroidStatus());
        }()),
      ),
      TetherClientsAndHistorySections(
        status: _status,
        showConnectedSection: _status.active || rootShare,
        liveExtraSeconds: _liveExtraSecondsNotifier,
        liveClientExtraSeconds: _liveClientExtraSeconds,
        isClientOnlineNow: _isClientOnlineNow,
        onStatusUpdated: _onStatusUpdated,
      ),
    ];
  }

  Widget _buildAdbSetupPromptSection(BuildContext context) {
    final l = context.appLocalizations;
    return generateSection(
      title: l.adbSetupTitle,
      items: [
        ListItem(
          leading: GlyphIcon(AppGlyphs.key, color: context.colorScheme.warning),
          title: Text(l.adbSetupTitle),
          subtitle: Text(l.adbSetupDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(() async {
            await showAdbSetupSheet(context);
            if (mounted) unawaited(_refreshAndroidStatus());
          }()),
        ),
      ],
    );
  }

  List<Widget> _buildAndroidAdvancedSlivers(
    BuildContext context, {
    required bool allowLan,
    required String host,
    required int mixedPort,
    required bool hideIp,
    required bool rootShare,
  }) {
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final plugin = ref.read(mobileAppPluginProvider);
    return [
      generateSection(
        title: l.tetherLanAndPermissions,
        last: !_showLanAndPermissions,
        items: [
          ListItem(
            leading: const GlyphIcon(AppGlyphs.sliders),
            title: Text(l.tetherLanAndPermissions),
            subtitle: Text(l.adbSetupDesc),
            trailing: GlyphIcon(
              _showLanAndPermissions
                  ? AppGlyphs.chevronUp
                  : AppGlyphs.chevronDown,
            ),
            onTap: () => setState(
              () => _showLanAndPermissions = !_showLanAndPermissions,
            ),
          ),
          if (_showLanAndPermissions)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.key),
              title: Text(l.adbSetupTitle),
              subtitle: Text(l.adbSetupDesc),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(() async {
                await showAdbSetupSheet(context);
                if (mounted) unawaited(_refreshAndroidStatus());
              }()),
            ),
        ],
      ),
      if (_showLanAndPermissions) ...[
        const SizedBox(height: infoSectionSpacing),
        TetherOemCompatSection(
          status: _status,
          onOpenDeveloperOptions: () =>
              unawaited(actions.openDeveloperOptions()),
          onRequestUnrestrictedBattery: () => unawaited(() async {
            await batteryOptimization?.requestIgnore();
            await _refreshAndroidStatus();
          }()),
          onOpenOemBackgroundSettings: () => unawaited(() async {
            await actions.openOemBackgroundSettings();
            await _refreshAndroidStatus();
          }()),
        ),
        const SizedBox(height: infoSectionSpacing),
        TetherBankProxySection(
          allowLan: allowLan,
          applyingLan: _applyingLan,
          applyError: _applyError,
          host: host,
          mixedPort: mixedPort,
          hideIp: hideIp,
          bankPrivacy: _bankPrivacy,
          onToggleAllowLan: (v) => unawaited(_toggleAllowLan(v)),
          onOpenSystemTethering: () =>
              unawaited(plugin?.openTetheringSettings()),
          onHideDebugNow: () => unawaited(_hideDebugNow()),
        ),
        const SizedBox(height: infoSectionSpacing),
        TetherFallbackSection(
          status: _status,
          showRootToggle: false,
          rootShare: rootShare,
          busyRoot: _busyRoot,
          onRequestShizukuPermission: () =>
              unawaited(_requestShizukuPermission()),
          onOpenShizukuApp: () => unawaited(plugin?.openShizukuApp()),
          onToggleRootHotspot: (v) => unawaited(_toggleRootHotspot(v)),
        ),
      ],
    ];
  }

  List<Widget> _buildAndroidSlivers(
    BuildContext context, {
    required bool allowLan,
    required int mixedPort,
    required bool hideIp,
  }) {
    final savedRoot = ref.watch(rootHotspotShareProvider);
    final rootShare = _liveRootActive ?? savedRoot;
    final localIp = ref.watch(localIpProvider);
    final host = _lanGatewayIp.isNotEmpty
        ? _lanGatewayIp
        : ((localIp != null && localIp.isNotEmpty) ? localIp : '192.168.43.1');
    final hasRoot =
        _status.rootAvailable || _status.privilegeMode == 'root' || rootShare;
    final availableModes = availableTetherShareModes(
      hasRoot: hasRoot,
      sdkInt: _status.sdkInt,
    );
    final defaultMode = resolveDefaultTetherShareMode(
      hasRoot: hasRoot,
      sdkInt: _status.sdkInt,
      testtunActive: _status.active,
      rootIptablesActive: rootShare,
    );
    final shareMode =
        (_selectedShareMode != null &&
            availableModes.contains(_selectedShareMode))
        ? _selectedShareMode!
        : defaultMode;
    final needsAdbSetup =
        !_loadingAndroid &&
        !hasRoot &&
        !_status.active &&
        _status.state != ShizukuState.ready &&
        _status.state != ShizukuState.active;

    return [
      ..._buildAndroidPrimarySections(
        context,
        allowLan: allowLan,
        host: host,
        mixedPort: mixedPort,
        hideIp: hideIp,
        rootShare: rootShare,
        hasRoot: hasRoot,
        availableModes: availableModes,
        shareMode: shareMode,
      ),
      if (needsAdbSetup) ...[
        const SizedBox(height: infoSectionSpacing),
        _buildAdbSetupPromptSection(context),
      ],
      const SizedBox(height: infoSectionSpacing),
      ..._buildAndroidAdvancedSlivers(
        context,
        allowLan: allowLan,
        host: host,
        mixedPort: mixedPort,
        hideIp: hideIp,
        rootShare: rootShare,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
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
                      ? _refreshAndroidStatus()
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
