import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TunMtuPresetItem extends ConsumerWidget {
  const TunMtuPresetItem({super.key});

  String _optionLabel(AppLocalizations l, int? option) => switch (option) {
    1280 => l.mtuPresetIpv6Min,
    1400 => l.mtuPreset4gVn,
    1500 => l.mtuPresetStandard,
    9000 => l.mtuPresetJumbo,
    null => l.mtuPresetCustom,
    final value => '$value',
  };

  Future<void> _pickCustomMtu(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final l = context.appLocalizations;
    final value = await showFloatingDialog<String>(
      context: Navigator.of(context, rootNavigator: true).context,
      child: InputDialog(
        title: 'MTU',
        value: '$current',
        resetValue: '$defaultTunMtu',
        keyboardType: TextInputType.number,
        inputFormatters: [
          LengthLimitingTextInputFormatter(TextInputLimits.number),
        ],
        validator: (raw) {
          final number = int.tryParse(raw?.trim() ?? '');
          if (number == null) {
            return l.numberTip('MTU');
          }
          return number < minTunMtu || number > maxTunMtu
              ? l.numberRangeTip('MTU', '$minTunMtu', '$maxTunMtu')
              : null;
        },
      ),
    );
    if (value == null || !context.mounted) return;
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return;
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith.tun(mtu: parsed));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final mtu = ref.watch(
      patchClashConfigProvider.select((state) => state.tun.mtu),
    );
    final selected = tunMtuPresetOptions.contains(mtu) ? mtu : null;
    return ListItem<int?>.options(
      title: const Text('MTU'),
      subtitle: selected == null ? Text('$mtu') : null,
      options: const [...tunMtuPresetOptions, null],
      value: selected,
      textBuilder: (option) => _optionLabel(l, option),
      onChanged: (option) {
        if (option == null) {
          unawaited(_pickCustomMtu(context, ref, mtu));
          return;
        }
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(mtu: option));
      },
    );
  }
}

class NetworkPresetsSection extends ConsumerWidget {
  const NetworkPresetsSection({super.key});

  Future<void> _ensureBatteryExemption(WidgetRef ref) async {
    try {
      final ignored = await ref
          .read(batteryOptimizationIgnoredProvider.future)
          .timeout(const Duration(seconds: 2));
      if (!ignored) {
        await ref.read(batteryOptimizationIgnoredProvider.notifier).request();
      }
    } catch (_) {}
  }

  Future<void> _toggleOptimize4g(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final l = context.appLocalizations;
    final notifier = ref.read(optimize4gPresetProvider.notifier);
    final setupNotifier = ref.read(setupActionProvider.notifier);
    if (enable) {
      await notifier.enablePreset();
      if (system.isAndroid && context.mounted) {
        unawaited(_ensureBatteryExemption(ref));
      }
      dialogs.showBanner(l.optimize4gAppliedTip, level: BannerLevel.success);
    } else {
      await notifier.disablePresetAndRestore();
    }
    unawaited(globalState.safeRun(setupNotifier.applyPresetAndSyncTunnel));
  }

  Future<void> _toggleSpeedBoost(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final l = context.appLocalizations;
    final notifier = ref.read(speedBoostPresetProvider.notifier);
    final setupNotifier = ref.read(setupActionProvider.notifier);
    if (enable) {
      await notifier.enablePreset();
      dialogs.showBanner(l.speedBoostAppliedTip, level: BannerLevel.success);
    } else {
      await notifier.disablePresetAndRestore();
    }
    unawaited(globalState.safeRun(setupNotifier.applyPresetAndSyncTunnel));
  }

