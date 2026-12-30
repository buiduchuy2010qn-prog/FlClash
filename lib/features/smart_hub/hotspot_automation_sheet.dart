import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_client_sheet.dart';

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

Future<void> showHotspotClientHistorySheet(
  BuildContext context, {
  required ShizukuTetherStatus initialStatus,
  required ValueChanged<ShizukuTetherStatus> onStatusUpdated,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => HotspotClientHistorySheet(
      initialStatus: initialStatus,
      onStatusUpdated: onStatusUpdated,
    ),
  );
}

class HotspotAutomationSheet extends ConsumerStatefulWidget {
  const HotspotAutomationSheet({
    super.key,
    required this.initialConfig,
    required this.onStatusUpdated,
  });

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

  late final ScrollController _controller;
  late HotspotAutomationConfig _config;
  late HotspotAutomationConfig _committedConfig;
  var _saving = false;
  HotspotAutomationConfig? _pendingConfig;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    _config = widget.initialConfig;
    _committedConfig = widget.initialConfig;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save([HotspotAutomationConfig? next]) async {
    if (next != null) {
      setState(() => _config = next);
    }
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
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
        lastStatus = await plugin.setHotspotAutomationConfig(current);
        _committedConfig = current;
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
    } catch (e) {
      if (mounted) {
        setState(() => _config = _committedConfig);
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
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

  Widget _buildOptionSection({
    required BuildContext context,
    required String title,
    required List<int> options,
    required int selected,
    required String Function(int value) labelOf,
    required ValueChanged<int> onPick,
  }) {
    final colors = context.colorScheme;
    return generateSection(
      title: title,
      items: [
        GroupedSectionItem(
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
        ),
      ],
    );
  }

  List<Widget> _buildOptionSections(BuildContext context) {
    final l = context.appLocalizations;
    final sleepSelected = _selectedSleepMinutes();
    final sleepUntil = _formatSleepUntil();
    final sleepTitle = sleepUntil != null
        ? '${l.hotspotAutoSleepTimerLabel} · '
              '${l.hotspotAutoSleepActiveUntil(sleepUntil)}'
        : l.hotspotAutoSleepTimerLabel;
    return [
      _buildOptionSection(
        context: context,
        title: l.hotspotAutoGuestTimeLabel,
        options: _guestTimeOptions,
        selected: _config.guestTimeLimitMinutes,
        labelOf: (v) => v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
        onPick: (v) =>
            unawaited(_save(_config.copyWith(guestTimeLimitMinutes: v))),
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildOptionSection(
        context: context,
        title: l.hotspotAutoGuestDataLabel,
        options: _guestDataOptions,
        selected: _config.guestDataLimitMb,
        labelOf: (v) => v == 0 ? l.hotspotAutoOff : l.hotspotAutoMbOption(v),
        onPick: (v) => unawaited(_save(_config.copyWith(guestDataLimitMb: v))),
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildOptionSection(
        context: context,
        title: l.hotspotAutoBatteryGuardLabel,
        options: _batteryOptions,
        selected: _config.batteryGuardPercent,
        labelOf: (v) =>
            v == 0 ? l.hotspotAutoOff : l.hotspotAutoBatteryOption(v),
        onPick: (v) =>
            unawaited(_save(_config.copyWith(batteryGuardPercent: v))),
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildOptionSection(
        context: context,
        title: sleepTitle,
        options: _sleepOptions,
        selected: sleepSelected,
        labelOf: (v) => v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
        onPick: (v) {
          final endMs = v <= 0
              ? 0
              : DateTime.now().millisecondsSinceEpoch + v * 60000;
          unawaited(_save(_config.copyWith(sleepTimerEndMs: endMs)));
        },
      ),
      const SizedBox(height: infoSectionSpacing),
      _buildOptionSection(
        context: context,
        title: l.hotspotAutoIdleStopLabel,
        options: _idleOptions,
        selected: _config.idleAutoStopMinutes,
        labelOf: (v) => v == 0 ? l.hotspotAutoOff : l.hotspotAutoMinOption(v),
        onPick: (v) =>
            unawaited(_save(_config.copyWith(idleAutoStopMinutes: v))),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.hotspotAutoTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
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
                  ..._buildOptionSections(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HotspotClientHistorySheet extends ConsumerStatefulWidget {
  const HotspotClientHistorySheet({
    super.key,
    required this.initialStatus,
    required this.onStatusUpdated,
  });

  final ShizukuTetherStatus initialStatus;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  ConsumerState<HotspotClientHistorySheet> createState() =>
      _HotspotClientHistorySheetState();
}

class _HotspotClientHistorySheetState
    extends ConsumerState<HotspotClientHistorySheet> {
  late final ScrollController _controller;
  late ShizukuTetherStatus _status;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    _status = widget.initialStatus;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    if (mounted) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    }
  }

  Future<void> _refresh() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_busy || plugin == null) return;
    setState(() => _busy = true);
    try {
      final next = await plugin.getShizukuTetherStatus();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAllHistory() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_busy || plugin == null) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final next = await plugin.clearHotspotClientHistory();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
      dialogs.showBanner(l.tetherClientHistoryCleared);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_busy || plugin == null) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final raw = await plugin.exportHotspotState();
      if (!mounted) return;
      if (raw == null || raw.trim().isEmpty) {
        dialogs.showBanner(
          l.tetherHistoryImportFailed,
          level: BannerLevel.warning,
        );
        return;
      }
      await Clipboard.setData(ClipboardData(text: raw));
      if (!mounted) return;
      dialogs.showBanner(
        l.tetherHistoryExportCopied,
        level: BannerLevel.success,
      );
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_busy || plugin == null) return;
    final l = context.appLocalizations;
    final raw = await dialogs.showCommonDialog<String>(
      child: InputDialog(
        title: l.tetherHistoryImportJson,
        value: '',
        labelText: l.tetherHistoryImportHint,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return l.tetherHistoryImportFailed;
          }
          return null;
        },
      ),
    );
    if (!mounted || raw == null || raw.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final res = await plugin.importHotspotState(raw.trim());
      if (!mounted) return;
      if (res.ok) {
        setState(() => _status = res.status);
        widget.onStatusUpdated(res.status);
        dialogs.showBanner(
          l.tetherHistoryImportSuccess,
          level: BannerLevel.success,
        );
      } else {
        dialogs.showBanner(
          l.tetherHistoryImportFailed,
          level: BannerLevel.warning,
        );
      }
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<({String label, int bytes})> _topDevices(
    List<TetherDailyHistoryDay> days,
  ) {
    final totals = <String, int>{};
    final labels = <String, String>{};
    for (final day in days.take(7)) {
      for (final d in day.devices) {
        final key = d.normalizedMac.isNotEmpty
            ? d.normalizedMac
            : d.displayTitle;
        totals[key] = (totals[key] ?? 0) + d.totalBytes;
        labels.putIfAbsent(key, () => d.displayTitle);
      }
    }
    final list = [
      for (final entry in totals.entries)
        (label: labels[entry.key] ?? entry.key, bytes: entry.value),
    ]..sort((a, b) => b.bytes.compareTo(a.bytes));
    return list.take(5).toList();
  }

  Widget _buildChartSection(
    BuildContext context,
    List<TetherDailyHistoryDay> chartDays,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final maxChartBytes = chartDays.fold<int>(
      0,
      (prev, item) => item.totalBytes > prev ? item.totalBytes : prev,
    );
    return generateSection(
      title: l.tetherHistoryChart7dTitle,
      items: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in chartDays)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            formatHotspotBytes(day.totalBytes),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.caption2
                                .of(context)
                                .copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: maxChartBytes > 0
                                    ? (day.totalBytes / maxChartBytes).clamp(
                                        0.08,
                                        1.0,
                                      )
                                    : 0.08,
                                widthFactor: 0.72,
                                child: DecoratedBox(
                                  decoration: ShapeDecoration(
                                    shape: AppShape.xs,
                                    color: day.totalBytes > 0
                                        ? colors.primary
                                        : colors.surfaceContainerHighest,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            day.dayKey.length >= 10
                                ? day.dayKey.substring(5)
                                : day.dayKey,
                            maxLines: 1,
                            style: AppTextStyle.caption2.of(context),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDaySection(BuildContext context, TetherDailyHistoryDay day) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.tetherClientDaySummary(
        formatHotspotDayLabel(day.dayKey, l),
        day.deviceCount,
        formatHotspotBytes(day.totalBytes),
      ),
      items: [
        if (day.devices.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.devices),
            title: Text(l.tetherClientHistoryEmpty),
          )
        else
          for (final device in day.devices)
            ListItem(
              leading: GlyphIcon(
                device.blocked ? AppGlyphs.block : AppGlyphs.devices,
                color: device.blocked ? colors.error : colors.primary,
              ),
              title: Text(
                device.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${buildHotspotClientSummaryLine(device, l)} · '
                '${l.tetherClientSessionsCount(device.sessionCount)}'
                '${formatHotspotTimeRange(device.firstSeenMs, device.lastSeenMs).isNotEmpty ? ' (${formatHotspotTimeRange(device.firstSeenMs, device.lastSeenMs)})' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(
                showHotspotClientLimitSheet(
                  context,
                  client: device,
                  clientBlockingSupported: _status.clientBlockingSupported,
                  onStatusUpdated: (next) {
                    if (!mounted) return;
                    setState(() => _status = next);
                    widget.onStatusUpdated(next);
                  },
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
    final days = _status.dailyClientHistory;
    final chartDays = days.take(7).toList().reversed.toList();
    final topDevices = _topDevices(days);

    return Scaffold(
      title: l.tetherClientHistoryTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.appTrafficRefresh,
          isLoading: _busy,
          onPressed: _busy ? null : () => unawaited(_refresh()),
        ),
        IconButtonData(
          glyph: AppGlyphs.delete,
          tooltip: l.tetherClientHistoryClear,
          onPressed: days.isEmpty || _busy
              ? null
              : () => unawaited(_clearAllHistory()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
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
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.copy),
                        title: Text(l.tetherHistoryExportJson),
                        onTap: _busy ? null : () => unawaited(_exportJson()),
                      ),
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.cloudDownload),
                        title: Text(l.tetherHistoryImportJson),
                        onTap: _busy ? null : () => unawaited(_importJson()),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  if (chartDays.isNotEmpty) ...[
                    _buildChartSection(context, chartDays),
                    const SizedBox(height: infoSectionSpacing),
                  ],
                  if (topDevices.isNotEmpty) ...[
                    generateSection(
                      title: l.tetherHistoryTopDevicesTitle,
                      items: [
                        for (final dev in topDevices)
                          DetailRow(
                            title: dev.label,
                            value: Text(
                              formatHotspotBytes(dev.bytes),
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(color: colors.primary),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: infoSectionSpacing),
                  ],
                  if (days.isEmpty)
                    generateSection(
                      items: [
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.clock),
                          title: Text(l.tetherClientHistoryEmpty),
                        ),
                      ],
                    )
                  else
                    for (final day in days) ...[
                      _buildDaySection(context, day),
                      const SizedBox(height: infoSectionSpacing),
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
