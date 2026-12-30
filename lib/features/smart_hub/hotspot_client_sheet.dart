import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class HotspotClientLimitSheet extends ConsumerStatefulWidget {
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
  ConsumerState<HotspotClientLimitSheet> createState() =>
      _HotspotClientLimitSheetState();
}

class _HotspotClientLimitSheetState
    extends ConsumerState<HotspotClientLimitSheet> {
  late final ScrollController _controller;
  late final TextEditingController _nicknameController;
  late final TextEditingController _timeMinutesController;
  late final TextEditingController _dataMbController;

  late bool _blocked;
  late String _blockReason;
  var _saving = false;

  static const _timePresets = [0, 15, 30, 60, 120];
  static const _dataPresetsMb = [0, 100, 300, 500, 1024];

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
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
    _controller.dispose();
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
    final plugin = ref.read(mobileAppPluginProvider);
    if (_saving || plugin == null || !widget.client.canControlByMac) return;
    final l = context.appLocalizations;
    setState(() => _saving = true);
    try {
      final status = await plugin.setHotspotClientLimit(
        mac: widget.client.normalizedMac,
        timeLimitMinutes: _parseMinutes(),
        dataLimitMb: _parseDataMb(),
        nickname: _nicknameController.text.trim(),
      );
      if (!mounted) return;
      widget.onStatusUpdated(status);
      dialogs.showBanner(l.tetherClientSavedTip, level: BannerLevel.success);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setBlocked(bool blocked, {bool resetTodayQuota = false}) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_saving || plugin == null || !widget.client.canControlByMac) return;
    setState(() => _saving = true);
    try {
      final status = await plugin.setHotspotClientBlocked(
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
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildInfoSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final c = widget.client;
    final approxPrefix = c.estimatedTraffic ? '~' : '';
    final usageDetail =
        '$approxPrefix${formatHotspotBytes(c.totalBytes)} '
        '(↓${formatHotspotBytes(c.rxBytes)} · ↑${formatHotspotBytes(c.txBytes)})';

    return generateSection(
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

  Widget _buildPresetStrip({
    required BuildContext context,
    required List<int> presets,
    required int selected,
    required String Function(int value) labelOf,
    required String Function(int value) semanticOf,
    required ValueChanged<int> onPick,
  }) {
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: ConnectedButtonGroup(
        children: [
          for (var i = 0; i < presets.length; i++)
            Expanded(
              child: ConnectedButton(
                selected: selected == presets[i],
                first: i == 0,
                last: i == presets.length - 1,
                outer: 10,
                inner: 4,
                background: colors.surfaceContainerHighest,
                semanticLabel: semanticOf(presets[i]),
                onTap: () => onPick(presets[i]),
                builder: (foreground) => SizedBox(
                  height: 36,
                  child: Center(
                    child: Text(
                      labelOf(presets[i]),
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

  Widget _buildLimitSection({
    required BuildContext context,
    required String title,
    required List<int> presets,
    required int selected,
    required String Function(int value) labelOf,
    required String Function(int value) semanticOf,
    required TextEditingController controller,
    required String hintText,
  }) {
    return generateSection(
      title: title,
      items: [
        _buildPresetStrip(
          context: context,
          presets: presets,
          selected: selected,
          labelOf: labelOf,
          semanticOf: semanticOf,
          onPick: (value) => setState(() {
            controller.text = value == 0 ? '' : value.toString();
          }),
        ),
        FormRow(
          title: title,
          trailing: FormRowTextField(
            controller: controller,
            hintText: hintText,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autocorrect: false,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  Widget _buildBlockAndSaveSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final c = widget.client;
    return generateSection(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                onPressed: _saving
                    ? null
                    : () =>
                          unawaited(_setBlocked(false, resetTodayQuota: true)),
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
              style: ButtonStyle.from(minimumSize: const Size(64, 44)),
              onPressed: _saving || !c.canControlByMac
                  ? null
                  : () => unawaited(_saveLimits()),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_saving)
                    const ActivityIndicator(size: 16)
                  else
                    const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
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
      last: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: widget.client.displayTitle,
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
                  _buildInfoSection(context),
                  const SizedBox(height: infoSectionSpacing),
                  _buildLimitSection(
                    context: context,
                    title: l.tetherClientTimeLimit,
                    presets: _timePresets,
                    selected: _parseMinutes(),
                    labelOf: (v) =>
                        v == 0 ? '∞' : l.tetherClientMinutesShort(v),
                    semanticOf: (v) => v == 0
                        ? l.tetherClientUnlimited
                        : l.tetherClientMinutesShort(v),
                    controller: _timeMinutesController,
                    hintText: l.tetherClientTimeLimitHint,
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  _buildLimitSection(
                    context: context,
                    title: l.tetherClientDataLimit,
                    presets: _dataPresetsMb,
                    selected: _parseDataMb(),
                    labelOf: (v) => switch (v) {
                      0 => '∞',
                      1024 => '1G',
                      final mb => '$mb',
                    },
                    semanticOf: (v) =>
                        v == 0 ? l.tetherClientUnlimited : '$v MB',
                    controller: _dataMbController,
                    hintText: l.tetherClientDataLimitHint,
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  _buildBlockAndSaveSection(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
