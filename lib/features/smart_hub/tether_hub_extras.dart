import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_advanced_sheets.dart';
import 'hotspot_client_sheet.dart';
import 'tether_hub_shizuku_section.dart';

class WindowsHotspotBackend {
  const WindowsHotspotBackend({
    required this.getStatus,
    required this.startHotspot,
    required this.stopHotspot,
    required this.openSettings,
  });

  static const live = WindowsHotspotBackend(
    getStatus: WindowsHotspotHelper.getStatus,
    startHotspot: WindowsHotspotHelper.startHotspot,
    stopHotspot: WindowsHotspotHelper.stopHotspot,
    openSettings: WindowsHotspotHelper.openSettings,
  );

  final Future<WindowsHotspotStatus> Function() getStatus;
  final Future<WindowsHotspotStatus> Function() startHotspot;
  final Future<WindowsHotspotStatus> Function() stopHotspot;
  final Future<bool> Function() openSettings;
}

class TetherHubAndroidSection extends ConsumerStatefulWidget {
  const TetherHubAndroidSection({super.key, this.showAndroidControls});

  final bool? showAndroidControls;

  @override
  ConsumerState<TetherHubAndroidSection> createState() =>
      _TetherHubAndroidSectionState();
}

class _TetherHubAndroidSectionState
    extends ConsumerState<TetherHubAndroidSection> {
  ShizukuTetherStatus _status = const ShizukuTetherStatus.unsupported();
  DeveloperPrivacyStatus? _bankPrivacy;
  AdbPairingStatus _adbStatus = const AdbPairingStatus.unsupported();
  var _busyRoot = false;
  var _toggling = false;
  bool? _liveRootActive;
  bool? _pendingActive;
  var _refreshing = false;
  var _pairing = false;
  DateTime _statusSyncedAt = DateTime.now();
  final ValueNotifier<int> _liveExtraSecondsNotifier = ValueNotifier<int>(0);
  final Map<String, int> _liveClientFloorSec = {};
  Timer? _pollTimer;
  Timer? _clockTimer;

  bool get _visible =>
      widget.showAndroidControls ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    if (_visible) {
      unawaited(_refreshAll());
      if (system.isAndroid) {
        _startTimers();
      }
    }
  }

  void _startTimers() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted &&
          !_toggling &&
          !_refreshing &&
          ref.read(appVisibleProvider) &&
          (ModalRoute.of(context)?.isCurrent ?? true)) {
        unawaited(_refreshAll());
      }
    });
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted ||
          !_status.active ||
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
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _clockTimer?.cancel();
    _liveExtraSecondsNotifier.dispose();
    super.dispose();
  }

  String _clientLiveKey(TetherConnectedClient client) {
    return client.mac.isNotEmpty ? client.mac.toLowerCase() : client.ip;
  }

  int _liveClientExtraSeconds(TetherConnectedClient client, int delta) {
    final key = _clientLiveKey(client);
    final raw = client.onlineSeconds + delta;
    if (key.isEmpty) return delta;
    final prev = _liveClientFloorSec[key] ?? 0;
    final eff = raw >= prev ? raw : prev;
    _liveClientFloorSec[key] = eff;
    return (eff - client.onlineSeconds).clamp(0, 120);
  }

  bool _isClientOnlineNow(TetherConnectedClient device) {
    if (!_status.active) return false;
    final mac = device.mac.toLowerCase();
    return _status.connectedClients.any(
      (c) =>
          (mac.isNotEmpty && c.mac.toLowerCase() == mac) ||
          (device.ip.isNotEmpty && c.ip == device.ip),
    );
  }

  void _applyAndroidStatus(ShizukuTetherStatus next) {
    _status = next;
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

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final results = await Future.wait<Object?>([
        actions.isRootHotspotActive(),
        actions.getShizukuTetherStatus(),
        actions.getDeveloperPrivacyStatus(),
        actions.getAdbPairingStatus(),
      ]);
      if (!mounted) return;
      setState(() {
        _liveRootActive = results[0] as bool;
        _applyAndroidStatus(results[1] as ShizukuTetherStatus);
        _bankPrivacy = results[2] as DeveloperPrivacyStatus?;
        _adbStatus = results[3] as AdbPairingStatus;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _toggleHotspot(bool enable) async {
    if (_toggling) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _toggling = true;
      _pendingActive = enable;
    });
    try {
      if (!enable) {
        final stopped = await actions.stopShizukuTether();
        if (mounted) {
          setState(() => _applyAndroidStatus(stopped));
        }
        return;
      }
      final includeUsb = ref.read(tetherIncludeUsbProvider);
      final wasVpnEnabled = ref.read(vpnSettingProvider).enable;
      if (!wasVpnEnabled) {
        ref
            .read(vpnSettingProvider.notifier)
            .update((state) => state.copyWith(enable: true));
        final shared = ref.read(sharedStateProvider);
        await preferences.saveShareState(shared);
        await service?.syncState(shared.needSyncSharedState);
        if (!mounted) return;
      }
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      } else if (!wasVpnEnabled) {
        await ref.read(setupActionProvider.notifier).restartVpn();
      }
      if (!mounted) return;
      final res = await actions.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
        setState(() => _applyAndroidStatus(res.status!));
      } else {
        await _refreshAll();
        if (!mounted) return;
        final msg = res.error == 'vpn_not_running'
            ? l.tetherVpnRequired
            : (res.message.isNotEmpty ? res.message : l.hotspotRootFailed);
        dialogs.showBanner(msg, level: BannerLevel.error);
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

  Future<void> _toggleRootHotspot(bool enable) async {
    if (_busyRoot) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    setState(() => _busyRoot = true);
    try {
      if (!enable) {
        await actions.setRootHotspotShare(false);
        rootNotifier.value = false;
        if (mounted) setState(() => _liveRootActive = false);
        return;
      }
      final ok = await actions.setRootHotspotShare(true);
      rootNotifier.value = ok;
      if (!mounted) return;
      setState(() => _liveRootActive = ok);
      dialogs.showBanner(
        ok ? l.hotspotRootEnabledTip : l.hotspotRootFailed,
        level: ok ? BannerLevel.success : BannerLevel.error,
      );
      if (ok) await _refreshAll();
    } finally {
      if (mounted) setState(() => _busyRoot = false);
    }
  }

  Future<bool> _submitAdbCode({
    required String code,
    String? host,
    int? port,
  }) async {
    if (_pairing) return false;
    setState(() => _pairing = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .submitAdbPairingCode(code: code, host: host, port: port);
      if (!mounted) return false;
      if (res.status case final updated?) {
        setState(() => _adbStatus = updated);
      }
      if (res.message.isNotEmpty) {
        dialogs.showBanner(
          res.message,
          level: res.ok ? BannerLevel.success : BannerLevel.error,
        );
      }
      if (res.ok) await _refreshAll();
      return res.ok;
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  Widget _buildPrimarySection(
    BuildContext context,
    AppLocalizations l,
    bool autoShare,
    bool includeUsb,
  ) {
    final actions = ref.read(systemActionProvider.notifier);
    return generateSection(
      title: l.tetherHotspotSection,
      items: [
        _buildPrimaryToggleItem(context, l),
        if (_status.active && !_toggling) _buildUpstreamStatusRow(l),
        if (!_toggling && !_status.active && _status.wifiHotspotActive)
          ListItem(
            leading: GlyphIcon(
              AppGlyphs.info,
              color: context.colorScheme.primary,
            ),
            title: Text(l.tetherSystemHotspotOnWarnTitle),
            subtitle: Text(l.tetherSystemHotspotOnWarnDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(_toggleHotspot(true)),
          ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.sync),
          title: Text(l.tetherAutoShareOnVpn),
          subtitle: Text(l.tetherAutoShareOnVpnDesc),
          value: autoShare,
          onChanged: (value) {
            ref.read(autoShareOnVpnProvider.notifier).value = value;
            unawaited(actions.syncAutoShareOnVpn(autoShareOnVpn: value));
          },
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.link),
          title: Text(l.tetherIncludeUsb),
          subtitle: Text(l.tetherIncludeUsbDesc),
          value: includeUsb,
          onChanged: (value) {
            ref.read(tetherIncludeUsbProvider.notifier).value = value;
            unawaited(actions.syncAutoShareOnVpn(includeUsb: value));
          },
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.lock),
          title: Text(l.tetherStrictKillSwitch),
          subtitle: Text(l.tetherStrictKillSwitchDesc),
          value: _status.strictKillSwitch,
          onChanged: (value) => unawaited(() async {
            final next = await actions.setTetherStrictKillSwitch(
              enabled: value,
            );
            if (mounted) setState(() => _applyAndroidStatus(next));
          }()),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.qrCode),
          title: Text(l.hotspotQrTitle),
          subtitle: Text(l.hotspotQrDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(SoftApConfigSheet.show(context)),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.customize),
          title: Text(l.hotspotAutoTitle),
          subtitle: Text(l.hotspotAutoDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(
            HotspotAutomationSheet.show(
              context,
              initialConfig: _status.automationConfig,
              onStatusUpdated: (next) {
                if (mounted) setState(() => _applyAndroidStatus(next));
              },
            ),
          ),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.tetherBankProxyOpenSystemHotspot),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(actions.openTetheringSettings()),
        ),
      ],
    );
  }

  Widget _buildPrimaryToggleItem(BuildContext context, AppLocalizations l) {
    final colors = context.colorScheme;
    final effectiveActive = _pendingActive ?? _status.active;
    final nowMs = _status.serverNowMs > 0
        ? _status.serverNowMs
        : DateTime.now().millisecondsSinceEpoch;
    final baseSessionSeconds =
        (_status.active && _status.sessionStartedAtMs > 0)
        ? ((nowMs - _status.sessionStartedAtMs) ~/ 1000).clamp(0, 864000)
        : 0;
    final backendLabel = switch (_status.privilegeMode) {
      'root' => l.tetherBackendRoot,
      'adb' => l.tetherBackendAdb,
      'shizuku' => l.tetherBackendShizuku,
      _ => l.tetherBackendNone,
    };
    return ListItem.toggle(
      leading: _toggling
          ? const ActivityIndicator(size: 18)
          : GlyphIcon(
              effectiveActive ? AppGlyphs.wifi : AppGlyphs.wifiOff,
              color: effectiveActive ? colors.success : null,
            ),
      title: Text(l.tetherHotspotToggle),
      subtitle: (_toggling && _pendingActive != null)
          ? Text(
              _pendingActive!
                  ? l.tetherHotspotStarting
                  : l.tetherHotspotStopping,
            )
          : !_status.active
          ? Text(l.tetherHotspotToggleDesc)
          : _status.sessionStartedAtMs <= 0
          ? Text('${l.shizukuStateActive} · $backendLabel')
          : ValueListenableBuilder<int>(
              valueListenable: _liveExtraSecondsNotifier,
              builder: (_, extraSeconds, _) => Text(
                '${l.shizukuStateActive} · '
                '${formatHotspotSessionClock(baseSessionSeconds + extraSeconds)} · '
                '$backendLabel',
              ),
            ),
      value: effectiveActive,
      onChanged: _toggling ? null : (value) => unawaited(_toggleHotspot(value)),
    );
  }

  Widget _buildUpstreamStatusRow(AppLocalizations l) {
    return DetailRow.stacked(
      title: l.tetherUpstreamRouteLabel,
      value: switch (_status.upstreamStatus) {
        'vpn_locked' => l.tetherUpstreamVpnLocked(
          _status.upstreamIface.isNotEmpty ? _status.upstreamIface : 'VPN',
        ),
        'healing' || 'leaked' => l.tetherUpstreamHealing,
        _ => l.tetherUpstreamVerifying,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        widget.showAndroidControls ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    if (!visible) return const SizedBox.shrink();

    final l = context.appLocalizations;
    final savedRoot = ref.watch(rootHotspotShareProvider);
    final rootShare = _liveRootActive ?? savedRoot;
    final autoShare = ref.watch(autoShareOnVpnProvider);
    final includeUsb = ref.watch(tetherIncludeUsbProvider);
    final actions = ref.read(systemActionProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPrimarySection(context, l, autoShare, includeUsb),
        TetherHubShizukuClientsSection(
          status: _status,
          liveExtraSecondsNotifier: _liveExtraSecondsNotifier,
          liveClientExtraSeconds: _liveClientExtraSeconds,
          isClientOnlineNow: _isClientOnlineNow,
          onStatusUpdated: (next) {
            if (mounted) setState(() => _applyAndroidStatus(next));
          },
        ),
        TetherHubPrivilegeSection(
          status: _status,
          bankPrivacy: _bankPrivacy,
          adbStatus: _adbStatus,
          busy: _busyRoot || _toggling || _pairing,
          rootShare: rootShare,
          onToggleRoot: (value) => unawaited(_toggleRootHotspot(value)),
          onStatusUpdated: (next) {
            if (mounted) setState(() => _applyAndroidStatus(next));
          },
          onRefreshAll: _refreshAll,
          onStartAdbPairing: () async {
            final next = await actions.startAdbPairing();
            if (mounted) setState(() => _adbStatus = next);
          },
          onCancelAdbPairing: () async {
            await actions.cancelAdbPairing();
            if (mounted) await _refreshAll();
          },
          onSubmitAdbCode: _submitAdbCode,
        ),
      ],
    );
  }
}

class TetherHubWindowsSection extends ConsumerStatefulWidget {
  const TetherHubWindowsSection({super.key, this.backend});

  final WindowsHotspotBackend? backend;

  @override
  ConsumerState<TetherHubWindowsSection> createState() =>
      _TetherHubWindowsSectionState();
}

class _TetherHubWindowsSectionState
    extends ConsumerState<TetherHubWindowsSection> {
  WindowsHotspotStatus _status = const WindowsHotspotStatus.unsupported();
  var _loading = false;
  var _toggling = false;
  var _seq = 0;

  bool get _enabled =>
      widget.backend != null ||
      (system.isWindows && !Platform.environment.containsKey('FLUTTER_TEST'));

  WindowsHotspotBackend get _backend =>
      widget.backend ?? WindowsHotspotBackend.live;

  @override
  void initState() {
    super.initState();
    if (_enabled) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    if (_loading || _toggling) return;
    final seq = ++_seq;
    setState(() => _loading = true);
    try {
      final next = await _backend.getStatus();
      if (mounted && seq == _seq) setState(() => _status = next);
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(bool enable) async {
    if (_toggling) return;
    final l = context.appLocalizations;
    final seq = ++_seq;
    setState(() {
      _toggling = true;
      _loading = false;
    });
    try {
      if (!enable) {
        final stopped = await _backend.stopHotspot();
        if (!mounted || seq != _seq) return;
        setState(() => _status = stopped);
        if (stopped.error.isNotEmpty) {
          dialogs.showBanner(stopped.error, level: BannerLevel.warning);
        }
        return;
      }
      if (!ref.read(patchClashConfigProvider).tun.enable) {
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(enable: true));
      }
      final started = await _backend.startHotspot();
      if (!mounted || seq != _seq) return;
      setState(() => _status = started);
      if (started.active) {
        dialogs.showBanner(
          l.winHotspotStartedTip(
            started.ssid.isNotEmpty ? started.ssid : 'Windows Hotspot',
          ),
          level: BannerLevel.success,
        );
      } else {
        dialogs.showBanner(
          started.error.isNotEmpty ? started.error : l.winHotspotFailedTip,
          level: BannerLevel.error,
        );
      }
    } finally {
      if (mounted && seq == _seq) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ssid = _status.ssid.isNotEmpty ? _status.ssid : 'Hotspot';

    return generateSection(
      title: l.winHotspotSectionTitle,
      items: [
        ListItem.toggle(
          leading: _toggling || _loading
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  _status.active ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                  color: _status.active ? colors.success : null,
                ),
          title: Text(l.winHotspotToggleTitle),
          subtitle: Text(
            _status.active
                ? l.winHotspotActiveDesc(
                    ssid,
                    _status.clientCount,
                    _status.maxClients,
                  )
                : l.winHotspotToggleDesc,
          ),
          value: _status.active,
          onChanged: _toggling ? null : (value) => unawaited(_toggle(value)),
        ),
        if (_status.ssid.isNotEmpty)
          DetailRow.text(title: l.winHotspotSsidLabel, value: _status.ssid),
        DetailRow.text(
          title: l.tetherConnectedClientsTitle(_status.clientCount),
          value: '${_status.clientCount}/${_status.maxClients}',
        ),
        for (final client in _status.clients)
          DetailRow.text(
            title: client.displayName,
            value: client.mac.isNotEmpty ? client.mac : client.ip,
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.winHotspotOpenSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(_backend.openSettings()),
        ),
      ],
    );
  }
}
