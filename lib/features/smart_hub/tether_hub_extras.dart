import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_qr_sheet.dart';

class WindowsHotspotBackend {
  const WindowsHotspotBackend({
    required this.getStatus,
    required this.startHotspot,
    required this.stopHotspot,
    required this.openSettings,
  });

  static const live = WindowsHotspotBackend(
    getStatus: WindowsHotspotHelper.getStatus,
    startHotspot: WindowsHotspotHelper.startHotspot,
    stopHotspot: WindowsHotspotHelper.stopHotspot,
    openSettings: WindowsHotspotHelper.openSettings,
  );

  final Future<WindowsHotspotStatus> Function() getStatus;
  final Future<WindowsHotspotStatus> Function() startHotspot;
  final Future<WindowsHotspotStatus> Function() stopHotspot;
  final Future<bool> Function() openSettings;
}

class TetherHubWindowsSection extends ConsumerStatefulWidget {
  const TetherHubWindowsSection({super.key, this.backend});

  final WindowsHotspotBackend? backend;

  @override
  ConsumerState<TetherHubWindowsSection> createState() =>
      _TetherHubWindowsSectionState();
}

class _TetherHubWindowsSectionState
    extends ConsumerState<TetherHubWindowsSection> {
  WindowsHotspotStatus _status = const WindowsHotspotStatus.unsupported();
  var _loading = false;
  var _toggling = false;
  var _seq = 0;

  bool get _enabled =>
      widget.backend != null ||
      (system.isWindows && !Platform.environment.containsKey('FLUTTER_TEST'));

  WindowsHotspotBackend get _backend =>
      widget.backend ?? WindowsHotspotBackend.live;

  @override
  void initState() {
    super.initState();
    if (_enabled) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (_loading || _toggling) return;
    final seq = ++_seq;
    setState(() => _loading = true);
    try {
      final next = await _backend.getStatus();
      if (mounted && seq == _seq) setState(() => _status = next);
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(bool enable) async {
    if (_toggling) return;
    final l = context.appLocalizations;
    final seq = ++_seq;
    setState(() {
      _toggling = true;
      _loading = false;
    });
    try {
      if (!enable) {
        final stopped = await _backend.stopHotspot();
        if (!mounted || seq != _seq) return;
        setState(() => _status = stopped);
        if (stopped.error.isNotEmpty) {
          dialogs.showBanner(stopped.error, level: BannerLevel.warning);
        }
        return;
      }
      if (!ref.read(patchClashConfigProvider).tun.enable) {
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(enable: true));
      }
      final started = await _backend.startHotspot();
      if (!mounted || seq != _seq) return;
      setState(() => _status = started);
      if (started.active) {
        dialogs.showBanner(
          l.winHotspotStartedTip(
            started.ssid.isNotEmpty ? started.ssid : 'Windows Hotspot',
          ),
          level: BannerLevel.success,
        );
      } else {
        dialogs.showBanner(
          started.error.isNotEmpty ? started.error : l.winHotspotFailedTip,
          level: BannerLevel.error,
        );
      }
    } finally {
      if (mounted && seq == _seq) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ssid = _status.ssid.isNotEmpty ? _status.ssid : 'Hotspot';

    return Padding(
      padding: const EdgeInsets.only(bottom: infoSectionSpacing),
      child: generateSection(
        title: l.winHotspotSectionTitle,
        items: [
          ListItem.toggle(
            leading: _toggling || _loading
                ? const ActivityIndicator(size: 18)
                : GlyphIcon(
                    _status.active ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                    color: _status.active ? colors.success : null,
                  ),
            title: Text(l.winHotspotToggleTitle),
            subtitle: Text(
              _status.active
                  ? l.winHotspotActiveDesc(
                      ssid,
                      _status.clientCount,
                      _status.maxClients,
                    )
                  : l.winHotspotToggleDesc,
            ),
            value: _status.active,
            onChanged: _toggling ? null : (value) => unawaited(_toggle(value)),
          ),
          if (_status.ssid.isNotEmpty)
            DetailRow.text(title: l.winHotspotSsidLabel, value: _status.ssid),
          DetailRow.text(
            title: l.tetherConnectedClientsTitle(_status.clientCount),
            value: '${_status.clientCount}/${_status.maxClients}',
          ),
          for (final client in _status.clients)
            DetailRow.text(
              title: client.displayName,
              value: client.mac.isNotEmpty ? client.mac : client.ip,
            ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.settings),
            title: Text(l.winHotspotOpenSettings),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: () => unawaited(_backend.openSettings()),
          ),
        ],
      ),
    );
  }
}

class TetherDesktopLanSections extends StatelessWidget {
  const TetherDesktopLanSections({
    super.key,
    required this.loadingAddresses,
    required this.allowLan,
    required this.applyingLan,
    required this.applyError,
    required this.addresses,
    required this.activeIp,
    required this.mixedPort,
    required this.onToggleAllowLan,
    required this.onSelectAddress,
    required this.onOpenQr,
  });

  final bool loadingAddresses;
  final bool allowLan;
  final bool applyingLan;
  final String? applyError;
  final List<String> addresses;
  final String? activeIp;
  final int mixedPort;
  final ValueChanged<bool> onToggleAllowLan;
  final ValueChanged<String> onSelectAddress;
  final void Function(String host, int port) onOpenQr;

  Widget _buildOverview(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ready = allowLan && activeIp != null;
    final statusLabel = ready
        ? l.tetherStatusReady
        : !allowLan
        ? l.tetherStatusLanOff
        : l.tetherStatusNoIp;
    final statusColor = ready
        ? colors.success
        : !allowLan
        ? colors.warning
        : colors.onSurfaceVariant;
    return generateSection(
      atTop: true,
      items: [
        DetailRow(
          title: l.status,
          value: loadingAddresses
              ? const SkeletonText(width: 130)
              : Text(
                  statusLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: statusColor),
                ),
        ),
        ListItem.toggle(
          leading: applyingLan
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  allowLan ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                  color: allowLan ? colors.success : null,
                ),
          title: Text(l.allowLan),
          subtitle: Text(l.tetherAllowLanDesc),
          value: allowLan,
          onChanged: applyingLan ? null : onToggleAllowLan,
        ),
      ],
    );
  }

  Widget _buildErrorBanner(BuildContext context, String message) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        isError: true,
        inert: true,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            GlyphIcon(AppGlyphs.error, color: colors.onErrorContainer),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    l.tetherAllowLanApplyErrorTitle,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(color: colors.onErrorContainer),
                  ),
                  Text(
                    message,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: colors.onErrorContainer),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEndpoint(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ip = activeIp;
    final endpoint = ip == null ? null : formatLanProxyEndpoint(ip, mixedPort);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.tetherEndpointSection,
          items: [
            if (loadingAddresses)
              DetailRow(
                title: l.tetherHostIpLabel,
                value: const SkeletonText(width: 120),
              )
            else if (ip == null || endpoint == null)
              ListItem(
                leading: GlyphIcon(AppGlyphs.wifiOff, color: colors.warning),
                title: Text(l.tetherNoLanAddressTitle),
                subtitle: Text(l.tetherNoLanAddressDesc),
              )
            else ...[
              if (addresses.length > 1)
                ListItem<String>.options(
                  leading: const GlyphIcon(AppGlyphs.wifi),
                  title: Text(l.tetherInterfaceIpLabel),
                  options: addresses,
                  value: ip,
                  textBuilder: (item) => item,
                  onChanged: onSelectAddress,
                ),
              DetailRow.text(
                title: l.tetherHostIpLabel,
                value: ip,
                copyable: true,
              ),
              DetailRow.text(
                title: l.tetherPortLabel,
                value: '$mixedPort',
                copyable: true,
              ),
              DetailRow.stacked(
                leading: const GlyphIcon(AppGlyphs.link),
                title: l.tetherProxyUrlLabel,
                value: endpoint,
                copyable: true,
              ),
            ],
          ],
        ),
        if (!loadingAddresses && ip != null && endpoint != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                    onPressed: () => onOpenQr(ip, mixedPort),
                    icon: const GlyphIcon(AppGlyphs.qrCode, fill: 1),
                    label: Text(
                      l.tetherShowQrButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                    onPressed: () => unawaited(dialogs.copy(endpoint)),
                    icon: const GlyphIcon(AppGlyphs.copy),
                    label: Text(
                      l.tetherCopyEndpoint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildOverview(context),
        if (applyError case final message?) _buildErrorBanner(context, message),
        _buildEndpoint(context),
        generateSection(
          title: l.tetherRoadmapSection,
          last: true,
          items: [
            ListItem(
              leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
              title: Text(l.tetherPhase2InfoTitle),
              subtitle: Text(l.tetherPhase2InfoDesc),
            ),
          ],
        ),
      ],
    );
  }
}

