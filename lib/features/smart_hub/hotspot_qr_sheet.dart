import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

Future<void> showHotspotQrSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const HotspotQrSheet());
}

Future<void> showHotspotAutomationSheet(
  BuildContext context, {
  required HotspotAutomationConfig initialConfig,
  required ValueChanged<ShizukuTetherStatus> onStatusUpdated,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => HotspotAutomationSheet(
      initialConfig: initialConfig,
      onStatusUpdated: onStatusUpdated,
    ),
  );
}

Future<void> showAdbDiagnosticSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const AdbDiagnosticSheet(),
  );
}

class HotspotQrSheet extends StatefulWidget {
  const HotspotQrSheet({super.key});

  @override
  State<HotspotQrSheet> createState() => _HotspotQrSheetState();
}

class _HotspotQrSheetState extends State<HotspotQrSheet> {
  final _ssidController = TextEditingController();
  final _passphraseController = TextEditingController();
  SoftApConfigInfo _info = const SoftApConfigInfo.unsupported();
  bool _loading = false;
  bool _saving = false;
  bool _hidden = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (app != null) {
      _loading = true;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _ssidController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (app == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final info = await app!.getSoftApConfig();
    if (!mounted) return;
    setState(() {
      _info = info;
      _loading = false;
      _error = info.error.isNotEmpty ? info.error : null;
      if (info.ssid.isNotEmpty) {
        _ssidController.text = info.ssid;
      }
      _passphraseController.text = info.passphrase;
      _hidden = info.hidden;
    });
  }

  Future<void> _save() async {
    if (_saving || app == null) return;
    final l = context.appLocalizations;
    final ssid = _ssidController.text.trim();
    final pass = _passphraseController.text;
    if (ssid.isEmpty) {
      dialogs.showBanner(l.hotspotSsidEmptyError, level: BannerLevel.warning);
      return;
    }
    if (pass.isNotEmpty && (pass.length < 8 || pass.length > 63)) {
      dialogs.showBanner(
        l.hotspotPasswordMinLenError,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final next = await app!.updateSoftApConfig(
      ssid: ssid,
      passphrase: pass,
      hidden: _hidden,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (next.supported) {
        _info = next;
      }
      _error = next.error.isNotEmpty ? next.error : null;
    });
    if (next.ok) {
      dialogs.showBanner(l.hotspotWifiSavedTip, level: BannerLevel.success);
    } else if (next.error.isNotEmpty) {
      dialogs.showBanner(next.error, level: BannerLevel.warning);
    }
  }

  Future<void> _copyPassword() async {
    final pass = _passphraseController.text.trim();
    if (pass.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: pass));
    if (!mounted) return;
    dialogs.showBanner(
      context.appLocalizations.hotspotPasswordCopied,
      level: BannerLevel.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final qrData = _info.qrPayload;

    return Scaffold(
      title: l.hotspotQrTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.retry,
          isLoading: _loading,
          onPressed: _loading ? null : () => unawaited(_load()),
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
                  if (_loading)
                    generateSection(
                      items: [
                        ListItem(
                          leading: const ActivityIndicator(size: 18),
                          title: Text(l.hotspotQrTitle),
                        ),
                      ],
                    )
                  else if (!_info.supported)
                    generateSection(
                      items: [
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.warning,
                          ),
                          title: Text(l.hotspotQrTitle),
                          subtitle: Text(
                            (_error?.isNotEmpty == true)
                                ? _error!
                                : l.hotspotSoftApUnsupported,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    if (qrData.isNotEmpty) ...[
                      generateSection(
                        items: [
                          GroupedSectionItem(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                            child: Column(
                              children: [
                                Center(
                                  child: QrCodeView(data: qrData, size: 220),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _info.ssid,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyle.title3.of(context),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l.hotspotQrScanHint,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyle.caption1
                                      .of(context)
                                      .copyWith(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          if (_passphraseController.text.isNotEmpty)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.copy),
                              title: Text(l.hotspotCopyPassword),
                              subtitle: Text(_passphraseController.text),
                              onTap: () => unawaited(_copyPassword()),
                            ),
                        ],
                      ),
                      const SizedBox(height: infoSectionSpacing),
                    ],
                    generateSection(
                      title: l.hotspotQrTitle,
                      items: [
                        FormRow(
                          title: l.hotspotSsidLabel,
                          trailing: FormRowTextField(
                            controller: _ssidController,
                            hintText: 'FlClash-Hotspot',
                            autocorrect: false,
                          ),
                        ),
                        FormRow(
                          title: l.hotspotPasswordLabel,
                          trailing: FormRowTextField(
                            controller: _passphraseController,
                            hintText: '12345678',
                            autocorrect: false,
                          ),
                        ),
                        ListItem.toggle(
                          title: Text(l.hotspotHiddenSsidToggle),
                          value: _hidden,
                          onChanged: (value) => setState(() => _hidden = value),
                        ),
                        if (_error != null && _error!.isNotEmpty)
                          GroupedSectionItem(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                            child: Text(
                              _error!,
                              style: AppTextStyle.caption1
                                  .of(context)
                                  .copyWith(color: colors.error),
                            ),
                          ),
                        GroupedSectionItem(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _saving
                                  ? null
                                  : () => unawaited(_save()),
                              child: Text(
                                l.hotspotSaveWifiConfig,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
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

class HotspotAutomationSheet extends StatefulWidget {
  const HotspotAutomationSheet({
    super.key,
    required this.initialConfig,
    required this.onStatusUpdated,
  });

  final HotspotAutomationConfig initialConfig;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  State<HotspotAutomationSheet> createState() => _HotspotAutomationSheetState();
}

class _HotspotAutomationSheetState extends State<HotspotAutomationSheet> {
  static const _guestTimeOptions = [0, 30, 60, 120];
  static const _guestDataOptions = [0, 300, 500, 1024];
  static const _batteryOptions = [0, 15, 20, 30];
  static const _sleepOptions = [0, 30, 60, 120];
  static const _idleOptions = [0, 10, 15, 30];

  late HotspotAutomationConfig _config;
  bool _saving = false;
  HotspotAutomationConfig? _pendingConfig;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
  }

  Future<void> _save([HotspotAutomationConfig? next]) async {
    if (next != null) {
      setState(() => _config = next);
    }
    if (app == null) return;
    if (_saving) {
      _pendingConfig = next ?? _config;
      return;
    }
    setState(() => _saving = true);
    try {
      ShizukuTetherStatus lastStatus;
      var current = _config;
      while (true) {
        _pendingConfig = null;
        lastStatus = await app!.setHotspotAutomationConfig(current);
        if (!mounted) return;
        final queued = _pendingConfig;
        if (queued == null) break;
        current = queued;
      }
      widget.onStatusUpdated(lastStatus);
      dialogs.showBanner(
        context.appLocalizations.hotspotAutoSavedTip,
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) {
        _pendingConfig = null;
        setState(() => _saving = false);
      }
    }
  }

  int _selectedSleepMinutes() {
    if (_config.sleepTimerEndMs <= 0) return 0;
    final remainingMs =
        _config.sleepTimerEndMs - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs <= 0) return 0;
    final mins = (remainingMs / 60000).ceil();
    if (mins <= 40) return 30;
    if (mins <= 90) return 60;
    return 120;
  }

  String? _formatSleepUntil() {
    if (_config.sleepTimerEndMs <= DateTime.now().millisecondsSinceEpoch) {
      return null;
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(
      _config.sleepTimerEndMs,
    ).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Widget _buildOptionStrip({
    required List<int> options,
    required int selected,
    required String Function(int value) labelOf,
    required ValueChanged<int> onPick,
  }) {
    final colors = context.colorScheme;
    return GroupedSectionItem(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: ConnectedButtonGroup(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: ConnectedButton(
                selected: selected == options[i],
                first: i == 0,
                last: i == options.length - 1,
                outer: 10,
                inner: 4,
                background: colors.surfaceContainerHighest,
                semanticLabel: labelOf(options[i]),
                onTap: () => onPick(options[i]),
                builder: (foreground) => SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      labelOf(options[i]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption1
                          .of(context, emphasized: true)
                          .copyWith(color: foreground),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final sleepSelected = _selectedSleepMinutes();
    final sleepUntil = _formatSleepUntil();

    return Scaffold(
      title: l.hotspotAutoTitle,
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
                      ListItem.toggle(
                        title: Text(l.hotspotAutoNotifyNewClient),
                        subtitle: Text(l.hotspotAutoNotifyNewClientDesc),
                        value: _config.notifyNewClient,
                        onChanged: (value) => unawaited(
                          _save(_config.copyWith(notifyNewClient: value)),
                        ),
                      ),
                      ListItem.toggle(
                        title: Text(l.hotspotAutoWarn80),
                        subtitle: Text(l.hotspotAutoWarn80Desc),
                        value: _config.warnAt80Percent,
                        onChanged: (value) => unawaited(
                          _save(_config.copyWith(warnAt80Percent: value)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.hotspotAutoGuestTimeLabel,
                    items: [
                      _buildOptionStrip(
                        options: _guestTimeOptions,
                        selected: _config.guestTimeLimitMinutes,
                        labelOf: (v) => v == 0
                            ? l.hotspotAutoOff
                            : l.hotspotAutoMinOption(v),
                        onPick: (v) => unawaited(
                          _save(_config.copyWith(guestTimeLimitMinutes: v)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.hotspotAutoGuestDataLabel,
                    items: [
                      _buildOptionStrip(
                        options: _guestDataOptions,
                        selected: _config.guestDataLimitMb,
                        labelOf: (v) => v == 0
                            ? l.hotspotAutoOff
                            : l.hotspotAutoMbOption(v),
                        onPick: (v) => unawaited(
                          _save(_config.copyWith(guestDataLimitMb: v)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.hotspotAutoBatteryGuardLabel,
                    items: [
                      _buildOptionStrip(
                        options: _batteryOptions,
                        selected: _config.batteryGuardPercent,
                        labelOf: (v) => v == 0
                            ? l.hotspotAutoOff
                            : l.hotspotAutoBatteryOption(v),
                        onPick: (v) => unawaited(
                          _save(_config.copyWith(batteryGuardPercent: v)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: sleepUntil != null
                        ? '${l.hotspotAutoSleepTimerLabel} · ${l.hotspotAutoSleepActiveUntil(sleepUntil)}'
                        : l.hotspotAutoSleepTimerLabel,
                    items: [
                      _buildOptionStrip(
                        options: _sleepOptions,
                        selected: sleepSelected,
                        labelOf: (v) => v == 0
                            ? l.hotspotAutoOff
                            : l.hotspotAutoMinOption(v),
                        onPick: (v) {
                          final endMs = v <= 0
                              ? 0
                              : DateTime.now().millisecondsSinceEpoch +
                                    v * 60000;
                          unawaited(
                            _save(_config.copyWith(sleepTimerEndMs: endMs)),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.hotspotAutoIdleStopLabel,
                    items: [
                      _buildOptionStrip(
                        options: _idleOptions,
                        selected: _config.idleAutoStopMinutes,
                        labelOf: (v) => v == 0
                            ? l.hotspotAutoOff
                            : l.hotspotAutoMinOption(v),
                        onPick: (v) => unawaited(
                          _save(_config.copyWith(idleAutoStopMinutes: v)),
                        ),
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

class AdbDiagnosticSheet extends StatefulWidget {
  const AdbDiagnosticSheet({super.key});

  @override
  State<AdbDiagnosticSheet> createState() => _AdbDiagnosticSheetState();
}

class _AdbDiagnosticSheetState extends State<AdbDiagnosticSheet> {
  AdbDiagnosticResult _diag = const AdbDiagnosticResult.unsupported();
  bool _running = false;

  @override
  void initState() {
    super.initState();
    if (app != null) {
      _running = true;
      unawaited(_run());
    }
  }

  Future<void> _run() async {
    if (app == null) return;
    setState(() => _running = true);
    final res = await app!.runAdbDiagnostic();
    if (!mounted) return;
    setState(() {
      _diag = res;
      _running = false;
    });
  }

  String _recommendationText(AppLocalizations l) {
    return switch (_diag.recommendation) {
      'ready_wifi_need_usb_debug' => l.adbDiagRecReadyNeedUsbDebug,
      'ready_offline' => l.adbDiagRecReadyOffline,
      'ready_wifi_adb' => l.adbDiagRecReadyWifi,
      'ready_shizuku' => l.adbDiagRecReadyShizuku,
      'ready_root' => l.adbDiagRecReadyRoot,
      'need_android_11' => l.adbDiagRecNeedAndroid11,
      'need_pair' => l.adbDiagRecNeedPair,
      'need_usb_debug_for_offline' => l.adbDiagRecNeedUsbDebugOffline,
      'need_wifi_or_tcp' => l.adbDiagRecNeedWifiOrTcp,
      _ => l.adbDiagRecNeedToggle,
    };
  }

  bool get _isHealthy =>
      _diag.recommendation != 'ready_wifi_need_usb_debug' &&
      (_diag.recommendation.startsWith('ready_') ||
          _diag.daemonAlive ||
          _diag.tcpPortListening);

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final okColor = colors.success;
    final warnColor = colors.warning;

    Widget boolRow(String title, bool ok) {
      return DetailRow(
        title: title,
        value: Text(
          ok ? 'OK' : '—',
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: ok ? okColor : warnColor),
        ),
      );
    }

    return Scaffold(
      title: l.adbDiagTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.adbDiagRun,
          isLoading: _running,
          onPressed: _running ? null : () => unawaited(_run()),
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
                  generateSection(
                    items: [
                      if (_running)
                        ListItem(
                          leading: const ActivityIndicator(size: 18),
                          title: Text(l.adbDiagTitle),
                        )
                      else ...[
                        ListItem(
                          leading: GlyphIcon(
                            _isHealthy ? AppGlyphs.checkCircle : AppGlyphs.info,
                            color: _isHealthy ? okColor : warnColor,
                          ),
                          title: Text(_recommendationText(l)),
                        ),
                        DetailRow(
                          title: l.adbDiagSdkRow,
                          value: Text(
                            _diag.sdkInt > 0
                                ? 'Android SDK ${_diag.sdkInt}'
                                : '—',
                          ),
                        ),
                        boolRow(l.adbDiagWifiRow, _diag.wifiConnected),
                        boolRow(l.adbDiagPairedRow, _diag.adbPaired),
                        boolRow(
                          l.adbDiagUsbDebugRow,
                          _diag.usbDebuggingEnabled,
                        ),
                        boolRow(l.adbDiagDaemonRow, _diag.daemonAlive),
                        DetailRow(
                          title: l.adbDiagContractRow,
                          value: Text(
                            'v${_diag.contractVersion} / v${_diag.expectedContractVersion}',
                          ),
                        ),
                        DetailRow(
                          title: l.adbDiagTcpRow,
                          value: Text(
                            _diag.tcpPortListening
                                ? 'TCP ${_diag.tcpPort} OK'
                                : (_diag.tcpModeEnabled
                                      ? 'TCP ${_diag.tcpPort}'
                                      : l.hotspotAutoOff),
                            style: AppTextStyle.subheadline
                                .of(context, emphasized: true)
                                .copyWith(
                                  color: _diag.tcpPortListening
                                      ? okColor
                                      : warnColor,
                                ),
                          ),
                        ),
                        DetailRow(
                          title: l.adbDiagWirelessPortRow,
                          value: Text(
                            _diag.wirelessPort > 0
                                ? '${_diag.wirelessHost}:${_diag.wirelessPort}'
                                : '—',
                          ),
                        ),
                        DetailRow(
                          title: l.adbDiagShizukuRow,
                          value: Text(
                            _diag.shizukuGranted
                                ? 'OK'
                                : (_diag.shizukuRunning
                                      ? l.shizukuStateReady
                                      : (_diag.shizukuInstalled
                                            ? l.shizukuStateNotRunning
                                            : l.shizukuStateNotInstalled)),
                          ),
                        ),
                        boolRow(l.adbDiagRootRow, _diag.rootAvailable),
                        if (!_diag.usbDebuggingEnabled && !_diag.rootAvailable)
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.settings),
                            title: Text(l.oemOpenDeveloperOptions),
                            trailing: const GlyphIcon(AppGlyphs.openExternal),
                            onTap: () => unawaited(app?.openDeveloperOptions()),
                          ),
                      ],
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilledButton.icon(
                      onPressed: _running ? null : () => unawaited(_run()),
                      icon: const GlyphIcon(AppGlyphs.refresh, fill: 1),
                      label: Text(l.adbDiagRun),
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
