import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hotspot_qr_sheet.dart';
import 'privilege_overview_section.dart';
import 'tether_hub_extras.dart';

enum _ProxyClientPlatform { ios, android, desktop, apps }

/// Block 2 of the redesigned Sharing Hub: shows contextual permission status,
/// inline step-by-step instructions, and 1-tap grant actions for the currently
/// selected mode (ADB/Shizuku, Root, or Proxy LAN client setup).
class TetherContextualGuideCard extends ConsumerStatefulWidget {
  const TetherContextualGuideCard({
    super.key,
    required this.shareMode,
    required this.status,
    required this.pairingStatus,
    required this.hasRoot,
    required this.checkingRoot,
    this.loadingStatus = false,
    required this.proxyHost,
    required this.mixedPort,
    required this.hideIp,
    required this.onSelectMode,
    required this.onPairingStatusChanged,
    required this.onRefreshStatus,
    required this.onToggleTcpMode,
    required this.onRequestShizukuPermission,
    required this.onOpenShizukuApp,
    required this.onCheckRoot,
    required this.onOpenFullPermissions,
    required this.onOpenSystemTethering,
  });

  final TetherShareMode shareMode;
  final ShizukuTetherStatus status;
  final AdbPairingStatus pairingStatus;
  final bool hasRoot;
  final bool checkingRoot;
  final bool loadingStatus;
  final String proxyHost;
  final int mixedPort;
  final bool hideIp;
  final ValueChanged<TetherShareMode> onSelectMode;
  final ValueChanged<AdbPairingStatus> onPairingStatusChanged;
  final Future<void> Function() onRefreshStatus;
  final ValueChanged<bool> onToggleTcpMode;
  final VoidCallback onRequestShizukuPermission;
  final VoidCallback onOpenShizukuApp;
  final VoidCallback onCheckRoot;
  final VoidCallback onOpenFullPermissions;
  final VoidCallback onOpenSystemTethering;

  @override
  ConsumerState<TetherContextualGuideCard> createState() =>
      _TetherContextualGuideCardState();
}

