import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

class CarrierBankCard extends ConsumerStatefulWidget {
  const CarrierBankCard({super.key});

  @override
  ConsumerState<CarrierBankCard> createState() => _CarrierBankCardState();
}

class _CarrierBankCardState extends ConsumerState<CarrierBankCard>
    with WidgetsBindingObserver {
  DeveloperPrivacyStatus _privacy = const DeveloperPrivacyStatus.unsupported();
  bool _probing = false;
  bool _togglingBank = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (system.isAndroid && app != null) {
      unawaited(_refreshPrivacy());
      if (lastCarrierProbeNotifier.value == null) {
        unawaited(_probeCarrier());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        system.isAndroid &&
        app != null &&
        !_togglingBank) {
      unawaited(_refreshPrivacy());
    }
  }

  Future<void> _refreshPrivacy() async {
    if (!system.isAndroid || app == null) return;
    final status = await app!.getDeveloperPrivacyStatus();
    if (!mounted) return;
    setState(() => _privacy = status);
  }

  Future<void> _probeCarrier() async {
    if (!system.isAndroid || app == null || _probing) return;
    setState(() => _probing = true);
    try {
      final res = await app!.probeCarrierPlans();
      lastCarrierProbeNotifier.value = res;
    } catch (_) {
      // Best-effort probe; sheet allows manual retries.
    } finally {
      if (mounted) {
        setState(() => _probing = false);
      }
    }
  }

  Future<void> _openCarrierSheet() async {
    await showCarrierPlanSheet(context);
    if (mounted) {
      unawaited(_refreshPrivacy());
    }
  }

  Future<void> _openBankSheet() async {
    await showBankPrivacySheet(context);
    if (mounted) {
      unawaited(_refreshPrivacy());
    }
  }

  Future<void> _toggleBankStealth(bool hide) async {
    if (!system.isAndroid || app == null || _togglingBank) return;
    setState(() => _togglingBank = true);
    try {
      final mode = _privacy.stealthMode;
      var res = await app!.setBankStealthMode(hide, mode: mode);
      if (!mounted) return;
      if (!res.ok &&
          res.status != null &&
          !res.status!.hasWriteSecureSettings &&
          res.status!.canAutoGrant) {
        final grantRes = await app!.grantDeveloperPrivacyPermission();
        if (!mounted) return;
        if (grantRes.ok) {
          res = await app!.setBankStealthMode(hide, mode: mode);
          if (!mounted) return;
        } else {
          res = grantRes;
        }
      }
      if (res.status != null) {
        setState(() => _privacy = res.status!);
      } else {
        await _refreshPrivacy();
      }
      if (!mounted) return;
      final bannerText = res.ok
          ? res.message
          : (res.error.isNotEmpty ? res.error : res.message);
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: res.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingBank = false);
      }
    }
  }

  String _planLabel(AppLocalizations l, String id) => switch (id) {
    'lienquan' => l.carrierPlanLienQuan,
    'tiktok' => l.carrierPlanTikTok,
    'youtube' => l.carrierPlanYouTube,
    'facebook' => l.carrierPlanFacebook,
    'zalo' => l.carrierPlanZalo,
    'tv360' => l.carrierPlanTv360,
    'mytv' => l.carrierPlanMyTv,
    'vieon' => l.carrierPlanVieOn,
    'fptplay' => l.carrierPlanFptPlay,
    'spotify' => l.carrierPlanSpotify,
    'netflix' => l.carrierPlanNetflix,
    'generic_zero' => l.carrierPlanGenericZero,
    _ => l.carrierPlanStandard,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final density = DashboardDensityScope.of(context);
    final mobile = !density.isDesktop;
    final isHidden = _privacy.isHiddenForCurrentMode;
    final bankSub = _privacy.isBankSafe
        ? l.bankPrivacyHeroSafeTitle
        : (_privacy.debugOnlyHidden
              ? l.bankPrivacyHeroDebugOnlyTitle
              : (_privacy.hotspotSafeHidden
                    ? l.bankPrivacyHeroHotspotSafeTitle
                    : l.bankPrivacyHotspotShortcutDescExposed(
                        _privacy.debugExposedCount > 0
                            ? _privacy.debugExposedCount
                            : _privacy.exposedCount,
                      )));

    return DashboardCard(
      semanticLabel: l.dashboardCarrierBankTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: mobile ? MainAxisSize.min : MainAxisSize.max,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.verified,
            title: l.dashboardCarrierBankTitle,
            trailing: [
              Transform.translate(
                offset: const Offset(8, 0),
                child: DashboardIconButton(
                  glyph: AppGlyphs.refresh,
                  tooltip: l.carrierProbeRun,
                  onPressed: _probing ? null : () => unawaited(_probeCarrier()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<CarrierPlanProbeResult?>(
            valueListenable: lastCarrierProbeNotifier,
            builder: (context, probe, _) {
              final carrierTitle = probe == null
                  ? l.carrierProbeTitle
                  : probe.carrierDisplayLabel;
              final reachable =
                  probe?.reachablePlans.take(3).map((p) => p.id).toList() ??
                  const <String>[];
              final carrierSub = switch (probe) {
                null => l.dashboardCarrierBankTapProbe,
                _ when reachable.isNotEmpty =>
                  reachable.map((id) => _planLabel(l, id)).join(' · '),
                _ when probe.hasGeneralData => l.carrierProbeStatusGeneralData,
                _ when probe.http80Open => l.carrierPlanHttp80Open,
                _ when probe.state == 'no_cellular' =>
                  l.carrierProbeStatusNoCellular,
                _ => l.carrierProbeStatusAllBlocked,
              };
              final carrierAccent = switch (probe?.state) {
                'zero_rated_detected' => colorScheme.success,
                'general_data_active' => colorScheme.primary,
                _ => colorScheme.onSurfaceVariant,
              };

              return DashboardBlock(
                radius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                onTap: () => unawaited(_openCarrierSheet()),
                semanticLabel: l.carrierProbeTitle,
                child: Row(
                  spacing: 10,
                  children: [
                    GlyphIcon(
                      AppGlyphs.radar,
                      size: 18,
                      color: carrierAccent,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            carrierTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.subheadline.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                          Text(
                            carrierSub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.caption1
                                .of(context)
                                .copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (_probing)
                      const ActivityIndicator(size: 16)
                    else
                      GlyphIcon(
                        AppGlyphs.chevronForward,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                  ],
                ),
              );
            },
          ),
          if (mobile) const SizedBox(height: 10) else const Spacer(),
          LayoutBuilder(
            builder: (context, constraints) {
              const rowPadding = EdgeInsets.fromLTRB(10, 10, 12, 10);
              const iconSize = 36.0;
              final title = l.dashboardCarrierBankToggleTitle;
              final showIcon = DashboardSwitchRow.iconFits(
                context,
                width: constraints.maxWidth,
                iconSize: iconSize,
                padding: rowPadding,
                titles: [title],
              );
              return DashboardSwitchRow(
                glyph: _privacy.isBankReady
                    ? AppGlyphs.verified
                    : (isHidden ? AppGlyphs.wifi : AppGlyphs.lock),
                title: title,
                subtitle: bankSub,
                value: isHidden,
                iconSize: iconSize,
                padding: showIcon
                    ? rowPadding
                    : rowPadding.copyWith(left: 14),
                radius: 20,
                showIcon: showIcon,
                onTap: () => unawaited(_openBankSheet()),
                onChanged: _togglingBank
                    ? null
                    : (value) => unawaited(_toggleBankStealth(value)),
              );
            },
          ),
        ],
      ),
    );
  }
}
