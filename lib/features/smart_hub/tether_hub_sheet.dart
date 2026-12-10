import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_qr_sheet.dart';
import 'tether_hub_extras.dart';

typedef LanAddressesLoader = Future<List<String>> Function();

Future<void> showTetherHubSheet(
  BuildContext context, {
  LanAddressesLoader? loadLanAddresses,
  bool? showAndroidControls,
  WindowsHotspotBackend? windowsHotspotBackend,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => TetherHubSheet(
      loadLanAddresses: loadLanAddresses,
      showAndroidControls: showAndroidControls,
      windowsHotspotBackend: windowsHotspotBackend,
    ),
  );
}

class TetherHubSheet extends ConsumerStatefulWidget {
  const TetherHubSheet({
    super.key,
    this.loadLanAddresses,
    this.showAndroidControls,
    this.windowsHotspotBackend,
  });

  final LanAddressesLoader? loadLanAddresses;
  final bool? showAndroidControls;
  final WindowsHotspotBackend? windowsHotspotBackend;

  @override
  ConsumerState<TetherHubSheet> createState() => _TetherHubSheetState();
}

class _TetherHubSheetState extends ConsumerState<TetherHubSheet> {
  late final ScrollController _controller;
  List<String> _addresses = const [];
  String? _selectedAddress;
  var _loadingAddresses = true;
  var _applyingLan = false;
  String? _applyError;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    unawaited(_refreshAddresses());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshAddresses({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() => _loadingAddresses = true);
    }
    final loader = widget.loadLanAddresses ?? getLocalLanIpv4Addresses;
    List<String> raw;
    try {
      raw = await loader();
    } catch (_) {
      raw = const [];
    }
    if (!mounted) return;
    final cleaned = <String>[];
    final seen = <String>{};
    for (final item in raw) {
      final ip = item.trim();
      if (ip.isEmpty || ip == '0.0.0.0' || !seen.add(ip)) {
        continue;
      }
      cleaned.add(ip);
    }
    final current = _selectedAddress;
    final nextSelected = (current != null && cleaned.contains(current))
        ? current
        : cleaned.firstOrNull;
    setState(() {
      _addresses = cleaned;
      _selectedAddress = nextSelected;
      _loadingAddresses = false;
    });
  }

  Future<void> _toggleAllowLan(bool enable) async {
    if (_applyingLan) return;
    final l = context.appLocalizations;
    final configNotifier = ref.read(patchClashConfigProvider.notifier);
    final setupNotifier = ref.read(setupActionProvider.notifier);
    final previous = ref.read(patchClashConfigProvider).allowLan;
    void rollback() {
      if (configNotifier.isMounted) {
        configNotifier.update((state) => state.copyWith(allowLan: previous));
      }
    }

    setState(() {
      _applyingLan = true;
      _applyError = null;
    });
    try {
      configNotifier.update((state) => state.copyWith(allowLan: enable));
      final applied = await setupNotifier.applyProfile(
        force: true,
        silence: true,
      );
      if (!applied) {
        rollback();
        if (!mounted) return;
        setState(() => _applyError = l.tetherAllowLanApplyError);
        return;
      }
      if (!mounted) return;
      dialogs.showBanner(
        enable ? l.tetherAllowLanEnabledTip : l.tetherAllowLanDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } catch (error) {
      rollback();
      if (!mounted) return;
      final detail = compactError(error);
      final message = detail.isEmpty ? l.tetherAllowLanApplyError : detail;
      setState(() => _applyError = message);
    } finally {
      if (mounted) {
        setState(() => _applyingLan = false);
      }
    }
  }

  void _openQr(String host, int port) {
    unawaited(showHotspotQrSheet(context, host: host, port: port));
  }

  Widget _buildOverviewSection(
    BuildContext context, {
    required bool allowLan,
    required String? activeIp,
  }) {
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
          value: _loadingAddresses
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
          leading: _applyingLan
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  allowLan ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                  color: allowLan ? colors.success : null,
                ),
          title: Text(l.allowLan),
          subtitle: Text(l.tetherAllowLanDesc),
          value: allowLan,
          onChanged: _applyingLan
              ? null
              : (value) => unawaited(_toggleAllowLan(value)),
        ),
      ],
    );
  }

  Widget _buildApplyErrorBanner(BuildContext context, String message) {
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

  Widget _buildEndpointSection(
    BuildContext context, {
    required String? activeIp,
    required int mixedPort,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final endpoint = activeIp == null
        ? null
        : formatLanProxyEndpoint(activeIp, mixedPort);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.tetherEndpointSection,
          items: [
            if (_loadingAddresses)
              DetailRow(
                title: l.tetherHostIpLabel,
                value: const SkeletonText(width: 120),
              )
            else if (activeIp == null || endpoint == null)
              ListItem(
                leading: GlyphIcon(AppGlyphs.wifiOff, color: colors.warning),
                title: Text(l.tetherNoLanAddressTitle),
                subtitle: Text(l.tetherNoLanAddressDesc),
              )
            else ...[
              if (_addresses.length > 1)
                ListItem<String>.options(
                  leading: const GlyphIcon(AppGlyphs.wifi),
                  title: Text(l.tetherInterfaceIpLabel),
                  options: _addresses,
                  value: activeIp,
                  textBuilder: (ip) => ip,
                  onChanged: (ip) => setState(() => _selectedAddress = ip),
                ),
              DetailRow.text(
                title: l.tetherHostIpLabel,
                value: activeIp,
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
        if (!_loadingAddresses && activeIp != null && endpoint != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                    onPressed: () => _openQr(activeIp, mixedPort),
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

  Widget _buildRoadmapSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.tetherRoadmapSection,
      last: true,
      items: [
        ListItem(
          leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
          title: Text(l.tetherPhase2InfoTitle),
          subtitle: Text(l.tetherPhase2InfoDesc),
        ),
      ],
    );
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
    final activeIp = _selectedAddress ?? _addresses.firstOrNull;
    final applyError = _applyError;

    return Scaffold(
      title: l.tetherHubTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.tetherRefreshIp,
          isLoading: _loadingAddresses,
          onPressed: _loadingAddresses
              ? null
              : () => unawaited(_refreshAddresses(showLoading: true)),
        ),
      ],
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
                  _buildOverviewSection(
                    context,
                    allowLan: allowLan,
                    activeIp: activeIp,
                  ),
                  if (applyError != null)
                    _buildApplyErrorBanner(context, applyError),
                  _buildEndpointSection(
                    context,
                    activeIp: activeIp,
                    mixedPort: mixedPort,
                  ),
                  TetherHubAndroidSection(
                    showAndroidControls: widget.showAndroidControls,
                  ),
                  TetherHubWindowsSection(
                    backend: widget.windowsHotspotBackend,
                  ),
                  _buildRoadmapSection(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
