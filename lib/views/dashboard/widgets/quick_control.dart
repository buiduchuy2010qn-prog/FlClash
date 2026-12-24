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

class QuickControlCard extends ConsumerStatefulWidget {
  const QuickControlCard({super.key});

  @override
  ConsumerState<QuickControlCard> createState() => _QuickControlCardState();
}

class _QuickControlCardState extends ConsumerState<QuickControlCard> {
  ShizukuTetherStatus? _tetherStatus;
  BankPrivacyStatus? _bankPrivacy;
  var _refreshing = false;

  bool get _isAndroidMode =>
      system.isAndroid || ref.read(mobileAppPluginProvider) != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isAndroidMode) {
        unawaited(_refreshAndroidStatus());
      }
    });
  }

  Future<void> _refreshAndroidStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _refreshing) return;
    _refreshing = true;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final (tether, bank) = await (
        plugin.getShizukuTetherStatus(),
        actions.getBankPrivacyStatus(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _tetherStatus = tether;
        _bankPrivacy = bank;
      });
    } catch (_) {
    } finally {
      _refreshing = false;
    }
  }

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

  (String, Color?) _hotspotTileState(
    BuildContext context, {
    required bool isAndroid,
    required bool allowLan,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (!isAndroid) {
      return (
        allowLan ? l.allowLan : l.tetherStatusLanOff,
        allowLan ? colors.success : null,
      );
    }
    return switch ((_tetherStatus, allowLan)) {
      (final status?, _) when status.active => (
        status.connectedClients.isNotEmpty
            ? '${l.running} · ${status.connectedClients.length}'
            : l.running,
        colors.success,
      ),
      (_, true) => (l.allowLan, colors.success),
      _ => (l.tetherHotspotToggle, null),
    };
  }

  (String, Color?) _bankTileState(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return switch (_bankPrivacy) {
      final bank? when bank.isBankSafe => (
        l.bankPrivacyStatusSafe,
        colors.success,
      ),
      final bank? when bank.exposedCount > 0 => (
        l.bankPrivacyStatusExposed(bank.exposedCount),
        colors.warning,
      ),
      _ => (l.bankPrivacyTitle, null),
    };
  }

  void _openAndRefresh(Future<void> Function() open) {
    unawaited(() async {
      await open();
      if (mounted && _isAndroidMode) {
        unawaited(_refreshAndroidStatus());
      }
    }());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final mode = ref.watch(currentNetworkModeProvider);
    final autoDecoy = ref.watch(autoDecoySniProvider);
    final allowLan = ref.watch(
      patchClashConfigProvider.select((s) => s.allowLan),
    );
    final isAndroid =
        system.isAndroid || ref.watch(mobileAppPluginProvider) != null;
    final dpiSub = autoDecoy
        ? '${_modeShort(context, mode)} · Decoy'
        : _modeShort(context, mode);
    final (hotspotSub, hotspotAccent) = _hotspotTileState(
      context,
      isAndroid: isAndroid,
      allowLan: allowLan,
    );
    final (bankSub, bankAccent) = _bankTileState(context);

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
      subtitle: hotspotSub,
      accent: hotspotAccent,
      onTap: () => _openAndRefresh(() => showTetherHubSheet(context)),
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
          Row(
            spacing: 8,
            children: [
              Expanded(child: dpiTile),
              Expanded(child: hotspotTile),
            ],
          ),
          if (isAndroid)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _tile(
                    context,
                    glyph: AppGlyphs.lock,
                    title: l.quickControlBankTitle,
                    subtitle: bankSub,
                    accent: bankAccent,
                    onTap: () =>
                        _openAndRefresh(() => showBankPrivacySheet(context)),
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
      ),
    );
  }
}
