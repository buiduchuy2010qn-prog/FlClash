import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/carrier_plan_helpers.dart';
import 'package:fl_clash/features/smart_hub/portal_account_sheet.dart';
import 'package:fl_clash/features/smart_hub/profile_security_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/profiles/preview.dart';
import 'package:fl_clash/views/profiles/profile_qr_sheet.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:fl_clash/views/proxies/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:yaml/yaml.dart';

const _statSpacing = 8.0;

Future<void> syncProfile(WidgetRef ref, Profile profile) async {
  await globalState.loadingRun(() async {
    await ref
        .read(profilesActionProvider.notifier)
        .updateProfile(profile, showLoading: true);
  }, tag: LoadingTag.profiles);
}

void showProfileDetailSheet(BuildContext context, {int? profileId}) {
  showNestedSheet<void>(
    context,
    builder: (_) => ProfileDetailSheet(profileId: profileId),
  );
}

void showProfilesSheet(BuildContext context) {
  showNestedSheet<void>(
    context,
    builder: (_) => const ProfilesView(picker: true),
  );
}

typedef ProfileStats = ({int groups, int proxies, int rules, int providers});

ProfileStats profileStatsOf(
  ConfigCounts counts,
  List<ExternalProvider> providers,
) {
  final providedProxies = providers
      .where((provider) => provider.type == 'Proxy')
      .fold(0, (sum, provider) => sum + provider.count);
  return (
    groups: counts.groups,
    proxies: counts.proxies + providedProxies,
    rules: counts.rules,
    providers: providers.length,
  );
}

({String md5, ConfigCounts counts})? _countsCache;

// package:yaml holds a document in many times its size.
const _maxCountedConfigBytes = 8 << 20;

ConfigCounts? _cachedCounts() {
  if (globalState.lastConfigCounts case final counts?) {
    return counts;
  }
  final cache = _countsCache;
  final md5 = globalState.lastConfigMd5;
  return cache != null && cache.md5 == md5 ? cache.counts : null;
}

ConfigCounts? _countConfigFile(String path) {
  final file = File(path);
  if (file.lengthSync() > _maxCountedConfigBytes) {
    return null;
  }
  final config = loadYaml(file.readAsStringSync());
  return configCountsOf(config is Map ? config : const {});
}

/// Parsed in an isolate: a large profile takes far longer than a frame.
Future<ConfigCounts?> _loadCounts() async {
  if (_cachedCounts() case final counts?) {
    return counts;
  }
  final md5 = globalState.lastConfigMd5;
  final counts = await compute(_countConfigFile, await appPath.configFilePath);
  if (md5 != null && counts != null) {
    _countsCache = (md5: md5, counts: counts);
  }
  return counts;
}

mixin ConfigCountsWatch<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  ConfigCounts? configCounts = _cachedCounts();
  bool configCountsFailed = false;
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    if (configCounts == null) {
      unawaited(_reloadCounts());
    }
  }

  Future<void> _reloadCounts() async {
    final generation = ++_generation;
    ConfigCounts? counts;
    var failed = false;
    try {
      counts = await _loadCounts();
    } catch (error) {
      commonPrint.log('read applied config error: $error');
      failed = true;
    }
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      configCounts = counts ?? configCounts;
      configCountsFailed = failed || counts == null;
    });
  }

  /// Called from build: groups refresh after every applied setup.
  void watchConfigCounts() {
    ref.listen(groupsProvider, (_, _) {
      final cached = _cachedCounts();
      if (cached == null) {
        unawaited(_reloadCounts());
      } else if (cached != configCounts) {
        _generation++;
        setState(() {
          configCounts = cached;
          configCountsFailed = false;
        });
      }
    });
  }
}

class ProfileDetailSheet extends ConsumerStatefulWidget {
  const ProfileDetailSheet({super.key, this.profileId});

  final int? profileId;

  @override
  ConsumerState<ProfileDetailSheet> createState() => _ProfileDetailSheetState();
}

