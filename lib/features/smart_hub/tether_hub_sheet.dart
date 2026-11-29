import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/plugins/app.dart';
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
  bool _loading = true;
  bool _toggling = false;
  bool _pairing = false;
  bool _showManualPair = false;
  String? _pairFeedback;

  @override
  void initState() {
    super.initState();
    if (system.isAndroid) {
      unawaited(_refreshStatus());
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _adbHostController.dispose();
    _adbPortController.dispose();
    _adbCodeController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    if (!system.isAndroid || app == null) return;
    final next = await app!.getShizukuTetherStatus();
    if (!mounted) return;
    setState(() {
      _status = next;
      _loading = false;
    });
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
      if (!ref.read(vpnSettingProvider).enable) {
        ref
            .read(vpnSettingProvider.notifier)
            .update((state) => state.copyWith(enable: true));
      }
      if (!ref.read(isStartProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      }
      final res = await app!.startShizukuTether(includeUsb: includeUsb);
      if (!mounted) return;
      if (res.ok && res.status != null) {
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

    final (statusLabel, statusColor) = switch (_status.state) {
      ShizukuState.notInstalled => (l.shizukuStateNotInstalled, colors.error),
      ShizukuState.notRunning => (l.shizukuStateNotRunning, colors.warning),
      ShizukuState.noPermission => (l.shizukuStateNoPermission, colors.warning),
      ShizukuState.ready => (l.shizukuStateReady, colors.primary),
      ShizukuState.active => (l.shizukuStateActive, colors.success),
    };

    final (backendLabel, backendColor) = switch (_status.privilegeMode) {
      'adb' => (l.tetherBackendAdb, colors.success),
      'shizuku' => (l.tetherBackendShizuku, colors.primary),
      _ => (l.tetherBackendNone, colors.onSurfaceVariant),
    };

    return Scaffold(
      title: l.tetherHubTitle,
      iconActions: [
        if (system.isAndroid)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.appTrafficRefresh,
            isLoading: _loading,
            onPressed: _loading ? null : () => unawaited(_refreshStatus()),
          ),
      ],
      body: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(
          top: context.contentTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          if (system.isAndroid) ...[
            generateSection(
              title: l.shizukuStatusTitle,
              items: [
                DetailRow(
                  title: l.status,
                  value: Text(
                    statusLabel,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(color: statusColor),
                  ),
                ),
                DetailRow(
                  title: l.tetherBackendLabel,
                  value: Text(
                    backendLabel,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(color: backendColor),
                  ),
                ),
                if (_status.adbTcpActivePort > 0)
                  DetailRow(
                    title: 'TCP',
                    value: Text(
                      l.adbTcpActiveBadge(_status.adbTcpActivePort),
                      style: AppTextStyle.caption1
                          .of(context)
                          .copyWith(color: colors.success),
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
                if (_status.state == ShizukuState.noPermission)
                  ListItem(
                    leading: const GlyphIcon(AppGlyphs.verified),
                    title: Text(l.shizukuRequestPermission),
                    trailing: const GlyphIcon(AppGlyphs.chevronForward),
                    onTap: () => unawaited(_requestShizukuPermission()),
                  ),
                if (_status.privilegeMode == 'shizuku' ||
                    _status.state == ShizukuState.notRunning)
                  ListItem(
                    leading: const GlyphIcon(AppGlyphs.openExternal),
                    title: Text(l.shizukuOpenApp),
                    trailing: const GlyphIcon(AppGlyphs.chevronForward),
                    onTap: () => unawaited(app?.openShizukuApp()),
                  ),
              ],
            ),
            const SizedBox(height: infoSectionSpacing),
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
                  subtitle: Text(l.tetherHotspotToggleDesc),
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
              ],
            ),
            const SizedBox(height: infoSectionSpacing),
            generateSection(
              title: l.adbPairTitle,
              items: [
                DetailRow(
                  title: l.status,
                  value: Text(
                    _status.adbPaired
                        ? l.adbPairedStatus
                        : l.adbNotPairedStatus,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(
                          color: _status.adbPaired
                              ? colors.success
                              : colors.warning,
                        ),
                  ),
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
                  onTap: () => unawaited(app?.openWirelessDebuggingSettings()),
                ),
                ListItem.toggle(
                  title: Text(l.adbPairSubmit),
                  value: _showManualPair,
                  onChanged: (value) => setState(() => _showManualPair = value),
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
                              const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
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
              ListItem(
                title: Text(l.hotspotProxyAddress),
                subtitle: Text(displayedProxyAddress),
                trailing: const GlyphIcon(AppGlyphs.copy),
                onTap: () => unawaited(() async {
                  await Clipboard.setData(ClipboardData(text: proxyAddress));
                  if (!context.mounted) return;
                  dialogs.showBanner(l.hotspotCopiedTip(displayedProxyAddress));
                }()),
              ),
              if (system.isAndroid)
                ListItem.toggle(
                  title: Text(l.hotspotRootShare),
                  subtitle: Text(l.hotspotRootShareDesc),
                  value: rootShare,
                  onChanged: (value) => unawaited(_toggleRootHotspot(value)),
                ),
            ],
            footer: l.hotspotSectionDesc,
          ),
        ],
      ),
    );
  }
}
