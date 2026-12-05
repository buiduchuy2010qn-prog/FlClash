import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/mitm_network.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/mitm.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/config/override.dart';
import 'package:fl_clash/views/config/tun.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' show dirname, join;

typedef _VpnUpdate<T> = VpnProps Function(VpnProps state, T value);

typedef _NetworkUpdate<T> = NetworkProps Function(NetworkProps state, T value);

typedef _TunUpdate<T> =
    PatchClashConfig Function(PatchClashConfig state, T value);

ConfigWriter<T> _vpnWriter<T>(_VpnUpdate<T> update) {
  return (ref, value) => ref
      .read(vpnSettingProvider.notifier)
      .update((state) => update(state, value));
}

ConfigWriter<T> _networkWriter<T>(_NetworkUpdate<T> update) {
  return (ref, value) => ref
      .read(networkSettingProvider.notifier)
      .update((state) => update(state, value));
}

ConfigWriter<T> _tunWriter<T>(_TunUpdate<T> update) {
  return (ref, value) => ref
      .read(patchClashConfigProvider.notifier)
      .update((state) => update(state, value));
}

ConfigToggleItem _vpnToggle({
  required ConfigLabel title,
  required bool Function(VpnProps state) select,
  required _VpnUpdate<bool> update,
}) {
  return ConfigToggleItem(
    title: title,
    selector: vpnSettingProvider.select(select),
    onChanged: _vpnWriter(update),
  );
}

ConfigToggleItem _networkToggle({
  required ConfigLabel title,
  required bool Function(NetworkProps state) select,
  required _NetworkUpdate<bool> update,
}) {
  return ConfigToggleItem(
    title: title,
    selector: networkSettingProvider.select(select),
    onChanged: _networkWriter(update),
  );
}

class VPNItem extends ConsumerWidget {
  const VPNItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _vpnToggle(
      title: (l) => 'VPN',
      select: (state) => state.enable,
      update: (state, value) => state.copyWith(enable: value),
    );
  }
}

class TUNItem extends ConsumerWidget {
  const TUNItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigToggleItem(
      title: (l) => l.tun,
      selector: patchClashConfigProvider.select((state) => state.tun.enable),
      onChanged: _tunWriter(
        (state, value) => state.copyWith.tun(enable: value),
      ),
    );
  }
}

class AllowBypassItem extends ConsumerWidget {
  const AllowBypassItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _vpnToggle(
      title: (l) => l.allowBypass,
      select: (state) => state.allowBypass,
      update: (state, value) => state.copyWith(allowBypass: value),
    );
  }
}

class VpnSystemProxyItem extends ConsumerWidget {
  const VpnSystemProxyItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _vpnToggle(
      title: (l) => l.systemProxy,
      select: (state) => state.systemProxy,
      update: (state, value) => state.copyWith(systemProxy: value),
    );
  }
}

class SystemProxyItem extends ConsumerWidget {
  const SystemProxyItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _networkToggle(
      title: (l) => l.systemProxy,
      select: (state) => state.systemProxy,
      update: (state, value) => state.copyWith(systemProxy: value),
    );
  }
}

class Ipv6Item extends ConsumerWidget {
  const Ipv6Item({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _vpnToggle(
      title: (l) => 'IPv6',
      select: (state) => state.ipv6,
      update: (state, value) => state.copyWith(ipv6: value),
    );
  }
}

class DNSHijackingItem extends ConsumerWidget {
  const DNSHijackingItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _vpnToggle(
      title: (l) => l.dnsHijacking,
      select: (state) => state.dnsHijacking,
      update: (state, value) => state.copyWith(dnsHijacking: value),
    );
  }
}

class TunStackItem extends ConsumerWidget {
  const TunStackItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigOptionsItem<TunStack>(
      title: (l) => l.stackMode,
      options: TunStack.values,
      textBuilder: (stack) => stack.name,
      selector: patchClashConfigProvider.select((state) => state.tun.stack),
      onChanged: _tunWriter((state, value) => state.copyWith.tun(stack: value)),
    );
  }
}

