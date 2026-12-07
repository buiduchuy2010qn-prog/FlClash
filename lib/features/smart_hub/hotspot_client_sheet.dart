import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/daily_traffic_store.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

String formatHotspotBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  if (bytes < 1024 * 1024 * 1024) {
    final mb = bytes / (1024 * 1024);
    return mb >= 100
        ? '${mb.toStringAsFixed(0)} MB'
        : '${mb.toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatHotspotDuration(int seconds) {
  if (seconds <= 0) return '0p';
  if (seconds < 60) return '${seconds}s';
  final totalMin = seconds ~/ 60;
  final hours = totalMin ~/ 60;
  final mins = totalMin % 60;
  if (hours <= 0) return '${totalMin}p';
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}p';
}

String formatHotspotLiveDuration(int seconds) {
  if (seconds <= 0) return '0s';
  if (seconds < 60) return '${seconds}s';
  final totalMin = seconds ~/ 60;
  final secs = seconds % 60;
  final sStr = secs.toString().padLeft(2, '0');
  if (totalMin < 60) return '${totalMin}p ${sStr}s';
  final hours = totalMin ~/ 60;
  final mins = (totalMin % 60).toString().padLeft(2, '0');
  return '${hours}h ${mins}p ${sStr}s';
}

String formatHotspotSessionClock(int seconds) {
  if (seconds <= 0) return '00:00';
  final hours = seconds ~/ 3600;
  final mins = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final secs = (seconds % 60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mins:$secs';
  return '$mins:$secs';
}

String formatHotspotTimeRange(int firstSeenMs, int lastSeenMs) {
  if (firstSeenMs <= 0 && lastSeenMs <= 0) return '';
  String fmt(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  final start = fmt(firstSeenMs > 0 ? firstSeenMs : lastSeenMs);
  final end = fmt(lastSeenMs > 0 ? lastSeenMs : firstSeenMs);
  return start == end ? start : '$start–$end';
}

String formatHotspotDayLabel(String dayKey, AppLocalizations l) {
  final now = DateTime.now().toLocal();
  final todayKey = dailyTrafficDayKey(now);
  if (dayKey == todayKey) return l.tetherClientTodayLabel;
  final yesterdayKey = dailyTrafficDayKey(
    now.subtract(const Duration(days: 1)),
  );
  if (dayKey == yesterdayKey) return l.tetherClientYesterdayLabel;
  final parsed = parseDailyTrafficDayKey(dayKey);
  if (parsed == null) return dayKey;
  final d = parsed.day.toString().padLeft(2, '0');
  final m = parsed.month.toString().padLeft(2, '0');
  return '$d/$m/${parsed.year}';
}

String describeBlockReason(String reason, AppLocalizations l) {
  return switch (reason) {
    'time_limit' => l.tetherClientReasonTime,
    'data_limit' => l.tetherClientReasonData,
    _ => l.tetherClientReasonManual,
  };
}

String buildHotspotClientSummaryLine(
  TetherConnectedClient client,
  AppLocalizations l, {
  bool live = false,
  int extraSeconds = 0,
}) {
  final effectiveSeconds =
      client.onlineSeconds + (live ? extraSeconds.clamp(0, 120) : 0);
  final dur = live
      ? formatHotspotLiveDuration(effectiveSeconds)
      : formatHotspotDuration(client.onlineSeconds);
  final dataStr = formatHotspotBytes(client.totalBytes);
  final approx = client.estimatedTraffic ? '~' : '';
  final timeQuota = client.timeLimitMinutes > 0
      ? ' / ${l.tetherClientMinutesShort(client.timeLimitMinutes)}'
      : '';
  final dataQuota = client.dataLimitMb > 0 ? ' / ${client.dataLimitMb} MB' : '';
  final base = '$dur$timeQuota · $approx$dataStr$dataQuota';
  if (client.blocked) {
    return '${l.tetherClientBlockedBadge} · $base';
  }
  return base;
}

Future<void> showHotspotClientLimitSheet(
  BuildContext context, {
  required TetherConnectedClient client,
  required bool clientBlockingSupported,
  required ValueChanged<ShizukuTetherStatus> onStatusUpdated,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => HotspotClientLimitSheet(
      client: client,
      clientBlockingSupported: clientBlockingSupported,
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

class HotspotClientLimitSheet extends StatefulWidget {
  const HotspotClientLimitSheet({
    super.key,
    required this.client,
    required this.clientBlockingSupported,
    required this.onStatusUpdated,
  });

  final TetherConnectedClient client;
  final bool clientBlockingSupported;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  State<HotspotClientLimitSheet> createState() =>
      _HotspotClientLimitSheetState();
}

class _HotspotClientLimitSheetState extends State<HotspotClientLimitSheet> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _timeMinutesController;
  late final TextEditingController _dataMbController;

  late bool _blocked;
  late String _blockReason;
  bool _saving = false;

  static const _timePresets = [0, 15, 30, 60, 120];
  static const _dataPresetsMb = [0, 100, 300, 500, 1024];

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(text: widget.client.nickname);
    _timeMinutesController = TextEditingController(
      text: widget.client.timeLimitMinutes > 0
          ? widget.client.timeLimitMinutes.toString()
          : '',
    );
    _dataMbController = TextEditingController(
      text: widget.client.dataLimitMb > 0
          ? widget.client.dataLimitMb.toString()
          : '',
    );
    _blocked = widget.client.blocked;
    _blockReason = widget.client.blockReason;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _timeMinutesController.dispose();
    _dataMbController.dispose();
    super.dispose();
  }

  int _parseMinutes() =>
      int.tryParse(_timeMinutesController.text.trim())?.clamp(0, 1440) ?? 0;

  int _parseDataMb() =>
      int.tryParse(_dataMbController.text.trim())?.clamp(0, 102400) ?? 0;

  Future<void> _saveLimits() async {
    if (_saving || app == null || !widget.client.canControlByMac) return;
    final l = context.appLocalizations;
    setState(() => _saving = true);
    try {
      final status = await app!.setHotspotClientLimit(
        mac: widget.client.normalizedMac,
        timeLimitMinutes: _parseMinutes(),
        dataLimitMb: _parseDataMb(),
        nickname: _nicknameController.text.trim(),
      );
      if (!mounted) return;
      widget.onStatusUpdated(status);
      dialogs.showBanner(l.tetherClientSavedTip, level: BannerLevel.success);
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setBlocked(bool blocked, {bool resetTodayQuota = false}) async {
    if (_saving || app == null || !widget.client.canControlByMac) return;
    setState(() => _saving = true);
    try {
      final status = await app!.setHotspotClientBlocked(
        mac: widget.client.normalizedMac,
        blocked: blocked,
        resetTodayQuota: resetTodayQuota,
      );
      if (!mounted) return;
      setState(() {
        _blocked = blocked;
        _blockReason = blocked ? 'manual' : '';
      });
      widget.onStatusUpdated(status);
      if (!blocked && resetTodayQuota) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final c = widget.client;
    final selectedMin = _parseMinutes();
    final selectedMb = _parseDataMb();
    final approxPrefix = c.estimatedTraffic ? '~' : '';
    final usageDetail =
        '$approxPrefix${formatHotspotBytes(c.totalBytes)} '
        '(↓${formatHotspotBytes(c.rxBytes)} · ↑${formatHotspotBytes(c.txBytes)})';

    return Scaffold(
      title: c.displayTitle,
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
                    title: l.tetherClientControlTitle,
                    items: [
                      if (c.ip.isNotEmpty)
                        DetailRow(
                          title: 'IP',
                          value: Text(
                            c.ip,
                            style: AppTextStyle.subheadline.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                        ),
                      if (c.mac.isNotEmpty)
                        DetailRow(
                          title: 'MAC',
                          value: Text(
                            c.mac.toUpperCase(),
                            style: AppTextStyle.subheadline.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                        ),
                      DetailRow(
                        title: l.tetherClientOnlineTime,
                        value: Text(
                          formatHotspotDuration(c.onlineSeconds),
                          style: AppTextStyle.subheadline
                              .of(context, emphasized: true)
                              .copyWith(color: colors.primary),
                        ),
                      ),
                      DetailRow.stacked(
                        title: l.tetherClientUsageToday,
                        value: usageDetail,
                      ),
                      if (_blocked)
                        DetailRow.stacked(
                          title: l.status,
                          value: describeBlockReason(_blockReason, l),
                        ),
                      FormRow(
                        title: l.tetherClientNicknameLabel,
                        trailing: FormRowTextField(
                          controller: _nicknameController,
                          hintText: l.tetherClientNicknameHint,
                          autocorrect: false,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.tetherClientTimeLimit,
                    items: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        child: ConnectedButtonGroup(
                          children: [
                            for (var i = 0; i < _timePresets.length; i++)
                              Expanded(
                                child: ConnectedButton(
                                  selected: selectedMin == _timePresets[i],
                                  first: i == 0,
                                  last: i == _timePresets.length - 1,
                                  outer: 10,
                                  inner: 4,
                                  background: colors.surfaceContainerHighest,
                                  semanticLabel: _timePresets[i] == 0
                                      ? l.tetherClientUnlimited
                                      : l.tetherClientMinutesShort(
                                          _timePresets[i],
                                        ),
                                  onTap: () => setState(() {
                                    _timeMinutesController.text =
                                        _timePresets[i] == 0
                                        ? ''
                                        : _timePresets[i].toString();
                                  }),
                                  builder: (foreground) => SizedBox(
                                    height: 34,
                                    child: Center(
                                      child: Text(
                                        _timePresets[i] == 0
                                            ? '∞'
                                            : l.tetherClientMinutesShort(
                                                _timePresets[i],
                                              ),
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
                      FormRow(
                        title: l.tetherClientTimeLimit,
                        trailing: FormRowTextField(
                          controller: _timeMinutesController,
                          hintText: l.tetherClientTimeLimitHint,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          autocorrect: false,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    title: l.tetherClientDataLimit,
                    items: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        child: ConnectedButtonGroup(
                          children: [
                            for (var i = 0; i < _dataPresetsMb.length; i++)
                              Expanded(
                                child: ConnectedButton(
                                  selected: selectedMb == _dataPresetsMb[i],
                                  first: i == 0,
                                  last: i == _dataPresetsMb.length - 1,
                                  outer: 10,
                                  inner: 4,
                                  background: colors.surfaceContainerHighest,
                                  semanticLabel: _dataPresetsMb[i] == 0
                                      ? l.tetherClientUnlimited
                                      : '${_dataPresetsMb[i]} MB',
                                  onTap: () => setState(() {
                                    _dataMbController.text =
                                        _dataPresetsMb[i] == 0
                                        ? ''
                                        : _dataPresetsMb[i].toString();
                                  }),
                                  builder: (foreground) => SizedBox(
                                    height: 34,
                                    child: Center(
                                      child: Text(
                                        switch (_dataPresetsMb[i]) {
                                          0 => '∞',
                                          1024 => '1G',
                                          final mb => '$mb',
                                        },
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
                      FormRow(
                        title: l.tetherClientDataLimit,
                        trailing: FormRowTextField(
                          controller: _dataMbController,
                          hintText: l.tetherClientDataLimitHint,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          autocorrect: false,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  generateSection(
                    items: [
                      ListItem.toggle(
                        leading: GlyphIcon(
                          _blocked ? AppGlyphs.lock : AppGlyphs.lockOpen,
                          color: _blocked ? colors.error : null,
                        ),
                        title: Text(l.tetherClientBlockToggle),
                        subtitle: Text(l.tetherClientBlockDesc),
                        value: _blocked,
                        onChanged:
                            _saving ||
                                !c.canControlByMac ||
                                !widget.clientBlockingSupported
                            ? null
                            : (value) => unawaited(_setBlocked(value)),
                      ),
                      if (_blocked && c.canControlByMac)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _saving
                                  ? null
                                  : () => unawaited(
                                      _setBlocked(false, resetTodayQuota: true),
                                    ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const GlyphIcon(AppGlyphs.lockOpen, fill: 1),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      l.tetherClientUnblockAndReset,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _saving || !c.canControlByMac
                                ? null
                                : () => unawaited(_saveLimits()),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_saving)
                                  const ActivityIndicator(size: 16)
                                else
                                  const GlyphIcon(
                                    AppGlyphs.checkCircle,
                                    fill: 1,
                                  ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    l.tetherClientSaveLimits,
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
                    footer: l.tetherClientLimitNotice,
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

class HotspotClientHistorySheet extends StatefulWidget {
  const HotspotClientHistorySheet({
    super.key,
    required this.initialStatus,
    required this.onStatusUpdated,
  });

  final ShizukuTetherStatus initialStatus;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  State<HotspotClientHistorySheet> createState() =>
      _HotspotClientHistorySheetState();
}

class _HotspotClientHistorySheetState extends State<HotspotClientHistorySheet> {
  late ShizukuTetherStatus _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  Future<void> _refresh() async {
    if (_busy || app == null) return;
    setState(() => _busy = true);
    try {
      final next = await app!.getShizukuTetherStatus();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAllHistory() async {
    if (_busy || app == null) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final next = await app!.clearHotspotClientHistory();
      if (!mounted) return;
      setState(() => _status = next);
      widget.onStatusUpdated(next);
      dialogs.showBanner(l.tetherClientHistoryCleared);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() async {
    if (_busy || app == null) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final raw = await app!.exportHotspotState();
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
    if (_busy || app == null) return;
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
      final res = await app!.importHotspotState(raw.trim());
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

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final days = _status.dailyClientHistory;
    final chartDays = days.take(7).toList().reversed.toList();
    final maxChartBytes = chartDays.fold<int>(
      0,
      (prev, item) => item.totalBytes > prev ? item.totalBytes : prev,
    );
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
                    generateSection(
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            formatHotspotBytes(day.totalBytes),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyle.caption2
                                                .of(context)
                                                .copyWith(
                                                  color:
                                                      colors.onSurfaceVariant,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Expanded(
                                            child: Align(
                                              alignment: Alignment.bottomCenter,
                                              child: FractionallySizedBox(
                                                heightFactor: maxChartBytes > 0
                                                    ? (day.totalBytes /
                                                              maxChartBytes)
                                                          .clamp(0.08, 1.0)
                                                    : 0.08,
                                                widthFactor: 0.72,
                                                child: DecoratedBox(
                                                  decoration: ShapeDecoration(
                                                    shape: AppShape.xs,
                                                    color: day.totalBytes > 0
                                                        ? colors.primary
                                                        : colors
                                                              .surfaceContainerHighest,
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
                                            style: AppTextStyle.caption2.of(
                                              context,
                                            ),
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
                    ),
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
                      generateSection(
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
                                  '${buildHotspotClientSummaryLine(device, l)} · '
                                  '${l.tetherClientSessionsCount(device.sessionCount)}'
                                  '${formatHotspotTimeRange(device.firstSeenMs, device.lastSeenMs).isNotEmpty ? ' (${formatHotspotTimeRange(device.firstSeenMs, device.lastSeenMs)})' : ''}',
                                  maxLines: 2,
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
                                      if (!mounted) return;
                                      setState(() => _status = next);
                                      widget.onStatusUpdated(next);
                                    },
                                  ),
                                ),
                              ),
                        ],
                      ),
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
