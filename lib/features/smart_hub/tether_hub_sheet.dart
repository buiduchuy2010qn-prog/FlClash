import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_client_sheet.dart';
import 'package:fl_clash/features/smart_hub/hotspot_qr_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/plugins/battery.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showTetherHubSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const TetherHubSheet());
}

class TetherHubSheet extends ConsumerStatefulWidget {
  const TetherHubSheet({super.key});

  @override
  ConsumerState<TetherHubSheet> createState() => _TetherHubSheetState();
}

class _TetherHubSheetState extends ConsumerState<TetherHubSheet> {
  static ShizukuTetherStatus? _cachedAndroidStatus;

  final _adbHostController = TextEditingController();
  final _adbPortController = TextEditingController();
  final _adbCodeController = TextEditingController();

  late ShizukuTetherStatus _status = system.isAndroid
      ? (_cachedAndroidStatus ?? const ShizukuTetherStatus.unsupported())
      : const ShizukuTetherStatus.unsupported();
  DeveloperPrivacyStatus? _bankPrivacy;
  WindowsHotspotStatus _winHotspot = const WindowsHotspotStatus.unsupported();
  bool _loading = system.isAndroid && _cachedAndroidStatus == null;
  bool _refreshing = false;
  String _lanGatewayIp = '';
  int _pacPort = 0;
  bool _toggling = false;
  bool? _pendingActive;
  bool _winToggling = false;
  bool _pairing = false;
  bool _showManualPair = false;
  String? _pairFeedback;
  DateTime _statusSyncedAt = DateTime.now();
  final ValueNotifier<int> _liveExtraSecondsNotifier = ValueNotifier<int>(0);
  final Map<String, int> _liveClientFloorSec = {};
  Timer? _clientPollTimer;
  Timer? _liveClockTimer;

