import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _orderedCarrierCategories = [
  CarrierPlanCategory.lienquan,
  CarrierPlanCategory.tiktok,
  CarrierPlanCategory.youtube,
  CarrierPlanCategory.facebook,
  CarrierPlanCategory.zalo,
  CarrierPlanCategory.tv360,
  CarrierPlanCategory.mytv,
  CarrierPlanCategory.vieon,
  CarrierPlanCategory.fptplay,
  CarrierPlanCategory.spotify,
  CarrierPlanCategory.netflix,
  CarrierPlanCategory.genericCarrier,
  CarrierPlanCategory.standard,
];

typedef CarrierDoctorBuilder =
    Widget Function(
      BuildContext context,
      CarrierPlanProbeResult probe,
      bool smoothEnabled,
      VoidCallback onEnableSmooth,
    );

class CarrierDiagnosticsSection extends ConsumerStatefulWidget {
  const CarrierDiagnosticsSection({
    super.key,
    required this.profile,
    this.showDiagnostics,
    this.yamlLoader,
    this.doctorBuilder,
  });

  final Profile? profile;
  final bool? showDiagnostics;
  final Future<String> Function(Profile profile)? yamlLoader;
  final CarrierDoctorBuilder? doctorBuilder;

  @override
  ConsumerState<CarrierDiagnosticsSection> createState() =>
      _CarrierDiagnosticsSectionState();
}

