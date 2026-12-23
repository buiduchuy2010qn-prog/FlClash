import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_doctor_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

class QuickControlCard extends ConsumerWidget {
  const QuickControlCard({super.key});

  String _modeShort(BuildContext context, NetworkModeChoice mode) {
    final l = context.appLocalizations;
    return switch (mode) {
      NetworkModeChoice.optimize4g => l.networkMode4gTitle,
      NetworkModeChoice.speedBoost => l.networkModeSpeedTitle,
      NetworkModeChoice.standard => l.networkModeStandardTitle,
    };
  }

  Widget _tile(
    BuildContext context, {
    required Glyph glyph,
    required String title,
    required String subtitle,
    required Color? accent,
    required VoidCallback onTap,
  }) {
    final colors = context.colorScheme;
    final density = DashboardDensityScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(density.isCompact ? 8 : 10),
        decoration: ShapeDecoration(
          color: DashboardColors.of(context).tone,
          shape: AppShape.all(14),
        ),
        child: Row(
          spacing: 8,
          children: [
            GlyphIcon(
              glyph,
              size: 18,
              color: accent ?? colors.onSurfaceVariant,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote.of(context, emphasized: true),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: accent ?? colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final mode = ref.watch(currentNetworkModeProvider);
    final autoDecoy = ref.watch(autoDecoySniProvider);
    final allowLan = ref.watch(
      patchClashConfigProvider.select((s) => s.allowLan),
    );
    final isAndroid = system.isAndroid;
    final dpiSub = autoDecoy
        ? '${_modeShort(context, mode)} · Decoy'
        : _modeShort(context, mode);

    final dpiTile = _tile(
      context,
      glyph: AppGlyphs.bolt,
      title: l.quickControlDpiTitle,
      subtitle: dpiSub,
      accent: mode != NetworkModeChoice.standard || autoDecoy
          ? colors.primary
          : null,
      onTap: () => unawaited(showNetworkOptimizeSheet(context)),
    );
    final hotspotTile = _tile(
      context,
      glyph: AppGlyphs.wifi,
      title: isAndroid
          ? l.quickControlHotspotTitle
          : l.quickControlHotspotLanTitle,
      subtitle: allowLan ? l.allowLan : l.tetherStatusLanOff,
      accent: allowLan ? colors.success : null,
      onTap: () => unawaited(showTetherHubSheet(context)),
    );

    return DashboardCard(
      semanticLabel: l.quickControlTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.sliders,
            title: l.quickControlTitle,
          ),
          if (!isAndroid)
            Row(
              spacing: 8,
              children: [
                Expanded(child: dpiTile),
                Expanded(child: hotspotTile),
              ],
            )
          else ...[
            Row(
              spacing: 8,
              children: [
                Expanded(child: dpiTile),
                Expanded(child: hotspotTile),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _tile(
                    context,
                    glyph: AppGlyphs.lock,
                    title: l.quickControlBankTitle,
                    subtitle: l.bankPrivacyTitle,
                    accent: null,
                    onTap: () => unawaited(showBankPrivacySheet(context)),
                  ),
                ),
                Expanded(
                  child: _tile(
                    context,
                    glyph: AppGlyphs.radar,
                    title: l.quickControlDoctorTitle,
                    subtitle: l.smartSelfHealRun,
                    accent: null,
                    onTap: () => unawaited(showNetworkDoctorSheet(context)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
