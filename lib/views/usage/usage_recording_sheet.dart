import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showTrafficRecordingSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const TrafficRecordingSheet(),
  );
}

class TrafficRecordingSheet extends ConsumerWidget {
  const TrafficRecordingSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final dailyEnabled = ref.watch(dailyTrafficEnabledProvider);
    final onlyProxy = ref.watch(
      appSettingProvider.select((s) => s.onlyStatisticsProxy),
    );
    final deepEnabled = ref.watch(
      appSettingProvider.select((s) => s.trafficStatistics),
    );
    final forecast = ref.watch(currentQuotaForecastProvider);

    return Scaffold(
      title: l.trafficRecordingTitle,
      body: Builder(
        builder: (context) => ListView(
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            generateSection(
              title: l.trafficTierLightTitle,
              atTop: true,
              items: [
                ListItem.toggle(
                  leading: GlyphIcon(
                    AppGlyphs.bolt,
                    color: dailyEnabled ? colors.success : null,
                  ),
                  title: Text(l.trafficTierLightTitle),
                  subtitle: Text(l.trafficTierLightDesc),
                  value: dailyEnabled,
                  onChanged: (v) =>
                      ref.read(dailyTrafficEnabledProvider.notifier).value = v,
                ),
                ListItem.toggle(
                  leading: const GlyphIcon(AppGlyphs.filter),
                  title: Text(l.onlyStatisticsProxy),
                  subtitle: Text(l.subOnlyStatisticsProxy),
                  value: onlyProxy,
                  onChanged: (v) => ref
                      .read(appSettingProvider.notifier)
                      .update((s) => s.copyWith(onlyStatisticsProxy: v)),
                ),
                if (forecast != null && forecast.avgDailyBytes > 0)
                  DetailRow(
                    title: l.quotaForecast,
                    value: Text(
                      '${forecast.avgDailyBytes.traffic.value}/d',
                      style: AppTextStyle.subheadline
                          .of(context, emphasized: true)
                          .toTabular,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: infoSectionSpacing),
            generateSection(
              title: l.trafficTierDeepTitle,
              last: true,
              items: [
                ListItem.toggle(
                  leading: GlyphIcon(
                    AppGlyphs.dataUsage,
                    color: deepEnabled ? colors.primary : null,
                  ),
                  title: Text(l.trafficTierDeepTitle),
                  subtitle: Text(l.trafficTierDeepDesc),
                  value: deepEnabled,
                  onChanged: (v) => ref
                      .read(appSettingProvider.notifier)
                      .update((s) => s.copyWith(trafficStatistics: v)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
