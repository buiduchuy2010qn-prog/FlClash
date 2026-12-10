import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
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
  var _refreshing = false;
  var _togglingBank = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_refreshPrivacy());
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

  Future<void> _refreshAll(Profile? profile) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _refreshPrivacy();
      if (profile != null && profile.type == ProfileType.url) {
        await ref
            .read(profilesActionProvider.notifier)
            .refreshPortalStatus(profile, force: true);
      }
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  Future<void> _openDataPlanSheet(Profile? profile) async {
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
      final result = enable
          ? await actions.enableBankPrivacy(mode: _privacy.stealthMode)
          : await actions.disableBankPrivacy();
      if (!mounted) return;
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

  Widget _buildDataPlanBlock(
    BuildContext context, {
    required Profile? profile,
    required bool compact,
  }) {
    final l = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final summary = summarizeDataPlan(profile?.subscriptionInfo);
    final title = profile != null && profile.realLabel.isNotEmpty
        ? profile.realLabel
        : l.dataPlanTitle;
    final subtitle = switch (summary) {
      null => l.dataPlanSubtitle,
      final s when s.hasQuota =>
        '${dashboardTraffic(s.remainingBytes)} / '
            '${dashboardTraffic(s.totalBytes)} · '
            '${formatDataPlanCountdown(l, s)}',
      final s => formatDataPlanCountdown(l, s),
    };
    final accent = switch (summary?.alertLevel) {
      DataPlanAlertLevel.healthy => colorScheme.success,
      DataPlanAlertLevel.caution => colorScheme.warning,
      DataPlanAlertLevel.critical ||
      DataPlanAlertLevel.expired => colorScheme.error,
      null => colorScheme.onSurfaceVariant,
    };

    return DashboardBlock(
      radius: 18,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 6 : 10),
      onTap: () => unawaited(_openDataPlanSheet(profile)),
      semanticLabel: l.dataPlanTitle,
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
                if (!compact)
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
          if (_refreshing)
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

  Widget _buildBankRow(BuildContext context, {required bool compact}) {
    final l = context.appLocalizations;
    final isHidden = _privacy.isHiddenForCurrentMode;
    final bankSub = isHidden
        ? l.bankPrivacyStatusSafe
        : l.bankPrivacyStatusExposed(_privacy.exposedCount);
    final rowPadding = compact
        ? const EdgeInsets.fromLTRB(10, 6, 12, 6)
        : const EdgeInsets.fromLTRB(10, 10, 12, 10);
    final iconSize = compact ? 32.0 : 36.0;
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
          glyph: _privacy.isBankSafe
              ? AppGlyphs.verified
              : (isHidden ? AppGlyphs.wifi : AppGlyphs.lock),
          title: title,
          subtitle: compact ? null : bankSub,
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
    final density = DashboardDensityScope.of(context);
    final mobile = !density.isDesktop;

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
                  tooltip: l.appTrafficRefresh,
                  onPressed: _refreshing
                      ? null
                      : () => unawaited(_refreshAll(profile)),
                ),
              ),
            ],
          ),
          SizedBox(height: density.isCompact ? 6 : 10),
          _buildDataPlanBlock(
            context,
            profile: profile,
            compact: density.isCompact,
          ),
          if (mobile) const SizedBox(height: 10) else const Spacer(),
          _buildBankRow(context, compact: density.isCompact),
        ],
      ),
    );
  }
}