  void _toggleAdBlock(BuildContext context, WidgetRef ref, bool enable) {
    final l = context.appLocalizations;
    final setupNotifier = ref.read(setupActionProvider.notifier);
    ref.read(adBlockShieldProvider.notifier).value = enable;
    dialogs.showBanner(
      enable ? l.adBlockShieldAppliedTip : l.adBlockShieldDisabledTip,
      level: enable ? BannerLevel.success : BannerLevel.info,
    );
    unawaited(
      globalState.safeRun(
        () => setupNotifier.applyProfile(force: true, silence: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final optimize4g = ref.watch(optimize4gPresetProvider);
    final speedBoost = ref.watch(speedBoostPresetProvider);
    final adBlock = ref.watch(adBlockShieldProvider);
    return generateSection(
      title: l.smartPresetsSection,
      footer: l.optimize4gPresetFooter,
      items: [
        ListItem.toggle(
          title: Text(l.optimize4gPreset),
          subtitle: Text(l.optimize4gPresetDesc),
          value: optimize4g,
          onChanged: (value) =>
              unawaited(_toggleOptimize4g(context, ref, value)),
        ),
        ListItem.toggle(
          title: Text(l.speedBoostPreset),
          subtitle: Text(l.speedBoostPresetDesc),
          value: speedBoost,
          onChanged: (value) =>
              unawaited(_toggleSpeedBoost(context, ref, value)),
        ),
        ListItem.toggle(
          title: Text(l.adBlockShieldTitle),
          subtitle: Text(l.adBlockShieldDesc),
          value: adBlock,
          onChanged: (value) => _toggleAdBlock(context, ref, value),
        ),
      ],
    );
  }
}

class SecurityAndPrivacySection extends ConsumerWidget {
  const SecurityAndPrivacySection({super.key, this.showAndroidKillSwitch});

  final bool? showAndroidKillSwitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final supportsScreenShield = system.isAndroid || system.isWindows;
    final screenShield = supportsScreenShield
        ? ref.watch(privacyScreenShieldProvider)
        : false;
    final showKillSwitch = showAndroidKillSwitch ?? system.isAndroid;
    return generateSection(
      title: l.securitySectionTitle,
      items: [
        ListItem.toggle(
          title: Text(l.hideIp),
          value: hideIp,
          onChanged: (value) {
            ref
                .read(appSettingProvider.notifier)
                .update((state) => state.copyWith(hideIp: value));
          },
        ),
        if (supportsScreenShield)
          ListItem.toggle(
            title: Text(l.privacyScreenShield),
            subtitle: Text(l.privacyScreenShieldDesc),
            value: screenShield,
            onChanged: (value) {
              ref.read(privacyScreenShieldProvider.notifier).value = value;
            },
          ),
        if (showKillSwitch)
          ListItem(
            title: Text(l.systemKillSwitch),
            subtitle: Text(l.systemKillSwitchDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(
              ref.read(systemActionProvider.notifier).openVpnSettings(),
            ),
          ),
        ListItem(
          title: Text(l.leakCheckTitle),
          subtitle: Text(l.leakCheckDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showLeakCheckSheet(context)),
        ),
      ],
      footer: l.securitySectionFooter,
    );
  }
}

class HotspotShareSection extends ConsumerStatefulWidget {
  const HotspotShareSection({super.key, this.showRootHotspot});

  final bool? showRootHotspot;

  @override
  ConsumerState<HotspotShareSection> createState() =>
      _HotspotShareSectionState();
}

class _HotspotShareSectionState extends ConsumerState<HotspotShareSection> {
  var _busyRoot = false;

  Future<void> _toggleRootShare(bool enable) async {
    if (_busyRoot) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    setState(() => _busyRoot = true);
    try {
      if (!enable) {
        await actions.setRootHotspotShare(false);
        rootNotifier.value = false;
        return;
      }
      final ok = await actions.setRootHotspotShare(true);
      rootNotifier.value = ok;
      if (!mounted) return;
      dialogs.showBanner(
        ok ? l.hotspotRootEnabledTip : l.hotspotRootFailed,
        level: ok ? BannerLevel.success : BannerLevel.error,
      );
    } finally {
      if (mounted) setState(() => _busyRoot = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final allowLan = ref.watch(
      patchClashConfigProvider.select((state) => state.allowLan),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final localIp = ref.watch(localIpProvider);
    final rootShare = ref.watch(rootHotspotShareProvider);
    final includeRootShare = widget.showRootHotspot ?? system.isAndroid;
    final host = (localIp != null && localIp.isNotEmpty)
        ? localIp
        : (system.isWindows ? '192.168.137.1' : '192.168.43.1');
    final proxyAddress = '$host:$mixedPort';
    final displayedProxyAddress = hideIp
        ? '${IpQualityText.mask}:$mixedPort'
        : proxyAddress;

    return generateSection(
      title: l.hotspotSectionTitle,
      items: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.wifi),
          title: Text(l.tetherHubTitle),
          subtitle: Text(l.tetherHubSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showTetherHubSheet(context)),
        ),
        ListItem.toggle(
          title: Text(l.hotspotLanProxy),
          subtitle: Text(l.hotspotLanProxyDesc),
          value: allowLan,
          onChanged: (value) {
            ref
                .read(patchClashConfigProvider.notifier)
                .update((state) => state.copyWith(allowLan: value));
          },
        ),
        if (allowLan)
          ListItem(
            title: Text(l.hotspotProxyAddress),
            subtitle: Text(displayedProxyAddress),
            onTap: () {
              unawaited(Clipboard.setData(ClipboardData(text: proxyAddress)));
              dialogs.showBanner(l.hotspotCopiedTip(displayedProxyAddress));
            },
          ),
        if (includeRootShare)
          ListItem.toggle(
            leading: _busyRoot ? const ActivityIndicator(size: 18) : null,
            title: Text(l.hotspotRootShare),
            subtitle: Text(l.hotspotRootShareDesc),
            value: rootShare,
            onChanged: _busyRoot
                ? null
                : (value) => unawaited(_toggleRootShare(value)),
          ),
      ],
      footer: l.hotspotSectionDesc,
    );
  }
}