class _ProfileDetailSheetState extends ConsumerState<ProfileDetailSheet>
    with ConfigCountsWatch<ProfileDetailSheet> {
  Profile? _resolveProfileRead() {
    final targetId = widget.profileId;
    if (targetId != null) {
      return ref.read(profilesProvider).getProfile(targetId);
    }
    return ref.read(currentProfileProvider);
  }

  Profile? _resolveProfileWatch() {
    final targetId = widget.profileId;
    if (targetId != null) {
      return ref.watch(
        profilesProvider.select((profiles) => profiles.getProfile(targetId)),
      );
    }
    return ref.watch(currentProfileProvider);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profile = _resolveProfileRead();
      if (profile == null) return;
      unawaited(
        ref.read(profilesActionProvider.notifier).refreshPortalStatus(profile),
      );
      if (!ref.read(profileSecurityProvider).containsKey(profile.id)) {
        unawaited(
          ref.read(profileSecurityProvider.notifier).scanProfile(profile),
        );
      }
    });
  }

  void _handlePreview(Profile profile) {
    unawaited(
      pushNestedPage<void>(context, PreviewProfileView(profile: profile)),
    );
  }

  String _formatForecast(BuildContext context, QuotaForecast forecast) {
    final l = context.appLocalizations;
    if (forecast.status == QuotaBurnStatus.exhausted) {
      return l.quotaExhaustedHint;
    }
    final avg = forecast.avgDailyBytes.traffic.show;
    if (forecast.daysUntilExpiry != null &&
        forecast.estimatedDaysLeft != null &&
        forecast.estimatedDaysLeft! >= forecast.daysUntilExpiry!) {
      return l.quotaSafeUntilExpiry(avg);
    }
    if (forecast.estimatedDaysLeft != null) {
      return l.quotaDaysEstimate(avg, forecast.estimatedDaysLeft!);
    }
    return l.quotaAvgDaily(avg);
  }

  List<Widget> _buildSubscriptionActionItems(
    BuildContext context,
    Profile profile, {
    required String portalSubtitle,
    required ProfileSecurityReport? securityReport,
    required String? portalUrl,
  }) {
    final l = context.appLocalizations;
    return [
      if (profile.type == ProfileType.url)
        ListItem(
          leading: const GlyphIcon(AppGlyphs.qrCode),
          title: Text(l.subQrTitle),
          subtitle: Text(
            l.subQrSubtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => showProfileQrSheet(context, profile),
        ),
      ListItem(
        leading: const GlyphIcon(AppGlyphs.account),
        title: Text(l.portalAccountSync),
        subtitle: Text(
          portalSubtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: () =>
            unawaited(showPortalAccountSheet(context, profile: profile)),
      ),
      buildProfileSecurityAuditItem(
        context: context,
        ref: ref,
        profile: profile,
        securityReport: securityReport,
      ),
      if (portalUrl != null)
        ListItem(
          leading: const GlyphIcon(AppGlyphs.openExternal),
          title: Text(l.openPlanPortal),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(dialogs.openUrl(portalUrl)),
        ),
    ];
  }

  Widget? _buildSubscriptionSection(
    BuildContext context,
    Profile profile, {
    required bool isActive,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final sub = profile.subscriptionInfo;
    final deviceMeta = ref.watch(
      effectiveProfileDeviceMetaProvider(profile.id),
    );
    final portalBinding = ref.watch(
      portalAccountsProvider.select((s) => s[profile.id]),
    );
    final forecast = isActive ? ref.watch(currentQuotaForecastProvider) : null;
    final expiryAlertsEnabled = ref.watch(expiryAlertsEnabledProvider);
    final planSummary = summarizeDataPlan(sub);
    final securityReport = ref.watch(
      profileSecurityProvider.select((s) => s[profile.id]),
    );
    final hasDetails =
        (sub != null && sub.total > 0) ||
        deviceMeta != null ||
        portalBinding != null ||
        profile.type == ProfileType.url;
    if (!hasDetails) return null;

    final deviceColor = deviceMeta == null
        ? colors.onSurfaceVariant
        : deviceMeta.isOverLimit
        ? colors.error
        : deviceMeta.isAtLimit
        ? colors.warning
        : colors.success;
    final deviceLabel = deviceMeta?.badgeLabel != null
        ? l.devicesShort(deviceMeta!.badgeLabel!)
        : l.devicesNotReported;
    final portalSubtitle = switch (portalBinding) {
      null => l.portalConnectSubtitle,
      final b when b.authExpired => l.portalSessionExpired,
      final b => l.portalConnectedAs(b.email),
    };

    return generateSection(
      title: l.subscriptionInfo,
      items: [
        if (sub != null && sub.total > 0)
          ListItem(title: SubscriptionInfoView(subscriptionInfo: sub)),
        if (planSummary?.expireDate case final expireDate?)
          _InfoRow(label: l.expireTime, value: Text(expireDate.show)),
        if (planSummary?.dailyBudgetBytes case final budget?)
          _InfoRow(
            label: l.dataPlanDailyBudgetLabel,
            value: Text(l.dataPlanDailyBudgetValue(budget.traffic.show)),
          ),
        if (deviceMeta?.planName case final planName?)
          _InfoRow(
            label: l.planName,
            value: Text(planName, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        if (deviceMeta != null ||
            portalBinding != null ||
            profile.type == ProfileType.url)
          _InfoRow(
            label: l.activeDevices,
            value: Text(
              deviceLabel,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: deviceColor),
            ),
          ),
        if (forecast != null &&
            (forecast.avgDailyBytes > 0 ||
                forecast.status == QuotaBurnStatus.exhausted))
          _InfoRow(
            label: l.quotaForecast,
            value: Text(_formatForecast(context, forecast)),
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
        ..._buildSubscriptionActionItems(
          context,
          profile,
          portalSubtitle: portalSubtitle,
          securityReport: securityReport,
          portalUrl: deviceMeta?.portalUrl,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    watchConfigCounts();
    final profile = _resolveProfileWatch();
    if (profile == null) {
      return const SizedBox.shrink();
    }
    final activeProfileId = ref.watch(currentProfileIdProvider);
    final isActive = profile.id == activeProfileId;
    final providers = isActive
        ? ref.watch(providersProvider)
        : const <ExternalProvider>[];
    final isUpdating = ref.watch(isUpdatingProvider(profile.updatingKey));
    final scriptLabel = ref.watch(
      scriptsProvider.select(
        (state) => state.value
            ?.firstWhereOrNull((item) => item.id == profile.scriptId)
            ?.label,
      ),
    );
    final appLocalizations = context.appLocalizations;
    final subSection = _buildSubscriptionSection(
      context,
      profile,
      isActive: isActive,
    );
    final securityReport = subSection == null
        ? ref.watch(profileSecurityProvider.select((s) => s[profile.id]))
        : null;
    return Scaffold(
      title: profile.realLabel,
      iconActions: [
        if (profile.type == ProfileType.url)
          IconButtonData(
            glyph: AppGlyphs.qrCode,
            tooltip: appLocalizations.subQrTitle,
            onPressed: () => showProfileQrSheet(context, profile),
          ),
        if (profile.type == ProfileType.url)
          IconButtonData(
            glyph: AppGlyphs.sync,
            tooltip: appLocalizations.sync,
            isLoading: isUpdating,
            onPressed: () => syncProfile(ref, profile),
          ),
        if (isActive)
          IconButtonData(
            glyph: AppGlyphs.eye,
            tooltip: appLocalizations.runtimeConfig,
            onPressed: () => _handlePreview(profile),
          ),
      ],
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: context.listInsets.page().copyWith(
              top: context.contentTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverList.list(
                  children: [
                    if (isActive)
                      _StatsGrid(
                        stats: switch (configCounts) {
                          final counts? => profileStatsOf(counts, providers),
                          null => null,
                        },
                        failed: configCountsFailed,
                      ),
                    ?subSection,
                    generateSection(
                      title: appLocalizations.profile,
                      items: [
                        _InfoRow(
                          label: appLocalizations.lastUpdated,
                          value: LastUpdateTimeText(
                            lastUpdateDate: profile.lastUpdateDate,
                          ),
                        ),
                        if (profile.type != ProfileType.custom)
                          _InfoRow(
                            label: appLocalizations.extendScript,
                            value: Text(scriptLabel ?? appLocalizations.none),
                          ),
                        if (subSection == null)
                          buildProfileSecurityAuditItem(
                            context: context,
                            ref: ref,
                            profile: profile,
                            securityReport: securityReport,
                          ),
                      ],
                    ),
                  ],
                ),
                if (isActive && providers.isNotEmpty)
                  ExternalProvidersSliver(providers: providers),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats, required this.failed});

  final ProfileStats? stats;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final stats = this.stats;
    final tiles = [
      (appLocalizations.proxyGroup, stats?.groups),
      (appLocalizations.proxies, stats?.proxies),
      (appLocalizations.rules, stats?.rules),
      (appLocalizations.providers, stats?.providers),
    ];
    Widget rowOf(Iterable<(String, int?)> pair) {
      return Row(
        spacing: _statSpacing,
        children: [
          for (final (label, value) in pair)
            Expanded(
              child: _StatTile(
                label: label,
                value: value?.toString() ?? (failed ? '-' : null),
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: infoSectionContentGap),
      child: Column(
        spacing: _statSpacing,
        children: [rowOf(tiles.take(2)), rowOf(tiles.skip(2))],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.listInsets.leading,
        vertical: listRowVerticalPadding,
      ),
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            value ?? '0',
            maxLines: 1,
            style: AppTextStyle.title2
                .of(context, emphasized: true)
                .copyWith(color: colorScheme.onSurface),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return ListItem(
      title: Text(label),
      trailing: DefaultTextStyle.merge(
        style: AppTextStyle.subheadline
            .of(context)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
        child: value,
      ),
    );
  }
}
