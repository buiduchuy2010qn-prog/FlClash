import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Evaluates whether a proxy group's most recent delay test shows a high
/// timeout ratio so the delay-test action can tint amber/orange as a visual
/// warning cue.
class ProxyDelayHealth {
  const ProxyDelayHealth._();

  static bool hasHighTimeoutRate({
    required Group group,
    required DelayMap delayMap,
    required String effectiveTestUrl,
  }) {
    final bucket = delayMap[effectiveTestUrl];
    if (bucket == null || bucket.isEmpty || group.all.isEmpty) {
      return false;
    }
    var tested = 0;
    var timedOut = 0;
    for (final proxy in group.all) {
      final delay = bucket[proxy.name];
      if (delay == null || delay == 0) {
        continue;
      }
      tested++;
      if (delay < 0) {
        timedOut++;
      }
    }
    if (tested < 2) {
      return false;
    }
    return timedOut >= 3 || timedOut * 10 >= tested * 4;
  }

  static bool watchHighTimeoutRate(WidgetRef ref, Group group) {
    final effectiveTestUrl = ref.watch(realTestUrlProvider(group.testUrl));
    return ref.watch(
      delayDataSourceProvider.select(
        (delayMap) => hasHighTimeoutRate(
          group: group,
          delayMap: delayMap,
          effectiveTestUrl: effectiveTestUrl,
        ),
      ),
    );
  }
}

class ProxyGroupActions extends StatelessWidget {
  const ProxyGroupActions({
    super.key,
    required this.isExpand,
    required this.unfold,
    required this.isDelayTesting,
    required this.highTimeoutRate,
    required this.groupType,
    required this.onScrollToSelected,
    required this.onSelectFastest,
    required this.onDelayTest,
    required this.onToggle,
  });

  final bool isExpand;
  final Animation<double> unfold;
  final bool isDelayTesting;
  final bool highTimeoutRate;
  final String groupType;
  final VoidCallback onScrollToSelected;
  final VoidCallback? onSelectFastest;
  final VoidCallback onDelayTest;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return TonalButtonTheme(
      size: TonalButtonSize.compact,
      child: Row(
        children: [
          if (isExpand)
            TonalButtonGroup(
              size: TonalButtonSize.compact,
              children: [
                if (onSelectFastest != null)
                  IconButton(
                    tooltip: l.selectFastestProxy,
                    onPressed: isDelayTesting ? null : onSelectFastest,
                    iconSize: 19,
                    icon: const GlyphIcon(AppGlyphs.sparkle),
                  ),
                IconButton(
                  tooltip: l.scrollToSelected,
                  onPressed: onScrollToSelected,
                  iconSize: 19,
                  icon: const GlyphIcon(AppGlyphs.locate),
                ),
                IconButton(
                  tooltip: highTimeoutRate
                      ? l.proxyGroupHighTimeoutTip
                      : l.delayTest,
                  onPressed: isDelayTesting ? null : onDelayTest,
                  icon: isDelayTesting
                      ? const ActivityIndicator(size: 24)
                      : GlyphIcon(
                          AppGlyphs.bolt,
                          color: highTimeoutRate ? colors.warning : null,
                        ),
                ),
              ],
            )
          else
            Text(
              groupType,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .toLight,
            ),
          const SizedBox(width: 6),
          ElasticPress(
            child: IconButton(
              tooltip: isExpand ? l.showLess : l.showMore,
              onPressed: onToggle,
              icon: RotationTransition(
                turns: unfold.drive(UnfoldMotion.chevronTurns),
                child: const GlyphIcon(Glyphs.caretDown, fill: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
