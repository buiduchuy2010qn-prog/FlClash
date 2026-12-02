import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/daily_traffic_store.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_traffic_sheet.dart';

Future<void> showDailyTrafficSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const DailyTrafficSheet(),
  );
}

class DailyTrafficSheet extends ConsumerStatefulWidget {
  const DailyTrafficSheet({super.key});

  @override
  ConsumerState<DailyTrafficSheet> createState() => _DailyTrafficSheetState();
}

class _DailyTrafficSheetState extends ConsumerState<DailyTrafficSheet> {
  int _dayCount = 7;

  Future<void> _confirmClear() async {
    final l = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l.clearDailyTraffic,
      message: TextSpan(text: l.clearDailyTrafficConfirm),
      confirmText: l.clearDailyTraffic,
      destructive: true,
    );
    if (confirmed == true && mounted) {
      ref.read(dailyTrafficProvider.notifier).clearHistory();
      dialogs.showBanner(l.dailyTrafficClearedTip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final enabled = ref.watch(dailyTrafficEnabledProvider);
    final ledger = ref.watch(dailyTrafficProvider);
    final days = ledger.recentDays(_dayCount);

    var periodTotal = 0;
    DailyTrafficDay? peakDay;
    for (final day in days) {
      periodTotal += day.total;
      if (peakDay == null || day.total > peakDay.total) {
        peakDay = day;
      }
    }
    final avgPerDay = days.isEmpty ? 0 : periodTotal ~/ days.length;
    final projectedMonth = avgPerDay * 30;
    final maxBarBytes = days.fold<int>(
      1,
      (prev, item) => math.max(prev, item.total),
    );

    return Scaffold(
      title: l.dailyTraffic,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.delete,
          tooltip: l.dailyTrafficClearHistory,
          onPressed: days.isEmpty ? null : () => unawaited(_confirmClear()),
        ),
      ],
      body: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(
          top: context.contentTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          Center(
            child: ConnectedButtonGroup(
              children: [
                for (final (index, count, label) in [
                  (0, 7, l.dailyTrafficRange7d),
                  (1, 14, l.dailyTrafficRange14d),
                  (2, 30, l.dailyTrafficRange30d),
                ])
                  Expanded(
                    child: ConnectedButton(
                      selected: _dayCount == count,
                      first: index == 0,
                      last: index == 2,
                      outer: 12,
                      inner: 6,
                      background: colors.surfaceContainerHighest,
                      semanticLabel: label,
                      onTap: () => setState(() => _dayCount = count),
                      builder: (foreground) => SizedBox(
                        height: 36,
                        child: Center(
                          child: Text(
                            label,
                            style: AppTextStyle.footnote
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
          const SizedBox(height: 16),
          generateSection(
            title: l.dailyTrafficChartTitle,
            items: [
              GroupedSectionItem(
                padding: const EdgeInsets.all(16),
                child: days.every((d) => d.total == 0)
                    ? Text(
                        l.dailyTrafficEmptyChart,
                        style: AppTextStyle.footnote.of(context),
                      )
                    : SizedBox(
                        height: 140,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final day in days)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: FractionallySizedBox(
                                            heightFactor: day.total <= 0
                                                ? 0.04
                                                : (day.total / maxBarBytes)
                                                      .clamp(0.06, 1.0),
                                            widthFactor: 0.72,
                                            child: DecoratedBox(
                                              decoration: ShapeDecoration(
                                                color: day.total > 0
                                                    ? colors.primary
                                                    : colors
                                                          .surfaceContainerHighest,
                                                shape: AppShape.all(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_dayCount <= 14) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          day.dayKey.length >= 10
                                              ? day.dayKey.substring(8, 10)
                                              : day.dayKey,
                                          style: AppTextStyle.caption2.of(
                                            context,
                                          ),
                                        ),
                                      ],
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
          generateSection(
            title: l.trafficUsage,
            items: [
              DetailRow(
                title: l.dailyTrafficPeriodTotal,
                value: Text(periodTotal.traffic.show),
              ),
              DetailRow(
                title: l.dailyTrafficDailyAvg,
                value: Text(avgPerDay.traffic.show),
              ),
              if (peakDay != null && peakDay.total > 0)
                DetailRow(
                  title: l.dailyTrafficPeakDay,
                  value: Text(
                    '${peakDay.dayKey} · ${peakDay.total.traffic.show}',
                  ),
                ),
              DetailRow(
                title: l.dailyTrafficMonthlyForecast,
                value: Text(projectedMonth.traffic.show),
              ),
            ],
          ),
          const SizedBox(height: infoSectionSpacing),
          generateSection(
            items: [
              ListItem(
                leading: const GlyphIcon(AppGlyphs.dataUsage),
                title: Text(l.appTrafficTitle),
                subtitle: Text(l.appTrafficSubtitle),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => unawaited(showAppTrafficSheet(context)),
              ),
              ListItem.toggle(
                title: Text(l.dailyTrafficRecord),
                subtitle: Text(l.dailyTrafficRecordDesc),
                value: enabled,
                onChanged: (value) {
                  ref.read(dailyTrafficEnabledProvider.notifier).value = value;
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