class _CarrierDiagnosticsSectionState
    extends ConsumerState<CarrierDiagnosticsSection> {
  final _customHostController = TextEditingController();
  CarrierPlanProbeResult? _probe;
  CustomCarrierHostProbeResult? _customHostResult;
  ProfileCarrierPlanSummary _summary = const ProfileCarrierPlanSummary.empty();
  var _probing = false;
  var _probingCustomHost = false;
  var _applyingSni = false;
  var _matching = false;
  var _loadingProfile = true;
  var _loadSeq = 0;

  bool get _supportsProbe =>
      widget.showDiagnostics ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    _probe = ref.read(lastCarrierProbeProvider);
    unawaited(_loadProfileNodes());
    if (_supportsProbe) {
      unawaited(_runProbe(silent: true));
    }
  }

  @override
  void didUpdateWidget(covariant CarrierDiagnosticsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?.id != widget.profile?.id ||
        oldWidget.profile?.lastUpdateDate != widget.profile?.lastUpdateDate ||
        oldWidget.profile?.url != widget.profile?.url) {
      unawaited(_loadProfileNodes());
    }
  }

  @override
  void dispose() {
    _customHostController.dispose();
    super.dispose();
  }

  Future<String> _readProfileYaml(Profile profile) async {
    if (widget.yamlLoader case final loader?) {
      return loader(profile);
    }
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
    final seq = ++_loadSeq;
    final profile = widget.profile;
    if (profile == null) {
      if (mounted && seq == _loadSeq) {
        setState(() {
          _summary = const ProfileCarrierPlanSummary.empty();
          _loadingProfile = false;
        });
      }
      return;
    }
    try {
      final rawYaml = await _readProfileYaml(profile);
      if (!mounted || seq != _loadSeq) return;
      final parsed = rawYaml.length > 128 * 1024
          ? await compute(classifyProfileCarrierNodesTask, rawYaml)
          : classifyProfileCarrierNodesTask(rawYaml);
      if (mounted && seq == _loadSeq) {
        setState(() {
          _summary = parsed;
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted && seq == _loadSeq) {
        setState(() => _loadingProfile = false);
      }
    }
  }

  void _showError(Object error) {
    if (mounted) {
      dialogs.showBanner(compactError(error), level: BannerLevel.error);
    }
  }

  void _showWarn(String message) {
    dialogs.showBanner(message, level: BannerLevel.warning);
  }

  Future<void> _runProbe({bool silent = false}) async {
    if (_probing || !_supportsProbe) return;
    setState(() => _probing = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .probeCarrierPlans();
      if (!mounted) return;
      ref.read(lastCarrierProbeProvider.notifier).value = res;
      setState(() => _probe = res);
    } catch (e) {
      if (!silent) _showError(e);
    } finally {
      if (mounted) setState(() => _probing = false);
    }
  }

  Future<void> _runCustomHostProbe() async {
    if (_probingCustomHost || !_supportsProbe) return;
    final l = context.appLocalizations;
    final raw = _customHostController.text.trim();
    if (raw.isEmpty) {
      _showWarn(l.carrierCustomHostInvalid);
      return;
    }
    setState(() => _probingCustomHost = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .probeCustomCarrierHost(raw);
      if (!mounted) return;
      setState(() => _customHostResult = res);
      if (!res.ok) {
        _showWarn(
          res.error == 'no_cellular'
              ? l.carrierCustomHostNoCellular
              : l.carrierCustomHostInvalid,
        );
      }
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _probingCustomHost = false);
    }
  }

  Future<void> _updateSniOverride(String next, String successTip) async {
    if (_applyingSni) return;
    final l = context.appLocalizations;
    final sni = ref.read(customSniOverrideProvider.notifier);
    final previous = ref.read(customSniOverrideProvider);
    void restore() {
      try {
        sni.value = previous;
      } on StateError catch (_) {}
    }

    setState(() => _applyingSni = true);
    try {
      sni.value = next;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        restore();
        if (mounted) {
          dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        }
        return;
      }
      if (mounted) dialogs.showBanner(successTip, level: BannerLevel.success);
    } catch (e) {
      restore();
      _showError(e);
    } finally {
      if (mounted) setState(() => _applyingSni = false);
    }
  }

  Future<void> _applyCustomSni(String host) async {
    final clean = sanitizeSniOverrideHost(host);
    if (clean.isEmpty) return;
    await _updateSniOverride(
      clean,
      context.appLocalizations.carrierCustomHostAppliedTip(clean),
    );
  }

  Future<void> _clearSniOverride() => _updateSniOverride(
    '',
    context.appLocalizations.carrierCustomHostRevertedTip,
  );

  Future<void> _enableSmoothZeroRated() async {
    final l = context.appLocalizations;
    try {
      final applied = await applyNetworkModeChoice(
        ref,
        NetworkModeChoice.optimize4g,
        syncTunnel: () =>
            ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel(),
      );
      if (!mounted) return;
      dialogs.showBanner(
        applied ? l.optimize4gAppliedTip : l.configApplyFailedTip,
        level: applied ? BannerLevel.success : BannerLevel.error,
      );
    } catch (e) {
      _showError(e);
    }
  }

  Group? _resolvePrimaryGroup() => resolvePrimarySelectorGroup(
    visible: ref.read(visibleGroupsStateProvider).value,
    allGroups: ref.read(groupsProvider),
    selectedMap: ref.read(selectedMapProvider),
    preferGlobal: ref.read(patchClashConfigProvider).mode == Mode.global,
  );

  Map<String, int?> _delaysForGroup(Group group) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    return {
      for (final proxy in group.all)
        proxy.name: computeProxyDelayState(
          proxyName: proxy.name,
          testUrl: testUrl,
          groups: groups,
          selectedMap: selectedMap,
          delayMap: delayMap,
        ).delay,
    };
  }

  Future<void> _selectNodeAndConnect(String proxyName) async {
    if (_matching) return;
    final l = context.appLocalizations;
    final primary = _resolvePrimaryGroup();
    final targetGroup =
        (primary != null && primary.all.any((p) => p.name == proxyName))
        ? primary
        : ref
              .read(groupsProvider)
              .firstWhereOrNull(
                (g) =>
                    g.type == GroupType.Selector &&
                    g.all.any((p) => p.name == proxyName),
              );
    if (targetGroup == null) {
      _showWarn(l.carrierProbeNoMatchingNode);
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
              .proxyDelayTest(proxy, targetGroup.testUrl)
              .catchError((Object _) {}),
        );
      }
      dialogs.showBanner(
        l.carrierProbeAutoMatchDone(proxyName),
        level: BannerLevel.success,
      );
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _matching = false);
    }
  }

  Future<void> _autoSelectBestNode() async {
    if (_matching) return;
    final l = context.appLocalizations;
    final initialGroup = _resolvePrimaryGroup();
    if (initialGroup == null) {
      _showWarn(l.carrierProbeNoMatchingNode);
      return;
    }
    final activeIds =
        _probe?.reachablePlans.map((p) => p.id).toList() ?? const <String>[];
    final activeCarrier = _probe?.effectiveCarrierFamily ?? '';
    final http80Open = _probe?.http80Open == true;
    final pre = listCandidateCarrierNodes(
      summary: _summary,
      activePlanIds: activeIds,
      availableGroupProxyNames: initialGroup.all.map((p) => p.name).toSet(),
      activeCarrier: activeCarrier,
      http80Open: http80Open,
    );
    if (pre.primary.isEmpty && pre.fallback.isEmpty) {
      _showWarn(l.carrierProbeNoMatchingNode);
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
      final hasAlivePrimary = candidates.primary.any(
        (n) => (delays[n.proxyName] ?? 0) > 0,
      );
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
        _showWarn(l.carrierProbeNoMatchingNode);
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
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _matching = false);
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
    'generic_carrier' || 'generic_zero' => l.carrierPlanGenericZero,
    _ => l.carrierPlanStandard,
  };

  Widget _buildDetectedPlanRow(BuildContext context, DetectedCarrierPlan plan) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final latency = l.carrierProbeReachableMs(plan.latencyMs);
    final status = plan.reachable
        ? (plan.protocol.isNotEmpty ? '${plan.protocol} · $latency' : latency)
        : l.carrierProbeBlocked;
    return DetailRow(
      title: _planLabel(l, plan.id),
      value: Text(
        status,
        style: AppTextStyle.subheadline
            .of(context, emphasized: plan.reachable)
            .copyWith(
              color: plan.reachable ? colors.success : colors.onSurfaceVariant,
            ),
      ),
    );
  }

  Widget _buildProbeSection(BuildContext context, bool autoSwitch) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final probe = _probe;
    final (stateText, stateColor) = switch (probe?.state) {
      'plan_hosts_reachable' => (l.carrierProbeStatusPlanHosts, colors.success),
      'zero_rated_detected' => (l.carrierProbeStatusZeroRated, colors.success),
      'general_data_active' => (
        l.carrierProbeStatusGeneralData,
        colors.primary,
      ),
      'all_blocked' => (l.carrierProbeStatusAllBlocked, colors.warning),
      'no_cellular' => (l.carrierProbeStatusNoCellular, colors.error),
      _ => (l.carrierProbeSubtitle, colors.onSurfaceVariant),
    };

    return generateSection(
      title: l.carrierProbeTitle,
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
              style: AppTextStyle.subheadline.of(context, emphasized: true),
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
          title: Text(_probing ? l.carrierProbeRunning : l.carrierProbeRun),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _probing ? null : () => unawaited(_runProbe()),
        ),
        if (_summary.carrierPlanCount > 0)
          ListItem(
            leading: _matching
                ? const ActivityIndicator(size: 18)
                : GlyphIcon(AppGlyphs.bolt, color: colors.success),
            title: Text(l.carrierProbeAutoMatch),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: _matching ? null : () => unawaited(_autoSelectBestNode()),
          ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.swap),
          title: Text(l.networkAutoSwitchTitle),
          subtitle: Text(l.networkAutoSwitchDesc),
          value: autoSwitch,
          onChanged: (value) {
            ref.read(autoSwitchNodeByNetworkProvider.notifier).value = value;
          },
        ),
        if (probe != null && probe.http80Open && !probe.hasGeneralData)
          DetailRow(
            title: l.carrierPlanHttp80Open,
            value: Text(
              probe.http80LatencyMs > 0
                  ? 'HTTP 80 · '
                        '${l.carrierProbeReachableMs(probe.http80LatencyMs)}'
                  : 'HTTP 80',
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: colors.success),
            ),
          ),
        if (probe != null)
          for (final plan in probe.detectedPlans)
            _buildDetectedPlanRow(context, plan),
      ],
    );
  }

  List<Widget> _buildCustomHostResultItems(
    BuildContext context,
    CustomCarrierHostProbeResult hostRes,
    String activeSniOverride,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    DetailRow portRow(String title, bool ok, int ms) => DetailRow(
      title: title,
      value: Text(
        ok ? l.carrierProbeReachableMs(ms) : l.carrierProbeBlocked,
        style: AppTextStyle.subheadline
            .of(context, emphasized: ok)
            .copyWith(color: ok ? colors.success : colors.onSurfaceVariant),
      ),
    );
    return [
      DetailRow.text(
        title: l.carrierCustomHostDnsRow,
        value: hostRes.dnsResolved && hostRes.resolvedIp.isNotEmpty
            ? hostRes.resolvedIp
            : l.carrierProbeBlocked,
      ),
      portRow(l.carrierCustomHostTlsRow, hostRes.tls443Ok, hostRes.tls443Ms),
      portRow(l.carrierCustomHostHttpRow, hostRes.http80Ok, hostRes.http80Ms),
      if (hostRes.captiveDetected)
        ListItem(
          leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
          title: Text(l.carrierCustomHostCaptiveWarn),
        ),
      if (hostRes.anyPortOpen &&
          hostRes.host.isNotEmpty &&
          activeSniOverride != hostRes.host.toLowerCase())
        ListItem(
          leading: _applyingSni
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(AppGlyphs.bolt, color: colors.primary),
          title: Text(l.carrierCustomHostApplyTitle(hostRes.host)),
          subtitle: Text(l.carrierCustomHostApplyDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _applyingSni
              ? null
              : () => unawaited(_applyCustomSni(hostRes.host)),
        ),
    ];
  }

  Widget _buildCustomHostSection(
    BuildContext context,
    String activeSniOverride,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final hostRes = _customHostResult;
    return generateSection(
      title: l.carrierCustomHostSection,
      items: [
        FormRow(
          title: l.carrierCustomHostLabel,
          trailing: FormRowTextField(
            controller: _customHostController,
            hintText: 'cdn.example.com',
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => unawaited(_runCustomHostProbe()),
          ),
        ),
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: ButtonStyle.from(minimumSize: const Size(64, 44)),
              onPressed: _probingCustomHost
                  ? null
                  : () => unawaited(_runCustomHostProbe()),
              icon: _probingCustomHost
                  ? const ActivityIndicator(size: 16)
                  : const GlyphIcon(AppGlyphs.radar, fill: 1),
              label: Text(
                _probingCustomHost
                    ? l.carrierCustomHostRunning
                    : l.carrierCustomHostRun,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        if (hostRes != null && hostRes.ok)
          ..._buildCustomHostResultItems(context, hostRes, activeSniOverride),
        if (activeSniOverride.isNotEmpty)
          ListItem(
            leading: _applyingSni
                ? const ActivityIndicator(size: 18)
                : GlyphIcon(AppGlyphs.checkCircle, color: colors.success),
            title: Text(l.carrierCustomHostActiveTitle(activeSniOverride)),
            subtitle: Text(l.carrierCustomHostActiveDesc),
            trailing: const GlyphIcon(AppGlyphs.undo),
            onTap: _applyingSni ? null : () => unawaited(_clearSniOverride()),
          ),
      ],
    );
  }

  List<Widget> _buildNodeSections(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (_loadingProfile) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(child: ActivityIndicator(size: 20)),
        ),
      ];
    }
    if (_summary.isEmpty) {
      return [
        generateSection(
          title: l.carrierProbeNodesSection,
          last: true,
          items: [
            ListItem(
              leading: const GlyphIcon(AppGlyphs.info),
              title: Text(l.carrierProbeEmptyNodes),
            ),
          ],
        ),
      ];
    }
    final activeProxyName = ref.watch(
      activeProxyTargetProvider.select((target) => target?.proxyName),
    );
    final sections = <Widget>[];
    final nonEmpty = [
      for (final category in _orderedCarrierCategories)
        if (_summary.byCategory[category] case final nodes?
            when nodes.isNotEmpty)
          (category: category, nodes: nodes),
    ];
    for (final (index, entry) in nonEmpty.indexed) {
      sections.add(
        generateSection(
          title: '${_planLabel(l, entry.category.id)} (${entry.nodes.length})',
          last: index == nonEmpty.length - 1,
          items: [
            for (final node in entry.nodes)
              ListItem(
                leading: GlyphIcon(
                  activeProxyName == node.proxyName
                      ? AppGlyphs.checkCircle
                      : AppGlyphs.bolt,
                  color: activeProxyName == node.proxyName
                      ? colors.success
                      : (entry.category.isCarrierPlan
                            ? colors.primary
                            : colors.onSurfaceVariant),
                ),
                title: Text(
                  node.proxyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  node.serviceHost.isNotEmpty
                      ? '${node.proxyType.toUpperCase()} · ${node.serviceHost}'
                      : node.proxyType.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: _matching
                    ? null
                    : () => unawaited(_selectNodeAndConnect(node.proxyName)),
              ),
          ],
        ),
      );
    }
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final showProbe =
        widget.showDiagnostics ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    final autoSwitch = ref.watch(autoSwitchNodeByNetworkProvider);
    final smoothEnabled = ref.watch(optimize4gPresetProvider);
    final activeSniOverride = ref.watch(customSniOverrideProvider);
    final probe = _probe;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showProbe) ...[
          _buildProbeSection(context, autoSwitch),
          if (probe != null && widget.doctorBuilder != null)
            widget.doctorBuilder!(
              context,
              probe,
              smoothEnabled,
              () => unawaited(_enableSmoothZeroRated()),
            ),
          _buildCustomHostSection(context, activeSniOverride),
        ],
        ..._buildNodeSections(context),
      ],
    );
  }
}
