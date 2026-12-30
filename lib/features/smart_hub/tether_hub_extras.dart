import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'tether_hub_actions.dart'
    show TetherAndroidHubViewData, resolveTetherAndroidHubViewData;

String formatProxyLanUrl({
  required String scheme,
  required String host,
  required int port,
  bool authEnabled = false,
  String username = '',
  String password = '',
  bool masked = false,
  String mask = maskedSensitiveValue,
}) {
  final trimmed = host.trim();
  final bracketedHost = trimmed.contains(':') && !trimmed.startsWith('[')
      ? '[$trimmed]'
      : trimmed;
  final shownHost = masked ? mask : bracketedHost;
  if (authEnabled && username.isNotEmpty) {
    final encodedUser = Uri.encodeComponent(username);
    final creds = masked
        ? '$encodedUser:$mask'
        : '$encodedUser:${Uri.encodeComponent(password)}';
    return '$scheme://$creds@$shownHost:$port';
  }
  return '$scheme://$shownHost:$port';
}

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
    } catch (_) {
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
    final setup = ref.read(setupActionProvider.notifier);
    final prevTun = ref.read(patchClashConfigProvider).tun.enable;
    final tunDisabled = ref.read(tunDisabledThisRunProvider);
    final shouldApply =
        ref.read(initProvider) ||
        ref.read(coreStatusProvider) == CoreStatus.connected;
    var enabledTunHere = false;
    var tunApplied = false;
    Future<void> rollback({bool reApply = false}) async {
      if (!enabledTunHere) return;
      try {
        setup.setTun(false);
        if (reApply) await setup.applyProfile(force: true, silence: true);
      } catch (_) {}
    }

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
      if (!prevTun || tunDisabled) {
        setup.setTun(true);
        enabledTunHere = !prevTun;
        if (shouldApply) {
          final ok = await setup.applyProfile(force: true, silence: true);
          final failedAuth = ref.read(tunDisabledThisRunProvider);
          if (!ok || failedAuth || !mounted || seq != _seq) {
            await rollback(reApply: ok && !failedAuth);
            if (mounted && seq == _seq && !failedAuth) {
              dialogs.showBanner(
                l.winHotspotFailedTip,
                level: BannerLevel.error,
              );
            }
            return;
          }
          tunApplied = true;
        }
      }
      final started = await _backend.startHotspot();
      if (!started.active) await rollback(reApply: tunApplied);
      if (!mounted || seq != _seq) return;
      setState(() => _status = started);
      final msg = started.active
          ? l.winHotspotStartedTip(
              started.ssid.isNotEmpty ? started.ssid : 'Windows Hotspot',
            )
          : (started.error.isNotEmpty ? started.error : l.winHotspotFailedTip);
      dialogs.showBanner(
        msg,
        level: started.active ? BannerLevel.success : BannerLevel.error,
      );
    } catch (e) {
      await rollback(reApply: tunApplied);
      if (mounted && seq == _seq) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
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
            onTap: () => unawaited(
              _backend.openSettings().catchError((Object _) => false),
            ),
          ),
        ],
      ),
    );
  }
}