class InterfaceNameModeItem extends ConsumerWidget {
  const InterfaceNameModeItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    return ConfigOptionsItem<InterfaceNameMode>(
      title: (l) => l.interfaceNameMode,
      options: InterfaceNameMode.values,
      textBuilder: (mode) => switch (mode) {
        InterfaceNameMode.clear => appLocalizations.interfaceNameModeClear,
        InterfaceNameMode.follow => appLocalizations.interfaceNameModeFollow,
        InterfaceNameMode.custom => appLocalizations.interfaceNameModeCustom,
      },
      selector: patchClashConfigProvider.select(
        (state) => state.interfaceNameMode,
      ),
      onChanged: _tunWriter(
        (state, value) => state.copyWith(interfaceNameMode: value),
      ),
    );
  }
}

class InterfaceNameItem extends ConsumerWidget {
  const InterfaceNameItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigTextItem(
      title: (l) => l.interfaceName,
      maxLength: TextInputLimits.name,
      selector: patchClashConfigProvider.select((state) => state.interfaceName),
      onChanged: _tunWriter(
        (state, value) => state.copyWith(interfaceName: value.trim()),
      ),
    );
  }
}

class BypassPrivateRouteItem extends ConsumerWidget {
  const BypassPrivateRouteItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _networkToggle(
      title: (l) => l.bypassPrivateRoute,
      select: (state) => state.bypassPrivateRoute,
      update: (state, value) => state.copyWith(bypassPrivateRoute: value),
    );
  }
}

class BypassDomainItem extends ConsumerWidget {
  const BypassDomainItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final module = ref
        .watch(mitmTakeoverProvider)
        .value
        ?.keys[MitmNetworkKey.bypassDomain];
    return ConfigListEditItem(
      title: (l) => l.bypassDomain,
      subtitle: module == null ? null : (l) => l.mitmChangeReplacedBy(module),
      itemMaxLength: TextInputLimits.domain,
      itemSubtitle: (item, l) =>
          item == windowsLocalBypass ? l.bypassLocalWindowsOnly : null,
      selector: networkSettingProvider.select((state) => state.bypassDomain),
      onChanged: _networkWriter(
        (state, value) => state.copyWith(bypassDomain: value),
      ),
    );
  }
}

class RouteAddressItem extends ConsumerWidget {
  const RouteAddressItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return ConfigListEditItem(
      title: (l) => l.routeAddress,
      itemMaxLength: TextInputLimits.cidr,
      itemValidator: validateCidr,
      selector: patchClashConfigProvider.select(
        (state) => state.tun.routeAddress,
      ),
      onChanged: _tunWriter(
        (state, value) => state.copyWith.tun(routeAddress: value),
      ),
    );
  }
}

class PacModeItem extends ConsumerWidget {
  const PacModeItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    return _networkToggle(
      title: (l) => l.pacMode,
      select: (state) => state.pacMode,
      update: (state, value) => state.copyWith(pacMode: value),
    );
  }
}

class PacScriptItem extends ConsumerWidget {
  const PacScriptItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final title = context.appLocalizations.pacScript;
    return ListItem(
      title: Text(title),
      onTap: () => showQuickEdit(
        context,
        title: title,
        content: ref.read(networkSettingProvider).pacScript,
        language: Language.javaScript,
        apply: (content) => ref
            .read(networkSettingProvider.notifier)
            .update(
              (state) => state.copyWith(
                pacScript: content.trim().isEmpty ? defaultPacScript : content,
              ),
            ),
      ),
    );
  }
}

class LoopbackItem extends StatelessWidget {
  const LoopbackItem({super.key});

