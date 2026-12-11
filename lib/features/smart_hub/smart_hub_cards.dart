import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/widgets/profile_detail.dart';
import 'package:fl_clash/views/usage/usage.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_traffic_sheet.dart';
import 'bank_privacy_sheet.dart';
import 'carrier_plan_sheet.dart';
import 'daily_traffic_sheet.dart';
import 'portal_account_sheet.dart';
import 'portal_connect_sheet.dart';
import 'tether_hub_sheet.dart';

class SmartHubSniOverrideSection extends ConsumerStatefulWidget {
  const SmartHubSniOverrideSection({super.key});

  @override
  ConsumerState<SmartHubSniOverrideSection> createState() =>
      _SmartHubSniOverrideSectionState();
}

class _SmartHubSniOverrideSectionState
    extends ConsumerState<SmartHubSniOverrideSection> {
  late final TextEditingController _controller;
  var _applying = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(customSniOverrideProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _applySni() async {
    if (_applying) return;
    final l = context.appLocalizations;
    final raw = _controller.text.trim();
    final clean = sanitizeSniOverrideHost(raw);
    if (raw.isNotEmpty && clean.isEmpty) {
      dialogs.showBanner(l.customSniInvalidTip, level: BannerLevel.warning);
      return;
    }
    setState(() => _applying = true);
    try {
      ref.read(customSniOverrideProvider.notifier).value = clean;
      _controller.text = clean;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(
        clean.isEmpty ? l.customSniClearedTip : l.customSniAppliedTip(clean),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  Future<void> _clearSni() async {
    if (_applying) return;
    final l = context.appLocalizations;
    setState(() => _applying = true);
    try {
      _controller.clear();
      ref.read(customSniOverrideProvider.notifier).value = '';
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(l.customSniClearedTip);
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final savedSni = ref.watch(customSniOverrideProvider);
    final oversizedWarning = ref.watch(sniOverrideOversizedWarningProvider);

    ref.listen<String>(customSniOverrideProvider, (previous, next) {
      if (next != _controller.text) {
        _controller.text = next;
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.customSniSection,
          items: [
            FormRow(
              title: l.customSniHostLabel,
              trailing: FormRowTextField(
                controller: _controller,
                hintText: 'cdn.example.com',
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => unawaited(_applySni()),
              ),
            ),
            if (oversizedWarning)
              ListItem(
                leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
                title: Text(l.customSniOversizedWarning),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: _applying ? null : () => unawaited(_applySni()),
                  child: Text(l.customSniApply),
                ),
              ),
              if (savedSni.isNotEmpty)
                OutlinedButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: _applying ? null : () => unawaited(_clearSni()),
                  child: Text(l.customSniClear),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SmartHubQuickActionsSection extends ConsumerStatefulWidget {
  const SmartHubQuickActionsSection({
    super.key,
    required this.profile,
    this.showBankPrivacy,
  });

  final Profile? profile;
  final bool? showBankPrivacy;

  @override
  ConsumerState<SmartHubQuickActionsSection> createState() =>
      _SmartHubQuickActionsSectionState();
}

class _SmartHubQuickActionsSectionState
    extends ConsumerState<SmartHubQuickActionsSection> {
  ShizukuTetherStatus? _tetherStatus;
  BankPrivacyStatus? _bankStatus;

  bool get _hasAndroidPlugin =>
      (widget.showBankPrivacy ?? system.isAndroid) ||
      ref.read(mobileAppPluginProvider) != null;

  @override
  void initState() {
    super.initState();
    if (_hasAndroidPlugin) {
      unawaited(_refreshAndroidStatuses());
    }
  }

  Future<void> _refreshAndroidStatuses() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    final (tether, bank) = await (
      plugin.getShizukuTetherStatus(),
      ref.read(systemActionProvider.notifier).getBankPrivacyStatus(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _tetherStatus = tether;
      _bankStatus = bank;
    });
  }

  String _bankSubtitle(BuildContext context, BankPrivacyStatus? status) {
    final l = context.appLocalizations;
    if (status == null) return l.bankPrivacySubtitle;
    if (status.isBankSafe) return l.bankPrivacyHeroSafeTitle;
    if (status.debugOnlyHidden) return l.bankPrivacyHeroDebugOnlyTitle;
    if (status.hotspotSafeHidden) return l.bankPrivacyHeroHotspotSafeTitle;
    return l.bankPrivacyHotspotShortcutDescExposed(
      status.debugExposedCount > 0
          ? status.debugExposedCount
          : status.exposedCount,
    );
  }

  String _formatForecastText(BuildContext context, QuotaForecast forecast) {
    final l = context.appLocalizations;
    if (forecast.status == QuotaBurnStatus.exhausted) {
      return l.quotaExhaustedHint;
    }
    if (forecast.avgDailyBytes <= 0) {
      return l.quotaAvgDaily(0.traffic.show);
    }
    final avgLabel = forecast.avgDailyBytes.traffic.show;
    final days = forecast.estimatedDaysLeft;
    if (days == null) return l.quotaAvgDaily(avgLabel);
    if (forecast.daysUntilExpiry != null && days >= forecast.daysUntilExpiry!) {
      return l.quotaSafeUntilExpiry(avgLabel);
    }
    return l.quotaDaysEstimate(avgLabel, days);
  }

  Widget _buildSharingTrafficSection(
    BuildContext context, {
    required bool includeBankPrivacy,
    required bool dailyTrafficEnabled,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tether = _tetherStatus;
    final bank = _bankStatus;

    final tetherClients = tether?.active == true
        ? l.tetherConnectedClientsTitle(tether!.connectedClientCount)
        : '';

    return generateSection(
      title: l.smartSharingTrafficSection,
      items: [
        ListItem(
          leading: GlyphIcon(
            AppGlyphs.wifi,
            color: tether?.active == true ? colors.success : null,
          ),
          title: Text(l.tetherHubTitle),
          subtitle: Text(
            tether?.active == true
                ? '${l.shizukuStateActive} · $tetherClients'
                : l.tetherHubSubtitle,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(() async {
            await showTetherHubSheet(context);
            if (mounted && _hasAndroidPlugin) {
              unawaited(_refreshAndroidStatuses());
            }
          }()),
        ),
        if (includeBankPrivacy)
          ListItem(
            leading: GlyphIcon(
              bank?.isBankReady == true
                  ? AppGlyphs.verified
                  : (bank?.hotspotSafeHidden == true
                        ? AppGlyphs.wifi
                        : AppGlyphs.lock),
              color: bank == null
                  ? null
                  : (bank.isBankReady
                        ? colors.success
                        : (bank.hotspotSafeHidden ? colors.primary : null)),
            ),
            title: Text(l.bankPrivacyTitle),
            subtitle: Text(
              _bankSubtitle(context, bank),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(() async {
              await showBankPrivacySheet(context);
              if (mounted && _hasAndroidPlugin) {
                unawaited(_refreshAndroidStatuses());
              }
            }()),
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l.traffic),
          subtitle: Text(l.dataPlanOpenUsageDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => showUsageSheet(context),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l.appTrafficTitle),
          subtitle: Text(l.appTrafficSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showAppTrafficSheet(context)),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.clock),
          title: Text(l.dailyTraffic),
          subtitle: dailyTrafficEnabled
              ? Consumer(
                  builder: (context, ref, _) {
                    final ledger = ref.watch(dailyTrafficProvider);
                    final today = ledger.today().total;
                    final week = ledger.sumDays(7).total;
                    return Text(
                      '${l.dailyTrafficToday}: ${today.traffic.show} · '
                      '${l.dailyTraffic7Days}: ${week.traffic.show}',
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(color: colors.onSurfaceVariant)
                          .toTabular,
                    );
                  },
                )
              : Text(l.dailyTrafficDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showDailyTrafficSheet(context)),
        ),
      ],
    );
  }

  List<Widget> _buildSubscriptionInsightRows(
    BuildContext context, {
    required Profile? current,
    required SubscriptionDeviceMeta? deviceMeta,
    required QuotaForecast? forecast,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final deviceValue = deviceMeta?.badgeLabel != null
        ? l.devicesShort(deviceMeta!.badgeLabel!)
        : l.devicesNotReported;
    final deviceColor = deviceMeta == null
        ? colors.onSurfaceVariant
        : deviceMeta.isOverLimit
        ? colors.error
        : deviceMeta.isAtLimit
        ? colors.warning
        : colors.success;
    return [
      if (deviceMeta?.planName case final planName?)
        DetailRow(
          title: l.planName,
          value: Text(planName, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      DetailRow(
        title: current?.realLabel ?? l.activeDevices,
        value: Text(
          deviceValue,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: deviceColor),
        ),
      ),
      if (forecast != null)
        DetailRow(
          title: l.quotaForecast,
          value: Text(
            _formatForecastText(context, forecast),
            style: AppTextStyle.subheadline
                .of(context)
                .copyWith(
                  color: switch (forecast.status) {
                    QuotaBurnStatus.exhausted ||
                    QuotaBurnStatus.critical => colors.error,
                    QuotaBurnStatus.tight => colors.warning,
                    QuotaBurnStatus.comfortable => colors.success,
                  },
                ),
          ),
        ),
      if (forecast?.dailyBudgetBytes case final budget?)
        DetailRow(
          title: l.quotaDailyBudgetLabel,
          value: Text(l.quotaDailyBudget(budget.traffic.show)),
        ),
    ];
  }

  Widget _buildAccountSection(BuildContext context, Profile? current) {
    final l = context.appLocalizations;
    final deviceMeta = current == null
        ? null
        : ref.watch(effectiveProfileDeviceMetaProvider(current.id));
    final binding = current == null
        ? null
        : ref.watch(portalAccountsProvider.select((s) => s[current.id]));
    final forecast = ref.watch(currentQuotaForecastProvider);
    final expiryAlertsEnabled = ref.watch(expiryAlertsEnabledProvider);
    final portalSubtitle = switch (binding) {
      null => l.portalAccountSubtitle,
      final b when b.authExpired => l.portalSessionExpired,
      final b => l.portalConnectedAs(b.email),
    };

    return generateSection(
      title: l.smartAccountSection,
      items: [
        ..._buildSubscriptionInsightRows(
          context,
          current: current,
          deviceMeta: deviceMeta,
          forecast: forecast,
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.info),
          title: Text(l.expiryAlertsToggle),
          subtitle: Text(l.expiryAlertsToggleDesc),
          value: expiryAlertsEnabled,
          onChanged: (value) {
            ref.read(expiryAlertsEnabledProvider.notifier).value = value;
          },
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.clock),
          title: Text(l.dataPlanTitle),
          subtitle: Text(l.dataPlanSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () =>
              unawaited(showCarrierPlanSheet(context, profile: current)),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.account),
          title: Text(l.portalAccountTitle),
          subtitle: Text(
            portalSubtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () =>
              unawaited(showPortalAccountSheet(context, profile: current)),
        ),
        if (current != null)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.link),
            title: Text(l.portalAccountSync),
            subtitle: Text(l.portalConnectSubtitle),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(showPortalConnectSheet(context, current)),
          ),
        if (current != null && current.type == ProfileType.url)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.sync),
            title: Text(l.update),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(syncProfile(ref, current)),
          ),
        if (deviceMeta?.portalUrl case final portalUrl?)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.openExternal),
            title: Text(l.openPlanPortal),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(dialogs.openUrl(portalUrl)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final includeBankPrivacy =
        widget.showBankPrivacy ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    final dailyTrafficEnabled = ref.watch(dailyTrafficEnabledProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSharingTrafficSection(
          context,
          includeBankPrivacy: includeBankPrivacy,
          dailyTrafficEnabled: dailyTrafficEnabled,
        ),
        _buildAccountSection(context, widget.profile),
      ],
    );
  }
}