class TetherDesktopLanSections extends ConsumerWidget {
  const TetherDesktopLanSections({
    super.key,
    required this.loadingAddresses,
    required this.allowLan,
    required this.isVpnRunning,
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
  final bool isVpnRunning;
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
    final ready = allowLan && isVpnRunning && activeIp != null;
    final statusLabel = ready
        ? l.tetherStatusReady
        : !allowLan
        ? l.tetherStatusLanOff
        : !isVpnRunning
        ? l.tetherProxyVpnOffSubtitle(mixedPort)
        : l.tetherStatusNoIp;
    final statusColor = ready
        ? colors.success
        : (!allowLan || !isVpnRunning)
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
                  color: allowLan
                      ? (isVpnRunning ? colors.success : colors.warning)
                      : null,
                ),
          title: Text(l.allowLan),
          subtitle: Text(
            allowLan && !isVpnRunning
                ? l.tetherProxyVpnOffSubtitle(mixedPort)
                : l.tetherAllowLanDesc,
          ),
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

  Widget _buildEndpointActions(
    BuildContext context, {
    required String ip,
    required String rawEndpoint,
  }) {
    final l = context.appLocalizations;
    final style = ButtonStyle.from(minimumSize: const Size(64, 44));
    Text label(String text) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton.icon(
              style: style,
              onPressed: () => onOpenQr(ip, mixedPort),
              icon: const GlyphIcon(AppGlyphs.qrCode, fill: 1),
              label: label(l.tetherShowQrButton),
            ),
          ),
          Expanded(
            child: OutlinedButton.icon(
              style: style,
              onPressed: () => unawaited(dialogs.copy(rawEndpoint)),
              icon: const GlyphIcon(AppGlyphs.copy),
              label: label(l.tetherCopyEndpoint),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndpoint(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final auth = ref.watch(
      networkSettingProvider.select((s) => s.authentication),
    );
    final hideIp = ref.watch(appSettingProvider.select((s) => s.hideIp));
    final ip = activeIp;
    String? buildUrl({bool masked = false}) => ip == null
        ? null
        : formatProxyLanUrl(
            scheme: 'http',
            host: ip,
            port: mixedPort,
            authEnabled: auth.enable,
            username: auth.username,
            password: auth.password,
            masked: masked,
          );
    final rawEndpoint = buildUrl();
    final shownEndpoint = buildUrl(masked: hideIp);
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
            else if (ip == null || rawEndpoint == null || shownEndpoint == null)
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
                  textBuilder: (item) => hideIp ? maskedSensitiveValue : item,
                  onChanged: onSelectAddress,
                ),
              if (hideIp)
                ListItem(
                  title: Text(l.tetherHostIpLabel),
                  subtitle: const Text(maskedSensitiveValue),
                  trailing: const GlyphIcon(AppGlyphs.copy),
                  onTap: () => unawaited(dialogs.copy(ip)),
                )
              else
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
              if (hideIp)
                ListItem(
                  leading: const GlyphIcon(AppGlyphs.link),
                  title: Text(l.tetherProxyUrlLabel),
                  subtitle: Text(shownEndpoint),
                  trailing: const GlyphIcon(AppGlyphs.copy),
                  onTap: () => unawaited(dialogs.copy(rawEndpoint)),
                )
              else
                DetailRow.stacked(
                  leading: const GlyphIcon(AppGlyphs.link),
                  title: l.tetherProxyUrlLabel,
                  value: rawEndpoint,
                  copyable: true,
                ),
            ],
          ],
        ),
        if (!loadingAddresses && ip != null && rawEndpoint != null)
          _buildEndpointActions(context, ip: ip, rawEndpoint: rawEndpoint),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildOverview(context),
        if (applyError case final message?) _buildErrorBanner(context, message),
        _buildEndpoint(context, ref),
      ],
    );
  }
}

