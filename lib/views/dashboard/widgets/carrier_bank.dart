import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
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
  BankPrivacyStatus _privacy = const BankPrivacyStatus.unsupported();
  var _probing = false;
  var _togglingBank = false;

  bool get _hasMobilePlugin => ref.read(mobileAppPluginProvider) != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_refreshPrivacy());
      if (_hasMobilePlugin && ref.read(lastCarrierProbeProvider) == null) {
        unawaited(_probeCarrier());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_togglingBank) {
      unawaited(_refreshPrivacy());
    }
  }

  Future<void> _refreshPrivacy() async {
    final status = await ref
        .read(systemActionProvider.notifier)
        .getBankPrivacyStatus();
    if (!mounted) return;
    setState(() => _privacy = status);
  }

  Future<void> _probeCarrier() async {
    if (_probing || !_hasMobilePlugin) return;
    setState(() => _probing = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .probeCarrierPlans();
      if (!mounted) return;
      ref.read(lastCarrierProbeProvider.notifier).value = res;
    } catch (_) {
      // Best-effort probe; sheet allows manual retries.
    } finally {
      if (mounted) {
        setState(() => _probing = false);
      }
    }
  }

  Future<void> _refreshAll(Profile? profile) async {
    if (_probing) return;
    setState(() => _probing = true);
    try {
      await _refreshPrivacy();
      if (_hasMobilePlugin) {
        final res = await ref
            .read(systemActionProvider.notifier)
            .probeCarrierPlans();
        if (mounted) {
          ref.read(lastCarrierProbeProvider.notifier).value = res;
        }
      } else if (profile != null && profile.type == ProfileType.url) {
        await ref
            .read(profilesActionProvider.notifier)
            .refreshPortalStatus(profile, force: true);
      }
    } catch (_) {
      // Best-effort refresh; sheet allows manual retries.
    } finally {
      if (mounted) {
        setState(() => _probing = false);
      }
    }
  }

  Future<void> _openCarrierSheet(Profile? profile) async {
    await showCarrierPlanSheet(context, profile: profile);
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

  Future<void> _toggleBankPrivacy(bool enable) async {
    if (_togglingBank) return;
    setState(() => _togglingBank = true);
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final mode = _privacy.stealthMode;
      var result = enable
          ? await actions.enableBankPrivacy(mode: mode)
          : await actions.disableBankPrivacy();
      if (!mounted) return;
      if (!result.ok &&
          result.status != null &&
          !result.status!.hasWriteSecureSettings &&
          result.status!.canAutoGrant) {
        final grantRes = await actions.autoGrantBankPermissionViaAdb();
        if (!mounted) return;
        if (grantRes.ok) {
          result = enable
              ? await actions.enableBankPrivacy(mode: mode)
              : await actions.disableBankPrivacy();
          if (!mounted) return;
        } else {
          result = grantRes;
        }
      }
      if (result.status case final updated?) {
        setState(() => _privacy = updated);
      } else {
        await _refreshPrivacy();
      }
      if (!mounted) return;
      final bannerText = result.ok
          ? result.message
          : (result.error.isNotEmpty ? result.error : result.message);
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: result.ok ? BannerLevel.success : BannerLevel.warning,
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
    'generic_zero' || 'generic_carrier' => l.carrierPlanGenericZero,
    _ => l.carrierPlanStandard,
  };

  Widget _buildCarrierBlock(
    BuildContext context, {
    required Profile? profile,
    required CarrierPlanProbeResult? probe,
    required bool showCarrier,
    required bool dense,
  }) {
    final l = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final String title;
    final String subtitle;
    final Color accent;
    if (showCarrier) {
      title = probe == null ? l.carrierProbeTitle : probe.carrierDisplayLabel;
      final reachable =
          probe?.reachablePlans.take(3).map((p) => p.id).toList() ??
          const <String>[];
      subtitle = switch (probe) {
        null => l.dashboardCarrierBankTapProbe,
        _ when reachable.isNotEmpty =>
          reachable.map((id) => _planLabel(l, id)).join(' · '),
        _ when probe.hasGeneralData => l.carrierProbeStatusGeneralData,
        _ when probe.http80Open => l.carrierPlanHttp80Open,
        _ when probe.state == 'no_cellular' => l.carrierProbeStatusNoCellular,
        _ => l.carrierProbeStatusAllBlocked,
      };
      accent = switch (probe?.state) {
        'zero_rated_detected' || 'plan_hosts_reachable' => colorScheme.success,
        'general_data_active' => colorScheme.primary,
        _ => colorScheme.onSurfaceVariant,
      };
    } else {
      final summary = summarizeDataPlan(profile?.subscriptionInfo);
      title = profile != null && profile.realLabel.isNotEmpty
          ? profile.realLabel
          : l.dataPlanTitle;
      subtitle = switch (summary) {
        null => l.dataPlanSubtitle,
        final s when s.hasQuota =>
          '${dashboardTraffic(s.remainingBytes)} / '
              '${dashboardTraffic(s.totalBytes)} · '
              '${formatDataPlanCountdown(l, s)}',
        final s => formatDataPlanCountdown(l, s),
      };
      accent = switch (summary?.alertLevel) {
        DataPlanAlertLevel.healthy => colorScheme.success,
        DataPlanAlertLevel.caution => colorScheme.warning,
        DataPlanAlertLevel.critical ||
        DataPlanAlertLevel.expired => colorScheme.error,
        null => colorScheme.onSurfaceVariant,
      };
    }

    return DashboardBlock(
      radius: 18,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 6 : 10),
      onTap: () => unawaited(_openCarrierSheet(profile)),
      semanticLabel: showCarrier ? l.carrierProbeTitle : l.dataPlanTitle,
      child: Row(
        spacing: 10,
        children: [
          GlyphIcon(AppGlyphs.radar, size: 18, color: accent),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline.of(context, emphasized: true),
                ),
                if (!dense)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.caption1
                        .of(context)
                        .toTabular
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
  }

  Widget _buildBankRow(BuildContext context, {required bool dense}) {
    final l = context.appLocalizations;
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
    final rowPadding = dense
        ? const EdgeInsets.fromLTRB(10, 6, 12, 6)
        : const EdgeInsets.fromLTRB(10, 10, 12, 10);
    final iconSize = dense ? 32.0 : 36.0;
    return LayoutBuilder(
      builder: (context, constraints) {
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
          subtitle: dense ? null : bankSub,
          value: isHidden,
          iconSize: iconSize,
          padding: showIcon ? rowPadding : rowPadding.copyWith(left: 14),
          radius: 20,
          showIcon: showIcon,
          onTap: () => unawaited(_openBankSheet()),
          onChanged: _togglingBank
              ? null
              : (value) => unawaited(_toggleBankPrivacy(value)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final profile = ref.watch(currentProfileProvider);
    final probe = ref.watch(lastCarrierProbeProvider);
    final showCarrier =
        ref.watch(mobileAppPluginProvider) != null || probe != null;
    final density = DashboardDensityScope.of(context);
    final dense = density.isDesktop;

    return DashboardCard(
      semanticLabel: l.dashboardCarrierBankTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: dense ? MainAxisSize.max : MainAxisSize.min,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.verified,
            title: l.dashboardCarrierBankTitle,
            trailing: [
              Transform.translate(
                offset: const Offset(8, 0),
                child: DashboardIconButton(
                  glyph: AppGlyphs.refresh,
                  tooltip: showCarrier
                      ? l.carrierProbeRun
                      : l.appTrafficRefresh,
                  onPressed: _probing
                      ? null
                      : () => unawaited(_refreshAll(profile)),
                ),
              ),
            ],
          ),
          SizedBox(height: dense ? 6 : 10),
          _buildCarrierBlock(
            context,
            profile: profile,
            probe: probe,
            showCarrier: showCarrier,
            dense: dense,
          ),
          if (dense) const Spacer() else const SizedBox(height: 10),
          _buildBankRow(context, dense: dense),
        ],
      ),
    );
  }
}
