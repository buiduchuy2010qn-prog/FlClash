import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

enum _TrafficWindow {
  today(1),
  week(7),
  month(30);

  const _TrafficWindow(this.days);
  final int days;
}

class DailyTrafficCard extends ConsumerStatefulWidget {
  const DailyTrafficCard({super.key});

  @override
  ConsumerState<DailyTrafficCard> createState() => _DailyTrafficCardState();
}

class _DailyTrafficCardState extends ConsumerState<DailyTrafficCard> {
  static const _outer = 18.0;
  var _window = _TrafficWindow.today;

  String _windowLabel(BuildContext context, _TrafficWindow window) {
    final l = context.appLocalizations;
    return switch (window) {
      _TrafficWindow.today => l.dailyTrafficToday,
      _TrafficWindow.week => l.dailyTraffic7Days,
      _TrafficWindow.month => l.dailyTraffic30Days,
    };
  }

  void _cycleWindow() {
    final nextIndex = (_window.index + 1) % _TrafficWindow.values.length;
    setState(() => _window = _TrafficWindow.values[nextIndex]);
  }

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
    }
  }

  Widget _buildWindowSelector(BuildContext context) {
    final colors = DashboardColors.of(context);
    return ConnectedButtonGroup(
      children: [
        for (final (index, item) in _TrafficWindow.values.indexed)
          Expanded(
            child: ConnectedButton(
              selected: item == _window,
              first: index == 0,
              last: index == _TrafficWindow.values.length - 1,
              outer: _outer,
              inner: 8,
              background: colors.tone,
              semanticLabel: _windowLabel(context, item),
              onTap: () => setState(() => _window = item),
              builder: (foreground) => SizedBox(
                height: 44,
                child: Center(
                  child: Text(
                    _windowLabel(context, item),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: foreground),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChart(
    BuildContext context, {
    required List<DailyTrafficDay> chartDays,
  }) {
    final l = context.appLocalizations;
    final colors = DashboardColors.of(context);
    final peak = chartDays.fold<int>(
      0,
      (prev, d) => d.total > prev ? d.total : prev,
    );
    return Semantics(
      label: l.dailyTrafficChartSemantics(
        chartDays.length,
        dashboardTraffic(peak),
      ),
      child: CustomPaint(
        painter: _DailyTrafficBarPainter(
          days: chartDays,
          highlightLast: _window == _TrafficWindow.today,
          activeColor: context.colorScheme.primary,
          mutedColor: colors.tone2,
        ),
      ),
    );
  }

  Widget? _buildForecastText(BuildContext context, QuotaForecast? forecast) {
    if (forecast == null ||
        (forecast.avgDailyBytes <= 0 &&
            forecast.status != QuotaBurnStatus.exhausted)) {
      return null;
    }
    final l = context.appLocalizations;
    final colors = DashboardColors.of(context);
    final colorScheme = context.colorScheme;
    final text = forecast.status == QuotaBurnStatus.exhausted
        ? l.quotaExhaustedHint
        : (forecast.daysUntilExpiry != null &&
              forecast.estimatedDaysLeft != null &&
              forecast.estimatedDaysLeft! >= forecast.daysUntilExpiry!)
        ? l.quotaSafeUntilExpiry(dashboardTraffic(forecast.avgDailyBytes))
        : forecast.estimatedDaysLeft != null
        ? l.quotaDaysEstimate(
            dashboardTraffic(forecast.avgDailyBytes),
            forecast.estimatedDaysLeft!,
          )
        : l.quotaAvgDaily(dashboardTraffic(forecast.avgDailyBytes));
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.footnote
          .of(context)
          .copyWith(
            color: forecast.status == QuotaBurnStatus.comfortable
                ? colorScheme.onSurfaceVariant
                : colors.warn,
          ),
    );
  }

  Widget _buildDesktop(
    BuildContext context, {
    required ({int up, int down, int total}) windowSum,
    required List<DailyTrafficDay> chartDays,
  }) {
    final l = context.appLocalizations;
    final density = DashboardDensityScope.of(context);
    return DashboardCard(
      semanticLabel: l.dailyTraffic,
      onTap: () => unawaited(showDailyTrafficSheet(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: density.isCompact ? 6 : 10,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.dataUsage,
            title: l.dailyTraffic,
            trailing: [
              Semantics(
                button: true,
                excludeSemantics: true,
                label: _windowLabel(context, _window),
                child: GestureDetector(
                  onTap: _cycleWindow,
                  child: DashboardChip(label: _windowLabel(context, _window)),
                ),
              ),
              DashboardIconButton(
                glyph: AppGlyphs.delete,
                tooltip: l.clearDailyTraffic,
                onPressed: _confirmClear,
              ),
            ],
          ),
          DashboardCappedRow(
            share: 0.52,
            start: DashboardFitText(
              dashboardTraffic(windowSum.total),
              style: DashboardText.figure(
                context,
                density.isCompact ? AppTextStyle.title3 : AppTextStyle.title2,
              ),
            ),
            end: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                _TrafficDirectionStat(
                  glyph: AppGlyphs.arrowUp,
                  label: dashboardTraffic(windowSum.up),
                ),
                _TrafficDirectionStat(
                  glyph: AppGlyphs.arrowDown,
                  label: dashboardTraffic(windowSum.down),
                ),
              ],
            ),
          ),
          Expanded(child: _buildChart(context, chartDays: chartDays)),
        ],
      ),
    );
  }

  Widget _buildMobile(
    BuildContext context, {
    required ({int up, int down, int total}) windowSum,
    required List<DailyTrafficDay> chartDays,
    required QuotaForecast? forecast,
  }) {
    final l = context.appLocalizations;
    final forecastWidget = _buildForecastText(context, forecast);
    return DashboardCard(
      semanticLabel: l.dailyTraffic,
      onTap: () => unawaited(showDailyTrafficSheet(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.dataUsage,
            title: l.dailyTraffic,
            chevron: true,
            trailing: [
              DashboardIconButton(
                glyph: AppGlyphs.delete,
                tooltip: l.clearDailyTraffic,
                onPressed: _confirmClear,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildWindowSelector(context),
          const SizedBox(height: 12),
          DashboardFitText(
            dashboardTraffic(windowSum.total),
            style: DashboardText.figure(context, AppTextStyle.title2),
          ),
          const SizedBox(height: 6),
          Row(
            spacing: 12,
            children: [
              Flexible(
                child: _TrafficDirectionStat(
                  glyph: AppGlyphs.arrowUp,
                  label: dashboardTraffic(windowSum.up),
                ),
              ),
              Flexible(
                child: _TrafficDirectionStat(
                  glyph: AppGlyphs.arrowDown,
                  label: dashboardTraffic(windowSum.down),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: _buildChart(context, chartDays: chartDays),
          ),
          if (forecastWidget != null) ...[
            const SizedBox(height: 8),
            forecastWidget,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(dailyTrafficProvider);
    final forecast = ref.watch(currentQuotaForecastProvider);
    final summary = switch (_window) {
      _TrafficWindow.today => ledger.today(),
      _ => null,
    };
    final windowSum = summary != null
        ? (up: summary.up, down: summary.down, total: summary.total)
        : ledger.sumDays(_window.days);
    final chartDays = ledger.recentDays(
      _window == _TrafficWindow.today ? 7 : _window.days,
    );
    if (DashboardDensityScope.of(context).isDesktop) {
      return _buildDesktop(context, windowSum: windowSum, chartDays: chartDays);
    }
    return _buildMobile(
      context,
      windowSum: windowSum,
      chartDays: chartDays,
      forecast: forecast,
    );
  }
}

class _TrafficDirectionStat extends StatelessWidget {
  const _TrafficDirectionStat({required this.glyph, required this.label});

  final Glyph glyph;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = context.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        GlyphIcon(glyph, size: 14, color: color),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context)
                .toTabular
                .copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _DailyTrafficBarPainter extends CustomPainter {
  const _DailyTrafficBarPainter({
    required this.days,
    required this.highlightLast,
    required this.activeColor,
    required this.mutedColor,
  });

  final List<DailyTrafficDay> days;
  final bool highlightLast;
  final Color activeColor;
  final Color mutedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || size.width <= 0 || size.height <= 0) return;
    final count = days.length;
    final maxTotal = days.fold<int>(0, (prev, d) => math.max(prev, d.total));
    final slotWidth = size.width / count;
    final gap = math.min(4.0, slotWidth * 0.25);
    final barWidth = math.max(1.5, slotWidth - gap);
    final activePaint = Paint()..color = activeColor;
    final mutedPaint = Paint()..color = mutedColor;

    for (var i = 0; i < count; i++) {
      final value = days[i].total;
      final ratio = maxTotal > 0 ? value / maxTotal : 0.0;
      final barHeight = value > 0 ? math.max(3.0, ratio * size.height) : 2.0;
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final top = size.height - barHeight;
      final isHighlighted = value > 0 && (!highlightLast || i == count - 1);
      canvas.drawRect(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        isHighlighted ? activePaint : mutedPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_DailyTrafficBarPainter oldDelegate) {
    if (oldDelegate.highlightLast != highlightLast ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.mutedColor != mutedColor ||
        oldDelegate.days.length != days.length) {
      return true;
    }
    for (var i = 0; i < days.length; i++) {
      final a = oldDelegate.days[i];
      final b = days[i];
      if (a.dayKey != b.dayKey || a.total != b.total) {
        return true;
      }
    }
    return false;
  }
}
