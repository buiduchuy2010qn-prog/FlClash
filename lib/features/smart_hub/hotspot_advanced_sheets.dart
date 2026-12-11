import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSoftApConfigSheet(BuildContext context) {
  return SoftApConfigSheet.show(context);
}

Future<void> showHotspotAutomationSheet(
  BuildContext context, {
  required HotspotAutomationConfig initialConfig,
  required ValueChanged<ShizukuTetherStatus> onStatusUpdated,
}) {
  return HotspotAutomationSheet.show(
    context,
    initialConfig: initialConfig,
    onStatusUpdated: onStatusUpdated,
  );
}

class SoftApConfigSheet extends ConsumerStatefulWidget {
  const SoftApConfigSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showNestedSheet<void>(
      context,
      builder: (_) => const SoftApConfigSheet(),
    );
  }

  @override
  ConsumerState<SoftApConfigSheet> createState() => _SoftApConfigSheetState();
}

class _SoftApConfigSheetState extends ConsumerState<SoftApConfigSheet> {
  late final ScrollController _scrollController;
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
    _scrollController = sheetScrollController(context);
    if (ref.read(mobileAppPluginProvider) != null) {
      _loading = true;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _ssidController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final info = await ref
        .read(systemActionProvider.notifier)
        .getSoftApConfig();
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
    if (_saving) return;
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
    final next = await ref
        .read(systemActionProvider.notifier)
        .updateSoftApConfig(ssid: ssid, passphrase: pass, hidden: _hidden);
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

  Widget _buildQrSection(
    BuildContext context,
    AppLocalizations l,
    String qrData,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      atTop: true,
      items: [
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            children: [
              Center(child: QrCodeView(data: qrData, size: 220)),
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
    );
  }

  Widget _buildConfigSection(
    BuildContext context,
    AppLocalizations l,
    bool atTop,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      atTop: atTop,
      last: true,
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
              style: ButtonStyle.from(minimumSize: const Size(64, 44)),
              onPressed: _saving ? null : () => unawaited(_save()),
              child: Text(
                l.hotspotSaveWifiConfig,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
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
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  if (_loading)
                    generateSection(
                      atTop: true,
                      items: [
                        ListItem(
                          leading: const ActivityIndicator(size: 18),
                          title: Text(l.hotspotQrTitle),
                        ),
                      ],
                    )
                  else if (!_info.supported)
                    generateSection(
                      atTop: true,
                      last: true,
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
                      _buildQrSection(context, l, qrData),
                      const SizedBox(height: infoSectionSpacing),
                    ],
                    _buildConfigSection(context, l, qrData.isEmpty),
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

class HotspotAutomationSheet extends ConsumerStatefulWidget {
  const HotspotAutomationSheet({
    super.key,
    required this.initialConfig,
    required this.onStatusUpdated,
  });

  static Future<void> show(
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

  final HotspotAutomationConfig initialConfig;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  ConsumerState<HotspotAutomationSheet> createState() =>
      _HotspotAutomationSheetState();
}

class _HotspotAutomationSheetState
    extends ConsumerState<HotspotAutomationSheet> {
  static const _guestTimeOptions = [0, 30, 60, 120];
  static const _guestDataOptions = [0, 300, 500, 1024];
  static const _batteryOptions = [0, 15, 20, 30];
  static const _sleepOptions = [0, 30, 60, 120];
  static const _idleOptions = [0, 10, 15, 30];

  late final ScrollController _scrollController;
  late HotspotAutomationConfig _config;
  bool _saving = false;
  HotspotAutomationConfig? _pendingConfig;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    _config = widget.initialConfig;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _save([HotspotAutomationConfig? next]) async {
    if (next != null) {
      setState(() => _config = next);
    }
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
        lastStatus = await ref
            .read(systemActionProvider.notifier)
            .setHotspotAutomationConfig(current);
        final queued = _pendingConfig;
        if (queued == null || !mounted) break;
        current = queued;
      }
      if (!mounted) return;
      setState(() => _config = lastStatus.automationConfig);
      widget.onStatusUpdated(lastStatus);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildOptionStrip({
    required List<int> options,
    required int selected,
    required String Function(int) labelOf,
    required ValueChanged<int> onPick,
  }) {
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                  height: 36,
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

  List<Widget> _buildAutomationSections(AppLocalizations l) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final remMin = _config.sleepTimerEndMs > nowMs
        ? ((_config.sleepTimerEndMs - nowMs) / 60000).ceil()
        : 0;
    final sleepSelected = remMin <= 0
        ? 0
        : _sleepOptions
              .skip(1)
              .reduce(
                (a, b) => (a - remMin).abs() <= (b - remMin).abs() ? a : b,
              );
    String? sleepUntil;
    if (_config.sleepTimerEndMs > nowMs) {
      final dt = DateTime.fromMillisecondsSinceEpoch(
        _config.sleepTimerEndMs,
      ).toLocal();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      sleepUntil = '$hh:$mm';
    }
    return [
      generateSection(
        atTop: true,
        items: [
          ListItem.toggle(
            title: Text(l.hotspotAutoNotifyNewClient),
            subtitle: Text(l.hotspotAutoNotifyNewClientDesc),
            value: _config.notifyNewClient,
            onChanged: (v) =>
                unawaited(_save(_config.copyWith(notifyNewClient: v))),
          ),
          ListItem.toggle(
            title: Text(l.hotspotAutoWarn80),
            subtitle: Text(l.hotspotAutoWarn80Desc),
            value: _config.warnAt80Percent,
            onChanged: (v) =>
                unawaited(_save(_config.copyWith(warnAt80Percent: v))),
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
            labelOf: (v) =>
                v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
            onPick: (v) =>
                unawaited(_save(_config.copyWith(guestTimeLimitMinutes: v))),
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
            labelOf: (v) =>
                v == 0 ? l.hotspotAutoOff : l.hotspotAutoMbOption(v),
            onPick: (v) =>
                unawaited(_save(_config.copyWith(guestDataLimitMb: v))),
          ),
        ],
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildTimerSections(l, sleepSelected, sleepUntil),
    ];
  }

  Widget _buildTimerSections(
    AppLocalizations l,
    int sleepSelected,
    String? sleepUntil,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.hotspotAutoBatteryGuardLabel,
          items: [
            _buildOptionStrip(
              options: _batteryOptions,
              selected: _config.batteryGuardPercent,
              labelOf: (v) =>
                  v == 0 ? l.hotspotAutoOff : l.hotspotAutoBatteryOption(v),
              onPick: (v) =>
                  unawaited(_save(_config.copyWith(batteryGuardPercent: v))),
            ),
          ],
        ),
        const SizedBox(height: infoSectionSpacing),
        generateSection(
          title: sleepUntil != null
              ? '${l.hotspotAutoSleepTimerLabel} · '
                    '${l.hotspotAutoSleepActiveUntil(sleepUntil)}'
              : l.hotspotAutoSleepTimerLabel,
          items: [
            _buildOptionStrip(
              options: _sleepOptions,
              selected: sleepSelected,
              labelOf: (v) =>
                  v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
              onPick: (v) {
                final endMs = v <= 0
                    ? 0
                    : DateTime.now().millisecondsSinceEpoch + v * 60000;
                unawaited(_save(_config.copyWith(sleepTimerEndMs: endMs)));
              },
            ),
          ],
        ),
        const SizedBox(height: infoSectionSpacing),
        generateSection(
          last: true,
          title: l.hotspotAutoIdleStopLabel,
          items: [
            _buildOptionStrip(
              options: _idleOptions,
              selected: _config.idleAutoStopMinutes,
              labelOf: (v) =>
                  v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
              onPick: (v) =>
                  unawaited(_save(_config.copyWith(idleAutoStopMinutes: v))),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.hotspotAutoTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(children: _buildAutomationSections(l)),
            ),
          ],
        ),
      ),
    );
  }
}