class TetherOemCompatSection extends StatelessWidget {
  const TetherOemCompatSection({
    super.key,
    required this.status,
    required this.onOpenDeveloperOptions,
    required this.onRequestUnrestrictedBattery,
    required this.onOpenOemBackgroundSettings,
  });

  final ShizukuTetherStatus status;
  final VoidCallback onOpenDeveloperOptions;
  final VoidCallback onRequestUnrestrictedBattery;
  final VoidCallback onOpenOemBackgroundSettings;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final needsOemDevGuide =
        !status.rootAvailable &&
        (status.oem == 'xiaomi' ||
            status.oem == 'oppo' ||
            status.oem == 'vivo' ||
            status.oem == 'huawei');
    final needsOemBgGuide =
        (status.oem == 'samsung' || status.oem == 'transsion') &&
        !status.batteryUnrestricted;
    final showBrandGuide = needsOemDevGuide || needsOemBgGuide;
    final showBgSettings =
        !status.batteryUnrestricted ||
        status.oem == 'xiaomi' ||
        status.oem == 'oppo' ||
        status.oem == 'vivo' ||
        status.oem == 'samsung' ||
        status.oem == 'huawei' ||
        status.oem == 'transsion' ||
        status.oem == 'asus';

    if (!showBrandGuide && status.batteryUnrestricted && !showBgSettings) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: infoSectionSpacing),
      child: generateSection(
        title: l.oemCompatSectionTitle,
        items: [
          if (showBrandGuide)
            ListItem(
              leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
              title: Text(switch (status.oem) {
                'xiaomi' => l.oemXiaomiGuideTitle,
                'huawei' => l.oemHuaweiGuideTitle,
                'samsung' => l.oemSamsungGuideTitle,
                'transsion' => l.oemTranssionGuideTitle,
                _ => l.oemOppoVivoGuideTitle,
              }),
              subtitle: Text(switch (status.oem) {
                'xiaomi' => l.oemXiaomiGuideDesc,
                'huawei' => l.oemHuaweiGuideDesc,
                'samsung' => l.oemSamsungGuideDesc,
                'transsion' => l.oemTranssionGuideDesc,
                _ => l.oemOppoVivoGuideDesc,
              }),
            ),
          if (needsOemDevGuide)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.settings),
              title: Text(l.oemOpenDeveloperOptions),
              trailing: const GlyphIcon(AppGlyphs.openExternal),
              onTap: onOpenDeveloperOptions,
            ),
          if (!status.batteryUnrestricted)
            ListItem(
              leading: GlyphIcon(AppGlyphs.bolt, color: colors.primary),
              title: Text(l.batteryUnrestrictedTitle),
              subtitle: Text(l.batteryUnrestrictedDesc),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: onRequestUnrestrictedBattery,
            ),
          if (showBgSettings)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.settings),
              title: Text(l.oemOpenBackgroundSettings),
              trailing: const GlyphIcon(AppGlyphs.openExternal),
              onTap: onOpenOemBackgroundSettings,
            ),
        ],
      ),
    );
  }
}