  @override
  Widget build(BuildContext context) {
    return ListItem(
      title: Text(context.appLocalizations.loopback),
      onTap: () {
        windows?.runas(
          '"${join(dirname(Platform.resolvedExecutable), "EnableLoopback.exe")}"',
          '',
        );
      },
    );
  }
}

const _maxUint32 = 0xFFFFFFFF;

class _NumberItem extends ConsumerWidget {
  const _NumberItem({
    required this.title,
    required this.select,
    required this.update,
    this.isSeconds = false,
  });

  final ConfigLabel title;
  final int Function(PatchClashConfig state) select;
  final _TunUpdate<int> update;
  final bool isSeconds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final label = title(appLocalizations);
    final value = ref.watch(patchClashConfigProvider.select(select));
    return ListItem.input(
      title: Text(label),
      subtitle: Text(
        isSeconds ? appLocalizations.secondsCount(value) : '$value',
      ),
      dialogTitle: label,
      value: '$value',
      resetValue: '${select(defaultClashConfig)}',
      suffixText: isSeconds ? appLocalizations.seconds : null,
      maxLength: TextInputLimits.number,
      keyboardType: TextInputType.number,
      validator: (value) {
        final number = int.tryParse(value?.trim() ?? '');
        if (number == null) {
          return appLocalizations.numberTip(label);
        }
        return number < 0 || number > _maxUint32
            ? appLocalizations.numberRangeTip(label, '0', '$_maxUint32')
            : null;
      },
      onChanged: (value) {
        if (value == null) {
          return;
        }
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => update(state, int.parse(value.trim())));
      },
    );
  }
}

class _TunMtuPresetItem extends ConsumerWidget {
  const _TunMtuPresetItem();

  String _subtitleFor(AppLocalizations l, int mtu) => switch (mtu) {
    1400 => l.mtuPreset4gVn,
    1500 => l.mtuPresetStandard,
    9000 => l.mtuPresetJumbo,
    _ => '$mtu',
  };

