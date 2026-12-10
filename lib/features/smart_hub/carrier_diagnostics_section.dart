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

class CarrierDiagnosticsSection extends ConsumerStatefulWidget {
  const CarrierDiagnosticsSection({
    super.key,
    required this.profile,
    this.showDiagnostics,
    this.yamlLoader,
  });

  final Profile? profile;
  final bool? showDiagnostics;
  final Future<String> Function(Profile profile)? yamlLoader;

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
  var _loadSeq = 0;

  bool get _supportsProbe =>
      widget.showDiagnostics ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfileNodes());
    if (_supportsProbe) {
      unawaited(_runProbe());
    }
  }

  @override
  void didUpdateWidget(covariant CarrierDiagnosticsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?.id != widget.profile?.id) {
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
        setState(() => _summary = const ProfileCarrierPlanSummary.empty());
      }
      return;
    }
    try {
      final rawYaml = await _readProfileYaml(profile);
      if (!mounted || seq != _loadSeq) return;
      final parsed = await compute(classifyProfileCarrierNodesTask, rawYaml);
      if (mounted && seq == _loadSeq) {
        setState(() => _summary = parsed);
      }
    } catch (_) {}
  }

  Future<void> _runProbe() async {
    if (_probing || !_supportsProbe) return;
    setState(() => _probing = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .probeCarrierPlans();
      if (!mounted) return;
      setState(() => _probe = res);
    } finally {
      if (mounted) setState(() => _probing = false);
    }
  }

  Future<void> _runCustomHostProbe() async {
    if (_probingCustomHost || !_supportsProbe) return;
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
      final res = await ref
          .read(systemActionProvider.notifier)
          .probeCustomCarrierHost(raw);
      if (!mounted) return;
      setState(() => _customHostResult = res);
      if (!res.ok) {
        dialogs.showBanner(
          res.error == 'no_cellular'
              ? l.carrierCustomHostNoCellular
              : l.carrierCustomHostInvalid,
          level: BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) setState(() => _probingCustomHost = false);
    }
  }

  Future<void> _applyCustomSni(String host) async {
    if (_applyingSni) return;
    final clean = sanitizeSniOverrideHost(host);
    if (clean.isEmpty) return;
    final l = context.appLocalizations;
    setState(() => _applyingSni = true);
    try {
      ref.read(customSniOverrideProvider.notifier).value = clean;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(
        l.carrierCustomHostAppliedTip(clean),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _applyingSni = false);
    }
  }

  Group? _resolvePrimaryGroup() {
    final visible = ref.read(visibleGroupsStateProvider).value;
    final allGroups = ref.read(groupsProvider);
    final seed =
        visible.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        allGroups.firstWhereOrNull((g) => g.type == GroupType.Selector);
    if (seed == null) return null;
    final selectedMap = ref.read(selectedMapProvider);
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
    final result = <String, int?>{};
    for (final proxy in group.all) {
      final delay = computeProxyDelayState(
        proxyName: proxy.name,
        testUrl: testUrl,
        groups: groups,
        selectedMap: selectedMap,
        delayMap: delayMap,
      ).delay;
      if (delay != 0) {
        result[proxy.name] = delay;
      }
    }
    return result;
  }

  Future<void> _autoSelectBestNode() async {
    if (_matching) return;
    final l = context.appLocalizations;
    final group = _resolvePrimaryGroup();
    if (group == null) {
      dialogs.showBanner(
        l.carrierProbeNoMatchingNode,
        level: BannerLevel.warning,
      );
      return;
    }
    final activeIds =
        _probe?.reachablePlans.map((p) => p.id).toList() ?? const <String>[];
    final available = group.all.map((p) => p.name).toSet();
    final best = pickBestMatchingCarrierNode(
      summary: _summary,
      activePlanIds: activeIds,
      availableGroupProxyNames: available,
      delaysByProxyName: _delaysForGroup(group),
      activeCarrier: _probe?.effectiveCarrierFamily ?? '',
      http80Open: _probe?.http80Open == true,
      allowTimedOutFallback: false,
    );
    if (best == null) {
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
          .changeProxy(groupName: group.name, proxyName: best.proxyName);
      if (!mounted) return;
      final updated = ref.read(groupsProvider).getGroup(group.name);
      final selectedMap = ref.read(selectedMapProvider);
      final current = updated?.getCurrentSelectedName(
        selectedMap[group.name] ?? '',
      );
      if (current == best.proxyName) {
        dialogs.showBanner(
          l.carrierProbeAutoMatchDone(best.proxyName),
          level: BannerLevel.success,
        );
      }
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
    'generic_carrier' => l.carrierPlanGenericCarrier,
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
      'plan_hosts_reachable' ||
      'zero_rated_detected' => (l.carrierProbeStatusPlanHosts, colors.success),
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
        if (probe != null)
          for (final plan in probe.detectedPlans)
            _buildDetectedPlanRow(context, plan),
      ],
    );
  }

  List<Widget> _buildCustomHostResultItems(
    BuildContext context,
    CustomCarrierHostProbeResult hostRes,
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
      if (hostRes.anyPortOpen && hostRes.host.isNotEmpty)
        ListItem(
          leading: _applyingSni
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(AppGlyphs.bolt, color: colors.primary),
          title: Text(l.carrierCustomHostApplyTitle(hostRes.host)),
          subtitle: Text(hostRes.host),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _applyingSni
              ? null
              : () => unawaited(_applyCustomSni(hostRes.host)),
        ),
    ];
  }

  Widget _buildCustomHostSection(BuildContext context) {
    final l = context.appLocalizations;
    final hostRes = _customHostResult;

    return generateSection(
      title: l.carrierCustomHostSection,
      last: _summary.isEmpty,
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
          ..._buildCustomHostResultItems(context, hostRes),
      ],
    );
  }

  Widget _buildNodesSection(BuildContext context) {
    if (_summary.isEmpty) return const SizedBox.shrink();
    final l = context.appLocalizations;
    return generateSection(
      title: l.carrierProbeNodesSection,
      last: true,
      items: [
        for (final entry in _summary.byCategory.entries)
          DetailRow.text(
            title: _planLabel(l, entry.key.id),
            value: '${entry.value.length}',
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        widget.showDiagnostics ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    if (!visible) return const SizedBox.shrink();
    final autoSwitch = ref.watch(autoSwitchNodeByNetworkProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProbeSection(context, autoSwitch),
        _buildCustomHostSection(context),
        _buildNodesSection(context),
      ],
    );
  }
}
