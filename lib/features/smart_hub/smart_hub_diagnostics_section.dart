import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/profile_raw_dns.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'carrier_plan_sheet.dart';
import 'leak_check_sheet.dart';
import 'profile_security_sheet.dart';
import 'speedtest_sheet.dart';

const _selfHealSlowThresholdMs = 700;
const _multiWebTargets = [
  ServiceTarget.google,
  ServiceTarget.youtube,
  ServiceTarget.tiktok,
  ServiceTarget.chatgpt,
  ServiceTarget.github,
  ServiceTarget.discord,
];

class SmartHubHealthValue extends ConsumerWidget {
  const SmartHubHealthValue({super.key, required this.footprint});

  final SessionFootprint? footprint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final currentProfileId = ref.watch(currentProfileIdProvider);
    final overrides = ref.watch(profileOverridesProvider(currentProfileId));
    final profileDns = ref.watch(profileRawDnsProvider(currentProfileId)).value;
    final dns = resolveEffectiveDns(
      overrides: overrides,
      profileDns: profileDns,
    );
    final ipv6Enabled = system.isAndroid
        ? ref.watch(vpnSettingProvider.select((s) => s.ipv6))
        : ref.watch(patchClashConfigProvider.select((s) => s.ipv6));
    final activeTarget = ref.watch(activeProxyTargetProvider);
    final groups = ref.watch(groupsProvider);
    final selectedMap = ref.watch(selectedMapProvider);
    final delayMap = ref.watch(delayDataSourceProvider);
    final activeDelayMs = activeTarget == null
        ? null
        : computeProxyDelayState(
            proxyName: activeTarget.proxyName,
            testUrl: activeTarget.testUrl,
            groups: groups,
            selectedMap: selectedMap,
            delayMap: delayMap,
          ).delay;
    final health = evaluateConnectionHealth(
      isRunning: isStart,
      suspended: suspended,
      activeDelayMs: activeDelayMs,
      dns: dns,
      ipv6Enabled: ipv6Enabled,
      isMobile: system.isAndroid,
      footprint: footprint,
    );
    final healthColor = switch (health.grade) {
      HealthGrade.excellent => colors.success,
      HealthGrade.stable => colors.primary,
      HealthGrade.attention => colors.warning,
      HealthGrade.stopped => colors.onSurfaceVariant,
    };
    final healthLabel = switch (health.grade) {
      HealthGrade.excellent =>
        '${health.score}/100 · ${l.smartHealthExcellent}',
      HealthGrade.stable => '${health.score}/100 · ${l.smartHealthStable}',
      HealthGrade.attention =>
        '${health.score}/100 · ${l.smartHealthAttention}',
      HealthGrade.stopped => l.smartHealthStopped,
    };
    return Text(
      healthLabel,
      style: AppTextStyle.subheadline
          .of(context, emphasized: true)
          .copyWith(color: healthColor)
          .toTabular,
    );
  }
}

class SmartHubDiagnosticsSection extends ConsumerStatefulWidget {
  const SmartHubDiagnosticsSection({
    super.key,
    required this.profile,
    required this.footprint,
    required this.footprintLoading,
    required this.onRefreshFootprint,
  });

  final Profile? profile;
  final SessionFootprint? footprint;
  final bool footprintLoading;
  final Future<void> Function() onRefreshFootprint;

  @override
  ConsumerState<SmartHubDiagnosticsSection> createState() =>
      _SmartHubDiagnosticsSectionState();
}

