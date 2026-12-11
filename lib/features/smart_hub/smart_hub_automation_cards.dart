import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SmartHubAutoVpnSection extends ConsumerWidget {
  const SmartHubAutoVpnSection({super.key, this.showAndroidControls});

  final bool? showAndroidControls;

  Widget _toggleTile(
    Glyph glyph,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListItem.toggle(
      leading: GlyphIcon(glyph),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible =
        showAndroidControls ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    if (!visible) return const SizedBox.shrink();

    final l = context.appLocalizations;
    final concurrency = ref.watch(mobileDelayTestConcurrencyProvider);
    final concurrencyOptions =
        mobileDelayTestConcurrencyOptions.contains(concurrency)
        ? mobileDelayTestConcurrencyOptions
        : [...mobileDelayTestConcurrencyOptions, concurrency];

    return generateSection(
      title: l.autoVpnSectionTitle,
      footer: l.autoVpnSectionDesc,
      items: [
        _toggleTile(
          AppGlyphs.bolt,
          l.autoVpnOnCellular,
          l.autoVpnOnCellularDesc,
          ref.watch(autoVpnOnCellularProvider),
          (v) => ref.read(autoVpnOnCellularProvider.notifier).value = v,
        ),
        _toggleTile(
          AppGlyphs.wifi,
          l.autoVpnOffWifi,
          l.autoVpnOffWifiDesc,
          ref.watch(autoVpnOffWifiProvider),
          (v) => ref.read(autoVpnOffWifiProvider.notifier).value = v,
        ),
        _toggleTile(
          AppGlyphs.power,
          l.autoStartOnBoot,
          l.autoStartOnBootDesc,
          ref.watch(autoStartOnBootProvider),
          (v) => ref.read(autoStartOnBootProvider.notifier).value = v,
        ),
        _toggleTile(
          AppGlyphs.verified,
          l.autoVpnTrustedWifiOnly,
          l.autoVpnTrustedWifiOnlyDesc,
          ref.watch(autoVpnTrustedWifiOnlyProvider),
          (v) => ref.read(autoVpnTrustedWifiOnlyProvider.notifier).value = v,
        ),
        _toggleTile(
          AppGlyphs.lock,
          l.autoVpnOnUntrustedWifi,
          l.autoVpnOnUntrustedWifiDesc,
          ref.watch(autoVpnOnUntrustedWifiProvider),
          (v) => ref.read(autoVpnOnUntrustedWifiProvider.notifier).value = v,
        ),
        _toggleTile(
          AppGlyphs.swap,
          l.networkAutoSwitchTitle,
          l.networkAutoSwitchDesc,
          ref.watch(autoSwitchNodeByNetworkProvider),
          (v) => ref.read(autoSwitchNodeByNetworkProvider.notifier).value = v,
        ),
        ListItem<int>.options(
          leading: const GlyphIcon(AppGlyphs.speed),
          title: Text(l.delayTestConcurrency),
          options: concurrencyOptions,
          value: concurrency,
          textBuilder: (value) => l.delayTestConcurrencySlots(value),
          onChanged: (value) {
            ref
                .read(mobileDelayTestConcurrencyProvider.notifier)
                .setConcurrency(value);
          },
        ),
      ],
    );
  }
}

class SmartHubDeviceToolsSection extends ConsumerStatefulWidget {
  const SmartHubDeviceToolsSection({super.key, this.showAndroidControls});

  final bool? showAndroidControls;

  @override
  ConsumerState<SmartHubDeviceToolsSection> createState() =>
      _SmartHubDeviceToolsSectionState();
}

class _SmartHubDeviceToolsSectionState
    extends ConsumerState<SmartHubDeviceToolsSection> {
  OemCompatInfo? _oemInfo;
  var _generatingWarp = false;
  var _pinningWidget = false;
  var _resettingCellularIp = false;

  bool get _hasAndroidControls =>
      widget.showAndroidControls ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    if (_hasAndroidControls) {
      unawaited(_loadOemInfo());
    }
  }

  Future<void> _loadOemInfo() async {
    final info = await ref
        .read(systemActionProvider.notifier)
        .getOemCompatInfo();
    if (!mounted) return;
    setState(() => _oemInfo = info);
  }

  Future<void> _generateWarpProfile() async {
    if (_generatingWarp) return;
    setState(() => _generatingWarp = true);
    try {
      await ref
          .read(profilesActionProvider.notifier)
          .addCloudflareWarpProfile();
    } finally {
      if (mounted) {
        setState(() => _generatingWarp = false);
      }
    }
  }

  Future<void> _pinHomeWidget() async {
    if (_pinningWidget) return;
    final l = context.appLocalizations;
    setState(() => _pinningWidget = true);
    try {
      final requested = await ref
          .read(systemActionProvider.notifier)
          .requestPinVpnWidget();
      if (!mounted) return;
      dialogs.showBanner(
        requested ? l.homeWidgetPinRequested : l.homeWidgetPinFallback,
        level: requested ? BannerLevel.success : BannerLevel.info,
      );
    } finally {
      if (mounted) {
        setState(() => _pinningWidget = false);
      }
    }
  }

  Future<void> _resetCellularIp() async {
    if (_resettingCellularIp) return;
    final l = context.appLocalizations;
    final confirmed = await dialogs.showMessage(
      title: l.resetCellularIpTitle,
      message: TextSpan(text: l.resetCellularIpConfirmDesc),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _resettingCellularIp = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .resetCellularIp(airplaneMode: true);
      if (!mounted) return;
      if (res.ok) {
        dialogs.showBanner(l.resetCellularIpDone, level: BannerLevel.success);
      } else if (res.needPrivilege) {
        dialogs.showBanner(
          l.resetCellularIpNeedPrivilege,
          level: BannerLevel.warning,
        );
      } else {
        dialogs.showBanner(
          res.error.isNotEmpty ? res.error : l.resetCellularIpFailed,
          level: BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _resettingCellularIp = false);
      }
    }
  }

  (String title, String desc) _oemGuideCopy(
    AppLocalizations l,
    OemCompatInfo info,
  ) {
    return switch (info.oem) {
      'xiaomi' => (l.oemXiaomiGuideTitle, l.oemXiaomiGuideDesc),
      'oppo' || 'vivo' => (l.oemOppoVivoGuideTitle, l.oemOppoVivoGuideDesc),
      'samsung' => (l.oemSamsungGuideTitle, l.oemSamsungGuideDesc),
      'huawei' => (l.oemHuaweiGuideTitle, l.oemHuaweiGuideDesc),
      'transsion' => (l.oemTranssionGuideTitle, l.oemTranssionGuideDesc),
      _ => (l.batteryUnrestrictedTitle, l.batteryUnrestrictedDesc),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final showAndroid =
        widget.showAndroidControls ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    final oem = _oemInfo;
    final oemCopy = oem == null ? null : _oemGuideCopy(l, oem);

    return generateSection(
      title: l.oemCompatSectionTitle,
      last: true,
      items: [
        ListItem(
          leading: _generatingWarp
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(AppGlyphs.cloudDownload, color: colors.primary),
          title: Text(
            _generatingWarp ? l.warpBackupGenerating : l.warpBackupTitle,
          ),
          subtitle: Text(l.warpBackupDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: _generatingWarp
              ? null
              : () => unawaited(_generateWarpProfile()),
        ),
        if (showAndroid)
          ListItem(
            leading: _pinningWidget
                ? const ActivityIndicator(size: 18)
                : const GlyphIcon(AppGlyphs.customize),
            title: Text(l.homeWidgetAddTitle),
            subtitle: Text(l.homeWidgetAddDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: _pinningWidget ? null : () => unawaited(_pinHomeWidget()),
          ),
        if (showAndroid && oem != null && oemCopy != null)
          ListItem(
            leading: GlyphIcon(
              oem.batteryUnrestricted
                  ? AppGlyphs.checkCircle
                  : AppGlyphs.warning,
              color: oem.batteryUnrestricted ? colors.success : colors.warning,
            ),
            title: Text(
              oem.batteryUnrestricted
                  ? l.oemOpenBackgroundSettings
                  : oemCopy.$1,
            ),
            subtitle: Text(oemCopy.$2),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: () => unawaited(() async {
              await ref
                  .read(systemActionProvider.notifier)
                  .openOemBackgroundSettings();
              if (mounted) await _loadOemInfo();
            }()),
          ),
        if (showAndroid)
          ListItem(
            leading: _resettingCellularIp
                ? const ActivityIndicator(size: 18)
                : GlyphIcon(AppGlyphs.refresh, color: colors.primary),
            title: Text(
              _resettingCellularIp
                  ? l.resetCellularIpRunning
                  : l.resetCellularIpTitle,
            ),
            subtitle: Text(l.resetCellularIpDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: _resettingCellularIp
                ? null
                : () => unawaited(_resetCellularIp()),
          ),
      ],
    );
  }
}