class TetherBankProxySection extends StatelessWidget {
  const TetherBankProxySection({
    super.key,
    required this.allowLan,
    required this.applyingLan,
    required this.applyError,
    required this.host,
    required this.mixedPort,
    required this.hideIp,
    required this.bankPrivacy,
    required this.onToggleAllowLan,
    required this.onOpenSystemTethering,
    required this.onHideDebugNow,
  });

  final bool allowLan;
  final bool applyingLan;
  final String? applyError;
  final String host;
  final int mixedPort;
  final bool hideIp;
  final BankPrivacyStatus? bankPrivacy;
  final ValueChanged<bool> onToggleAllowLan;
  final VoidCallback onOpenSystemTethering;
  final VoidCallback onHideDebugNow;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final proxyAddress = '$host:$mixedPort';
    final displayedProxyAddress = hideIp
        ? '$maskedSensitiveValue:$mixedPort'
        : proxyAddress;
    return generateSection(
      title: l.tetherBankProxySection,
      items: [
        ListItem.toggle(
          leading: applyingLan
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.wifi,
                  color: allowLan ? colors.success : colors.primary,
                ),
          title: Text(l.tetherBankProxyToggleTitle),
          subtitle: Text(l.tetherBankProxyToggleDesc),
          value: allowLan,
          onChanged: applyingLan ? null : onToggleAllowLan,
        ),
        if (applyError case final error?)
          ListItem(
            leading: GlyphIcon(AppGlyphs.error, color: colors.error),
            title: Text(l.tetherAllowLanApplyErrorTitle),
            subtitle: Text(error),
          ),
        if (allowLan) ...[
          ListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l.hotspotProxyAddress),
            subtitle: Text(displayedProxyAddress),
            trailing: const GlyphIcon(AppGlyphs.copy),
            onTap: () => unawaited(() async {
              await Clipboard.setData(ClipboardData(text: proxyAddress));
              if (!context.mounted) return;
              dialogs.showBanner(
                l.hotspotCopiedTip(displayedProxyAddress),
                level: BannerLevel.success,
              );
            }()),
          ),
          ListItem(
            leading: GlyphIcon(AppGlyphs.qrCode, color: colors.primary),
            title: Text(l.tetherShowQrButton),
            subtitle: Text(displayedProxyAddress),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(
              showLanProxyQrSheet(context, host: host, port: mixedPort),
            ),
          ),
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.tetherBankProxyGuideTitle),
            subtitle: Text(l.tetherBankProxyGuideDesc(displayedProxyAddress)),
          ),
        ],
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.tetherBankProxyOpenSystemHotspot),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenSystemTethering,
        ),
        if (allowLan && bankPrivacy?.usbDebuggingEnabled == true)
          ListItem(
            leading: GlyphIcon(AppGlyphs.lock, color: colors.primary),
            title: Text(l.tetherBankProxyHideDebugNow),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: onHideDebugNow,
          ),
      ],
    );
  }
}

