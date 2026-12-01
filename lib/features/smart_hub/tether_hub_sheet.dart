import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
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
  final _adbHostController = TextEditingController();
  final _adbPortController = TextEditingController();
  final _adbCodeController = TextEditingController();

  ShizukuTetherStatus _status = const ShizukuTetherStatus.unsupported();
  WindowsHotspotStatus _winHotspot = const WindowsHotspotStatus.unsupported();
  bool _loading = true;
  bool _refreshing = false;
  bool _toggling = false;
  bool _winToggling = false;
  bool _pairing = false;
  bool _showManualPair = false;
  String? _pairFeedback;
  Timer? _clientPollTimer;

  @override
  void initState() {
    super.initState();
    if (system.isAndroid) {
      unawaited(_refreshStatus());
      _clientPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (mounted && !_toggling && !_refreshing) {
          unawaited(_refreshStatus());
        }
      });
    } else if (system.isWindows) {
      unawaited(_refreshWindowsHotspot());
      _clientPollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
        if (mounted && _winHotspot.active && !_winToggling) {
          unawaited(_refreshWindowsHotspot());
        }
      });
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _clientPollTimer?.cancel();
    _adbHostController.dispose();
    _adbPortController.dispose();
    _adbCodeController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    if (system.isWindows) {
      await _refreshWindowsHotspot();
      return;
    }
    if (!system.isAndroid || app == null || _refreshing) return;
    _refreshing = true;
    try {
      final next = await app!.getShizukuTetherStatus();
      if (!mounted) return;
      setState(() {
        _status = next;
        _loading = false;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _refreshWindowsHotspot() async {
    if (!system.isWindows) return;
    final next = await WindowsHotspotHelper.getStatus();
    if (!mounted) return;
    setState(() {
      _winHotspot = next;
      _loading = false;
    });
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
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      }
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
    } finally {
      if (mounted) setState(() => _winToggling = false);
    }
  }

  Future<void> _toggleHotspot(bool enable) async {
    if (_toggling || !system.isAndroid || app == null) return;
    final l = context.appLocalizations;
    setState(() => _toggling = true);
    try {
      if (!enable) {
        final stopped = await app!.stopShizukuTether();
        if (mounted) setState(() => _status = stopped);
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
      }
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      } else if (!wasVpnEnabled) {
        await ref.read(setupActionProvider.notifier).restartVpn();
      }
      final res = await app!.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
        setState(() => _status = res.status!);
      } else {
        await _refreshStatus();
        if (!mounted) return;
        final msg = res.error == 'vpn_not_running'
            ? l.tetherVpnRequired
            : (res.message.isNotEmpty ? res.message : l.hotspotRootFailed);
        dialogs.showBanner(msg, level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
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
    final host = (localIp != null && localIp.isNotEmpty)
        ? localIp
        : (system.isWindows ? '192.168.137.1' : '192.168.43.1');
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
    final needsOemGuide =
        !_status.rootAvailable &&
        (_status.oem == 'xiaomi' ||
            _status.oem == 'oppo' ||
            _status.oem == 'vivo');

    final activeHotspotSubtitle = _status.active
        ? switch (_status.privilegeMode) {
            'root' => '${l.shizukuStateActive} · ${l.tetherBackendRoot}',
            'shizuku' => '${l.shizukuStateActive} · ${l.tetherBackendShizuku}',
            _ => '${l.shizukuStateActive} · ${l.tetherBackendAdb}',
          }
        : l.tetherHotspotToggleDesc;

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
        builder: (context) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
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
                            color: _winHotspot.active ? colors.success : null,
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
                        : (value) => unawaited(_toggleWindowsHotspot(value)),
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
                    onTap: () => unawaited(WindowsHotspotHelper.openSettings()),
                  ),
                ],
              ),
              if (_winHotspot.active && _winHotspot.clients.isNotEmpty) ...[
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
                            _status.active ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                            color: _status.active ? colors.success : null,
                          ),
                    title: Text(l.tetherHotspotToggle),
                    subtitle: Text(activeHotspotSubtitle),
                    value: _status.active,
                    onChanged: _toggling
                        ? null
                        : (value) => unawaited(_toggleHotspot(value)),
                  ),
                  ListItem.toggle(
                    title: Text(l.tetherAutoShareOnVpn),
                    subtitle: Text(l.tetherAutoShareOnVpnDesc),
                    value: autoShare,
                    onChanged: (value) {
                      ref.read(autoShareOnVpnProvider.notifier).value = value;
                    },
                  ),
                  ListItem.toggle(
                    title: Text(l.tetherIncludeUsb),
                    subtitle: Text(l.tetherIncludeUsbDesc),
                    value: includeUsb,
                    onChanged: (value) {
                      ref.read(tetherIncludeUsbProvider.notifier).value = value;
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
                        setState(() => _status = next);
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
                          if (mounted) setState(() => _status = next);
                        },
                      ),
                    ),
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
                          subtitle: Text(
                            '${buildHotspotClientSummaryLine(client, l)}'
                            '${client.ip.isNotEmpty ? ' · ${client.ip}' : ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(
                            showHotspotClientLimitSheet(
                              context,
                              client: client,
                              clientBlockingSupported:
                                  _status.clientBlockingSupported,
                              onStatusUpdated: (next) {
                                if (mounted) setState(() => _status = next);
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
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(
                          showHotspotClientLimitSheet(
                            context,
                            client: client,
                            clientBlockingSupported:
                                _status.clientBlockingSupported,
                            onStatusUpdated: (next) {
                              if (mounted) setState(() => _status = next);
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
                    for (final day in _status.dailyClientHistory.take(1)) ...[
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
                          subtitle: Text(
                            buildHotspotClientSummaryLine(device, l),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(
                            showHotspotClientLimitSheet(
                              context,
                              client: device,
                              clientBlockingSupported:
                                  _status.clientBlockingSupported,
                              onStatusUpdated: (next) {
                                if (mounted) setState(() => _status = next);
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
                            if (mounted) setState(() => _status = next);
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
                      leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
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
                      onTap: () => unawaited(showAdbDiagnosticSheet(context)),
                    ),
                    ListItem.toggle(
                      title: Text(l.adbTcpModeTitle),
                      subtitle: Text(l.adbTcpModeDesc),
                      value: _status.adbTcpMode,
                      onChanged: (value) => unawaited(() async {
                        final next = await app?.setAdbTcpMode(enabled: value);
                        if (mounted && next != null) {
                          setState(() => _status = next);
                        }
                      }()),
                    ),
                    if (!_status.rootAvailable &&
                        _status.adbTcpMode &&
                        !_status.usbDebuggingEnabled)
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.info,
                          color: colors.warning,
                        ),
                        title: Text(l.adbUsbDebugOfflineWarnTitle),
                        subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
                        trailing: const GlyphIcon(AppGlyphs.openExternal),
                        onTap: () => unawaited(app?.openDeveloperOptions()),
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          child: Text(
                            _pairFeedback!,
                            style: AppTextStyle.caption1.of(context),
                          ),
                        ),
                      Padding(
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
                                Text(l.adbPairSubmit),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              if (needsOemGuide || !_status.batteryUnrestricted) ...[
                const SizedBox(height: infoSectionSpacing),
                generateSection(
                  title: l.oemCompatSectionTitle,
                  items: [
                    if (needsOemGuide)
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.info,
                          color: colors.warning,
                        ),
                        title: Text(
                          _status.oem == 'xiaomi'
                              ? l.oemXiaomiGuideTitle
                              : l.oemOppoVivoGuideTitle,
                        ),
                        subtitle: Text(
                          _status.oem == 'xiaomi'
                              ? l.oemXiaomiGuideDesc
                              : l.oemOppoVivoGuideDesc,
                        ),
                      ),
                    if (needsOemGuide)
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.settings),
                        title: Text(l.oemOpenDeveloperOptions),
                        trailing: const GlyphIcon(AppGlyphs.openExternal),
                        onTap: () => unawaited(app?.openDeveloperOptions()),
                      ),
                    if (!_status.batteryUnrestricted)
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.bolt,
                          color: colors.warning,
                        ),
                        title: Text(l.batteryUnrestrictedTitle),
                        subtitle: Text(l.batteryUnrestrictedDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(() async {
                          await batteryOptimization?.requestIgnore();
                          await _refreshStatus();
                        }()),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: infoSectionSpacing),
            ],
            generateSection(
              title: l.tetherFallbackSection,
              items: [
                ListItem.toggle(
                  title: Text(l.hotspotLanProxy),
                  subtitle: Text(l.hotspotLanProxyDesc),
                  value: allowLan,
                  onChanged: (value) {
                    ref
                        .read(patchClashConfigProvider.notifier)
                        .update((state) => state.copyWith(allowLan: value));
                  },
                ),
                if (allowLan)
                  ListItem(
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
                      );
                    }()),
                  ),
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
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(_requestShizukuPermission()),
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
                    onChanged: (value) => unawaited(_toggleRootHotspot(value)),
                  ),
                ],
              ],
              footer: l.hotspotSectionDesc,
            ),
          ],
        ),
      ),
    );
  }
}
