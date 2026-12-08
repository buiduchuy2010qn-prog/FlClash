import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final ValueNotifier<CarrierPlanProbeResult?> lastCarrierProbeNotifier =
    ValueNotifier<CarrierPlanProbeResult?>(null);

Future<void> showCarrierPlanSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const CarrierPlanSheet(),
  );
}

class CarrierPlanSheet extends ConsumerStatefulWidget {
  const CarrierPlanSheet({super.key});

  @override
  ConsumerState<CarrierPlanSheet> createState() => _CarrierPlanSheetState();
}

class _CarrierPlanSheetState extends ConsumerState<CarrierPlanSheet> {
  final _customHostController = TextEditingController();
  bool _probing = false;
  bool _probingCustomHost = false;
  bool _applyingSni = false;
  bool _matching = false;
  bool _loadingProfile = true;
  CarrierPlanProbeResult? _probe;
  CustomCarrierHostProbeResult? _customHostResult;
  ProfileCarrierPlanSummary _summary = const ProfileCarrierPlanSummary.empty();

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfileNodes());
    if (system.isAndroid) {
      unawaited(_runProbe());
    }
  }

  @override
  void dispose() {
    _customHostController.dispose();
    super.dispose();
  }

  Future<String> _readProfileYaml(Profile profile) async {
    if (profile.type == ProfileType.custom) {
      final (proxies, rules) = await (
        database.customProxiesDao.query().get(),
        database.rulesDao.queryProfileRules(profile.id).get(),
      ).wait;
      return yaml.encode({
        'proxies': [for (final p in proxies) p.definition],
        'rules': [for (final r in rules) r.rawValue],
      });
    }
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists()) return '';
    if (await file.length() > 4 * 1024 * 1024) return '';
    final text = await file.readAsString();
    if (profile.ageSecretKey.isNotEmpty &&
        text.startsWith('age-encryption.org/')) {
      try {
        final decoded = await ref
            .read(coreHandlerProvider)
            .readConfig(profile.id);
        return yaml.encode(decoded);
      } catch (_) {
        return '';
      }
    }
    return text;
  }

  Future<void> _loadProfileNodes() async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null) {
      if (mounted) {
        setState(() {
          _summary = const ProfileCarrierPlanSummary.empty();
          _loadingProfile = false;
        });
      }
      return;
    }
    try {
      final rawYaml = await _readProfileYaml(profile);
      final parsed = await compute(classifyProfileCarrierNodesTask, rawYaml);
      if (!mounted) return;
      setState(() {
        _summary = parsed;
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfile = false);
    }
  }

  Future<void> _runProbe() async {
    if (_probing || !system.isAndroid || app == null) return;
    setState(() => _probing = true);
    try {
      final res = await app!.probeCarrierPlans();
      lastCarrierProbeNotifier.value = res;
      if (!mounted) return;
      setState(() {
        _probe = res;
        _probing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _probing = false);
    }
  }

  Future<void> _runCustomHostProbe() async {
    if (_probingCustomHost || !system.isAndroid || app == null) return;
    final l = context.appLocalizations;
    final raw = _customHostController.text.trim();
    if (raw.isEmpty) {
      dialogs.showBanner(
        l.carrierCustomHostInvalid,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() => _probingCustomHost = true);
    try {
      final res = await app!.probeCustomCarrierHost(raw);
      if (!mounted) return;
      setState(() {
        _customHostResult = res;
        _probingCustomHost = false;
      });
      if (!res.ok) {
        final msg = res.error == 'no_cellular'
            ? l.carrierCustomHostNoCellular
            : l.carrierCustomHostInvalid;
        dialogs.showBanner(msg, level: BannerLevel.warning);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _probingCustomHost = false);
    }
  }

  Future<void> _applySniOverride(String host) async {
    if (_applyingSni) return;
    final clean = host.trim().toLowerCase();
    if (clean.isEmpty) return;
    final l = context.appLocalizations;
    setState(() => _applyingSni = true);
    try {
      ref.read(customSniOverrideProvider.notifier).value = clean;
      await ref.read(setupActionProvider.notifier).applyProfile(force: true);
      if (!mounted) return;
      dialogs.showBanner(
        l.carrierCustomHostAppliedTip(clean),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _applyingSni = false);
    }
  }

  Future<void> _clearSniOverride() async {
    if (_applyingSni) return;
    final l = context.appLocalizations;
    setState(() => _applyingSni = true);
    try {
      ref.read(customSniOverrideProvider.notifier).value = '';
      await ref.read(setupActionProvider.notifier).applyProfile(force: true);
      if (!mounted) return;
      dialogs.showBanner(
        l.carrierCustomHostRevertedTip,
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _applyingSni = false);
    }
  }

  Group? _resolvePrimaryGroup() {
    final visible = ref.read(visibleGroupsStateProvider).value;
    final allGroups = ref.read(groupsProvider);
    if (visible.isEmpty && allGroups.isEmpty) return null;
    final selectedMap = ref.read(selectedMapProvider);
    final seed =
        visible.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        allGroups.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        visible.firstOrNull ??
        allGroups.firstOrNull;
    if (seed == null) return null;
    var current = allGroups.getGroup(seed.name) ?? seed;
    final visited = <String>{current.name};
    for (var i = 0; i < 8; i++) {
      final pick = current.getCurrentSelectedName(
        selectedMap[current.name] ?? '',
      );
      if (pick.isEmpty || visited.contains(pick)) break;
      final next = allGroups.getGroup(pick);
      if (next == null || next.type != GroupType.Selector) break;
      visited.add(pick);
      current = next;
    }
    return current;
  }

  Map<String, int?> _delaysForGroup(Group group) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    return {
      for (final p in group.all)
        p.name: computeProxyDelayState(
          proxyName: p.name,
          testUrl: testUrl,
          groups: groups,
          selectedMap: selectedMap,
          delayMap: delayMap,
        ).delay,
    };
  }

  Future<void> _selectNodeAndConnect(String proxyName) async {
    final l = context.appLocalizations;
    final group = _resolvePrimaryGroup();
    if (group == null) {
      dialogs.showBanner(
        l.carrierProbeNoMatchingNode,
        level: BannerLevel.warning,
      );
      return;
    }
    final targetGroup = group.all.any((p) => p.name == proxyName)
        ? group
        : ref
              .read(groupsProvider)
              .firstWhereOrNull(
                (g) =>
                    g.type == GroupType.Selector &&
                    g.all.any((p) => p.name == proxyName),
              );
    if (targetGroup == null) {
      dialogs.showBanner(
        l.carrierProbeNoMatchingNode,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() => _matching = true);
    try {
      await ref
          .read(proxiesActionProvider.notifier)
          .changeProxy(groupName: targetGroup.name, proxyName: proxyName);
      if (!mounted) return;
      if (!ref.read(isStartProvider)) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      }
      if (!mounted) return;
      final proxy = targetGroup.all.firstWhereOrNull(
        (p) => p.name == proxyName,
      );
      if (proxy != null && ref.read(isStartProvider)) {
        unawaited(
          ref
              .read(proxiesActionProvider.notifier)
              .proxyDelayTest(proxy, targetGroup.testUrl),
        );
      }
      dialogs.showBanner(
        l.carrierProbeAutoMatchDone(proxyName),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _matching = false);
    }
  }

  Future<void> _autoSelectBestMatching() async {
    if (_matching) return;
    final l = context.appLocalizations;
    final initialGroup = _resolvePrimaryGroup();
    if (initialGroup == null) {
      dialogs.showBanner(
        l.carrierProbeNoMatchingNode,
        level: BannerLevel.warning,
      );
      return;
    }
    final activeIds =
        _probe?.reachablePlans.map((p) => p.id).toList() ?? const [];
    final activeCarrier = _probe?.effectiveCarrierFamily ?? '';
    final http80Open = _probe?.http80Open == true;
    final initialAvailable = initialGroup.all.map((p) => p.name).toSet();
    final initialCandidates = listCandidateCarrierNodes(
      summary: _summary,
      activePlanIds: activeIds,
      availableGroupProxyNames: initialAvailable,
      activeCarrier: activeCarrier,
      http80Open: http80Open,
    );
    if (initialCandidates.primary.isEmpty &&
        initialCandidates.fallback.isEmpty) {
      dialogs.showBanner(
        l.carrierProbeNoMatchingNode,
        level: BannerLevel.warning,
      );
      return;
    }

    setState(() => _matching = true);
    try {
      if (!ref.read(isStartProvider)) {
        await ref.read(setupActionProvider.notifier).setRunning(true);
      }
      if (!mounted) return;
      final group = _resolvePrimaryGroup() ?? initialGroup;
      final available = group.all.map((p) => p.name).toSet();
      final candidates = listCandidateCarrierNodes(
        summary: _summary,
        activePlanIds: activeIds,
        availableGroupProxyNames: available,
        activeCarrier: activeCarrier,
        http80Open: http80Open,
      );
      final byName = {for (final p in group.all) p.name: p};
      final primaryProxies = [
        for (final node in candidates.primary.take(12)) ?byName[node.proxyName],
      ];
      if (primaryProxies.isNotEmpty && ref.read(isStartProvider)) {
        await ref
            .read(proxiesActionProvider.notifier)
            .delayTest(primaryProxies, group.testUrl);
      }
      if (!mounted) return;
      var delays = _delaysForGroup(group);
      final hasAlivePrimary = candidates.primary.any((node) {
        final ms = delays[node.proxyName];
        return ms != null && ms > 0;
      });
      if (!hasAlivePrimary &&
          candidates.fallback.isNotEmpty &&
          ref.read(isStartProvider)) {
        final fallbackProxies = [
          for (final node in candidates.fallback.take(8))
            ?byName[node.proxyName],
        ];
        if (fallbackProxies.isNotEmpty) {
          await ref
              .read(proxiesActionProvider.notifier)
              .delayTest(fallbackProxies, group.testUrl);
          if (!mounted) return;
          delays = _delaysForGroup(group);
        }
      }
      final best = pickBestMatchingCarrierNode(
        summary: _summary,
        activePlanIds: activeIds,
        availableGroupProxyNames: available,
        delaysByProxyName: delays,
        activeCarrier: activeCarrier,
        http80Open: http80Open,
      );
      if (best == null) {
        if (!mounted) return;
        dialogs.showBanner(
          l.carrierProbeNoMatchingNode,
          level: BannerLevel.warning,
        );
        return;
      }
      await ref
          .read(proxiesActionProvider.notifier)
          .changeProxy(groupName: group.name, proxyName: best.proxyName);
      if (!mounted) return;
      dialogs.showBanner(
        l.carrierProbeAutoMatchDone(best.proxyName),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _matching = false);
    }
  }

  String _planLabel(BuildContext context, String id) {
    final l = context.appLocalizations;
    return switch (id) {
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
  }

  Future<void> _enableSmoothZeroRated() async {
    await ref.read(optimize4gPresetProvider.notifier).enablePreset();
    if (!mounted) return;
    await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
    if (!mounted) return;
    dialogs.showBanner(
      context.appLocalizations.optimize4gAppliedTip,
      level: BannerLevel.success,
    );
  }

  List<Widget> _buildDoctorItems(
    BuildContext context,
    CarrierPlanProbeResult probe,
    bool smoothEnabled,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tlsCount = probe.reachablePlans
        .where((p) => p.protocol.startsWith('TLS'))
        .length;
    final httpCount = probe.reachablePlans
        .where((p) => p.protocol.startsWith('HTTP'))
        .length;

    final simOk = probe.ok;
    final dataOk =
        probe.state == 'general_data_active' ||
        probe.state == 'zero_rated_detected';
    final dnsOk = probe.dnsWorks;
    final portsOk =
        !probe.captivePortalDetected &&
        (probe.hasGeneralData ||
            tlsCount > 0 ||
            httpCount > 0 ||
            probe.http80Open);
    final apnOk = !probe.hasApnProxyIssue && !probe.missingClatIpv4;
    final clockOk = !probe.hasClockSkewIssue;
    final skewAbs = probe.clockSkewSeconds?.abs();

    final simSubtitle = simOk
        ? l.carrierDoctorSimOk(probe.carrierDisplayLabel)
        : l.carrierDoctorSimFail;
    final dataSubtitle = switch (probe.state) {
      'general_data_active' => l.carrierDoctorDataGeneral,
      'zero_rated_detected' =>
        (probe.http80Open && probe.reachablePlans.isEmpty)
            ? l.carrierDoctorDataHttp80Only
            : l.carrierDoctorDataZeroRated(probe.reachablePlans.length),
      'all_blocked' => l.carrierDoctorDataBlocked,
      _ => l.carrierDoctorSimFail,
    };
    final dnsSubtitle = dnsOk
        ? l.carrierDoctorDnsOk(probe.dnsCount > 0 ? probe.dnsCount : 1)
        : l.carrierDoctorDnsFail;
    final portsSubtitle = probe.captivePortalDetected
        ? l.carrierDoctorPortsCaptive
        : (tlsCount > 0 || probe.hasGeneralData)
        ? l.carrierDoctorPortsTlsOk(tlsCount)
        : probe.http80Open
        ? l.carrierDoctorPortsHttp80Klvtlt
        : httpCount > 0
        ? l.carrierDoctorPortsHttpOnly(httpCount)
        : l.carrierDoctorPortsBlocked;
    final smoothSubtitle = smoothEnabled
        ? l.carrierDoctorSmoothOn(probe.mtu > 0 ? probe.mtu : 1400)
        : l.carrierDoctorSmoothOff;
    final apnSubtitle = probe.hasApnProxyIssue
        ? l.carrierDoctorApnProxyWarn(probe.apnHttpProxy)
        : probe.missingClatIpv4
        ? l.carrierDoctorApnClatWarn
        : l.carrierDoctorApnOk;
    final clockSubtitle = probe.hasClockSkewIssue
        ? l.carrierDoctorClockSkewWarn(skewAbs ?? 0)
        : skewAbs != null
        ? l.carrierDoctorClockOk(skewAbs)
        : l.carrierDoctorClockUnknown;

    return [
      ListItem(
        leading: GlyphIcon(
          simOk ? AppGlyphs.checkCircle : AppGlyphs.error,
          color: simOk ? colors.success : colors.error,
        ),
        title: Text(l.carrierDoctorSimTitle),
        subtitle: Text(simSubtitle),
      ),
      ListItem(
        leading: GlyphIcon(
          dataOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
          color: dataOk ? colors.success : colors.warning,
        ),
        title: Text(l.carrierDoctorDataTitle),
        subtitle: Text(dataSubtitle),
      ),
      ListItem(
        leading: GlyphIcon(
          dnsOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
          color: dnsOk ? colors.success : colors.warning,
        ),
        title: Text(l.carrierDoctorDnsTitle),
        subtitle: Text(dnsSubtitle),
      ),
      ListItem(
        leading: GlyphIcon(
          portsOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
          color: portsOk
              ? colors.success
              : (probe.captivePortalDetected ? colors.error : colors.warning),
        ),
        title: Text(l.carrierDoctorPortsTitle),
        subtitle: Text(portsSubtitle),
      ),
      ListItem(
        leading: GlyphIcon(
          smoothEnabled ? AppGlyphs.checkCircle : AppGlyphs.warning,
          color: smoothEnabled ? colors.success : colors.warning,
        ),
        title: Text(l.carrierDoctorSmoothTitle),
        subtitle: Text(smoothSubtitle),
        trailing: smoothEnabled
            ? null
            : const GlyphIcon(AppGlyphs.chevronForward),
        onTap: smoothEnabled ? null : () => unawaited(_enableSmoothZeroRated()),
      ),
      ListItem(
        leading: GlyphIcon(
          apnOk ? AppGlyphs.checkCircle : AppGlyphs.error,
          color: apnOk ? colors.success : colors.error,
        ),
        title: Text(l.carrierDoctorApnTitle),
        subtitle: Text(apnSubtitle),
        trailing: apnOk ? null : const GlyphIcon(AppGlyphs.openExternal),
        onTap: apnOk ? null : () => unawaited(app?.openApnSettings()),
      ),
      ListItem(
        leading: GlyphIcon(
          clockOk ? AppGlyphs.checkCircle : AppGlyphs.error,
          color: clockOk
              ? (skewAbs != null ? colors.success : colors.onSurfaceVariant)
              : colors.error,
        ),
        title: Text(l.carrierDoctorClockTitle),
        subtitle: Text(clockSubtitle),
        trailing: clockOk ? null : const GlyphIcon(AppGlyphs.openExternal),
        onTap: clockOk ? null : () => unawaited(app?.openDateSettings()),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final activeTarget = ref.watch(activeProxyTargetProvider);
    final autoSwitchNetwork = system.isAndroid
        ? ref.watch(autoSwitchNodeByNetworkProvider)
        : false;
    final activeSniOverride = ref.watch(customSniOverrideProvider);
    final smoothEnabled = ref.watch(optimize4gPresetProvider);
    final probe = _probe;

    final (stateText, stateColor) = switch (probe?.state) {
      'zero_rated_detected' => (l.carrierProbeStatusZeroRated, colors.success),
      'general_data_active' => (
        l.carrierProbeStatusGeneralData,
        colors.primary,
      ),
      'all_blocked' => (l.carrierProbeStatusAllBlocked, colors.warning),
      'no_cellular' => (l.carrierProbeStatusNoCellular, colors.error),
      _ => (l.carrierProbeSubtitle, colors.onSurfaceVariant),
    };

    final orderedCategories = [
      CarrierPlanCategory.lienquan,
      CarrierPlanCategory.tiktok,
      CarrierPlanCategory.youtube,
      CarrierPlanCategory.facebook,
      CarrierPlanCategory.zalo,
      CarrierPlanCategory.tv360,
      CarrierPlanCategory.mytv,
      CarrierPlanCategory.vieon,
      CarrierPlanCategory.genericZeroDong,
      CarrierPlanCategory.standard,
    ];

    return Scaffold(
      title: l.carrierProbeTitle,
      iconActions: [
        if (system.isAndroid)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.appTrafficRefresh,
            isLoading: _probing,
            onPressed: _probing ? null : () => unawaited(_runProbe()),
          ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  if (system.isAndroid) ...[
                    generateSection(
                      atTop: true,
                      items: [
                        DetailRow.stacked(
                          title: l.carrierProbeSupportedSimsLabel,
                          value: l.carrierProbeSupportedSimsValue,
                        ),
                        if (probe != null)
                          DetailRow(
                            title: l.carrierProbeCarrierLabel,
                            value: Text(
                              probe.carrierDisplayLabel,
                              style: AppTextStyle.subheadline.of(
                                context,
                                emphasized: true,
                              ),
                            ),
                          ),
                        DetailRow(
                          title: l.status,
                          value: _probing
                              ? const SkeletonText(width: 120)
                              : Text(
                                  stateText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyle.subheadline
                                      .of(context, emphasized: true)
                                      .copyWith(color: stateColor),
                                ),
                        ),
                        ListItem(
                          leading: _probing
                              ? const ActivityIndicator(size: 18)
                              : const GlyphIcon(AppGlyphs.radar),
                          title: Text(
                            _probing
                                ? l.carrierProbeRunning
                                : l.carrierProbeRun,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: _probing ? null : () => unawaited(_runProbe()),
                        ),
                        if (probe != null && _summary.zeroRatedCount > 0)
                          ListItem(
                            leading: _matching
                                ? const ActivityIndicator(size: 18)
                                : GlyphIcon(
                                    AppGlyphs.bolt,
                                    color: colors.success,
                                  ),
                            title: Text(l.carrierProbeAutoMatch),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: _matching
                                ? null
                                : () => unawaited(_autoSelectBestMatching()),
                          ),
                        ListItem.toggle(
                          leading: const GlyphIcon(AppGlyphs.swap),
                          title: Text(l.networkAutoSwitchTitle),
                          subtitle: Text(l.networkAutoSwitchDesc),
                          value: autoSwitchNetwork,
                          onChanged: (value) {
                            ref
                                    .read(
                                      autoSwitchNodeByNetworkProvider.notifier,
                                    )
                                    .value =
                                value;
                          },
                        ),
                        if (probe != null &&
                            probe.http80Open &&
                            !probe.hasGeneralData)
                          DetailRow(
                            title: l.carrierPlanHttp80Open,
                            value: Text(
                              probe.http80LatencyMs > 0
                                  ? 'HTTP 80 · ${l.carrierProbeReachableMs(probe.http80LatencyMs)}'
                                  : 'HTTP 80',
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(color: colors.success),
                            ),
                          ),
                        if (probe != null && probe.detectedPlans.isNotEmpty)
                          for (final plan in probe.detectedPlans)
                            DetailRow(
                              title: _planLabel(context, plan.id),
                              value: Text(
                                plan.reachable
                                    ? (plan.protocol.isNotEmpty
                                          ? '${plan.protocol} · ${l.carrierProbeReachableMs(plan.latencyMs)}'
                                          : l.carrierProbeReachableMs(
                                              plan.latencyMs,
                                            ))
                                    : l.carrierProbeBlocked,
                                style: AppTextStyle.subheadline
                                    .of(context, emphasized: plan.reachable)
                                    .copyWith(
                                      color: plan.reachable
                                          ? colors.success
                                          : colors.onSurfaceVariant,
                                    ),
                              ),
                            ),
                      ],
                    ),
                    if (probe != null) ...[
                      const SizedBox(height: infoSectionSpacing),
                      generateSection(
                        title: l.carrierDoctorSectionTitle,
                        items: _buildDoctorItems(context, probe, smoothEnabled),
                      ),
                    ],
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: l.carrierCustomHostSection,
                      items: [
                        FormRow(
                          title: l.carrierCustomHostLabel,
                          trailing: FormRowTextField(
                            controller: _customHostController,
                            hintText: 'm.tiktok.com',
                            autocorrect: false,
                          ),
                        ),
                        GroupedSectionItem(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _probingCustomHost
                                  ? null
                                  : () => unawaited(_runCustomHostProbe()),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_probingCustomHost)
                                    const ActivityIndicator(size: 16)
                                  else
                                    const GlyphIcon(AppGlyphs.radar, fill: 1),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _probingCustomHost
                                          ? l.carrierCustomHostRunning
                                          : l.carrierCustomHostRun,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_customHostResult case final hostRes?
                            when hostRes.ok) ...[
                          DetailRow(
                            title: l.carrierCustomHostDnsRow,
                            value: Text(
                              hostRes.dnsResolved &&
                                      hostRes.resolvedIp.isNotEmpty
                                  ? hostRes.resolvedIp
                                  : l.carrierProbeBlocked,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: hostRes.dnsResolved)
                                  .copyWith(
                                    color: hostRes.dnsResolved
                                        ? colors.success
                                        : colors.onSurfaceVariant,
                                  ),
                            ),
                          ),
                          DetailRow(
                            title: l.carrierCustomHostTlsRow,
                            value: Text(
                              hostRes.tls443Ok
                                  ? l.carrierProbeReachableMs(hostRes.tls443Ms)
                                  : l.carrierProbeBlocked,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: hostRes.tls443Ok)
                                  .copyWith(
                                    color: hostRes.tls443Ok
                                        ? colors.success
                                        : colors.onSurfaceVariant,
                                  ),
                            ),
                          ),
                          DetailRow(
                            title: l.carrierCustomHostHttpRow,
                            value: Text(
                              hostRes.http80Ok
                                  ? l.carrierProbeReachableMs(hostRes.http80Ms)
                                  : l.carrierProbeBlocked,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: hostRes.http80Ok)
                                  .copyWith(
                                    color: hostRes.http80Ok
                                        ? colors.success
                                        : colors.onSurfaceVariant,
                                  ),
                            ),
                          ),
                          if (hostRes.captiveDetected)
                            ListItem(
                              leading: GlyphIcon(
                                AppGlyphs.info,
                                color: colors.primary,
                              ),
                              title: Text(l.carrierCustomHostCaptiveWarn),
                            ),
                          if (hostRes.anyPortOpen &&
                              activeSniOverride != hostRes.host.toLowerCase())
                            ListItem(
                              leading: _applyingSni
                                  ? const ActivityIndicator(size: 18)
                                  : GlyphIcon(
                                      AppGlyphs.bolt,
                                      color: colors.primary,
                                    ),
                              title: Text(
                                l.carrierCustomHostApplyTitle(hostRes.host),
                              ),
                              subtitle: Text(l.carrierCustomHostApplyDesc),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: _applyingSni
                                  ? null
                                  : () => unawaited(
                                      _applySniOverride(hostRes.host),
                                    ),
                            ),
                        ],
                        if (activeSniOverride.isNotEmpty)
                          ListItem(
                            leading: _applyingSni
                                ? const ActivityIndicator(size: 18)
                                : GlyphIcon(
                                    AppGlyphs.checkCircle,
                                    color: colors.success,
                                  ),
                            title: Text(
                              l.carrierCustomHostActiveTitle(activeSniOverride),
                            ),
                            subtitle: Text(l.carrierCustomHostActiveDesc),
                            trailing: const GlyphIcon(AppGlyphs.undo),
                            onTap: _applyingSni
                                ? null
                                : () => unawaited(_clearSniOverride()),
                          ),
                      ],
                    ),
                    const SizedBox(height: infoSectionSpacing),
                  ],
                  if (_loadingProfile)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: ActivityIndicator(size: 22)),
                    )
                  else if (_summary.isEmpty)
                    generateSection(
                      title: l.carrierProbeNodesSection,
                      items: [
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.info),
                          title: Text(l.carrierProbeEmptyNodes),
                        ),
                      ],
                    )
                  else
                    for (final category in orderedCategories)
                      if (_summary.byCategory[category] case final nodes?
                          when nodes.isNotEmpty) ...[
                        generateSection(
                          title:
                              '${_planLabel(context, category.id)} (${nodes.length})',
                          items: [
                            for (final node in nodes)
                              ListItem(
                                leading: GlyphIcon(
                                  activeTarget?.proxyName == node.proxyName
                                      ? AppGlyphs.checkCircle
                                      : AppGlyphs.bolt,
                                  color:
                                      activeTarget?.proxyName == node.proxyName
                                      ? colors.success
                                      : (category.isZeroRated
                                            ? colors.primary
                                            : colors.onSurfaceVariant),
                                ),
                                title: Text(
                                  node.proxyName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  node.bugHost.isNotEmpty
                                      ? '${node.proxyType.toUpperCase()} · ${node.bugHost}'
                                      : node.proxyType.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const GlyphIcon(
                                  AppGlyphs.chevronForward,
                                ),
                                onTap: _matching
                                    ? null
                                    : () => unawaited(
                                        _selectNodeAndConnect(node.proxyName),
                                      ),
                              ),
                          ],
                        ),
                        const SizedBox(height: infoSectionSpacing),
                      ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