  String _optionLabel(AppLocalizations l, int? option) => switch (option) {
    1400 => l.mtuPreset4gVn,
    1500 => l.mtuPresetStandard,
    9000 => l.mtuPresetJumbo,
    null => l.mtuPresetCustom,
    final v => '$v',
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
    if (value == null) return;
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
      subtitle: Text(_subtitleFor(l, mtu)),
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

// Android's VPN service starts from these rows; the desktop TUN takes the
// same keys as overrides, so a profile's own values apply unless picked.
List<Widget> tunItems({required bool isMipsStack}) {
  return [
    const _TunMtuPresetItem(),
    if (isMipsStack)
      ConfigOptionsItem<String>(
        title: (l) => l.congestionController,
        options: congestionControllers,
        textBuilder: (value) => value,
        selector: patchClashConfigProvider.select(
          (state) => state.tun.congestionController,
        ),
        onChanged: _tunWriter(
          (state, value) => state.copyWith.tun(congestionController: value),
        ),
      ),
    const BypassPrivateRouteItem(),
    const RouteAddressItem(),
    ConfigListEditItem(
      title: (l) => l.routeExcludeAddress,
      itemMaxLength: TextInputLimits.cidr,
      itemValidator: validateCidr,
      selector: patchClashConfigProvider.select(
        (state) => state.tun.routeExcludeAddress,
      ),
      onChanged: _tunWriter(
        (state, value) => state.copyWith.tun(routeExcludeAddress: value),
      ),
    ),
  ];
}

class TunSection extends ConsumerWidget {
  const TunSection({
    super.key,
    required this.isDesktop,
    required this.isLinux,
    required this.isWindows,
  });

  final bool isDesktop;
  final bool isLinux;
  final bool isWindows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    if (!isDesktop) {
      final isMipsStack = ref.watch(
        patchClashConfigProvider.select(
          (state) => state.tun.stack == TunStack.mips,
        ),
      );
      return generateSection(
        title: appLocalizations.tun,
        items: tunItems(isMipsStack: isMipsStack),
      );
    }
    return OverrideSection(
      title: appLocalizations.tun,
      spec: appTunOverrideSpec(isLinux: isLinux, isWindows: isWindows),
      items: const [BypassPrivateRouteItem(key: ValueKey(#bypassPrivateRoute))],
    );
  }
}

// mihomo keeps TCP keep-alive off on Android whatever the config says
// (component/keepalive), and only Linux honours a routing mark.
List<Widget> outboundItems({required bool isDesktop, required bool isLinux}) {
  return [
    if (isDesktop) ...[
      ConfigToggleItem(
        title: (l) => l.disableKeepAlive,
        selector: patchClashConfigProvider.select(
          (state) => state.disableKeepAlive,
        ),
        onChanged: _tunWriter(
          (state, value) => state.copyWith(disableKeepAlive: value),
        ),
      ),
      _NumberItem(
        title: (l) => l.keepAliveIdle,
        isSeconds: true,
        select: (state) => state.keepAliveIdle,
        update: (state, value) => state.copyWith(keepAliveIdle: value),
      ),
      _NumberItem(
        title: (l) => l.keepAliveIntervalDesc,
        isSeconds: true,
        select: (state) => state.keepAliveInterval,
        update: (state, value) => state.copyWith(keepAliveInterval: value),
      ),
    ],
    if (isLinux)
      _NumberItem(
        title: (l) => l.routingMark,
        select: (state) => state.routingMark,
        update: (state, value) => state.copyWith(routingMark: value),
      ),
  ];
}

List<Widget> networkOptionsItems({
  required bool isDesktop,
  required bool isCustomInterfaceName,
}) {
  return [
    if (isDesktop) const TUNItem(),
    const TunStackItem(),
    // mihomo's DefaultSocketHook ignores interface-name on Android
    // (core/lib.go installHooks, vendored dialer.go), so these rows only
    // apply on desktop.
    if (isDesktop) ...[
      const InterfaceNameModeItem(),
      if (isCustomInterfaceName) const InterfaceNameItem(),
    ],
  ];
}

class VpnSections extends ConsumerWidget {
  const VpnSections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final authenticationEnable = ref.watch(
      networkSettingProvider.select((state) => state.authentication.enable),
    );
    return Column(
      children: [
        generateSection(items: const [VPNItem()]),
        generateSection(
          title: 'VPN',
          items: const [
            VpnSystemProxyItem(),
            BypassDomainItem(),
            AllowBypassItem(),
            Ipv6Item(),
            DNSHijackingItem(),
          ],
          footer: [
            if (authenticationEnable)
              appLocalizations.authenticationSystemProxyDesc,
            appLocalizations.bypassDomainDesc,
          ].join('\n'),
        ),
      ],
    );
  }
}

class SystemProxySection extends ConsumerWidget {
  const SystemProxySection({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final pacMode = ref.watch(
      networkSettingProvider.select((state) => state.pacMode),
    );
    return generateSection(
      title: appLocalizations.system,
      items: [
        const SystemProxyItem(),
        const PacModeItem(),
        if (pacMode) const PacScriptItem() else const BypassDomainItem(),
        if (system.isWindows) const LoopbackItem(),
      ],
    );
  }
}

class NetworkOptionsSection extends ConsumerWidget {
  const NetworkOptionsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCustomInterfaceName = ref.watch(
      patchClashConfigProvider.select(
        (state) => state.interfaceNameMode == InterfaceNameMode.custom,
      ),
    );
    final appLocalizations = context.appLocalizations;
    return generateSection(
      title: appLocalizations.options,
      items: networkOptionsItems(
        isDesktop: system.isDesktop,
        isCustomInterfaceName: isCustomInterfaceName,
      ),
      footer: system.isDesktop ? appLocalizations.tunDesc : null,
    );
  }
}

class Optimize4gPresetSection extends ConsumerWidget {
  const Optimize4gPresetSection({super.key});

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

  void _togglePreset(BuildContext context, WidgetRef ref, bool enable) {
    unawaited(_applyToggle(context, ref, enable));
  }

  Future<void> _applyToggle(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final l = context.appLocalizations;
    final notifier = ref.read(optimize4gPresetProvider.notifier);
    if (enable) {
      await notifier.enablePreset();
      if (system.isAndroid) {
        unawaited(_ensureBatteryExemption(ref));
      }
      dialogs.showBanner(l.optimize4gAppliedTip);
    } else {
      await notifier.disablePresetAndRestore();
    }
    if (!context.mounted) return;
    ref.read(setupActionProvider.notifier).applyProfileDebounce(force: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final enabled = ref.watch(optimize4gPresetProvider);
    return generateSection(
      title: l.optimize4gTitle,
      items: [
        ListItem.toggle(
          title: Text(l.optimize4gPreset),
          subtitle: Text(l.optimize4gPresetDesc),
          value: enabled,
          onChanged: (value) => _togglePreset(context, ref, value),
        ),
      ],
      footer: l.optimize4gPresetFooter,
    );
  }
}

class SecurityAndPrivacySection extends ConsumerWidget {
  const SecurityAndPrivacySection({super.key});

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
        if (system.isAndroid)
          ListItem(
            title: Text(l.systemKillSwitch),
            subtitle: Text(l.systemKillSwitchDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(app?.openVpnSettings()),
          ),
        ListItem(
          title: Text(l.leakCheckTitle),
          subtitle: Text(l.leakCheckDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => showLeakCheckSheet(context),
        ),
      ],
      footer: l.securitySectionFooter,
    );
  }
}

class HotspotShareSection extends ConsumerWidget {
  const HotspotShareSection({super.key});

  Future<void> _toggleRootShare(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final l = context.appLocalizations;
    if (!enable) {
      await app?.setRootHotspotShare(false);
      if (context.mounted) {
        ref.read(rootHotspotShareProvider.notifier).value = false;
      }
      return;
    }
    ref.read(rootHotspotShareProvider.notifier).value = true;
    final ok = await app?.setRootHotspotShare(true) ?? false;
    if (!context.mounted) return;
    if (!ok) {
      ref.read(rootHotspotShareProvider.notifier).value = false;
      dialogs.showBanner(l.hotspotRootFailed, level: BannerLevel.error);
    } else {
      dialogs.showBanner(l.hotspotRootEnabledTip);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final host = (localIp != null && localIp.isNotEmpty)
        ? localIp
        : (system.isWindows ? '192.168.137.1' : '192.168.43.1');
    final proxyAddress = '$host:$mixedPort';
    final displayedProxyAddress = hideIp
        ? '$maskedSensitiveValue:$mixedPort'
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
        if (system.isAndroid)
          ListItem.toggle(
            title: Text(l.hotspotRootShare),
            subtitle: Text(l.hotspotRootShareDesc),
            value: rootShare,
            onChanged: (value) =>
                unawaited(_toggleRootShare(context, ref, value)),
          ),
      ],
      footer: l.hotspotSectionDesc,
    );
  }
}

class NetworkListView extends StatelessWidget {
  const NetworkListView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: context.listInsets.page().copyWith(
        top: context.sectionsTopPadding,
        bottom: 16 + context.bottomInset,
      ),
      children: [
        if (system.isAndroid) const VpnSections(),
        const Optimize4gPresetSection(),
        const SecurityAndPrivacySection(),
        if (system.isAndroid || system.isDesktop) const HotspotShareSection(),
        if (system.isDesktop) const SystemProxySection(),
        const NetworkOptionsSection(),
        TunSection(
          isDesktop: system.isDesktop,
          isLinux: system.isLinux,
          isWindows: system.isWindows,
        ),
        generateSection(
          title: context.appLocalizations.outbound,
          items: outboundItems(
            isDesktop: system.isDesktop,
            isLinux: system.isLinux,
          ),
        ),
      ],
    );
  }
}