class TetherFallbackSection extends StatelessWidget {
  const TetherFallbackSection({
    super.key,
    required this.status,
    required this.rootShare,
    required this.busyRoot,
    required this.onRequestShizukuPermission,
    required this.onOpenShizukuApp,
    required this.onToggleRootHotspot,
  });

  final ShizukuTetherStatus status;
  final bool rootShare;
  final bool busyRoot;
  final VoidCallback onRequestShizukuPermission;
  final VoidCallback onOpenShizukuApp;
  final ValueChanged<bool> onToggleRootHotspot;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final (shizukuLabel, shizukuColor) = switch (status.state) {
      ShizukuState.notInstalled => (
        l.shizukuStateNotInstalled,
        colors.onSurfaceVariant,
      ),
      ShizukuState.notRunning => (l.shizukuStateNotRunning, colors.warning),
      ShizukuState.noPermission => (l.shizukuStateNoPermission, colors.warning),
      ShizukuState.ready => (l.shizukuStateReady, colors.primary),
      ShizukuState.active => (l.shizukuStateActive, colors.success),
    };
    return generateSection(
      title: l.tetherFallbackSection,
      last: true,
      items: [
        if (status.shizukuInstalled) ...[
          DetailRow(
            title: l.tetherBackendShizuku,
            value: Text(
              shizukuLabel,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: shizukuColor),
            ),
          ),
          if (status.state == ShizukuState.noPermission)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.verified),
              title: Text(l.shizukuRequestPermission),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: onRequestShizukuPermission,
            ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.openExternal),
            title: Text(l.shizukuOpenApp),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: onOpenShizukuApp,
          ),
        ] else
          ListItem(
            title: Text(l.tetherBackendShizuku),
            subtitle: Text(l.shizukuOptionalNote),
          ),
        ListItem.toggle(
          leading: busyRoot
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.bolt,
                  color: rootShare ? colors.success : null,
                ),
          title: Text(l.hotspotRootShare),
          subtitle: Text(l.hotspotRootShareDesc),
          value: rootShare,
          onChanged: busyRoot ? null : onToggleRootHotspot,
        ),
      ],
      footer: l.hotspotSectionDesc,
    );
  }
}