  @override
  void initState() {
    super.initState();
    if (system.isAndroid) {
      unawaited(_refreshStatus());
      _clientPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (mounted &&
            !_toggling &&
            !_refreshing &&
            ref.read(appVisibleProvider) &&
            (ModalRoute.of(context)?.isCurrent ?? true)) {
          unawaited(_refreshStatus());
        }
      });
      _liveClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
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
    } else if (system.isWindows) {
      unawaited(_refreshWindowsHotspot());
      unawaited(_refreshPacPort());
      _clientPollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
        if (mounted &&
            _winHotspot.active &&
            !_winToggling &&
            !_refreshing &&
            ref.read(appVisibleProvider) &&
            (ModalRoute.of(context)?.isCurrent ?? true)) {
          unawaited(_refreshWindowsHotspot());
        }
      });
    } else {
      _loading = false;
      unawaited(_refreshPacPort());
    }
  }

  @override
  void dispose() {
    _clientPollTimer?.cancel();
    _liveClockTimer?.cancel();
    _liveExtraSecondsNotifier.dispose();
    _adbHostController.dispose();
    _adbPortController.dispose();
    _adbCodeController.dispose();
    super.dispose();
  }

  String _clientLiveKey(TetherConnectedClient client) {
    return client.mac.isNotEmpty ? client.mac.toLowerCase() : client.ip;
  }

  int _liveClientExtraSeconds(
    TetherConnectedClient client, [
    int? extraSeconds,
  ]) {
    final delta = extraSeconds ?? _liveExtraSecondsNotifier.value;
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
    _cachedAndroidStatus = next;
    _status = next;
    _loading = false;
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

  Future<void> _refreshStatus() async {
    if (system.isWindows) {
      await _refreshWindowsHotspot();
      return;
    }
    if (!system.isAndroid || app == null || _refreshing) return;
    _refreshing = true;
    try {
      final results = await Future.wait<Object?>([
        app!.getShizukuTetherStatus(),
        app!.getDeveloperPrivacyStatus(),
        app!.getHotspotLanGatewayIp(),
      ]);
      if (!mounted) return;
      final next = results[0] as ShizukuTetherStatus;
      final devPrivacy = results[1] as DeveloperPrivacyStatus;
      final gatewayIp = results[2] as String;
      final pacPort = await _queryPacPort();
      if (!mounted) return;
      setState(() {
        _applyAndroidStatus(next);
        _bankPrivacy = devPrivacy;
        _lanGatewayIp = gatewayIp;
        _pacPort = pacPort;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<int> _queryPacPort() async {
    if (!ref.read(patchClashConfigProvider).allowLan ||
        !ref.read(isStartProvider)) {
      return 0;
    }
    try {
      return await ref.read(coreHandlerProvider).getPacPort();
    } catch (_) {
      return 0;
    }
  }

  Future<void> _refreshPacPort() async {
    final pacPort = await _queryPacPort();
    if (!mounted || pacPort == _pacPort) return;
    setState(() => _pacPort = pacPort);
  }

  Future<void> _refreshWindowsHotspot() async {
    if (!system.isWindows || _refreshing) return;
    _refreshing = true;
    try {
      final next = await WindowsHotspotHelper.getStatus();
      if (!mounted) return;
      final pacPort = await _queryPacPort();
      if (!mounted) return;
      setState(() {
        _winHotspot = next;
        _pacPort = pacPort;
        _loading = false;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _toggleWindowsHotspot(bool enable) async {
    if (_winToggling || !system.isWindows) return;
    final l = context.appLocalizations;
    setState(() => _winToggling = true);
    try {
      if (!enable) {
        final stopped = await WindowsHotspotHelper.stopHotspot();
        if (!mounted) return;
        setState(() => _winHotspot = stopped);
        if (stopped.error.isNotEmpty) {
          dialogs.showBanner(stopped.error, level: BannerLevel.warning);
        }
        return;
      }
      ref.read(patchClashConfigProvider.notifier).update((state) {
        return state.copyWith(
          allowLan: true,
          tun: state.tun.copyWith(enable: true),
          tunOverride: state.tunOverride.copyWith(strictRoute: false),
          tunOverrideKeys: {
            ...state.tunOverrideKeys,
            TunOverrideKey.strictRoute,
          },
        );
      });
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      }
      if (!mounted) return;
      final started = await WindowsHotspotHelper.startHotspot();
      if (!mounted) return;
      setState(() => _winHotspot = started);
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
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _winToggling = false);
    }
  }

  Future<void> _toggleHotspot(bool enable) async {
    if (_toggling || !system.isAndroid || app == null) return;
    final l = context.appLocalizations;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _toggling = true;
      _pendingActive = enable;
    });
    try {
      if (!enable) {
        final stopped = await app!.stopShizukuTether();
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
      final res = await app!.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
        setState(() => _applyAndroidStatus(res.status!));
      } else {
        await _refreshStatus();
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

  Future<void> _requestShizukuPermission() async {
    if (app == null) return;
    final granted = await app!.requestShizukuPermission();
    await _refreshStatus();
    if (!mounted) return;
    if (!granted) {
      dialogs.showBanner(
        context.appLocalizations.shizukuStateNoPermission,
        level: BannerLevel.warning,
      );
    }
  }

  Future<void> _showPairingNotification() async {
    if (app == null) return;
    final l = context.appLocalizations;
    final res = await app!.startAdbPairNotification();
    if (!mounted) return;
    if (res.host != null && res.host!.isNotEmpty && res.port != null) {
      _adbHostController.text = res.host!;
      _adbPortController.text = res.port.toString();
      dialogs.showBanner(
        l.adbPairNotificationDetected(res.host!, res.port!),
        level: BannerLevel.success,
      );
    } else if (res.shown) {
      dialogs.showBanner(l.adbPairNotificationShown);
    }
  }

  Future<void> _submitManualPair() async {
    if (_pairing || app == null) return;
    final l = context.appLocalizations;
    final code = _adbCodeController.text.trim();
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => _pairFeedback = l.adbPairInvalidCode);
      return;
    }
    setState(() {
      _pairing = true;
      _pairFeedback = null;
    });
    try {
      final res = await app!.pairAdbManual(
        code: code,
        host: _adbHostController.text.trim(),
        port: int.tryParse(_adbPortController.text.trim()),
      );
      if (!mounted) return;
      setState(() => _pairFeedback = res.message);
      dialogs.showBanner(
        res.message,
        level: res.ok ? BannerLevel.success : BannerLevel.error,
      );
      if (res.ok) {
        await _refreshStatus();
      }
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  Future<void> _toggleRootHotspot(bool enable) async {
    final l = context.appLocalizations;
    if (!enable) {
      await app?.setRootHotspotShare(false);
      if (mounted) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
      }
      return;
    }
    ref.read(rootHotspotShareProvider.notifier).value = true;
    final ok = await app?.setRootHotspotShare(true) ?? false;
    if (!mounted) return;
    if (!ok) {
      ref.read(rootHotspotShareProvider.notifier).value = false;
      dialogs.showBanner(l.hotspotRootFailed, level: BannerLevel.error);
    } else {
      await _refreshStatus();
      if (!mounted) return;
      dialogs.showBanner(l.hotspotRootEnabledTip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final autoShare = ref.watch(autoShareOnVpnProvider);
    final includeUsb = ref.watch(tetherIncludeUsbProvider);
    final allowLan = ref.watch(
      patchClashConfigProvider.select((state) => state.allowLan),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final localIp = ref.watch(localIpProvider);
    final rootShare = ref.watch(rootHotspotShareProvider);
    final host = system.isAndroid && _lanGatewayIp.isNotEmpty
        ? _lanGatewayIp
        : ((localIp != null && localIp.isNotEmpty)
              ? localIp
              : (system.isWindows ? '192.168.137.1' : '192.168.43.1'));
    final proxyAddress = '$host:$mixedPort';
    final displayedProxyAddress = hideIp
        ? '$maskedSensitiveValue:$mixedPort'
        : proxyAddress;

    final (shizukuLabel, shizukuColor) = switch (_status.state) {
      ShizukuState.notInstalled => (
        l.shizukuStateNotInstalled,
        colors.onSurfaceVariant,
      ),
      ShizukuState.notRunning => (l.shizukuStateNotRunning, colors.warning),
      ShizukuState.noPermission => (l.shizukuStateNoPermission, colors.warning),
      ShizukuState.ready => (l.shizukuStateReady, colors.primary),
      ShizukuState.active => (l.shizukuStateActive, colors.success),
    };

    final (adbStatusLabel, adbStatusColor) =
        _status.privilegeMode == 'root' ||
            (_status.rootAvailable &&
                !_status.adbPaired &&
                !_status.adbDaemonAlive &&
                _status.adbTcpActivePort <= 0)
        ? (l.tetherBackendRoot, colors.success)
        : _status.adbDaemonAlive
        ? (l.adbDaemonReadyBadge, colors.success)
        : _status.adbTcpActivePort > 0
        ? (l.adbTcpActiveBadge(_status.adbTcpActivePort), colors.success)
        : _status.adbPaired
        ? (l.adbPairedStatus, colors.warning)
        : (l.adbNotPairedStatus, colors.warning);

    final isLegacyAndroid = _status.sdkInt > 0 && _status.sdkInt < 30;
    final needsOemDevGuide =
        !_status.rootAvailable &&
        (_status.oem == 'xiaomi' ||
            _status.oem == 'oppo' ||
            _status.oem == 'vivo' ||
            _status.oem == 'huawei');
    final needsOemBgGuide =
        (_status.oem == 'samsung' || _status.oem == 'transsion') &&
        !_status.batteryUnrestricted;
    final showBrandGuide = needsOemDevGuide || needsOemBgGuide;
    final showBgSettings =
        !_status.batteryUnrestricted ||
        (_status.oem == 'xiaomi' ||
            _status.oem == 'oppo' ||
            _status.oem == 'vivo' ||
            _status.oem == 'samsung' ||
            _status.oem == 'huawei' ||
            _status.oem == 'transsion' ||
            _status.oem == 'asus');

    final effectiveHotspotActive = _pendingActive ?? _status.active;
    final baseSessionSeconds =
        (_status.active &&
            _status.sessionStartedAtMs > 0 &&
            _status.serverNowMs >= _status.sessionStartedAtMs)
        ? (_status.serverNowMs - _status.sessionStartedAtMs) ~/ 1000
        : 0;
    final backendLabel = switch (_status.privilegeMode) {
      'root' => l.tetherBackendRoot,
      'shizuku' => l.tetherBackendShizuku,
      _ => l.tetherBackendAdb,
    };

    return Scaffold(
      title: l.tetherHubTitle,
      iconActions: [
        if (system.isAndroid || system.isWindows)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.appTrafficRefresh,
            isLoading: _loading,
            onPressed: _loading ? null : () => unawaited(_refreshStatus()),
          ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  if (system.isWindows) ...[
                    generateSection(
                      title: l.winHotspotSectionTitle,
                      items: [
                        ListItem.toggle(
                          leading: _winToggling
                              ? const ActivityIndicator(size: 18)
                              : GlyphIcon(
                                  _winHotspot.active
                                      ? AppGlyphs.wifi
                                      : AppGlyphs.wifiOff,
                                  color: _winHotspot.active
                                      ? colors.success
                                      : null,
                                ),
                          title: Text(l.winHotspotToggleTitle),
                          subtitle: Text(
                            _winHotspot.active
                                ? l.winHotspotActiveDesc(
                                    _winHotspot.ssid.isNotEmpty
                                        ? _winHotspot.ssid
                                        : 'Hotspot',
                                    _winHotspot.clientCount,
                                    _winHotspot.maxClients,
                                  )
                                : l.winHotspotToggleDesc,
                          ),
                          value: _winHotspot.active,
                          onChanged: _winToggling
                              ? null
                              : (value) =>
                                    unawaited(_toggleWindowsHotspot(value)),
                        ),
                        if (_winHotspot.ssid.isNotEmpty)
                          DetailRow(
                            title: l.winHotspotSsidLabel,
                            value: Text(
                              _winHotspot.ssid,
                              style: AppTextStyle.subheadline.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                          ),
                        DetailRow(
                          title: l.tetherConnectedClientsTitle(
                            _winHotspot.clientCount,
                          ),
                          value: Text(
                            '${_winHotspot.clientCount}/${_winHotspot.maxClients}',
                            style: AppTextStyle.subheadline
                                .of(context, emphasized: true)
                                .copyWith(
                                  color: _winHotspot.active
                                      ? colors.success
                                      : colors.onSurfaceVariant,
                                ),
                          ),
                        ),
                        if (_winHotspot.error.isNotEmpty)
                          DetailRow(
                            title: l.error,
                            value: Text(
                              _winHotspot.error,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(color: colors.error),
                            ),
                          ),
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.settings),
                          title: Text(l.winHotspotOpenSettings),
                          trailing: const GlyphIcon(AppGlyphs.openExternal),
                          onTap: () =>
                              unawaited(WindowsHotspotHelper.openSettings()),
                        ),
                      ],
                    ),
                    if (_winHotspot.active &&
                        _winHotspot.clients.isNotEmpty) ...[
                      const SizedBox(height: infoSectionSpacing),
                      generateSection(
                        title: l.tetherConnectedClientsTitle(
                          _winHotspot.clients.length,
                        ),
                        items: [
                          for (final client in _winHotspot.clients)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.devices,
                                color: colors.success,
                              ),
                              title: Text(client.displayTitle),
                              subtitle: Text(
                                client.mac.isNotEmpty
                                    ? '${client.ip} · ${client.mac.toUpperCase()}'
                                    : client.ip,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: infoSectionSpacing),
                  ],
                  if (system.isAndroid) ...[
                    generateSection(
                      title: l.tetherHotspotSection,
                      items: [
                        ListItem.toggle(
                          leading: _toggling
                              ? const ActivityIndicator(size: 18)
                              : GlyphIcon(
                                  effectiveHotspotActive
                                      ? AppGlyphs.wifi
                                      : AppGlyphs.wifiOff,
                                  color: effectiveHotspotActive
                                      ? colors.success
                                      : null,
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
                                    '${l.shizukuStateActive} · ${formatHotspotSessionClock(baseSessionSeconds + extraSeconds)} · $backendLabel',
                                  ),
                                ),
                          value: effectiveHotspotActive,
                          onChanged: _toggling
                              ? null
                              : (value) => unawaited(_toggleHotspot(value)),
                        ),
                        if (_status.active && !_toggling)
                          DetailRow.stacked(
                            title: l.tetherUpstreamRouteLabel,
                            value: switch (_status.upstreamStatus) {
                              'vpn_locked' => l.tetherUpstreamVpnLocked(
                                _status.upstreamIface.isNotEmpty
                                    ? _status.upstreamIface
                                    : 'VPN',
                              ),
                              'healing' || 'leaked' => l.tetherUpstreamHealing,
                              _ => l.tetherUpstreamVerifying,
                            },
                          ),
                        if (!_toggling &&
                            !_status.active &&
                            _status.wifiHotspotActive)
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.info,
                              color: colors.primary,
                            ),
                            title: Text(l.tetherSystemHotspotOnWarnTitle),
                            subtitle: Text(l.tetherSystemHotspotOnWarnDesc),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(_toggleHotspot(true)),
                          ),
                        ListItem.toggle(
                          title: Text(l.tetherAutoShareOnVpn),
                          subtitle: Text(l.tetherAutoShareOnVpnDesc),
                          value: autoShare,
                          onChanged: (value) {
                            ref.read(autoShareOnVpnProvider.notifier).value =
                                value;
                          },
                        ),
                        ListItem.toggle(
                          title: Text(l.tetherIncludeUsb),
                          subtitle: Text(l.tetherIncludeUsbDesc),
                          value: includeUsb,
                          onChanged: (value) {
                            ref.read(tetherIncludeUsbProvider.notifier).value =
                                value;
                          },
                        ),
                        ListItem.toggle(
                          title: Text(l.tetherStrictKillSwitch),
                          subtitle: Text(l.tetherStrictKillSwitchDesc),
                          value: _status.strictKillSwitch,
                          onChanged: (value) => unawaited(() async {
                            final next = await app?.setTetherStrictKillSwitch(
                              enabled: value,
                            );
                            if (mounted && next != null) {
                              setState(() => _applyAndroidStatus(next));
                            }
                          }()),
                        ),
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.qrCode),
                          title: Text(l.hotspotQrTitle),
                          subtitle: Text(l.hotspotQrDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(showHotspotQrSheet(context)),
                        ),
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.customize),
                          title: Text(l.hotspotAutoTitle),
                          subtitle: Text(l.hotspotAutoDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(
                            showHotspotAutomationSheet(
                              context,
                              initialConfig: _status.automationConfig,
                              onStatusUpdated: (next) {
                                if (mounted) {
                                  setState(() => _applyAndroidStatus(next));
                                }
                              },
                            ),
                          ),
                        ),
                        ListItem(
                          leading: GlyphIcon(
                            _bankPrivacy?.isBankReady == true
                                ? AppGlyphs.verified
                                : (_bankPrivacy?.hotspotSafeHidden == true
                                      ? AppGlyphs.wifi
                                      : AppGlyphs.lock),
                            color: _bankPrivacy == null
                                ? null
                                : (_bankPrivacy!.isBankReady
                                      ? colors.success
                                      : (_bankPrivacy!.hotspotSafeHidden
                                            ? colors.primary
                                            : null)),
                          ),
                          title: Text(l.bankPrivacyHotspotShortcutTitle),
                          subtitle: Text(
                            _bankPrivacy == null
                                ? l.bankPrivacySubtitle
                                : (_bankPrivacy!.isBankSafe
                                      ? l.bankPrivacyHotspotShortcutDescSafe
                                      : (_bankPrivacy!.debugOnlyHidden
                                            ? l.bankPrivacyHeroDebugOnlyTitle
                                            : (_bankPrivacy!.hotspotSafeHidden
                                                  ? l.bankPrivacyHeroHotspotSafeTitle
                                                  : l.bankPrivacyHotspotShortcutDescExposed(
                                                      _bankPrivacy!
                                                                  .debugExposedCount >
                                                              0
                                                          ? _bankPrivacy!
                                                                .debugExposedCount
                                                          : _bankPrivacy!
                                                                .exposedCount,
                                                    )))),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(() async {
                            await showBankPrivacySheet(context);
                            if (mounted) unawaited(_refreshStatus());
                          }()),
                        ),
                      ],
                    ),
                    if (_status.active) ...[
                      const SizedBox(height: infoSectionSpacing),
                      generateSection(
                        title: l.tetherConnectedClientsTitle(
                          _status.connectedClientCount,
                        ),
                        items: [
                          if (_status.connectedClients.isEmpty)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.devices),
                              title: Text(l.tetherConnectedClientsEmpty),
                            )
                          else
                            for (final client in _status.connectedClients)
                              ListItem(
                                leading: GlyphIcon(
                                  client.blocked
                                      ? AppGlyphs.block
                                      : AppGlyphs.devices,
                                  color: client.blocked
                                      ? colors.error
                                      : colors.success,
                                ),
                                title: Text(
                                  client.displayTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: ValueListenableBuilder<int>(
                                  valueListenable: _liveExtraSecondsNotifier,
                                  builder: (_, extraSeconds, _) => Text(
                                    '${buildHotspotClientSummaryLine(client, l, live: true, extraSeconds: _liveClientExtraSeconds(client, extraSeconds))}'
                                    '${client.ip.isNotEmpty ? ' · ${client.ip}' : ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                trailing: const GlyphIcon(
                                  AppGlyphs.chevronForward,
                                ),
                                onTap: () => unawaited(
                                  showHotspotClientLimitSheet(
                                    context,
                                    client: client,
                                    clientBlockingSupported:
                                        _status.clientBlockingSupported,
                                    onStatusUpdated: (next) {
                                      if (mounted) {
                                        setState(
                                          () => _applyAndroidStatus(next),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ],
                    if (_status.blockedClients.isNotEmpty) ...[
                      const SizedBox(height: infoSectionSpacing),
                      generateSection(
                        title: l.tetherClientBlockedSection(
                          _status.blockedClients.length,
                        ),
                        items: [
                          for (final client in _status.blockedClients)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.block,
                                color: colors.error,
                              ),
                              title: Text(
                                client.displayTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${describeBlockReason(client.blockReason, l)} · '
                                '${client.mac.toUpperCase()}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () => unawaited(
                                showHotspotClientLimitSheet(
                                  context,
                                  client: client,
                                  clientBlockingSupported:
                                      _status.clientBlockingSupported,
                                  onStatusUpdated: (next) {
                                    if (mounted) {
                                      setState(() => _applyAndroidStatus(next));
                                    }
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: l.tetherClientHistorySection,
                      items: [
                        if (_status.dailyClientHistory.isEmpty)
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.clock),
                            title: Text(l.tetherClientHistoryEmpty),
                          )
                        else ...[
                          for (final day in _status.dailyClientHistory.take(
                            1,
                          )) ...[
                            DetailRow(
                              title: formatHotspotDayLabel(day.dayKey, l),
                              value: Text(
                                '${day.deviceCount} · '
                                '${formatHotspotBytes(day.totalBytes)}',
                                style: AppTextStyle.subheadline.of(
                                  context,
                                  emphasized: true,
                                ),
                              ),
                            ),
                            for (final device in day.devices.take(3))
                              ListItem(
                                leading: GlyphIcon(
                                  device.blocked
                                      ? AppGlyphs.block
                                      : AppGlyphs.devices,
                                  color: device.blocked
                                      ? colors.error
                                      : colors.primary,
                                ),
                                title: Text(
                                  device.displayTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: _isClientOnlineNow(device)
                                    ? ValueListenableBuilder<int>(
                                        valueListenable:
                                            _liveExtraSecondsNotifier,
                                        builder: (_, extraSeconds, _) => Text(
                                          buildHotspotClientSummaryLine(
                                            device,
                                            l,
                                            live: true,
                                            extraSeconds:
                                                _liveClientExtraSeconds(
                                                  device,
                                                  extraSeconds,
                                                ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      )
                                    : Text(
                                        buildHotspotClientSummaryLine(
                                          device,
                                          l,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                trailing: const GlyphIcon(
                                  AppGlyphs.chevronForward,
                                ),
                                onTap: () => unawaited(
                                  showHotspotClientLimitSheet(
                                    context,
                                    client: device,
                                    clientBlockingSupported:
                                        _status.clientBlockingSupported,
                                    onStatusUpdated: (next) {
                                      if (mounted) {
                                        setState(
                                          () => _applyAndroidStatus(next),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                          ],
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.clock),
                            title: Text(
                              l.tetherClientHistoryViewAll(
                                _status.dailyClientHistory.length,
                              ),
                            ),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(
                              showHotspotClientHistorySheet(
                                context,
                                initialStatus: _status,
                                onStatusUpdated: (next) {
                                  if (mounted) {
                                    setState(() => _applyAndroidStatus(next));
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: infoSectionSpacing),
                    if (isLegacyAndroid)
                      generateSection(
                        title: l.tetherLegacyAndroidTitle,
                        items: [
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.info,
                              color: colors.primary,
                            ),
                            title: Text(l.tetherLegacyAndroidTitle),
                            subtitle: Text(l.tetherLegacyAndroidDesc),
                          ),
                        ],
                      )
                    else
                      generateSection(
                        title: l.adbPairTitle,
                        items: [
                          DetailRow(
                            title: l.status,
                            value: Text(
                              adbStatusLabel,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(color: adbStatusColor),
                            ),
                          ),
                          if (_status.lastError.isNotEmpty)
                            DetailRow(
                              title: l.error,
                              value: Text(
                                _status.lastError,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.caption1
                                    .of(context)
                                    .copyWith(color: colors.error),
                              ),
                            ),
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.bolt),
                            title: Text(l.adbPairShowNotification),
                            subtitle: Text(l.adbPairSubtitle),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(_showPairingNotification()),
                          ),
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.settings),
                            title: Text(l.adbPairOpenSettings),
                            trailing: const GlyphIcon(AppGlyphs.openExternal),
                            onTap: () =>
                                unawaited(app?.openWirelessDebuggingSettings()),
                          ),
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.radar),
                            title: Text(l.adbDiagTitle),
                            subtitle: Text(l.adbDiagDesc),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () =>
                                unawaited(showAdbDiagnosticSheet(context)),
                          ),
                          ListItem.toggle(
                            title: Text(l.adbTcpModeTitle),
                            subtitle: Text(l.adbTcpModeDesc),
                            value: _status.adbTcpMode,
                            onChanged: (value) => unawaited(() async {
                              final next = await app?.setAdbTcpMode(
                                enabled: value,
                              );
                              if (mounted && next != null) {
                                setState(() => _applyAndroidStatus(next));
                              }
                            }()),
                          ),
                          if (!_status.rootAvailable &&
                              _status.adbTcpMode &&
                              !_status.usbDebuggingEnabled)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.info,
                                color: colors.primary,
                              ),
                              title: Text(l.adbUsbDebugOfflineWarnTitle),
                              subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
                              trailing: const GlyphIcon(AppGlyphs.openExternal),
                              onTap: () =>
                                  unawaited(app?.openDeveloperOptions()),
                            ),
                          ListItem.toggle(
                            title: Text(l.adbPairManualToggle),
                            value: _showManualPair,
                            onChanged: (value) =>
                                setState(() => _showManualPair = value),
                          ),
                          if (_showManualPair) ...[
                            FormRow(
                              title: l.adbPairCodeLabel,
                              trailing: FormRowTextField(
                                controller: _adbCodeController,
                                hintText: '123456',
                                keyboardType: TextInputType.number,
                                autocorrect: false,
                              ),
                            ),
                            FormRow(
                              title: l.adbPairHostLabel,
                              trailing: FormRowTextField(
                                controller: _adbHostController,
                                hintText: '192.168.1.x',
                                autocorrect: false,
                              ),
                            ),
                            FormRow(
                              title: l.adbPairPortLabel,
                              trailing: FormRowTextField(
                                controller: _adbPortController,
                                hintText: '37123',
                                keyboardType: TextInputType.number,
                                autocorrect: false,
                              ),
                            ),
                            if (_pairFeedback != null)
                              GroupedSectionItem(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  8,
                                ),
                                child: Text(
                                  _pairFeedback!,
                                  style: AppTextStyle.caption1.of(context),
                                ),
                              ),
                            GroupedSectionItem(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: _pairing
                                      ? null
                                      : () => unawaited(_submitManualPair()),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (_pairing)
                                        const ActivityIndicator(size: 16)
                                      else
                                        const GlyphIcon(
                                          AppGlyphs.checkCircle,
                                          fill: 1,
                                        ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          l.adbPairSubmit,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    if (showBrandGuide ||
                        !_status.batteryUnrestricted ||
                        showBgSettings) ...[
                      const SizedBox(height: infoSectionSpacing),
                      generateSection(
                        title: l.oemCompatSectionTitle,
                        items: [
                          if (showBrandGuide)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.info,
                                color: colors.primary,
                              ),
                              title: Text(switch (_status.oem) {
                                'xiaomi' => l.oemXiaomiGuideTitle,
                                'huawei' => l.oemHuaweiGuideTitle,
                                'samsung' => l.oemSamsungGuideTitle,
                                'transsion' => l.oemTranssionGuideTitle,
                                _ => l.oemOppoVivoGuideTitle,
                              }),
                              subtitle: Text(switch (_status.oem) {
                                'xiaomi' => l.oemXiaomiGuideDesc,
                                'huawei' => l.oemHuaweiGuideDesc,
                                'samsung' => l.oemSamsungGuideDesc,
                                'transsion' => l.oemTranssionGuideDesc,
                                _ => l.oemOppoVivoGuideDesc,
                              }),
                            ),
                          if (needsOemDevGuide)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.settings),
                              title: Text(l.oemOpenDeveloperOptions),
                              trailing: const GlyphIcon(AppGlyphs.openExternal),
                              onTap: () =>
                                  unawaited(app?.openDeveloperOptions()),
                            ),
                          if (!_status.batteryUnrestricted)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.bolt,
                                color: colors.primary,
                              ),
                              title: Text(l.batteryUnrestrictedTitle),
                              subtitle: Text(l.batteryUnrestrictedDesc),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () => unawaited(() async {
                                await batteryOptimization?.requestIgnore();
                                await _refreshStatus();
                              }()),
                            ),
                          if (showBgSettings)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.settings),
                              title: Text(l.oemOpenBackgroundSettings),
                              trailing: const GlyphIcon(AppGlyphs.openExternal),
                              onTap: () => unawaited(() async {
                                await app?.openOemBackgroundSettings();
                                await _refreshStatus();
                              }()),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: infoSectionSpacing),
                  ],
                  generateSection(
                    title: l.tetherBankProxySection,
                    items: [
                      ListItem.toggle(
                        leading: GlyphIcon(
                          AppGlyphs.wifi,
                          color: allowLan ? colors.success : colors.primary,
                        ),
                        title: Text(l.tetherBankProxyToggleTitle),
                        subtitle: Text(l.tetherBankProxyToggleDesc),
                        value: allowLan,
                        onChanged: (value) => unawaited(() async {
                          try {
                            ref
                                .read(patchClashConfigProvider.notifier)
                                .update(
                                  (state) => state.copyWith(allowLan: value),
                                );
                            if (value && !ref.read(isStartProvider)) {
                              await ref
                                  .read(setupActionProvider.notifier)
                                  .setRunning(true);
                            }
                            if (!value) {
                              if (mounted) setState(() => _pacPort = 0);
                            } else {
                              Future.delayed(
                                const Duration(milliseconds: 450),
                                () {
                                  if (mounted) unawaited(_refreshPacPort());
                                },
                              );
                            }
                            if (mounted && system.isAndroid) {
                              unawaited(_refreshStatus());
                            }
                          } catch (e) {
                            if (mounted) {
                              dialogs.showBanner(
                                compactError(e),
                                level: BannerLevel.error,
                              );
                            }
                          }
                        }()),
                      ),
                      if (allowLan) ...[
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.copy),
                          title: Text(l.hotspotProxyAddress),
                          subtitle: Text(displayedProxyAddress),
                          trailing: const GlyphIcon(AppGlyphs.copy),
                          onTap: () => unawaited(() async {
                            await Clipboard.setData(
                              ClipboardData(text: proxyAddress),
                            );
                            if (!context.mounted) return;
                            dialogs.showBanner(
                              l.hotspotCopiedTip(displayedProxyAddress),
                              level: BannerLevel.success,
                            );
                          }()),
                        ),
                        if (_pacPort > 0) ...[
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.link,
                              color: colors.primary,
                            ),
                            title: Text(l.tetherBankProxyPacTitle),
                            subtitle: Text(
                              hideIp
                                  ? maskedSensitiveValue
                                  : 'http://$host:$_pacPort/proxy.pac',
                            ),
                            trailing: const GlyphIcon(AppGlyphs.copy),
                            onTap: () => unawaited(() async {
                              final pacUrl = 'http://$host:$_pacPort/proxy.pac';
                              await Clipboard.setData(
                                ClipboardData(text: pacUrl),
                              );
                              if (!context.mounted) return;
                              dialogs.showBanner(
                                l.tetherBankProxyPacCopied(
                                  hideIp ? maskedSensitiveValue : pacUrl,
                                ),
                                level: BannerLevel.success,
                              );
                            }()),
                          ),
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.qrCode,
                              color: colors.primary,
                            ),
                            title: Text(l.tetherBankProxyPacQrTitle),
                            subtitle: Text(l.tetherBankProxyPacQrSubtitle),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () {
                              final pacUrl = 'http://$host:$_pacPort/proxy.pac';
                              unawaited(
                                showNestedSheet<void>(
                                  context,
                                  builder: (_) => _PacQrSheet(
                                    pacUrl: pacUrl,
                                    hideIp: hideIp,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.primary,
                          ),
                          title: Text(l.tetherBankProxyGuideTitle),
                          subtitle: Text(
                            l.tetherBankProxyGuideDesc(displayedProxyAddress),
                          ),
                        ),
                      ],
                      if (system.isAndroid) ...[
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.settings),
                          title: Text(l.tetherBankProxyOpenSystemHotspot),
                          trailing: const GlyphIcon(AppGlyphs.openExternal),
                          onTap: () => unawaited(app?.openTetheringSettings()),
                        ),
                        if (allowLan &&
                            _bankPrivacy?.usbDebuggingEnabled == true)
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.lock,
                              color: colors.primary,
                            ),
                            title: Text(l.tetherBankProxyHideDebugNow),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(() async {
                              final res = await app?.setBankStealthMode(
                                true,
                                mode: 'debug_only',
                              );
                              if (!mounted) return;
                              unawaited(_refreshStatus());
                              if (res != null) {
                                final msg = res.ok ? res.message : res.error;
                                if (msg.isNotEmpty) {
                                  dialogs.showBanner(
                                    msg,
                                    level: res.ok
                                        ? BannerLevel.success
                                        : BannerLevel.warning,
                                  );
                                }
                              }
                            }()),
                          ),
                      ],
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.tetherFallbackSection,
                    items: [
                      if (system.isAndroid) ...[
                        if (_status.shizukuInstalled) ...[
                          DetailRow(
                            title: l.tetherBackendShizuku,
                            value: Text(
                              shizukuLabel,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(color: shizukuColor),
                            ),
                          ),
                          if (_status.state == ShizukuState.noPermission)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.verified),
                              title: Text(l.shizukuRequestPermission),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () =>
                                  unawaited(_requestShizukuPermission()),
                            ),
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.openExternal),
                            title: Text(l.shizukuOpenApp),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(app?.openShizukuApp()),
                          ),
                        ] else
                          ListItem(
                            title: Text(l.tetherBackendShizuku),
                            subtitle: Text(l.shizukuOptionalNote),
                          ),
                        ListItem.toggle(
                          title: Text(l.hotspotRootShare),
                          subtitle: Text(l.hotspotRootShareDesc),
                          value: rootShare,
                          onChanged: (value) =>
                              unawaited(_toggleRootHotspot(value)),
                        ),
                      ],
                    ],
                    footer: l.hotspotSectionDesc,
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

class _PacQrSheet extends StatelessWidget {
  const _PacQrSheet({required this.pacUrl, required this.hideIp});

  final String pacUrl;
  final bool hideIp;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final visibleUrl = hideIp ? maskedSensitiveValue : pacUrl;

    return Scaffold(
      title: l.tetherBankProxyPacQrTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    items: [
                      GroupedSectionItem(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        child: Column(
                          children: [
                            Center(child: QrCodeView(data: pacUrl, size: 220)),
                            const SizedBox(height: 12),
                            Text(
                              visibleUrl,
                              textAlign: TextAlign.center,
                              style: AppTextStyle.subheadline.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l.tetherBankProxyPacQrDesc,
                              textAlign: TextAlign.center,
                              style: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.copy),
                        title: Text(l.tetherBankProxyPacTitle),
                        subtitle: Text(visibleUrl),
                        trailing: const GlyphIcon(AppGlyphs.copy),
                        onTap: () => unawaited(() async {
                          await Clipboard.setData(ClipboardData(text: pacUrl));
                          if (!context.mounted) return;
                          dialogs.showBanner(
                            l.tetherBankProxyPacCopied(visibleUrl),
                            level: BannerLevel.success,
                          );
                        }()),
                      ),
                    ],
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
