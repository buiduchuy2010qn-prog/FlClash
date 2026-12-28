import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_diagnostic_sheet.dart';
import 'lan_proxy_qr_view.dart';
import 'tether_hub_actions.dart';
import 'tether_hub_extras.dart';

export 'adb_diagnostic_sheet.dart';
export 'lan_proxy_qr_view.dart'
    show
        LanProxyQrState,
        LanProxyScheme,
        buildAndroidLanQrState,
        buildDesktopLanQrState,
        formatLanProxyEndpoint,
        scheduleLanQrStateSync;

Future<void> showHotspotQrSheet(
  BuildContext context, {
  String? host,
  int? port,
  LanProxyScheme initialScheme = LanProxyScheme.http,
  ValueListenable<LanProxyQrState>? liveLanState,
  VoidCallback? onFixLocalNetwork,
  Future<List<String>> Function()? loadLanAddresses,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => HotspotQrSheet(
      host: host,
      port: port,
      initialScheme: initialScheme,
      liveLanState: liveLanState,
      onFixLocalNetwork: onFixLocalNetwork,
      loadLanAddresses: loadLanAddresses,
    ),
  );
}

Future<void> showLanProxyQrSheet(
  BuildContext context, {
  required String host,
  required int port,
  LanProxyScheme initialScheme = LanProxyScheme.http,
  ValueListenable<LanProxyQrState>? liveLanState,
  VoidCallback? onFixLocalNetwork,
  Future<List<String>> Function()? loadLanAddresses,
}) {
  return showHotspotQrSheet(
    context,
    host: host,
    port: port,
    initialScheme: initialScheme,
    liveLanState: liveLanState,
    onFixLocalNetwork: onFixLocalNetwork,
    loadLanAddresses: loadLanAddresses,
  );
}

Future<void> openTrackedLanProxyQr(
  BuildContext context, {
  required ValueNotifier<LanProxyQrState> stateNotifier,
  required LanProxyQrState initial,
  required VoidCallback onOpen,
  required VoidCallback onClose,
  VoidCallback? onFixLocalNetwork,
}) async {
  stateNotifier.value = initial;
  onOpen();
  try {
    await showLanProxyQrSheet(
      context,
      host: initial.host,
      port: initial.port,
      liveLanState: stateNotifier,
      onFixLocalNetwork: onFixLocalNetwork,
    );
  } finally {
    onClose();
  }
}

Future<void> showAdbDiagnosticSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const AdbDiagnosticSheet(),
  );
}

class HotspotQrSheet extends ConsumerStatefulWidget {
  const HotspotQrSheet({
    super.key,
    this.host,
    this.port,
    this.initialScheme = LanProxyScheme.http,
    this.liveLanState,
    this.onFixLocalNetwork,
    this.loadLanAddresses,
  });

  final String? host;
  final int? port;
  final LanProxyScheme initialScheme;
  final ValueListenable<LanProxyQrState>? liveLanState;
  final VoidCallback? onFixLocalNetwork;
  final Future<List<String>> Function()? loadLanAddresses;

  bool get isLanProxyMode =>
      liveLanState != null || (host != null && port != null);

  @override
  ConsumerState<HotspotQrSheet> createState() => _HotspotQrSheetState();
}

class _HotspotQrSheetState extends ConsumerState<HotspotQrSheet> {
  late final ScrollController _controller;
  final _ssidController = TextEditingController();
  final _passphraseController = TextEditingController();

  late LanProxyScheme _scheme;
  SoftApConfigInfo _info = const SoftApConfigInfo.unsupported();
  var _loading = false;
  var _saving = false;
  var _hidden = false;
  var _band = 1;
  var _securityType = 1;
  var _wifi6Enabled = false;
  var _hasPassphrase = false;
  String? _error;

  late String _standaloneHost;
  late bool _standaloneHasAddress;
  var _standaloneSdkInt = 0;
  bool? _standaloneLanGranted;
  bool? _standaloneVpnReady;
  var _refreshingStandaloneLan = false;
  var _queuedStandaloneRefresh = false;
  var _standaloneRefreshEpoch = 0;
  Timer? _standaloneLanPollTimer;