class _SmartHubDiagnosticsSectionState
    extends ConsumerState<SmartHubDiagnosticsSection> {
  var _cleaningFootprint = false;
  var _healing = false;
  var _healStep = 0;
  String? _healSummary;
  var _healSuccess = true;
  var _resettingCellularIp = false;
  var _checkingWebs = false;
  Map<ServiceTarget, ServiceCheck>? _webResults;

  Proxy? _resolveActiveLeafProxy() {
    final target = ref.read(activeProxyTargetProvider);
    if (target == null ||
        failoverBuiltinOutbounds.contains(target.proxyName.toUpperCase())) {
      return null;
    }
    return ref
        .read(groupsProvider)
        .expand((g) => g.all)
        .firstWhereOrNull((p) => p.name == target.proxyName);
  }

  int? _readActiveDelayMs() {
    final target = ref.read(activeProxyTargetProvider);
    if (target == null) return null;
    return computeProxyDelayState(
      proxyName: target.proxyName,
      testUrl: target.testUrl,
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
      delayMap: ref.read(delayDataSourceProvider),
    ).delay;
  }

  Future<void> _cleanupExtraStreams() async {
    if (_cleaningFootprint) return;
    final l = context.appLocalizations;
    setState(() => _cleaningFootprint = true);
    try {
      await ref.read(coreActionProvider.notifier).closeConnections();
      await widget.onRefreshFootprint();
      if (!mounted) return;
      dialogs.showBanner(
        l.smartFootprintCleanedTip,
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _cleaningFootprint = false);
    }
  }

  Future<void> _runSelfHeal() async {
    if (_healing) return;
    final l = context.appLocalizations;
    if (!ref.read(isStartProvider)) {
      dialogs.showBanner(l.smartHealStartVpnFirst, level: BannerLevel.warning);
      return;
    }
    setState(() {
      _healing = true;
      _healStep = 1;
      _healSummary = null;
    });
    final coreApi = ref.read(coreHandlerProvider).api;
    final proxiesAction = ref.read(proxiesActionProvider.notifier);
    try {
      await coreApi.clearDnsCache();
      await coreApi.closeConnections();
      if (!mounted) return;
      setState(() => _healStep = 2);
      final target = ref.read(activeProxyTargetProvider);
      final leaf = _resolveActiveLeafProxy();
      int? activeDelay;
      if (target != null && leaf != null) {
        await proxiesAction.proxyDelayTest(leaf, target.testUrl);
        if (!mounted) return;
        activeDelay = _readActiveDelayMs();
      }
      if ((leaf == null ||
              activeDelay == null ||
              activeDelay <= 0 ||
              activeDelay >= _selfHealSlowThresholdMs) &&
          ref.read(isStartProvider)) {
        setState(() => _healStep = 3);
        await proxiesAction.selectFastestActiveGroup(
          automatic: true,
          manualHeal: true,
        );
        if (!mounted) return;
      }
      setState(() => _healStep = 4);
      await widget.onRefreshFootprint();
      if (!mounted) return;
      final finalTarget = ref.read(activeProxyTargetProvider);
      final nodeName = finalTarget?.proxyName ?? '';
      final finalDelay = _readActiveDelayMs();
      final healthy =
          finalDelay != null && finalDelay > 0 && nodeName.isNotEmpty;
      final switched =
          target != null &&
          finalTarget != null &&
          target.proxyName != finalTarget.proxyName;
      final summary = healthy
          ? (switched
                ? l.smartHealDoneSwitched(nodeName)
                : l.smartHealDoneHealthy(nodeName, '${finalDelay}ms'))
          : l.smartHealDoneFailed;
      setState(() {
        _healing = false;
        _healSuccess = healthy;
        _healSummary = summary;
      });
      dialogs.showBanner(
        summary,
        level: healthy ? BannerLevel.success : BannerLevel.warning,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _healing = false;
        _healSuccess = false;
        _healSummary = l.smartHealDoneFailed;
      });
      dialogs.showBanner(l.smartHealDoneFailed, level: BannerLevel.warning);
    }
  }

  (String, BannerLevel) _resolveCellularResetBanner(
    AppLocalizations l,
    CellularIpResetResult? res, {
    required bool hideIp,
  }) {
    if (res?.ok == true) {
      final modeLabel = res!.mode == 'airplane'
          ? l.resetCellularIpModeAirplane
          : l.resetCellularIpModeData;
      final shownBefore = maskIfHidden(res.beforeIp, hideIp: hideIp);
      final shownAfter = maskIfHidden(res.afterIp, hideIp: hideIp);
      if (res.ipChanged && res.beforeIp.isNotEmpty && res.afterIp.isNotEmpty) {
        return (
          l.resetCellularIpChanged(modeLabel, shownBefore, shownAfter),
          BannerLevel.success,
        );
      }
      if (res.beforeIp.isNotEmpty &&
          res.afterIp.isNotEmpty &&
          res.beforeIp == res.afterIp) {
        return (
          l.resetCellularIpUnchanged(modeLabel, shownAfter),
          BannerLevel.warning,
        );
      }
      if (res.beforeIp.isNotEmpty && res.afterIp.isEmpty) {
        return (l.resetCellularIpReconnecting(modeLabel), BannerLevel.warning);
      }
      if (res.afterIp.isNotEmpty) {
        return (
          l.resetCellularIpReconnected(modeLabel, shownAfter),
          BannerLevel.success,
        );
      }
      if (res.onWifi) {
        return (l.resetCellularIpWifiActive(modeLabel), BannerLevel.info);
      }
      return (l.resetCellularIpDone, BannerLevel.success);
    }
    if (res?.mode == 'busy') {
      return (l.resetCellularIpRunning, BannerLevel.warning);
    }
    if (res?.error == 'mobile_data_disabled') {
      return (l.resetCellularIpDataOff, BannerLevel.warning);
    }
    if (res?.error == 'airplane_mode_active') {
      return (l.resetCellularIpAirplaneOn, BannerLevel.warning);
    }
    if (res?.needPrivilege == true) {
      return (
        res!.error.isNotEmpty ? res.error : l.resetCellularIpNeedPrivilege,
        BannerLevel.warning,
      );
    }
    return (
      res?.error.isNotEmpty == true ? res!.error : l.resetCellularIpFailed,
      BannerLevel.warning,
    );
  }

  Future<void> _runResetCellularIp() async {
    if (_resettingCellularIp) return;
    final l = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l.resetCellularIpTitle,
      message: TextSpan(text: l.resetCellularIpConfirmDesc),
      confirmText: l.resetCellularIpTitle,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _resettingCellularIp = true);
    try {
      final res = await ref
          .read(mobileAppPluginProvider)
          ?.resetCellularIp(airplaneMode: true, holdMs: 3200);
      if (!mounted) return;
      if (res?.ok == true) {
        unawaited(widget.onRefreshFootprint());
      }
      final hideIp = ref.read(appSettingProvider.select((s) => s.hideIp));
      final (msg, level) = _resolveCellularResetBanner(l, res, hideIp: hideIp);
      dialogs.showBanner(msg, level: level);
    } finally {
      if (mounted) setState(() => _resettingCellularIp = false);
    }
  }

  Future<void> _runMultiWebCheck() async {
    if (_checkingWebs) return;
    final l = context.appLocalizations;
    if (!ref.read(isStartProvider)) {
      dialogs.showBanner(l.smartHealStartVpnFirst, level: BannerLevel.warning);
      return;
    }
    setState(() => _checkingWebs = true);
    try {
      final results = await checkServices(
        ref.read(coreHandlerProvider),
        targets: _multiWebTargets,
        timeout: const Duration(seconds: 5),
      );
      if (!mounted) return;
      setState(() {
        _webResults = results;
        _checkingWebs = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _checkingWebs = false);
      dialogs.showBanner(l.serviceFailed, level: BannerLevel.warning);
    }
  }

  String _probeStatusLabel(BuildContext context, ServiceProbeStatus status) {
    final l = context.appLocalizations;
    return switch (status) {
      ServiceProbeStatus.available => l.serviceAvailable,
      ServiceProbeStatus.restricted => l.serviceRestricted,
      ServiceProbeStatus.unavailable => l.serviceUnavailable,
      ServiceProbeStatus.disallowedIsp => l.serviceDisallowedIsp,
      ServiceProbeStatus.blocked => l.serviceBlocked,
      ServiceProbeStatus.unsupportedRegion => l.serviceUnsupportedRegion,
      ServiceProbeStatus.originalsOnly => l.serviceOriginalsOnly,
      ServiceProbeStatus.comingSoon => l.serviceComingSoon,
      ServiceProbeStatus.timeout => l.timeout,
      ServiceProbeStatus.failed => l.serviceFailed,
    };
  }

  String _multiWebSummaryText(BuildContext context) {
    final l = context.appLocalizations;
    final results = _webResults;
    if (results == null || results.isEmpty) return l.smartMultiWebDesc;
    var okCount = 0;
    var delaySum = 0;
    var delayCount = 0;
    final perSite = <String>[];
    for (final target in _multiWebTargets) {
      final item = results[target];
      if (item == null) continue;
      final reachableYoutube =
          target == ServiceTarget.youtube &&
          item.status == ServiceProbeStatus.unsupportedRegion &&
          (item.delay ?? 0) > 0;
      if (item.status == ServiceProbeStatus.available || reachableYoutube) {
        okCount++;
        final regionTag = (item.region != null && item.region!.isNotEmpty)
            ? ' (${item.region})'
            : '';
        if (item.delay != null && item.delay! > 0) {
          delaySum += item.delay!;
          delayCount++;
          perSite.add('${target.label} ${item.delay}ms$regionTag');
        } else {
          perSite.add('${target.label} OK$regionTag');
        }
      } else {
        final issue = _probeStatusLabel(context, item.status);
        final delayPrefix = (item.delay != null && item.delay! > 0)
            ? '${item.delay}ms · '
            : '';
        perSite.add('${target.label} ($delayPrefix$issue)');
      }
    }
    final avgMs = delayCount > 0 ? (delaySum ~/ delayCount) : 0;
    final headline = l.smartMultiWebSummary(
      okCount,
      _multiWebTargets.length,
      avgMs,
    );
    return perSite.isEmpty ? headline : '$headline\n${perSite.join(' · ')}';
  }

  String _healStepLabel(BuildContext context, int step) {
    final l = context.appLocalizations;
    return switch (step) {
      1 => l.smartHealStepClean,
      2 => l.smartHealStepProbe,
      3 => l.smartHealStepFallback,
      _ => l.smartHealStepVerify,
    };
  }

  String _carrierSubtitle(BuildContext context, CarrierPlanProbeResult? probe) {
    final l = context.appLocalizations;
    return switch (probe) {
      null => l.carrierProbeSubtitle,
      _ when !probe.ok => l.carrierProbeSubtitle,
      _ when probe.http80Open && probe.reachablePlans.isEmpty =>
        '${probe.carrierDisplayLabel} · ${l.carrierPlanHttp80Open}',
      _ when probe.reachablePlans.isNotEmpty =>
        '${probe.carrierDisplayLabel} · '
            '${l.carrierDoctorDataZeroRated(probe.reachablePlans.length)}',
      _ => '${probe.carrierDisplayLabel} · ${l.carrierProbeSubtitle}',
    };
  }

  List<Widget> _buildFootprintItems(
    BuildContext context, {
    required bool isStart,
    required String? activeProxyName,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final footprint = widget.footprint;
    final footprintText = !isStart
        ? l.smartFootprintIdle
        : footprint == null
        ? '...'
        : footprint.isSingleNodeSafe
        ? l.smartFootprintSingle(
            footprint.activeProxyNodes.firstOrNull ?? activeProxyName ?? '—',
            footprint.proxiedConnections,
          )
        : l.smartFootprintMultiWarn(
            footprint.activeNodeCount,
            footprint.proxiedConnections,
          );
    return [
      DetailRow(
        title: l.smartFootprintTitle,
        value: widget.footprintLoading
            ? const SkeletonText(width: 96)
            : Text(
                footprintText,
                style: AppTextStyle.subheadline
                    .of(context)
                    .copyWith(
                      color: footprint != null && !footprint.isSingleNodeSafe
                          ? colors.error
                          : colors.onSurface,
                    )
                    .toTabular,
              ),
      ),
      if (footprint != null && !footprint.isSingleNodeSafe)
        ListItem(
          leading: _cleaningFootprint
              ? const ActivityIndicator(size: 18)
              : const GlyphIcon(AppGlyphs.broom),
          title: Text(l.smartFootprintCleanup),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _cleaningFootprint
              ? null
              : () => unawaited(_cleanupExtraStreams()),
        ),
    ];
  }

  List<Widget> _buildDiagnosticActions(
    BuildContext context, {
    required bool showAndroid,
    required CarrierPlanProbeResult? cachedProbe,
    required Profile? current,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final securityReport = current == null
        ? null
        : ref.watch(profileSecurityProvider.select((s) => s[current.id]));
    return [
      if (showAndroid)
        ListItem(
          leading: _resettingCellularIp
              ? const ActivityIndicator(size: 18)
              : const GlyphIcon(AppGlyphs.refresh),
          title: Text(
            _resettingCellularIp
                ? l.resetCellularIpRunning
                : l.resetCellularIpTitle,
          ),
          subtitle: Text(
            l.resetCellularIpDesc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _resettingCellularIp
              ? null
              : () => unawaited(_runResetCellularIp()),
        ),
      ListItem(
        leading: GlyphIcon(
          AppGlyphs.sparkle,
          color: cachedProbe != null && cachedProbe.ok ? colors.primary : null,
        ),
        title: Text(l.carrierProbeTitle),
        subtitle: Text(
          _carrierSubtitle(context, cachedProbe),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: () => unawaited(showCarrierPlanSheet(context, profile: current)),
      ),
      ListItem(
        leading: _checkingWebs
            ? const ActivityIndicator(size: 18)
            : const GlyphIcon(AppGlyphs.radar),
        title: Text(
          _checkingWebs ? l.smartMultiWebRunning : l.smartMultiWebTitle,
        ),
        subtitle: Text(
          _multiWebSummaryText(context),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: _checkingWebs ? null : () => unawaited(_runMultiWebCheck()),
      ),
      ListItem(
        leading: GlyphIcon(AppGlyphs.speed, color: colors.primary),
        title: Text(l.speedtestTitle),
        subtitle: Text(l.speedtestSubtitle),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: () => unawaited(showSpeedtestSheet(context)),
      ),
      ListItem(
        leading: const GlyphIcon(AppGlyphs.verified),
        title: Text(l.leakCheckTitle),
        subtitle: Text(l.leakCheckDesc),
        trailing: const GlyphIcon(AppGlyphs.chevronForward),
        onTap: () => unawaited(showLeakCheckSheet(context)),
      ),
      if (current != null)
        buildProfileSecurityAuditItem(
          context: context,
          ref: ref,
          profile: current,
          securityReport: securityReport,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isStart = ref.watch(isStartProvider);
    final activeTarget = ref.watch(activeProxyTargetProvider);
    final cachedProbe = ref.watch(lastCarrierProbeProvider);
    final showAndroid =
        system.isAndroid || ref.watch(mobileAppPluginProvider) != null;

    return generateSection(
      title: l.smartDiagnosticsSection,
      items: [
        ..._buildFootprintItems(
          context,
          isStart: isStart,
          activeProxyName: activeTarget?.proxyName,
        ),
        ListItem(
          leading: _healing
              ? const ActivityIndicator(size: 18)
              : const GlyphIcon(AppGlyphs.bolt),
          title: Text(_healing ? l.smartSelfHealRunning : l.smartSelfHealRun),
          subtitle: Text(
            _healing
                ? _healStepLabel(context, _healStep)
                : (_healSummary ?? l.smartSelfHealDesc),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _healSummary == null
                ? null
                : AppTextStyle.footnote
                      .of(context)
                      .copyWith(
                        color: _healSuccess ? colors.success : colors.warning,
                      ),
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _healing ? null : () => unawaited(_runSelfHeal()),
        ),
        ..._buildDiagnosticActions(
          context,
          showAndroid: showAndroid,
          cachedProbe: cachedProbe,
          current: widget.profile,
        ),
      ],
    );
  }
}

class SmartHubTopConsumersSection extends StatelessWidget {
  const SmartHubTopConsumersSection({super.key, required this.footprint});

  final SessionFootprint? footprint;

  @override
  Widget build(BuildContext context) {
    final consumers = footprint?.topConsumers ?? const [];
    if (consumers.isEmpty) return const SizedBox.shrink();
    final l = context.appLocalizations;
    return generateSection(
      title: l.smartTopConsumers,
      items: [
        for (final consumer in consumers)
          ListItem(
            title: Text(
              consumer.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${consumer.outbound.isNotEmpty ? consumer.outbound : 'DIRECT'}'
              ' · ${consumer.activeStreams}',
            ),
            trailing: Text(
              consumer.totalBytes.traffic.show,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .toTabular,
            ),
          ),
      ],
    );
  }
}
