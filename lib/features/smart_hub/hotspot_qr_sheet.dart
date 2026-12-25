import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adb_diagnostic_sheet.dart';
import 'tether_hub_extras.dart';

export 'adb_diagnostic_sheet.dart';

enum LanProxyScheme { http, socks5 }

String formatLanProxyEndpoint(
  String host,
  int port, {
  LanProxyScheme scheme = LanProxyScheme.http,
  bool authEnabled = false,
  String username = '',
  String password = '',
  bool masked = false,
  String mask = maskedSensitiveValue,
}) => formatProxyLanUrl(
  scheme: scheme == LanProxyScheme.socks5 ? 'socks5' : 'http',
  host: host,
  port: port,
  authEnabled: authEnabled,
  username: username,
  password: password,
  masked: masked,
  mask: mask,
);

Future<void> showHotspotQrSheet(
  BuildContext context, {
  String? host,
  int? port,
  LanProxyScheme initialScheme = LanProxyScheme.http,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) =>
        HotspotQrSheet(host: host, port: port, initialScheme: initialScheme),
  );
}

Future<void> showLanProxyQrSheet(
  BuildContext context, {
  required String host,
  required int port,
  LanProxyScheme initialScheme = LanProxyScheme.http,
}) {
  return showHotspotQrSheet(
    context,
    host: host,
    port: port,
    initialScheme: initialScheme,
  );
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
  });

  final String? host;
  final int? port;
  final LanProxyScheme initialScheme;

  bool get isLanProxyMode => host != null && port != null;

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
    if (!widget.isLanProxyMode && ref.read(mobileAppPluginProvider) != null) {
      _loading = true;
      unawaited(_loadSoftAp());
    }
  }

  @override
  void dispose() {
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

  Widget _buildLanQrCard(
    BuildContext context, {
    required String endpoint,
    required String displayEndpoint,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        inert: true,
        shape: AppShape.all(AppCorner.lg),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          children: [
            Center(child: QrCodeView(data: endpoint, size: 220)),
            const SizedBox(height: 12),
            Text(
              displayEndpoint,
              textAlign: TextAlign.center,
              style: AppTextStyle.headline
                  .of(context, emphasized: true)
                  .copyWith(color: colors.onSurface)
                  .toTabular,
            ),
            const SizedBox(height: 4),
            Text(
              l.tetherQrScanHint,
              textAlign: TextAlign.center,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanProxyScaffold(BuildContext context) {
    final l = context.appLocalizations;
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final auth = ref.watch(
      networkSettingProvider.select((state) => state.authentication),
    );
    final rawHost = widget.host!.trim();
    final port = widget.port!;
    final displayHost = hideIp ? IpQualityText.mask : rawHost;
    final endpoint = formatLanProxyEndpoint(
      rawHost,
      port,
      scheme: _scheme,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
    );
    final displayEndpoint = formatLanProxyEndpoint(
      rawHost,
      port,
      scheme: _scheme,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: hideIp,
      mask: IpQualityText.mask,
    );

    return Scaffold(
      title: l.tetherQrTitle,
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
                  ConnectedButtonBar<LanProxyScheme>(
                    segments: const [
                      (LanProxyScheme.http, 'HTTP'),
                      (LanProxyScheme.socks5, 'SOCKS5'),
                    ],
                    value: _scheme,
                    onChanged: (next) => setState(() => _scheme = next),
                  ),
                  _buildLanQrCard(
                    context,
                    endpoint: endpoint,
                    displayEndpoint: displayEndpoint,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: ButtonStyle.from(
                          minimumSize: const Size(64, 44),
                        ),
                        onPressed: () => unawaited(dialogs.copy(endpoint)),
                        icon: const GlyphIcon(AppGlyphs.copy, fill: 1),
                        label: Text(
                          l.tetherCopyEndpoint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  generateSection(
                    title: l.tetherEndpointSection,
                    items: [
                      ListItem(
                        title: Text(l.tetherHostIpLabel),
                        subtitle: Text(displayHost),
                        trailing: const GlyphIcon(AppGlyphs.copy),
                        onTap: () => unawaited(dialogs.copy(rawHost)),
                      ),
                      DetailRow.text(
                        title: l.tetherPortLabel,
                        value: '$port',
                        copyable: true,
                      ),
                    ],
                  ),
                  generateSection(
                    title: l.tetherGuideSection,
                    footer: l.tetherQrSameWifiNote,
                    last: true,
                    items: [
                      DetailRow.stacked(
                        title: l.tetherGuideMobileTitle,
                        value: l.tetherGuideMobileSteps(displayHost, port),
                      ),
                      DetailRow.stacked(
                        title: l.tetherGuideDesktopTitle,
                        value: l.tetherGuideDesktopSteps(displayHost, port),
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

  @override
  Widget build(BuildContext context) {
    return widget.isLanProxyMode
        ? _buildLanProxyScaffold(context)
        : _buildSoftApScaffold(context);
  }
}
