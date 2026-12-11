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

import 'hotspot_client_history_sheet.dart';

export 'hotspot_client_history_sheet.dart';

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
  return HotspotClientLimitSheet.show(
    context,
    client: client,
    clientBlockingSupported: clientBlockingSupported,
    onStatusUpdated: onStatusUpdated,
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

class HotspotClientLimitSheet extends ConsumerStatefulWidget {
  const HotspotClientLimitSheet({
    super.key,
    required this.client,
    required this.clientBlockingSupported,
    required this.onStatusUpdated,
  });

  static Future<void> show(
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

  final TetherConnectedClient client;
  final bool clientBlockingSupported;
  final ValueChanged<ShizukuTetherStatus> onStatusUpdated;

  @override
  ConsumerState<HotspotClientLimitSheet> createState() =>
      _HotspotClientLimitSheetState();
}

class _HotspotClientLimitSheetState
    extends ConsumerState<HotspotClientLimitSheet> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _timeMinutesController;
  late final TextEditingController _dataMbController;
  late final ScrollController _scrollController;

  late bool _blocked;
  late String _blockReason;
  bool _saving = false;

  static const _timePresets = [0, 15, 30, 60, 120];
  static const _dataPresetsMb = [0, 100, 300, 500, 1024];

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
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
    _scrollController.dispose();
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
    if (_saving || !widget.client.canControlByMac) return;
    final l = context.appLocalizations;
    setState(() => _saving = true);
    try {
      final status = await ref
          .read(systemActionProvider.notifier)
          .setHotspotClientLimit(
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
    if (_saving || !widget.client.canControlByMac) return;
    setState(() => _saving = true);
    try {
      final status = await ref
          .read(systemActionProvider.notifier)
          .setHotspotClientBlocked(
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

  Widget _buildOverviewSection(
    BuildContext context,
    AppLocalizations l,
    TetherConnectedClient c,
    String usageDetail,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      atTop: true,
      title: l.tetherClientControlTitle,
      items: [
        if (c.ip.isNotEmpty)
          DetailRow(
            title: 'IP',
            value: Text(
              c.ip,
              style: AppTextStyle.subheadline.of(context, emphasized: true),
            ),
          ),
        if (c.mac.isNotEmpty)
          DetailRow(
            title: 'MAC',
            value: Text(
              c.mac.toUpperCase(),
              style: AppTextStyle.subheadline.of(context, emphasized: true),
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
        DetailRow.stacked(title: l.tetherClientUsageToday, value: usageDetail),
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
    );
  }

  Widget _buildTimeSection(
    BuildContext context,
    AppLocalizations l,
    int selectedMin,
  ) {
    final colors = context.colorScheme;
    return generateSection(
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
                        : l.tetherClientMinutesShort(_timePresets[i]),
                    onTap: () => setState(() {
                      _timeMinutesController.text = _timePresets[i] == 0
                          ? ''
                          : _timePresets[i].toString();
                    }),
                    builder: (foreground) => SizedBox(
                      height: 34,
                      child: Center(
                        child: Text(
                          _timePresets[i] == 0
                              ? '∞'
                              : l.tetherClientMinutesShort(_timePresets[i]),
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
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autocorrect: false,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  Widget _buildDataSection(
    BuildContext context,
    AppLocalizations l,
    int selectedMb,
  ) {
    final colors = context.colorScheme;
    return generateSection(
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
                      _dataMbController.text = _dataPresetsMb[i] == 0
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
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autocorrect: false,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  Widget _buildActionSection(
    BuildContext context,
    AppLocalizations l,
    TetherConnectedClient c,
  ) {
    final colors = context.colorScheme;
    return generateSection(
      last: true,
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
              _saving || !c.canControlByMac || !widget.clientBlockingSupported
              ? null
              : (value) => unawaited(_setBlocked(value)),
        ),
        if (_blocked && c.canControlByMac)
          GroupedSectionItem(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                onPressed: _saving
                    ? null
                    : () =>
                          unawaited(_setBlocked(false, resetTodayQuota: true)),
                icon: const GlyphIcon(AppGlyphs.lockOpen, fill: 1),
                label: Text(
                  l.tetherClientUnblockAndReset,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: ButtonStyle.from(minimumSize: const Size(64, 44)),
              onPressed: _saving || !c.canControlByMac
                  ? null
                  : () => unawaited(_saveLimits()),
              icon: _saving
                  ? const ActivityIndicator(size: 16)
                  : const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
              label: Text(
                l.tetherClientSaveLimits,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
      footer: l.tetherClientLimitNotice,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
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
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  _buildOverviewSection(context, l, c, usageDetail),
                  const SizedBox(height: infoSectionSpacing),
                  _buildTimeSection(context, l, selectedMin),
                  const SizedBox(height: infoSectionSpacing),
                  _buildDataSection(context, l, selectedMb),
                  const SizedBox(height: infoSectionSpacing),
                  _buildActionSection(context, l, c),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