List<Widget> buildTetherDesktopSlivers({
  required WindowsHotspotBackend? backend,
  required bool loadingAddresses,
  required bool allowLan,
  required bool isVpnRunning,
  required bool applyingLan,
  required String? applyError,
  required List<String> addresses,
  required String? activeIp,
  required int mixedPort,
  required ValueChanged<bool> onToggleAllowLan,
  required ValueChanged<String> onSelectAddress,
  required void Function(String host, int port) onOpenQr,
}) => [
  TetherHubWindowsSection(backend: backend),
  TetherDesktopLanSections(
    loadingAddresses: loadingAddresses,
    allowLan: allowLan,
    isVpnRunning: isVpnRunning,
    applyingLan: applyingLan,
    applyError: applyError,
    addresses: addresses,
    activeIp: activeIp,
    mixedPort: mixedPort,
    onToggleAllowLan: onToggleAllowLan,
    onSelectAddress: onSelectAddress,
    onOpenQr: onOpenQr,
  ),
];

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
    const devOems = {'xiaomi', 'oppo', 'vivo', 'huawei'};
    const bgOems = {...devOems, 'samsung', 'transsion', 'asus'};
    final needsOemDevGuide =
        !status.effectiveRootGranted && devOems.contains(status.oem);
    final needsOemBgGuide =
        (status.oem == 'samsung' || status.oem == 'transsion') &&
        !status.batteryUnrestricted;
    final showBrandGuide = needsOemDevGuide || needsOemBgGuide;
    final showBgSettings =
        !status.batteryUnrestricted || bgOems.contains(status.oem);

    if (!showBrandGuide && status.batteryUnrestricted && !showBgSettings) {
      return const SizedBox.shrink();
    }
    final (guideTitle, guideDesc) = switch (status.oem) {
      'xiaomi' => (l.oemXiaomiGuideTitle, l.oemXiaomiGuideDesc),
      'huawei' => (l.oemHuaweiGuideTitle, l.oemHuaweiGuideDesc),
      'samsung' => (l.oemSamsungGuideTitle, l.oemSamsungGuideDesc),
      'transsion' => (l.oemTranssionGuideTitle, l.oemTranssionGuideDesc),
      _ => (l.oemOppoVivoGuideTitle, l.oemOppoVivoGuideDesc),
    };
    return Padding(
      padding: const EdgeInsets.only(top: infoSectionSpacing),
      child: generateSection(
        title: l.oemCompatSectionTitle,
        items: [
          if (showBrandGuide)
            ListItem(
              leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
              title: Text(guideTitle),
              subtitle: Text(guideDesc),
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

/// Maintains monotonic per-client online-time floors across live 1s ticks and
/// periodic native status refreshes.
class TetherClientClockTracker {
  final Map<String, int> _floorSec = {};

  static String keyOf(TetherConnectedClient client) =>
      client.mac.isNotEmpty ? client.mac.toLowerCase() : client.ip;

  int extraSecondsFor(TetherConnectedClient client, int extraSeconds) {
    final key = keyOf(client);
    final raw = client.onlineSeconds + extraSeconds;
    if (key.isEmpty) return extraSeconds;
    final prev = _floorSec[key] ?? 0;
    final eff = raw >= prev ? raw : prev;
    _floorSec[key] = eff;
    return (eff - client.onlineSeconds).clamp(0, 120);
  }

  void syncWithStatus(ShizukuTetherStatus next, {bool rootActive = false}) {
    if (!next.active && !rootActive) {
      _floorSec.clear();
      return;
    }
    final activeByKey = <String, TetherConnectedClient>{
      for (final client in next.connectedClients)
        if (keyOf(client).isNotEmpty) keyOf(client): client,
    };
    _floorSec.removeWhere((key, floorSec) {
      final c = activeByKey[key];
      return c == null || c.onlineSeconds + 5 < floorSec;
    });
  }

  static bool isOnlineNow(
    TetherConnectedClient device, {
    required ShizukuTetherStatus status,
    required bool rootActive,
  }) {
    if (!status.active && !rootActive) return false;
    final mac = device.mac.toLowerCase();
    return status.connectedClients.any(
      (c) =>
          (mac.isNotEmpty && c.mac.toLowerCase() == mac) ||
          (device.ip.isNotEmpty && c.ip == device.ip),
    );
  }
}

bool isUsableAndroidLanAddress(String raw) {
  var ip = raw.trim();
  if (ip.isEmpty || ip == '0.0.0.0') return false;
  final zoneIdx = ip.indexOf('%');
  if (zoneIdx >= 0) ip = ip.substring(0, zoneIdx);
  final parsed = InternetAddress.tryParse(ip);
  if (parsed == null ||
      parsed.type == InternetAddressType.IPv6 ||
      parsed.isLoopback ||
      parsed.isLinkLocal ||
      parsed.isMulticast) {
    return false;
  }
  final octets = parsed.rawAddress;
  if (octets.length != 4) return false;
  final a = octets[0];
  final b = octets[1];
  return a == 10 || (a == 192 && b == 168) || (a == 172 && b >= 16 && b <= 31);
}

int _lanAddressRank(String ip) => ip.startsWith('192.168.')
    ? 0
    : ip.startsWith('172.')
    ? 1
    : ip.startsWith('10.')
    ? 2
    : 3;

List<String> mergeAndroidProxyAddresses({
  required String lanGatewayIp,
  required String? localIp,
  required List<String> addresses,
}) {
  final seen = <String>{};
  final result = <String>[];
  void addIp(String? raw) {
    final ip = raw?.trim() ?? '';
    if (!isUsableAndroidLanAddress(ip) || !seen.add(ip)) return;
    result.add(ip);
  }

  addIp(lanGatewayIp);
  final validAddresses = [
    for (final ip in addresses)
      if (isUsableAndroidLanAddress(ip)) ip.trim(),
  ]..sort((a, b) => _lanAddressRank(a).compareTo(_lanAddressRank(b)));
  for (final ip in validAddresses) {
    addIp(ip);
  }
  return result;
}

List<String> normalizeLanAddressList(List<String> raw) {
  final cleaned = <String>[];
  final seen = <String>{};
  for (final item in raw) {
    final ip = item.trim();
    if (ip.isEmpty || ip == '0.0.0.0' || !seen.add(ip)) continue;
    cleaned.add(ip);
  }
  return cleaned;
}

String? retainSelectedLanAddress({
  required bool isAndroidMode,
  required String? current,
  required String lanGatewayIp,
  required String? localIp,
  required List<String> cleaned,
}) {
  if (current == null) return null;
  final validPool = isAndroidMode
      ? mergeAndroidProxyAddresses(
          lanGatewayIp: lanGatewayIp,
          localIp: localIp,
          addresses: cleaned,
        )
      : cleaned;
  return validPool.contains(current) ? current : null;
}

Future<T?> probeBridgeBounded<T>(
  Future<T> Function() call, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  try {
    return await call().timeout(timeout);
  } catch (_) {
    return null;
  }
}

bool isAndroidLanPermissionVerified({
  required bool isAndroidMode,
  required bool hasPlugin,
  required int sdkInt,
  required bool? lanGranted,
}) =>
    !isAndroidMode ||
    !hasPlugin ||
    (sdkInt > 0 && sdkInt < 37) ||
    lanGranted == true;

Future<List<String>> loadNormalizedLanAddresses(
  Future<List<String>> Function() loader,
) async {
  try {
    return normalizeLanAddressList(await loader());
  } catch (_) {
    return const [];
  }
}

int _activeSharingSheetCount = 0;
DateTime? _sharingSheetOpeningAt;

@visibleForTesting
int get activeSharingSheetCount => _activeSharingSheetCount;

@visibleForTesting
void resetSharingSheetMountStateForTest() {
  _activeSharingSheetCount = 0;
  _sharingSheetOpeningAt = null;
}

bool canOpenSharingSheet() {
  if (_activeSharingSheetCount > 0) return false;
  final openingAt = _sharingSheetOpeningAt;
  return openingAt == null ||
      DateTime.now().difference(openingAt) >= const Duration(milliseconds: 400);
}

void markSharingSheetOpening() => _sharingSheetOpeningAt = DateTime.now();

void finishSharingSheetOpenAttempt() => _sharingSheetOpeningAt = null;

void beginSharingSheetMount() {
  _activeSharingSheetCount++;
  _sharingSheetOpeningAt = null;
}

void endSharingSheetMount() {
  if (_activeSharingSheetCount > 0) _activeSharingSheetCount--;
}
