import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'smart_hub_automation_cards.dart';
import 'smart_hub_cards.dart';
import 'smart_hub_decoy_card.dart';
import 'smart_hub_diagnostics_section.dart';

Future<void> showSmartHubSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const SmartHubSheet());
}

class SmartHubSheet extends ConsumerStatefulWidget {
  const SmartHubSheet({super.key});

  @override
  ConsumerState<SmartHubSheet> createState() => _SmartHubSheetState();
}

class _SmartHubSheetState extends ConsumerState<SmartHubSheet>
    with ConnectionCountersMixin<SmartHubSheet> {
  var _busyPreset = false;
  var _refreshing = false;
  var _footprintLoading = false;
  SessionFootprint? _footprint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshFootprint());
    });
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
    if (mounted) setState(() => _footprintLoading = true);
    try {
      final trackers = ref.read(connectionBookProvider).read().trackers;
      final footprint = analyzeSessionFootprint(trackers);
      if (!mounted) return;
      setState(() {
        _footprint = footprint;
        _footprintLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _footprintLoading = false);
    }
  }

  Future<void> _toggle4gPreset(bool enable) async {
    if (_busyPreset) return;
    final l = context.appLocalizations;
    setState(() => _busyPreset = true);
    try {
      final notifier = ref.read(optimize4gPresetProvider.notifier);
      if (enable) {
        await notifier.enablePreset();
      } else {
        await notifier.disablePresetAndRestore();
      }
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      if (enable) {
        dialogs.showBanner(l.optimize4gAppliedTip, level: BannerLevel.success);
      }
    } finally {
      if (mounted) setState(() => _busyPreset = false);
    }
  }

  Future<void> _toggleSpeedBoost(bool enable) async {
    if (_busyPreset) return;
    final l = context.appLocalizations;
    setState(() => _busyPreset = true);
    try {
      final notifier = ref.read(speedBoostPresetProvider.notifier);
      if (enable) {
        await notifier.enablePreset();
      } else {
        await notifier.disablePresetAndRestore();
      }
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      if (enable) {
        dialogs.showBanner(l.speedBoostAppliedTip, level: BannerLevel.success);
      }
    } finally {
      if (mounted) setState(() => _busyPreset = false);
    }
  }

  Future<void> _toggleAdBlock(bool enable) async {
    if (_busyPreset) return;
    final l = context.appLocalizations;
    setState(() => _busyPreset = true);
    try {
      ref.read(adBlockShieldProvider.notifier).value = enable;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(
        enable ? l.adBlockShieldAppliedTip : l.adBlockShieldDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } finally {
      if (mounted) setState(() => _busyPreset = false);
    }
  }

  Future<void> _applySingleDeviceGuard() async {
    if (_busyPreset) return;
    final l = context.appLocalizations;
    setState(() => _busyPreset = true);
    try {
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
    } finally {
      if (mounted) setState(() => _busyPreset = false);
    }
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

  Future<void> _refreshAll(Profile? profile) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _refreshFootprint(manual: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Widget _buildOverviewSection(
    BuildContext context, {
    required Profile? profile,
    required SmartFailoverState failover,
  }) {
    final l = context.appLocalizations;
    final from = failover.lastSwitchedFrom;
    final to = failover.lastSwitchedTo;
    return generateSection(
      title: l.status,
      atTop: true,
      items: [
        DetailRow(
          title: l.smartHealthTitle,
          value: SmartHubHealthValue(footprint: _footprint),
        ),
        DetailRow.text(title: l.profile, value: profile?.realLabel ?? l.none),
        if (from != null && to != null)
          DetailRow.stacked(
            title: l.smartFailoverTitle,
            value: l.smartFailoverLastSwitch(from, to),
          ),
      ],
    );
  }

  Widget _buildPresetsSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final optimize4g = ref.watch(optimize4gPresetProvider);
    final speedBoost = ref.watch(speedBoostPresetProvider);
    final adBlock = ref.watch(adBlockShieldProvider);
    final autoFailover = ref.watch(autoFailoverProvider);
    final privacyShield = ref.watch(privacyScreenShieldProvider);
    final hideIp = ref.watch(appSettingProvider.select((s) => s.hideIp));
    final closeConnections = ref.watch(
      appSettingProvider.select((s) => s.closeConnections),
    );
    final ipv6Enabled = system.isAndroid
        ? ref.watch(vpnSettingProvider.select((s) => s.ipv6))
        : ref.watch(patchClashConfigProvider.select((s) => s.ipv6));
    final singleDeviceGuarded =
        !autoFailover && closeConnections && !ipv6Enabled;
    final supportsScreenShield = system.isAndroid || system.isWindows;
    final privacyMaxEnabled =
        hideIp && (!supportsScreenShield || privacyShield);

    return generateSection(
      title: l.smartModesSection,
      items: [
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.bolt),
          title: Text(l.optimize4gPreset),
          subtitle: Text(l.optimize4gPresetDesc),
          value: optimize4g,
          onChanged: _busyPreset
              ? null
              : (value) => unawaited(_toggle4gPreset(value)),
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.speed),
          title: Text(l.speedBoostPreset),
          subtitle: Text(l.speedBoostPresetDesc),
          value: speedBoost,
          onChanged: _busyPreset
              ? null
              : (value) => unawaited(_toggleSpeedBoost(value)),
        ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.block,
            color: adBlock ? colors.success : null,
          ),
          title: Text(l.adBlockShieldTitle),
          subtitle: Text(l.adBlockShieldDesc),
          value: adBlock,
          onChanged: _busyPreset
              ? null
              : (value) => unawaited(_toggleAdBlock(value)),
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.sync),
          title: Text(l.smartFailoverTitle),
          subtitle: Text(l.smartFailoverDesc),
          value: autoFailover,
          onChanged: (value) {
            ref.read(autoFailoverProvider.notifier).setEnabled(value);
          },
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.lock),
          title: Text(l.privacyScreenShield),
          subtitle: Text(l.privacyScreenShieldDesc),
          value: privacyShield,
          onChanged: (value) {
            ref.read(privacyScreenShieldProvider.notifier).value = value;
          },
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.verified),
          title: Text(l.smartModeSingleDevice),
          subtitle: Text(l.smartModeSingleDeviceDesc),
          value: singleDeviceGuarded,
          onChanged: _busyPreset
              ? null
              : (value) {
                  if (value) {
                    unawaited(_applySingleDeviceGuard());
                  } else {
                    ref.read(autoFailoverProvider.notifier).setEnabled(true);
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final profile = ref.watch(currentProfileProvider);
    final failover = ref.watch(smartFailoverControllerProvider);

    return Scaffold(
      title: l.smartHubTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.update,
          isLoading: _refreshing || _footprintLoading,
          onPressed: _refreshing ? null : () => unawaited(_refreshAll(profile)),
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
                  _buildOverviewSection(
                    context,
                    profile: profile,
                    failover: failover,
                  ),
                  _buildPresetsSection(context),
                  const SmartHubDecoySniSection(),
                  const SmartHubSniOverrideSection(),
                  SmartHubDiagnosticsSection(
                    profile: profile,
                    footprint: _footprint,
                    footprintLoading: _footprintLoading,
                    onRefreshFootprint: _refreshFootprint,
                  ),
                  SmartHubQuickActionsSection(profile: profile),
                  SmartHubTopConsumersSection(footprint: _footprint),
                  const SmartHubAutoVpnSection(),
                  const SmartHubDeviceToolsSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
