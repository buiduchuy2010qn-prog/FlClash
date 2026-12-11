import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_client_sheet.dart';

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
  late final ScrollController _scrollController;
  late ShizukuTetherStatus _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    _status = widget.initialStatus;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(systemActionProvider.notifier)
          .getShizukuTetherStatus();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAllHistory() async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(systemActionProvider.notifier)
          .clearHotspotClientHistory();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
      dialogs.showBanner(l.tetherClientHistoryCleared);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final raw = await ref
          .read(systemActionProvider.notifier)
          .exportHotspotState();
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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    if (_busy) return;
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
      final actions = ref.read(systemActionProvider.notifier);
      final ok = await actions.importHotspotState(raw.trim());
      if (!mounted) return;
      if (ok) {
        final next = await actions.getShizukuTetherStatus();
        if (!mounted) return;
        setState(() => _status = next);
        widget.onStatusUpdated(next);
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

  Widget _buildBackupSection(AppLocalizations l) {
    return generateSection(
      atTop: true,
      items: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.copy),
          title: Text(l.tetherHistoryExportJson),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _busy ? null : () => unawaited(_exportJson()),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.paste),
          title: Text(l.tetherHistoryImportJson),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _busy ? null : () => unawaited(_importJson()),
        ),
      ],
    );
  }

  Widget _buildChartSection(
    BuildContext context,
    AppLocalizations l,
    List<TetherDailyHistoryDay> chartDays,
  ) {
    final colors = context.colorScheme;
    final maxChartBytes = chartDays.fold<int>(
      0,
      (prev, item) => item.totalBytes > prev ? item.totalBytes : prev,
    );
    return generateSection(
      title: l.tetherHistoryChart7dTitle,
      items: [
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: SizedBox(
            height: 112,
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

  List<Widget> _buildBodyItems(
    BuildContext context,
    AppLocalizations l,
    List<TetherDailyHistoryDay> days,
    List<TetherDailyHistoryDay> chartDays,
    List<({String label, int bytes})> topDevices,
  ) {
    final colors = context.colorScheme;
    return [
      _buildBackupSection(l),
      if (chartDays.isNotEmpty) ...[
        const SizedBox(height: infoSectionSpacing),
        _buildChartSection(context, l, chartDays),
      ],
      if (topDevices.isNotEmpty) ...[
        const SizedBox(height: infoSectionSpacing),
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
      ],
      const SizedBox(height: infoSectionSpacing),
      if (days.isEmpty)
        generateSection(
          last: true,
          items: [
            ListItem(
              leading: const GlyphIcon(AppGlyphs.clock),
              title: Text(l.tetherClientHistoryEmpty),
            ),
          ],
        )
      else
        for (var idx = 0; idx < days.length; idx++) ...[
          _buildDaySection(context, l, days[idx], idx == days.length - 1),
          if (idx < days.length - 1) const SizedBox(height: infoSectionSpacing),
        ],
    ];
  }

  Widget _buildDaySection(
    BuildContext context,
    AppLocalizations l,
    TetherDailyHistoryDay day,
    bool isLast,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      last: isLast,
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
                HotspotClientLimitSheet.show(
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
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: _buildBodyItems(
                  context,
                  l,
                  days,
                  chartDays,
                  topDevices,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