  bool get _hasStandaloneLiveSource =>
      widget.loadLanAddresses != null ||
      ref.read(mobileAppPluginProvider) != null;

  void _onPassphraseChanged() {
    final nextHas = _passphraseController.text.trim().isNotEmpty;
    if (nextHas != _hasPassphrase && mounted) {
      setState(() => _hasPassphrase = nextHas);
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    _passphraseController.addListener(_onPassphraseChanged);
    _scheme = widget.initialScheme;
    _standaloneHost = widget.host?.trim() ?? '';
    _standaloneHasAddress = _standaloneHost.isNotEmpty;
    if (!widget.isLanProxyMode && ref.read(mobileAppPluginProvider) != null) {
      _loading = true;
      unawaited(_loadSoftAp());
    } else if (widget.isLanProxyMode && widget.liveLanState == null) {
      _initStandaloneLanTracking();
    }
  }

  void _initStandaloneLanTracking() {
    final hasLiveSource = _hasStandaloneLiveSource;
    if (!hasLiveSource || ref.read(mobileAppPluginProvider) == null) {
      _standaloneLanGranted = true;
      _standaloneVpnReady = true;
    }
    ref.listenManual(localIpProvider, (prev, next) {
      if (!mounted || prev == next) return;
      if (hasLiveSource) {
        unawaited(_refreshStandaloneLanState());
        return;
      }
      final trimmed = next?.trim() ?? '';
      setState(() {
        _standaloneHost = trimmed;
        _standaloneHasAddress = trimmed.isNotEmpty;
      });
    });
    if (!hasLiveSource) return;
    ref.listenManual(isStartProvider, (prev, next) {
      if (!mounted || prev == next) return;
      _standaloneRefreshEpoch++;
      if (!next) setState(() => _standaloneVpnReady = false);
      unawaited(_refreshStandaloneLanState());
    });
    ref.listenManual(appVisibleProvider, (prev, next) {
      if (prev == false && next && mounted) {
        _standaloneRefreshEpoch++;
        if (ref.read(mobileAppPluginProvider) != null &&
            (_standaloneSdkInt == 0 || _standaloneSdkInt >= 37)) {
          setState(() => _standaloneLanGranted = null);
        }
        unawaited(_refreshStandaloneLanState());
      }
    });
    unawaited(_refreshStandaloneLanState());
    _standaloneLanPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted &&
          !_refreshingStandaloneLan &&
          ref.read(appVisibleProvider)) {
        unawaited(_refreshStandaloneLanState());
      }
    });
  }

  Future<void> _refreshStandaloneLanState() async {
    if (_refreshingStandaloneLan) {
      _queuedStandaloneRefresh = true;
      return;
    }
    _refreshingStandaloneLan = true;
    final myEpoch = _standaloneRefreshEpoch;
    try {
      final plugin = ref.read(mobileAppPluginProvider);
      final isStarted = ref.read(isStartProvider);
      final shouldProbePerm =
          plugin != null && (_standaloneSdkInt == 0 || _standaloneSdkInt >= 37);
      final (statusOpt, gatewayOpt, vpnOpt, permEarly, addresses) = await (
        plugin != null
            ? probeBridgeBounded(plugin.getShizukuTetherStatus)
            : Future<ShizukuTetherStatus?>.value(null),
        plugin != null
            ? probeBridgeBounded(plugin.getHotspotLanGatewayIp)
            : Future<String?>.value(null),
        plugin != null && isStarted
            ? probeBridgeBounded(plugin.isVpnReadyForTether)
            : Future<bool?>.value(plugin == null),
        shouldProbePerm
            ? probeBridgeBounded(plugin.hasLocalNetworkPermission)
            : Future<bool?>.value(null),
        loadNormalizedLanAddresses(
          widget.loadLanAddresses ?? getLocalLanIpv4Addresses,
        ),
      ).wait;
      final sdkInt = statusOpt?.sdkInt ?? 0;
      bool? lanGranted;
      if (plugin == null || (sdkInt > 0 && sdkInt < 37)) {
        lanGranted = true;
      } else {
        final probed = shouldProbePerm
            ? permEarly
            : await probeBridgeBounded(plugin.hasLocalNetworkPermission);
        lanGranted = probed ?? (_standaloneLanGranted == false ? false : null);
      }
      if (!mounted || myEpoch != _standaloneRefreshEpoch) return;
      final merged = mergeAndroidProxyAddresses(
        lanGatewayIp: (gatewayOpt ?? '').trim(),
        localIp: ref.read(localIpProvider),
        addresses: addresses,
      );
      final nextHost = merged.contains(_standaloneHost)
          ? _standaloneHost
          : (merged.firstOrNull ?? '');
      setState(() {
        _standaloneSdkInt = sdkInt;
        _standaloneHost = nextHost;
        _standaloneHasAddress = merged.isNotEmpty;
        _standaloneLanGranted = lanGranted;
        _standaloneVpnReady = isStarted ? (vpnOpt ?? false) : false;
      });
    } finally {
      _refreshingStandaloneLan = false;
      if (_queuedStandaloneRefresh && mounted) {
        _queuedStandaloneRefresh = false;
        unawaited(_refreshStandaloneLanState());
      }
    }
  }

  Future<void> _fixStandaloneLocalNetwork() async {
    final granted = await handleLocalNetworkFix(
      plugin: ref.read(mobileAppPluginProvider),
      l: context.appLocalizations,
      isMounted: () => mounted,
    );
    if (!mounted) return;
    setState(() => _standaloneLanGranted = granted);
    if (granted) unawaited(_refreshStandaloneLanState());
  }

  @override
  void dispose() {
    _standaloneLanPollTimer?.cancel();
    _passphraseController.removeListener(_onPassphraseChanged);
    _controller.dispose();
    _ssidController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  void _syncControlsFromInfo(SoftApConfigInfo info) {
    if (info.ssid.isNotEmpty) _ssidController.text = info.ssid;
    _passphraseController.text = info.passphrase;
    _hasPassphrase = info.passphrase.trim().isNotEmpty;
    _hidden = info.hidden;
    _band = info.band >= 1 && info.band <= 4 ? info.band : 1;
    _securityType = info.securityType >= 1 && info.securityType <= 3
        ? info.securityType
        : 1;
    _wifi6Enabled = info.wifi6Enabled;
  }

  Future<void> _loadSoftAp() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final info = await plugin.getSoftApConfig();
    if (!mounted) return;
    setState(() {
      _info = info;
      _loading = false;
      _error = info.error.isNotEmpty ? info.error : null;
      _syncControlsFromInfo(info);
    });
  }

  Future<void> _saveSoftAp() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (_saving || plugin == null) return;
    final l = context.appLocalizations;
    final ssid = _ssidController.text.trim();
    final pass = _passphraseController.text.trim();
    if (ssid.isEmpty) {
      dialogs.showBanner(l.hotspotSsidEmptyError, level: BannerLevel.warning);
      return;
    }
    if (pass.isNotEmpty && (pass.length < 8 || pass.length > 63)) {
      dialogs.showBanner(
        l.hotspotPasswordMinLenError,
        level: BannerLevel.warning,
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final next = await plugin.updateSoftApConfig(
      ssid: ssid,
      passphrase: pass,
      hidden: _hidden,
      band: (_info.supports5Ghz || _info.supports6Ghz) ? _band : null,
      securityType: _info.supportsWpa3
          ? (pass.trim().isEmpty ? 0 : _securityType)
          : null,
      wifi6Enabled: _info.supportsWifi6 ? _wifi6Enabled : null,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (next.supported) {
        _info = next;
        _syncControlsFromInfo(next);
      }
      _error = next.error.isNotEmpty ? next.error : null;
    });
    if (next.ok) {
      dialogs.showBanner(l.hotspotWifiSavedTip, level: BannerLevel.success);
    } else if (next.error.isNotEmpty) {
      dialogs.showBanner(next.error, level: BannerLevel.warning);
    }
  }

  Future<void> _copyPassword() async {
    final pass = _passphraseController.text.trim();
    if (pass.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: pass));
    if (!mounted) return;
    dialogs.showBanner(
      context.appLocalizations.hotspotPasswordCopied,
      level: BannerLevel.success,
    );
  }

  String _bandLabel(AppLocalizations l, int band) => switch (band) {
    2 => l.hotspotBand5Ghz,
    3 => l.hotspotBandDual,
    4 => l.hotspotBand6Ghz,
    _ => l.hotspotBand2Ghz,
  };

  String _securityLabel(AppLocalizations l, int sec) => switch (sec) {
    2 => l.hotspotSecurityWpa2Wpa3,
    3 => l.hotspotSecurityWpa3,
    _ => l.hotspotSecurityWpa2,
  };

  String _capabilitySummaryLine() {
    final tags = <String>[
      if (_info.supports5Ghz || _info.supports6Ghz)
        switch (_info.band) {
          2 => '5 GHz',
          3 => '2.4 & 5 GHz',
          4 => '6 GHz',
          _ => '2.4 GHz',
        },
      if (_info.supportsWifi6 && _info.wifi6Enabled) 'Wi-Fi 6',
      if (_info.supportsWpa3 && _info.passphrase.isNotEmpty)
        switch (_info.securityType) {
          2 => 'WPA2/WPA3',
          3 => 'WPA3',
          _ => 'WPA2',
        },
    ];
    return tags.join(' · ');
  }

  Widget _buildSoftApQrCard(BuildContext context, String qrData) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final capLine = _capabilitySummaryLine();
    return generateSection(
      items: [
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            children: [
              Center(child: QrCodeView(data: qrData, size: 220)),
              const SizedBox(height: 12),
              Text(
                _info.ssid,
                textAlign: TextAlign.center,
                style: AppTextStyle.title3.of(context),
              ),
              if (capLine.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  capLine,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.caption1
                      .of(context, emphasized: true)
                      .copyWith(color: colors.primary),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                l.hotspotQrScanHint,
                textAlign: TextAlign.center,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (_passphraseController.text.isNotEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l.hotspotCopyPassword),
            subtitle: Text(_passphraseController.text),
            onTap: () => unawaited(_copyPassword()),
          ),
      ],
    );
  }

  Widget _buildSoftApEditor(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final bandOptions = <int>[
      1,
      if (_info.supports5Ghz) 2,
      if (_info.supportsDualBand) 3,
      if (_info.supports6Ghz) 4,
    ];
    final currentBand = bandOptions.contains(_band) ? _band : bandOptions.first;
    final currentSec = (_securityType >= 1 && _securityType <= 3)
        ? _securityType
        : 1;
    return generateSection(
      title: l.hotspotQrTitle,
      items: [
        FormRow(
          title: l.hotspotSsidLabel,
          trailing: FormRowTextField(
            controller: _ssidController,
            hintText: 'FlClash-Hotspot',
            autocorrect: false,
          ),
        ),
        FormRow(
          title: l.hotspotPasswordLabel,
          trailing: FormRowTextField(
            controller: _passphraseController,
            hintText: '12345678',
            autocorrect: false,
          ),
        ),
        if (bandOptions.length > 1)
          ListItem<int>.options(
            leading: const GlyphIcon(AppGlyphs.wifi),
            title: Text(l.hotspotBandLabel),
            options: bandOptions,
            value: currentBand,
            textBuilder: (b) => _bandLabel(l, b),
            onChanged: (next) => setState(() => _band = next),
          ),
        if (_info.supportsWpa3 && _hasPassphrase)
          ListItem<int>.options(
            leading: const GlyphIcon(AppGlyphs.lock),
            title: Text(l.hotspotSecurityLabel),
            options: const [1, 2, 3],
            value: currentSec,
            textBuilder: (s) => _securityLabel(l, s),
            onChanged: (next) => setState(() => _securityType = next),
          ),
        if (_info.supportsWifi6)
          ListItem.toggle(
            leading: const GlyphIcon(AppGlyphs.bolt),
            title: Text(l.hotspotWifi6Title),
            subtitle: Text(l.hotspotWifi6Desc),
            value: _wifi6Enabled,
            onChanged: (value) => setState(() => _wifi6Enabled = value),
          ),
        ListItem.toggle(
          title: Text(l.hotspotHiddenSsidToggle),
          value: _hidden,
          onChanged: (value) => setState(() => _hidden = value),
        ),
        if (_error != null && _error!.isNotEmpty)
          GroupedSectionItem(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              _error!,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.error),
            ),
          ),
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: ButtonStyle.from(minimumSize: const Size(64, 44)),
              onPressed: _saving ? null : () => unawaited(_saveSoftAp()),
              child: Text(
                l.hotspotSaveWifiConfig,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSoftApScaffold(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final qrData = _info.qrPayload;
    return Scaffold(
      title: l.hotspotQrTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.retry,
          isLoading: _loading,
          onPressed: _loading ? null : () => unawaited(_loadSoftAp()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  if (_loading)
                    generateSection(
                      items: [
                        ListItem(
                          leading: const ActivityIndicator(size: 18),
                          title: Text(l.hotspotQrTitle),
                        ),
                      ],
                    )
                  else if (!_info.supported)
                    generateSection(
                      items: [
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.info,
                            color: colors.warning,
                          ),
                          title: Text(l.hotspotQrTitle),
                          subtitle: Text(
                            (_error?.isNotEmpty == true)
                                ? _error!
                                : l.hotspotSoftApUnsupported,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    if (qrData.isNotEmpty) ...[
                      _buildSoftApQrCard(context, qrData),
                      const SizedBox(height: infoSectionSpacing),
                    ],
                    _buildSoftApEditor(context),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanProxyScaffold(BuildContext context) {
    final l = context.appLocalizations;
    final live = widget.liveLanState;
    final onFix =
        widget.onFixLocalNetwork ??
        () => unawaited(_fixStandaloneLocalNetwork());
    return Scaffold(
      title: l.tetherQrTitle,
      body: Builder(
        builder: (context) {
          if (live != null) {
            return ValueListenableBuilder<LanProxyQrState>(
              valueListenable: live,
              builder: (context, state, _) => LanProxyQrContent(
                controller: _controller,
                state: state,
                scheme: _scheme,
                onSchemeChanged: (next) => setState(() => _scheme = next),
                onFixLocalNetwork: onFix,
              ),
            );
          }
          final plugin = ref.watch(mobileAppPluginProvider);
          final hasLive = _hasStandaloneLiveSource;
          final allowLan = hasLive
              ? ref.watch(patchClashConfigProvider.select((s) => s.allowLan))
              : true;
          final isVpnRunning = hasLive
              ? ref.watch(isStartProvider) &&
                    (plugin == null || _standaloneVpnReady == true)
              : true;
          final lanVerified = isAndroidLanPermissionVerified(
            isAndroidMode: plugin != null,
            hasPlugin: plugin != null,
            sdkInt: _standaloneSdkInt,
            lanGranted: _standaloneLanGranted,
          );
          final standalone = LanProxyQrState(
            host: _standaloneHost,
            port:
                widget.port ??
                ref.watch(patchClashConfigProvider.select((s) => s.mixedPort)),
            allowLan: allowLan,
            isVpnRunning: isVpnRunning,
            hasDetectedAddress: _standaloneHasAddress,
            lanPermissionDenied: _standaloneLanGranted == false,
            lanPermissionVerified: lanVerified,
          );
          return LanProxyQrContent(
            controller: _controller,
            state: standalone,
            scheme: _scheme,
            onSchemeChanged: (next) => setState(() => _scheme = next),
            onFixLocalNetwork: onFix,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLanProxyMode
        ? _buildLanProxyScaffold(context)
        : _buildSoftApScaffold(context);
  }
}
