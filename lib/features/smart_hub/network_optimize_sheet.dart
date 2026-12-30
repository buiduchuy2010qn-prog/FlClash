import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'carrier_plan_sheet.dart';
import 'smart_hub_decoy_card.dart';

Future<void> showNetworkOptimizeSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const NetworkOptimizeSheet(),
  );
}

class NetworkOptimizeSheet extends ConsumerStatefulWidget {
  const NetworkOptimizeSheet({super.key});

  @override
  ConsumerState<NetworkOptimizeSheet> createState() =>
      _NetworkOptimizeSheetState();
}

class _NetworkOptimizeSheetState extends ConsumerState<NetworkOptimizeSheet> {
  late final ScrollController _controller;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ensureBatteryExemption() async {
    if (!system.isAndroid) return;
    try {
      final ignored = await ref
          .read(batteryOptimizationIgnoredProvider.future)
          .timeout(const Duration(seconds: 2));
      if (!ignored && mounted) {
        await ref.read(batteryOptimizationIgnoredProvider.notifier).request();
      }
    } catch (_) {}
  }

  void _safeRestore(VoidCallback restore) {
    try {
      restore();
    } on StateError catch (_) {}
  }

  Future<void> _selectMode(NetworkModeChoice choice) async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final applied = await applyNetworkModeChoice(
        ref,
        choice,
        syncTunnel: () =>
            ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel(),
        ensureBatteryExemption: _ensureBatteryExemption,
      );
      if (!mounted) return;
      if (!applied) {
        dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        return;
      }
      final tip = switch (choice) {
        NetworkModeChoice.standard => l.networkModeStandardTip,
        NetworkModeChoice.optimize4g => l.optimize4gAppliedTip,
        NetworkModeChoice.speedBoost => l.speedBoostAppliedTip,
      };
      dialogs.showBanner(tip, level: BannerLevel.success);
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSmartGroupUpgrade(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final notifier = ref.read(smartGroupUpgradeProvider.notifier);
    final previous = notifier.value;
    setState(() => _busy = true);
    try {
      notifier.value = enable;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        _safeRestore(() => notifier.value = previous);
        if (mounted) {
          dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        }
        return;
      }
      if (!mounted) return;
      dialogs.showBanner(
        enable ? l.smartGroupUpgradeEnabledTip : l.smartGroupUpgradeDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } catch (e) {
      _safeRestore(() => notifier.value = previous);
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleAdBlock(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final notifier = ref.read(adBlockShieldProvider.notifier);
    final previous = notifier.value;
    setState(() => _busy = true);
    try {
      notifier.value = enable;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        _safeRestore(() => notifier.value = previous);
        if (mounted) {
          dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        }
        return;
      }
      if (!mounted) return;
      dialogs.showBanner(
        enable ? l.adBlockShieldAppliedTip : l.adBlockShieldDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } catch (e) {
      _safeRestore(() => notifier.value = previous);
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildModeSection(
    BuildContext context, {
    required NetworkModeChoice mode,
    required bool smartUpgrade,
    required bool singleDevice,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.networkModeSection,
      atTop: true,
      items: [
        _modeRow(
          context,
          title: l.networkModeStandardTitle,
          subtitle: l.networkModeStandardDesc,
          glyph: AppGlyphs.proxies,
          selected: mode == NetworkModeChoice.standard,
          onTap: () => unawaited(_selectMode(NetworkModeChoice.standard)),
        ),
        _modeRow(
          context,
          title: l.networkMode4gTitle,
          subtitle: l.optimize4gPresetDesc,
          glyph: AppGlyphs.bolt,
          selected: mode == NetworkModeChoice.optimize4g,
          onTap: () => unawaited(_selectMode(NetworkModeChoice.optimize4g)),
        ),
        _modeRow(
          context,
          title: l.networkModeSpeedTitle,
          subtitle: l.speedBoostPresetDesc,
          glyph: AppGlyphs.speed,
          selected: mode == NetworkModeChoice.speedBoost,
          onTap: () => unawaited(_selectMode(NetworkModeChoice.speedBoost)),
        ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.sparkle,
            color: smartUpgrade && !singleDevice ? colors.primary : null,
          ),
          title: Text(l.smartGroupUpgradeTitle),
          subtitle: Text(
            singleDevice
                ? l.smartGroupUpgradeLockedDesc
                : l.smartGroupUpgradeDesc,
          ),
          value: smartUpgrade && !singleDevice,
          onChanged: (_busy || singleDevice)
              ? null
              : (v) => unawaited(_toggleSmartGroupUpgrade(v)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final mode = ref.watch(currentNetworkModeProvider);
    final smartUpgrade = ref.watch(smartGroupUpgradeProvider);
    final singleDevice = ref.watch(singleDeviceGuardProvider);
    final adBlock = ref.watch(adBlockShieldProvider);
    final profile = ref.watch(currentProfileProvider);
    final showAndroid =
        system.isAndroid || ref.watch(mobileAppPluginProvider) != null;

    return Scaffold(
      title: l.networkOptimizeTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  _buildModeSection(
                    context,
                    mode: mode,
                    smartUpgrade: smartUpgrade,
                    singleDevice: singleDevice,
                  ),
                  const SmartHubDecoySniSection(),
                  if (showAndroid)
                    generateSection(
                      title: l.carrierAssistantTitle,
                      items: [
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.radar,
                            color: colors.primary,
                          ),
                          title: Text(l.carrierAssistantTitle),
                          subtitle: Text(l.carrierAssistantDesc),
                          trailing: const GlyphIcon(AppGlyphs.chevronForward),
                          onTap: () => unawaited(
                            showCarrierPlanSheet(context, profile: profile),
                          ),
                        ),
                      ],
                    ),
                  generateSection(
                    title: l.adBlockShieldTitle,
                    last: true,
                    items: [
                      ListItem.toggle(
                        leading: GlyphIcon(
                          AppGlyphs.verified,
                          color: adBlock ? colors.success : null,
                        ),
                        title: Text(l.adBlockShieldTitle),
                        subtitle: Text(l.adBlockShieldDesc),
                        value: adBlock,
                        onChanged: _busy
                            ? null
                            : (v) => unawaited(_toggleAdBlock(v)),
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

  Widget _modeRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Glyph glyph,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListItem(
      leading: GlyphIcon(
        glyph,
        color: selected ? context.colorScheme.primary : null,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: selected ? const SelectionCheck() : null,
      onTap: _busy ? null : onTap,
    );
  }
}
