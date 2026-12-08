import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/leak_check_sheet.dart';
import 'package:fl_clash/features/smart_hub/app_traffic_sheet.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/carrier_plan_sheet.dart';
import 'package:fl_clash/features/smart_hub/daily_traffic_sheet.dart';
import 'package:fl_clash/features/smart_hub/portal_account_sheet.dart';
import 'package:fl_clash/features/smart_hub/portal_connect_sheet.dart';
import 'package:fl_clash/features/smart_hub/profile_security_sheet.dart';
import 'package:fl_clash/features/smart_hub/speedtest_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/plugins/battery.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/widgets/profile_detail.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSmartHubSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const SmartHubSheet());
}

class SmartHubSheet extends ConsumerStatefulWidget {
  const SmartHubSheet({super.key});

  @override
  ConsumerState<SmartHubSheet> createState() => _SmartHubSheetState();
}

class _SmartHubSheetState extends ConsumerState<SmartHubSheet> {
  static const _builtinNames = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};
  static const _selfHealSlowThresholdMs = 700;
  static const _multiWebTargets = [
    ServiceTarget.google,
    ServiceTarget.youtube,
    ServiceTarget.tiktok,
    ServiceTarget.chatgpt,
    ServiceTarget.github,
    ServiceTarget.discord,
  ];

  bool _footprintLoading = false;
  bool _cleaningFootprint = false;
  SessionFootprint? _footprint;
  bool _healing = false;
  int _healStep = 0;
  String? _healSummary;
  bool _healSuccess = true;
  bool _resettingCellularIp = false;
  bool _checkingWebs = false;
  Map<ServiceTarget, ServiceCheck>? _webResults;
  bool _generatingWarp = false;
  bool _batteryUnrestricted = true;
  ShizukuTetherStatus? _tetherStatus;
  DeveloperPrivacyStatus? _bankPrivacyStatus;
  StreamSubscription<bool>? _batterySub;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshFootprint());
    if (system.isAndroid) {
      unawaited(_loadBatteryState());
      unawaited(_loadTetherState());
      unawaited(_loadBankPrivacyState());
      _batterySub = batteryOptimization?.onChanged.listen((unrestricted) {
        if (mounted) {
          setState(() => _batteryUnrestricted = unrestricted);
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_batterySub?.cancel());
    super.dispose();
  }

  Future<void> _loadBatteryState() async {
    final compat = await app?.getOemCompatStatus();
    if (!mounted || compat == null) return;
    setState(() => _batteryUnrestricted = compat.batteryUnrestricted);
  }

  Future<void> _loadTetherState() async {
    final status = await app?.getShizukuTetherStatus();
    if (!mounted || status == null) return;
    setState(() => _tetherStatus = status);
  }

  Future<void> _loadBankPrivacyState() async {
    final status = await app?.getDeveloperPrivacyStatus();
    if (!mounted || status == null) return;
    setState(() => _bankPrivacyStatus = status);
  }

  Future<void> _refreshFootprint({bool manual = false}) async {
    final profile = ref.read(currentProfileProvider);
    if (profile != null) {
      unawaited(
        ref
            .read(profilesActionProvider.notifier)
            .refreshPortalStatus(profile, force: manual),
      );
      if (manual ||
          !ref.read(profileSecurityProvider).containsKey(profile.id)) {
        unawaited(
          ref.read(profileSecurityProvider.notifier).scanProfile(profile),
        );
      }
    }
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      if (mounted) {
        setState(() {
          _footprint = null;
          _footprintLoading = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() => _footprintLoading = true);
    }
    try {
      final footprint = await ref
          .read(coreActionProvider.notifier)
          .inspectSessionFootprint();
      if (!mounted) return;
      setState(() {
        _footprint = footprint;
        _footprintLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _footprintLoading = false);
    }
  }

  Proxy? _resolveActiveLeafProxy() {
    final target = ref.read(activeProxyTargetProvider);
    if (target == null || _builtinNames.contains(target.proxyName)) {
      return null;
    }
    final groups = ref.read(groupsProvider);
    return groups
        .expand((g) => g.all)
        .firstWhereOrNull((p) => p.name == target.proxyName);
  }

  int? _readActiveDelayMs() {
    final target = ref.read(activeProxyTargetProvider);
    if (target == null) return null;
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    return computeProxyDelayState(
      proxyName: target.proxyName,
      testUrl: target.testUrl,
      groups: groups,
      selectedMap: selectedMap,
      delayMap: delayMap,
    ).delay;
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
    final coreAction = ref.read(coreActionProvider.notifier);
    final proxiesAction = ref.read(proxiesActionProvider.notifier);
    try {
      await coreAction.clearDnsCache();
      await coreAction.closeConnections();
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
        activeDelay = _readActiveDelayMs();
      }

      setState(() => _healStep = 4);
      await _refreshFootprint();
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
      final res = await app?.resetCellularIp();
      if (!mounted) return;
      if (res?.ok == true) {
        unawaited(_refreshFootprint());
        dialogs.showBanner(l.resetCellularIpDone, level: BannerLevel.success);
      } else if (res?.needPrivilege == true) {
        dialogs.showBanner(
          l.resetCellularIpNeedPrivilege,
          level: BannerLevel.warning,
        );
      } else {
        dialogs.showBanner(
          res?.error.isNotEmpty == true ? res!.error : l.resetCellularIpFailed,
          level: BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _resettingCellularIp = false);
      }
    }
  }

  Future<void> _cleanupExtraStreams() async {
    if (_cleaningFootprint) return;
    final l = context.appLocalizations;
    setState(() => _cleaningFootprint = true);
    try {
      await ref.read(coreActionProvider.notifier).closeConnections();
      await _refreshFootprint();
      if (!mounted) return;
      dialogs.showBanner(
        l.smartFootprintCleanedTip,
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) {
        setState(() => _cleaningFootprint = false);
      }
    }
  }

  Future<void> _applySingleDeviceGuard() async {
    final l = context.appLocalizations;
    ref.read(autoFailoverProvider.notifier).setEnabled(false);
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(closeConnections: true));
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              ipv6: false,
              dnsHijacking: true,
              allowBypass: false,
            ),
          );
    }
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        tunOverride: system.isDesktop
            ? state.tunOverride.copyWith(strictRoute: true)
            : state.tunOverride,
        tunOverrideKeys: system.isDesktop
            ? {...state.tunOverrideKeys, TunOverrideKey.strictRoute}
            : state.tunOverrideKeys,
      );
    });
    if (system.isDesktop) {
      ref
          .read(networkSettingProvider.notifier)
          .update((state) => state.copyWith(appendSystemDns: false));
    }
    await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
    if (!mounted) return;
    if (ref.read(coreStatusProvider) == CoreStatus.connected) {
      await ref.read(coreActionProvider.notifier).closeConnections();
      if (!mounted) return;
      await _refreshFootprint();
    }
    if (!mounted) return;
    dialogs.showBanner(
      l.smartModeSingleDeviceApplied,
      level: BannerLevel.success,
    );
  }

  void _togglePrivacyMax(bool enable) {
    final l = context.appLocalizations;
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(hideIp: enable));
    if (system.isAndroid || system.isWindows) {
      ref.read(privacyScreenShieldProvider.notifier).value = enable;
    }
    if (enable) {
      dialogs.showBanner(l.smartModePrivacyMaxApplied);
    }
  }

  Future<void> _toggleOptimize4g(bool enable) async {
    final l = context.appLocalizations;
    final notifier = ref.read(optimize4gPresetProvider.notifier);
    if (enable) {
      await notifier.enablePreset();
    } else {
      await notifier.disablePresetAndRestore();
    }
    if (!mounted) return;
    await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
    if (!mounted) return;
    if (enable) {
      dialogs.showBanner(l.optimize4gAppliedTip);
    }
  }

  Future<void> _toggleSpeedBoost(bool enable) async {
    final l = context.appLocalizations;
    final notifier = ref.read(speedBoostPresetProvider.notifier);
    if (enable) {
      await notifier.enablePreset();
    } else {
      await notifier.disablePresetAndRestore();
    }
    if (!mounted) return;
    await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
    if (!mounted) return;
    if (enable) {
      dialogs.showBanner(l.speedBoostAppliedTip, level: BannerLevel.success);
    }
  }

  Future<void> _toggleAdBlockShield(bool enable) async {
    final l = context.appLocalizations;
    ref.read(adBlockShieldProvider.notifier).value = enable;
    await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
    if (!mounted) return;
    dialogs.showBanner(
      enable ? l.adBlockShieldAppliedTip : l.adBlockShieldDisabledTip,
      level: enable ? BannerLevel.success : BannerLevel.info,
    );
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
    if (results == null || results.isEmpty) {
      return l.smartMultiWebDesc;
    }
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

  Future<void> _pinHomeWidget() async {
    final l = context.appLocalizations;
    final requested = await app?.pinHomeWidget() ?? false;
    if (!mounted) return;
    dialogs.showBanner(
      requested ? l.homeWidgetPinRequested : l.homeWidgetPinFallback,
      level: requested ? BannerLevel.success : BannerLevel.info,
    );
  }

  Future<void> _generateWarpBackup() async {
    if (_generatingWarp) return;
    setState(() => _generatingWarp = true);
    try {
      await ref
          .read(profilesActionProvider.notifier)
          .generateCloudflareWarpBackupProfile();
    } finally {
      if (mounted) {
        setState(() => _generatingWarp = false);
      }
    }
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

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final profile = ref.watch(currentProfileProvider);
    final deviceMeta = profile == null
        ? null
        : ref.watch(effectiveProfileDeviceMetaProvider(profile.id));
    final portalBinding = profile == null
        ? null
        : ref.watch(portalAccountsProvider.select((s) => s[profile.id]));
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final dns = ref.watch(
      patchClashConfigProvider.select((state) => state.dns),
    );
    final ipv6Enabled = system.isAndroid
        ? ref.watch(vpnSettingProvider.select((state) => state.ipv6))
        : ref.watch(patchClashConfigProvider.select((state) => state.ipv6));
    final activeTarget = ref.watch(activeProxyTargetProvider);
    final groups = ref.watch(groupsProvider);
    final selectedMap = ref.watch(selectedMapProvider);

    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final supportsScreenShield = system.isAndroid || system.isWindows;
    final screenShield = supportsScreenShield
        ? ref.watch(privacyScreenShieldProvider)
        : false;
    final privacyMaxEnabled = hideIp && (!supportsScreenShield || screenShield);
    final optimize4gEnabled = ref.watch(optimize4gPresetProvider);
    final autoSwitchNetwork = system.isAndroid
        ? ref.watch(autoSwitchNodeByNetworkProvider)
        : false;
    final speedBoostEnabled = ref.watch(speedBoostPresetProvider);
    final adBlockEnabled = ref.watch(adBlockShieldProvider);
    final expiryAlertsEnabled = ref.watch(expiryAlertsEnabledProvider);
    final dailyTrafficEnabled = ref.watch(dailyTrafficEnabledProvider);
    final securityReport = profile == null
        ? null
        : ref.watch(profileSecurityProvider.select((s) => s[profile.id]));
    final autoFailover = ref.watch(autoFailoverProvider);
    final closeConnections = ref.watch(
      appSettingProvider.select((state) => state.closeConnections),
    );
    final singleDeviceGuarded =
        !autoFailover && closeConnections && !ipv6Enabled;

    final footprint = _footprint;
    final footprintText = !isStart
        ? l.smartFootprintIdle
        : footprint == null
        ? '...'
        : footprint.isSingleNodeSafe
        ? l.smartFootprintSingle(
            footprint.activeProxyNodes.firstOrNull ??
                activeTarget?.proxyName ??
                '—',
            footprint.proxiedConnections,
          )
        : l.smartFootprintMultiWarn(
            footprint.activeNodeCount,
            footprint.proxiedConnections,
          );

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

    return Scaffold(
      title: l.smartHubTitle,
      actions: [
        AppBarActionButton(
          data: IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.retry,
            isLoading: _footprintLoading,
            onPressed: () => unawaited(_refreshFootprint(manual: true)),
          ),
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
                  generateSection(
                    title: l.smartDiagnosticsSection,
                    items: [
                      DetailRow(
                        title: l.smartHealthTitle,
                        value: Consumer(
                          builder: (context, ref, _) {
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
                              HealthGrade.stable =>
                                '${health.score}/100 · ${l.smartHealthStable}',
                              HealthGrade.attention =>
                                '${health.score}/100 · ${l.smartHealthAttention}',
                              HealthGrade.stopped => l.smartHealthStopped,
                            };
                            return Text(
                              healthLabel,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(
                                    color: healthColor,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            );
                          },
                        ),
                      ),
                      DetailRow(
                        title: l.smartFootprintTitle,
                        value: _footprintLoading
                            ? const SkeletonText(width: 96)
                            : Text(
                                footprintText,
                                style: AppTextStyle.subheadline
                                    .of(context)
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color:
                                          footprint != null &&
                                              !footprint.isSingleNodeSafe
                                          ? colors.error
                                          : colors.onSurface,
                                    ),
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
                      ListItem(
                        leading: _healing
                            ? const ActivityIndicator(size: 18)
                            : const GlyphIcon(AppGlyphs.bolt),
                        title: Text(
                          _healing
                              ? l.smartSelfHealRunning
                              : l.smartSelfHealRun,
                        ),
                        subtitle: Text(
                          _healing
                              ? _healStepLabel(context, _healStep)
                              : (_healSummary ?? l.smartSelfHealDesc),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _healSummary == null
                              ? null
                              : TextStyle(
                                  color: _healSuccess
                                      ? colors.success
                                      : colors.warning,
                                ),
                        ),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: _healing
                            ? null
                            : () => unawaited(_runSelfHeal()),
                      ),
                      if (system.isAndroid)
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
                      ValueListenableBuilder<CarrierPlanProbeResult?>(
                        valueListenable: lastCarrierProbeNotifier,
                        builder: (context, cachedProbe, _) {
                          final subtitleText = switch (cachedProbe) {
                            null => l.carrierProbeSubtitle,
                            _ when !cachedProbe.ok => l.carrierProbeSubtitle,
                            _
                                when cachedProbe.http80Open &&
                                    cachedProbe.reachablePlans.isEmpty =>
                              '${cachedProbe.carrierDisplayLabel} · ${l.carrierPlanHttp80Open}',
                            _ when cachedProbe.reachablePlans.isNotEmpty =>
                              '${cachedProbe.carrierDisplayLabel} · ${l.carrierDoctorDataZeroRated(cachedProbe.reachablePlans.length)}',
                            _ =>
                              '${cachedProbe.carrierDisplayLabel} · ${l.carrierProbeSubtitle}',
                          };
                          return ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.sparkle,
                              color: cachedProbe != null && cachedProbe.ok
                                  ? colors.primary
                                  : null,
                            ),
                            title: Text(l.carrierProbeTitle),
                            subtitle: Text(
                              subtitleText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () =>
                                unawaited(showCarrierPlanSheet(context)),
                          );
                        },
                      ),
                      ListItem(
                        leading: _generatingWarp
                            ? const ActivityIndicator(size: 18)
                            : GlyphIcon(
                                AppGlyphs.cloudDownload,
                                color: colors.primary,
                              ),
                        title: Text(
                          _generatingWarp
                              ? l.warpBackupGenerating
                              : l.warpBackupTitle,
                        ),
                        subtitle: Text(l.warpBackupDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: _generatingWarp
                            ? null
                            : () => unawaited(_generateWarpBackup()),
                      ),
                      ListItem(
                        leading: _checkingWebs
                            ? const ActivityIndicator(size: 18)
                            : const GlyphIcon(AppGlyphs.radar),
                        title: Text(
                          _checkingWebs
                              ? l.smartMultiWebRunning
                              : l.smartMultiWebTitle,
                        ),
                        subtitle: Text(
                          _multiWebSummaryText(context),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: _checkingWebs
                            ? null
                            : () => unawaited(_runMultiWebCheck()),
                      ),
                      ListItem(
                        leading: const GlyphIcon(AppGlyphs.verified),
                        title: Text(l.leakCheckTitle),
                        subtitle: Text(l.leakCheckDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(showLeakCheckSheet(context)),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.speed,
                          color: colors.primary,
                        ),
                        title: Text(l.speedtestTitle),
                        subtitle: Text(l.speedtestSubtitle),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(showSpeedtestSheet(context)),
                      ),
                      if (profile != null)
                        buildProfileSecurityAuditItem(
                          context: context,
                          ref: ref,
                          profile: profile,
                          securityReport: securityReport,
                        ),
                    ],
                  ),
                  generateSection(
                    title: l.smartModesSection,
                    items: [
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.sparkle),
                        title: Text(l.optimize4gPreset),
                        subtitle: Text(l.optimize4gPresetDesc),
                        value: optimize4gEnabled,
                        onChanged: (value) =>
                            unawaited(_toggleOptimize4g(value)),
                      ),
                      if (system.isAndroid)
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
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.speed),
                        title: Text(l.speedBoostPreset),
                        subtitle: Text(l.speedBoostPresetDesc),
                        value: speedBoostEnabled,
                        onChanged: (value) =>
                            unawaited(_toggleSpeedBoost(value)),
                      ),
                      ListItem.toggle(
                        leading: GlyphIcon(
                          AppGlyphs.block,
                          color: adBlockEnabled ? colors.success : null,
                        ),
                        title: Text(l.adBlockShieldTitle),
                        subtitle: Text(l.adBlockShieldDesc),
                        value: adBlockEnabled,
                        onChanged: (value) =>
                            unawaited(_toggleAdBlockShield(value)),
                      ),
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.verified),
                        title: Text(l.smartModeSingleDevice),
                        subtitle: Text(l.smartModeSingleDeviceDesc),
                        value: singleDeviceGuarded,
                        onChanged: (value) {
                          if (value) {
                            unawaited(_applySingleDeviceGuard());
                          } else {
                            ref
                                .read(autoFailoverProvider.notifier)
                                .setEnabled(true);
                          }
                        },
                      ),
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.lock),
                        title: Text(l.smartModePrivacyMax),
                        subtitle: Text(l.smartModePrivacyMaxDesc),
                        value: privacyMaxEnabled,
                        onChanged: _togglePrivacyMax,
                      ),
                      if (system.isAndroid && !_batteryUnrestricted)
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.bolt,
                            color: colors.primary,
                          ),
                          title: Text(l.batteryUnrestrictedTitle),
                          subtitle: Text(l.batteryUnrestrictedDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(() async {
                            await batteryOptimization?.requestIgnore();
                            await _loadBatteryState();
                          }()),
                        ),
                    ],
                  ),
                  generateSection(
                    title: l.smartSharingTrafficSection,
                    items: [
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.wifi,
                          color: _tetherStatus?.active == true
                              ? colors.success
                              : null,
                        ),
                        title: Text(l.tetherHubTitle),
                        subtitle: Text(
                          _tetherStatus?.active == true
                              ? '${l.shizukuStateActive} · ${l.tetherConnectedClientsTitle(_tetherStatus!.connectedClientCount)}'
                              : l.tetherHubSubtitle,
                        ),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(() async {
                          await showTetherHubSheet(context);
                          if (system.isAndroid && mounted) {
                            unawaited(_loadTetherState());
                            unawaited(_loadBankPrivacyState());
                          }
                        }()),
                      ),
                      if (system.isAndroid)
                        ListItem(
                          leading: GlyphIcon(
                            _bankPrivacyStatus?.isBankReady == true
                                ? AppGlyphs.verified
                                : (_bankPrivacyStatus?.hotspotSafeHidden == true
                                      ? AppGlyphs.wifi
                                      : AppGlyphs.lock),
                            color: _bankPrivacyStatus == null
                                ? null
                                : (_bankPrivacyStatus!.isBankReady
                                      ? colors.success
                                      : (_bankPrivacyStatus!.hotspotSafeHidden
                                            ? colors.primary
                                            : null)),
                          ),
                          title: Text(l.bankPrivacyTitle),
                          subtitle: Text(
                            _bankPrivacyStatus == null
                                ? l.bankPrivacySubtitle
                                : (_bankPrivacyStatus!.isBankSafe
                                      ? l.bankPrivacyHeroSafeTitle
                                      : (_bankPrivacyStatus!.debugOnlyHidden
                                            ? l.bankPrivacyHeroDebugOnlyTitle
                                            : (_bankPrivacyStatus!
                                                      .hotspotSafeHidden
                                                  ? l.bankPrivacyHeroHotspotSafeTitle
                                                  : l.bankPrivacyHotspotShortcutDescExposed(
                                                      _bankPrivacyStatus!
                                                                  .debugExposedCount >
                                                              0
                                                          ? _bankPrivacyStatus!
                                                                .debugExposedCount
                                                          : _bankPrivacyStatus!
                                                                .exposedCount,
                                                    )))),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(() async {
                            await showBankPrivacySheet(context);
                            if (system.isAndroid && mounted) {
                              unawaited(_loadBankPrivacyState());
                              unawaited(_loadTetherState());
                            }
                          }()),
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
                                  final dailyLedger = ref.watch(
                                    dailyTrafficProvider,
                                  );
                                  final todayTotal = dailyLedger.today().total;
                                  final weekTotal = dailyLedger
                                      .sumDays(7)
                                      .total;
                                  return Text(
                                    '${l.dailyTrafficToday}: ${todayTotal.traffic.show} · ${l.dailyTraffic7Days}: ${weekTotal.traffic.show}',
                                    style: const TextStyle(
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  );
                                },
                              )
                            : Text(l.dailyTrafficDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => unawaited(showDailyTrafficSheet(context)),
                      ),
                      if (system.isAndroid)
                        ListItem(
                          leading: const GlyphIcon(AppGlyphs.customize),
                          title: Text(l.homeWidgetAddTitle),
                          subtitle: Text(l.homeWidgetAddDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(_pinHomeWidget()),
                        ),
                    ],
                  ),
                  Consumer(
                    builder: (context, ref, _) {
                      final forecast = ref.watch(currentQuotaForecastProvider);
                      return generateSection(
                        title: l.activeDevices,
                        items: [
                          if (deviceMeta?.planName case final planName?)
                            DetailRow(
                              title: l.planName,
                              value: Text(
                                planName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          DetailRow(
                            title: profile?.realLabel ?? l.profile,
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
                                        QuotaBurnStatus.critical =>
                                          colors.error,
                                        QuotaBurnStatus.tight => colors.warning,
                                        QuotaBurnStatus.comfortable =>
                                          colors.success,
                                      },
                                    ),
                              ),
                            ),
                          if (forecast?.dailyBudgetBytes case final budget?)
                            DetailRow(
                              title: l.quotaDailyBudgetLabel,
                              value: Text(
                                l.quotaDailyBudget(budget.traffic.show),
                              ),
                            ),
                          ListItem.toggle(
                            leading: const GlyphIcon(AppGlyphs.info),
                            title: Text(l.expiryAlertsToggle),
                            subtitle: Text(l.expiryAlertsToggleDesc),
                            value: expiryAlertsEnabled,
                            onChanged: (value) {
                              ref
                                      .read(
                                        expiryAlertsEnabledProvider.notifier,
                                      )
                                      .value =
                                  value;
                            },
                          ),
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.account),
                            title: Text(l.portalAccountTitle),
                            subtitle: Text(
                              switch (portalBinding) {
                                null => l.portalAccountSubtitle,
                                final b when b.authExpired =>
                                  l.portalSessionExpired,
                                final b => l.portalConnectedAs(b.email),
                              },
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(
                              showPortalAccountSheet(context, profile: profile),
                            ),
                          ),
                          if (profile != null)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.link),
                              title: Text(l.portalAccountSync),
                              subtitle: Text(l.portalConnectSubtitle),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () => unawaited(
                                showPortalConnectSheet(context, profile),
                              ),
                            ),
                          if (profile != null &&
                              profile.type == ProfileType.url)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.sync),
                              title: Text(l.update),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () => unawaited(syncProfile(ref, profile)),
                            ),
                          if (deviceMeta?.portalUrl case final portalUrl?)
                            ListItem(
                              leading: const GlyphIcon(AppGlyphs.openExternal),
                              title: Text(l.openPlanPortal),
                              trailing: const GlyphIcon(
                                AppGlyphs.chevronForward,
                              ),
                              onTap: () =>
                                  unawaited(dialogs.openUrl(portalUrl)),
                            ),
                        ],
                      );
                    },
                  ),
                  if (footprint != null && footprint.topConsumers.isNotEmpty)
                    generateSection(
                      title: l.smartTopConsumers,
                      items: [
                        for (final consumer in footprint.topConsumers)
                          ListItem(
                            title: Text(
                              consumer.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${consumer.outbound.isNotEmpty ? consumer.outbound : 'DIRECT'} · ${consumer.activeStreams}',
                            ),
                            trailing: Text(
                              consumer.totalBytes.traffic.show,
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: true)
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    if (days == null) {
      return l.quotaAvgDaily(avgLabel);
    }
    if (forecast.daysUntilExpiry != null && days >= forecast.daysUntilExpiry!) {
      return l.quotaSafeUntilExpiry(avgLabel);
    }
    return l.quotaDaysEstimate(avgLabel, days);
  }
}
