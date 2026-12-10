import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'smart_hub_automation_cards.dart';
import 'smart_hub_cards.dart';

Future<void> showSmartHubSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const SmartHubSheet());
}

class SmartHubSheet extends ConsumerStatefulWidget {
  const SmartHubSheet({super.key});

  @override
  ConsumerState<SmartHubSheet> createState() => _SmartHubSheetState();
}

class _SmartHubSheetState extends ConsumerState<SmartHubSheet> {
  var _busyPreset = false;
  var _refreshing = false;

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
      if (mounted) {
        setState(() => _busyPreset = false);
      }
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
      if (mounted) {
        setState(() => _busyPreset = false);
      }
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
      if (mounted) {
        setState(() => _busyPreset = false);
      }
    }
  }

  Future<void> _refreshAll(Profile? profile) async {
    if (_refreshing || profile == null) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(profileSecurityProvider.notifier).scanProfile(profile);
      await ref
          .read(profilesActionProvider.notifier)
          .refreshPortalStatus(profile, force: true);
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  Widget _buildOverviewSection(
    BuildContext context, {
    required bool isStart,
    required Profile? profile,
    required SmartFailoverState failover,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final from = failover.lastSwitchedFrom;
    final to = failover.lastSwitchedTo;

    return generateSection(
      title: l.status,
      atTop: true,
      items: [
        DetailRow(
          title: l.status,
          value: Text(
            isStart ? l.running : l.notRunning,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(
                  color: isStart ? colors.success : colors.onSurfaceVariant,
                ),
          ),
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
    final optimize4g = ref.watch(optimize4gPresetProvider);
    final speedBoost = ref.watch(speedBoostPresetProvider);
    final adBlock = ref.watch(adBlockShieldProvider);
    final autoFailover = ref.watch(autoFailoverProvider);
    final privacyShield = ref.watch(privacyScreenShieldProvider);

    return generateSection(
      title: l.smartPresetsSection,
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
          leading: const GlyphIcon(AppGlyphs.block),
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final isStart = ref.watch(isStartProvider);
    final profile = ref.watch(currentProfileProvider);
    final failover = ref.watch(smartFailoverControllerProvider);

    return Scaffold(
      title: l.smartHubTitle,
      iconActions: [
        if (profile != null)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.update,
            isLoading: _refreshing,
            onPressed: _refreshing
                ? null
                : () => unawaited(_refreshAll(profile)),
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
                    isStart: isStart,
                    profile: profile,
                    failover: failover,
                  ),
                  _buildPresetsSection(context),
                  const SmartHubSniOverrideSection(),
                  SmartHubQuickActionsSection(profile: profile),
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