class _TetherContextualGuideCardState
    extends ConsumerState<TetherContextualGuideCard> {
  late final TextEditingController _codeController;
  late final TextEditingController _hostController;
  late final TextEditingController _portController;

  var _pairing = false;
  var _showManualPair = false;
  String? _pairFeedback;
  var _proxyGuideExpanded = true;
  var _proxyPlatform = _ProxyClientPlatform.ios;

  @override
  void initState() {
    super.initState();
    final discoveredHost = widget.pairingStatus.discoveredHost.trim();
    final discoveredPort = widget.pairingStatus.hasDiscoveredPort
        ? '${widget.pairingStatus.discoveredPort}'
        : '';
    _codeController = TextEditingController();
    _hostController = TextEditingController(
      text: discoveredHost.isNotEmpty ? discoveredHost : '127.0.0.1',
    );
    _portController = TextEditingController(text: discoveredPort);
  }

  @override
  void didUpdateWidget(covariant TetherContextualGuideCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.pairingStatus;
    if (next.hasDiscoveredPort &&
        (next.discoveredPort != oldWidget.pairingStatus.discoveredPort ||
            next.discoveredHost != oldWidget.pairingStatus.discoveredHost)) {
      final hostText = _hostController.text.trim();
      if ((hostText.isEmpty || hostText == '127.0.0.1') &&
          next.discoveredHost.isNotEmpty) {
        _hostController.text = next.discoveredHost;
      }
      if (_portController.text.trim().isEmpty) {
        _portController.text = '${next.discoveredPort}';
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _togglePairingNotification() async {
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    if (widget.pairingStatus.pairingServiceRunning) {
      await actions.cancelAdbPairing();
      if (mounted) await widget.onRefreshStatus();
      return;
    }
    final res = await actions.startAdbPairing();
    if (!mounted) return;
    widget.onPairingStatusChanged(res);
    if (res.hasDiscoveredPort) {
      final host = res.discoveredHost.isNotEmpty
          ? res.discoveredHost
          : '127.0.0.1';
      _hostController.text = host;
      _portController.text = '${res.discoveredPort}';
      dialogs.showBanner(
        l.adbPairNotificationDetected(host, res.discoveredPort),
        level: BannerLevel.success,
      );
    } else if (res.shown) {
      dialogs.showBanner(l.adbPairNotificationShown);
    }
  }

  Future<void> _submitManualPair() async {
    final l = context.appLocalizations;
    final code = _codeController.text.trim();
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => _pairFeedback = l.adbPairInvalidCode);
      return;
    }
    final actions = ref.read(systemActionProvider.notifier);
    setState(() {
      _pairing = true;
      _pairFeedback = null;
    });
    try {
      final res = await actions.submitAdbPairingCode(
        code: code,
        host: _hostController.text.trim().isEmpty
            ? null
            : _hostController.text.trim(),
        port: int.tryParse(_portController.text.trim()),
      );
      if (!mounted) return;
      setState(() {
        _pairFeedback = res.message.isNotEmpty ? res.message : null;
      });
      if (res.status case final updated?) {
        widget.onPairingStatusChanged(updated);
      }
      if (res.message.isNotEmpty) {
        dialogs.showBanner(
          res.message,
          level: res.ok ? BannerLevel.success : BannerLevel.error,
        );
      }
      if (res.ok) {
        _codeController.clear();
        await widget.onRefreshStatus();
      }
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  List<Widget> _buildManualPairForm(BuildContext context) {
    final l = context.appLocalizations;
    return [
      FormRow(
        title: l.adbPairCodeLabel,
        trailing: FormRowTextField(
          controller: _codeController,
          hintText: '123456',
          keyboardType: TextInputType.number,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
        ),
      ),
      FormRow(
        title: l.adbPairHostLabel,
        trailing: FormRowTextField(
          controller: _hostController,
          hintText: '192.168.1.x',
          autocorrect: false,
          textInputAction: TextInputAction.next,
        ),
      ),
      FormRow(
        title: l.adbPairPortLabel,
        trailing: FormRowTextField(
          controller: _portController,
          hintText: '37123',
          keyboardType: TextInputType.number,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          onFieldSubmitted: (_) => unawaited(_submitManualPair()),
        ),
      ),
      if (_pairFeedback != null)
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(_pairFeedback!, style: AppTextStyle.caption1.of(context)),
        ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: _pairing ? null : () => unawaited(_submitManualPair()),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_pairing)
                  const ActivityIndicator(size: 16)
                else
                  const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l.adbPairSubmit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildAdbLockedGuide(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final actions = ref.read(systemActionProvider.notifier);
    final status = widget.status;
    final runningNotif = widget.pairingStatus.pairingServiceRunning;
    final pairedReconnectable = isAdbPairedButDisconnected(
      status,
      hasRoot: widget.hasRoot,
    );
    return generateSection(
      title: l.tetherGuideAdbTitle,
      items: [
        if (pairedReconnectable)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
            title: Text(l.adbPairedReconnectStatus),
            subtitle: Text(l.tetherGuideAdbPairedDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: widget.onOpenFullPermissions,
          )
        else
          ListItem(
            leading: GlyphIcon(AppGlyphs.key, color: colors.warning),
            title: Text(l.tetherGuideAdbLockedTitle),
            subtitle: Text(l.tetherGuideAdbSteps),
          ),
        if (status.lastError.isNotEmpty)
          DetailRow(
            title: l.error,
            value: Text(
              status.lastError,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.error),
            ),
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.adbPairOpenSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(actions.openWirelessDebuggingSettings()),
        ),
        ListItem(
          leading: GlyphIcon(
            runningNotif ? AppGlyphs.close : AppGlyphs.bolt,
            color: runningNotif ? colors.warning : colors.primary,
          ),
          title: Text(
            runningNotif
                ? l.adbPairNotificationShown
                : l.adbPairShowNotification,
          ),
          subtitle: Text(l.adbPairSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(_togglePairingNotification()),
        ),
        ListItem.toggle(
          title: Text(l.adbPairManualToggle),
          value: _showManualPair,
          onChanged: (v) => setState(() => _showManualPair = v),
        ),
        if (_showManualPair) ..._buildManualPairForm(context),
        ListItem.toggle(
          title: Text(l.adbTcpModeTitle),
          subtitle: Text(l.adbTcpModeDesc),
          value: status.adbTcpMode,
          onChanged: widget.onToggleTcpMode,
        ),
        if (status.shizukuInstalled)
          ListItem(
            leading: GlyphIcon(
              status.state == ShizukuState.noPermission
                  ? AppGlyphs.verified
                  : AppGlyphs.openExternal,
              color: colors.primary,
            ),
            title: Text(
              status.state == ShizukuState.noPermission
                  ? l.shizukuRequestPermission
                  : l.shizukuOpenApp,
            ),
            subtitle: Text(l.tetherBackendShizuku),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: status.state == ShizukuState.noPermission
                ? widget.onRequestShizukuPermission
                : widget.onOpenShizukuApp,
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.radar),
          title: Text(l.adbDiagTitle),
          subtitle: Text(l.adbDiagDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showAdbDiagnosticSheet(context)),
        ),
      ],
    );
  }

  Widget _buildAdbGuide(BuildContext context, TetherModeAccess access) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final status = widget.status;
    final actions = ref.read(systemActionProvider.notifier);
    if (access.readiness == TetherModeReadiness.unsupportedSdk) {
      return generateSection(
        title: l.tetherGuideReadyTitle,
        items: [
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
            title: Text(l.tetherGuideLegacyTitle),
            subtitle: Text(l.tetherGuideLegacyDesc),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.bolt),
            title: Text(l.tetherGuideSwitchToRoot),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => widget.onSelectMode(TetherShareMode.rootIptables),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.link),
            title: Text(l.tetherGuideSwitchToProxy),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => widget.onSelectMode(TetherShareMode.proxyLan),
          ),
        ],
      );
    }

    if (access.isReady) {
      final isAdbDisconnectedButPaired =
          status.privilegeMode == 'adb' &&
          !status.effectiveAdbConnected &&
          status.adbPaired;
      final backend = resolveActiveTetherBackendLabel(
        l,
        status: status,
        access: access,
      );
      return generateSection(
        title: l.tetherGuideReadyTitle,
        items: [
          ListItem(
            leading: GlyphIcon(
              isAdbDisconnectedButPaired
                  ? AppGlyphs.info
                  : AppGlyphs.checkCircle,
              color: isAdbDisconnectedButPaired
                  ? colors.warning
                  : colors.success,
            ),
            title: Text(
              isAdbDisconnectedButPaired
                  ? l.adbPairedReconnectStatus
                  : l.tetherGuideAdbReadyBadge(backend),
            ),
            subtitle: Text(
              isAdbDisconnectedButPaired
                  ? l.tetherGuideAdbPairedDesc
                  : l.tetherGuideAdbManage,
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: widget.onOpenFullPermissions,
          ),
          if (!widget.hasRoot &&
              status.adbTcpMode &&
              !status.usbDebuggingEnabled)
            ListItem(
              leading: GlyphIcon(AppGlyphs.info, color: colors.warning),
              title: Text(l.adbUsbDebugOfflineWarnTitle),
              subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
              trailing: const GlyphIcon(AppGlyphs.openExternal),
              onTap: () => unawaited(actions.openDeveloperOptions()),
            ),
        ],
      );
    }

    return _buildAdbLockedGuide(context);
  }

  Widget _buildRootGuide(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (!widget.hasRoot) {
      return generateSection(
        title: l.tetherGuideRootTitle,
        items: [
          ListItem(
            leading: GlyphIcon(AppGlyphs.lock, color: colors.warning),
            title: Text(l.tetherGuideRootLockedTitle),
            subtitle: Text(l.tetherGuideRootSteps),
          ),
          GroupedSectionItem(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                onPressed: widget.checkingRoot ? null : widget.onCheckRoot,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.checkingRoot)
                      const ActivityIndicator(size: 16)
                    else
                      const GlyphIcon(AppGlyphs.verified, fill: 1),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l.tetherGuideRootRequestBtn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final supportsTesttun =
        widget.status.sdkInt == 0 || widget.status.sdkInt >= 30;
    return generateSection(
      title: l.tetherGuideReadyTitle,
      items: [
        ListItem(
          leading: GlyphIcon(AppGlyphs.verified, color: colors.success),
          title: Text(l.tetherGuideRootReadyTitle),
          subtitle: Text(l.tetherGuideAdbManage),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: widget.onOpenFullPermissions,
        ),
        if (supportsTesttun)
          ListItem<TetherShareMode>.options(
            leading: const GlyphIcon(AppGlyphs.sliders),
            title: Text(l.tetherGuideRootEngineTitle),
            subtitle: Text(l.tetherGuideRootEngineIptables),
            options: const [
              TetherShareMode.autoTesttun,
              TetherShareMode.rootIptables,
            ],
            value: TetherShareMode.rootIptables,
            textBuilder: (m) => m == TetherShareMode.autoTesttun
                ? l.tetherGuideRootEngineAutoShort
                : l.tetherGuideRootEngineIptablesShort,
            onChanged: widget.onSelectMode,
          ),
      ],
    );
  }

  Widget _buildProxyGuide(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final auth = ref.watch(
      networkSettingProvider.select((state) => state.authentication),
    );
    final rawHost = widget.proxyHost.trim();
    final hasHost = rawHost.isNotEmpty;
    final guideHost = hasHost ? rawHost : l.tetherProxyWaitIpGuideHint;
    final shownHost = widget.hideIp
        ? maskedSensitiveValue
        : (hasHost && rawHost.contains(':') && !rawHost.startsWith('[')
              ? '[$rawHost]'
              : guideHost);
    final httpUrl = hasHost
        ? formatProxyLanUrl(
            scheme: 'http',
            host: rawHost,
            port: widget.mixedPort,
            authEnabled: auth.enable,
            username: auth.username,
            password: auth.password,
            masked: widget.hideIp,
          )
        : 'http://$shownHost:${widget.mixedPort}';
    final socksUrl = hasHost
        ? formatProxyLanUrl(
            scheme: 'socks5',
            host: rawHost,
            port: widget.mixedPort,
            authEnabled: auth.enable,
            username: auth.username,
            password: auth.password,
            masked: widget.hideIp,
          )
        : 'socks5://$shownHost:${widget.mixedPort}';
    final stepText = switch (_proxyPlatform) {
      _ProxyClientPlatform.ios => l.tetherProxyStepsIos(
        shownHost,
        widget.mixedPort,
      ),
      _ProxyClientPlatform.android => l.tetherProxyStepsAndroid(
        shownHost,
        widget.mixedPort,
      ),
      _ProxyClientPlatform.desktop => l.tetherProxyStepsDesktop(
        shownHost,
        widget.mixedPort,
        httpUrl,
      ),
      _ProxyClientPlatform.apps => l.tetherProxyStepsApps(
        widget.mixedPort,
        httpUrl,
        socksUrl,
      ),
    };
    return generateSection(
      title: l.tetherProxyGuideTitle,
      items: [
        ListItem(
          leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
          title: Text(l.tetherProxyGuideTitle),
          subtitle: Text(l.tetherProxyGuideShow),
          trailing: GlyphIcon(
            _proxyGuideExpanded ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
          ),
          onTap: () =>
              setState(() => _proxyGuideExpanded = !_proxyGuideExpanded),
        ),
        if (_proxyGuideExpanded) ...[
          ListItem(
            title: Text(l.tetherProxyGuidePrepSteps),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: widget.onOpenSystemTethering,
          ),
          ListItem<_ProxyClientPlatform>.options(
            leading: const GlyphIcon(AppGlyphs.devices),
            title: Text(switch (_proxyPlatform) {
              _ProxyClientPlatform.ios => l.tetherProxyPlatformIos,
              _ProxyClientPlatform.android => l.tetherProxyPlatformAndroid,
              _ProxyClientPlatform.desktop => l.tetherProxyPlatformDesktop,
              _ProxyClientPlatform.apps => l.tetherProxyPlatformApps,
            }),
            subtitle: Text(stepText),
            options: _ProxyClientPlatform.values,
            value: _proxyPlatform,
            textBuilder: (p) => switch (p) {
              _ProxyClientPlatform.ios => l.tetherProxyPlatformIos,
              _ProxyClientPlatform.android => l.tetherProxyPlatformAndroid,
              _ProxyClientPlatform.desktop => l.tetherProxyPlatformDesktop,
              _ProxyClientPlatform.apps => l.tetherProxyPlatformApps,
            },
            onChanged: (p) => setState(() => _proxyPlatform = p),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loadingStatus) {
      return generateSection(
        items: [
          ListItem(
            leading: const ActivityIndicator(size: 18),
            title: Text(context.appLocalizations.tetherHubTitle),
          ),
        ],
      );
    }
    final access = resolveTetherModeAccess(
      widget.shareMode,
      status: widget.status,
      hasRoot: widget.hasRoot,
    );
    return switch (widget.shareMode) {
      TetherShareMode.autoTesttun => _buildAdbGuide(context, access),
      TetherShareMode.rootIptables => _buildRootGuide(context),
      TetherShareMode.proxyLan => _buildProxyGuide(context),
    };
  }
}
