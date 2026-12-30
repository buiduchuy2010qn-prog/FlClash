import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdbDiagnosticSheet extends ConsumerStatefulWidget {
  const AdbDiagnosticSheet({super.key});

  @override
  ConsumerState<AdbDiagnosticSheet> createState() => _AdbDiagnosticSheetState();
}

class _AdbDiagnosticSheetState extends ConsumerState<AdbDiagnosticSheet> {
  late final ScrollController _controller;
  AdbDiagnosticResult _diag = const AdbDiagnosticResult.unsupported();
  var _running = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    if (ref.read(mobileAppPluginProvider) != null) {
      _running = true;
      unawaited(_run());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    if (!_running) setState(() => _running = true);
    try {
      final res = await plugin.runAdbDiagnostic();
      if (!mounted) return;
      setState(() => _diag = res);
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  String _recommendationText(AppLocalizations l) {
    return switch (_diag.recommendation) {
      'ready_wifi_need_usb_debug' => l.adbDiagRecReadyNeedUsbDebug,
      'ready_offline' => l.adbDiagRecReadyOffline,
      'ready_wifi_adb' => l.adbDiagRecReadyWifi,
      'ready_shizuku' => l.adbDiagRecReadyShizuku,
      'ready_root' => l.adbDiagRecReadyRoot,
      'need_android_11' => l.adbDiagRecNeedAndroid11,
      'need_pair' => l.adbDiagRecNeedPair,
      'need_usb_debug_for_offline' => l.adbDiagRecNeedUsbDebugOffline,
      'need_wifi_or_tcp' => l.adbDiagRecNeedWifiOrTcp,
      _ => l.adbDiagRecNeedToggle,
    };
  }

  bool get _isHealthy =>
      _diag.recommendation != 'ready_wifi_need_usb_debug' &&
      (_diag.recommendation.startsWith('ready_') ||
          _diag.daemonAlive ||
          _diag.tcpPortListening);

  Widget _buildBoolRow(BuildContext context, String title, bool ok) {
    final colors = context.colorScheme;
    return DetailRow(
      title: title,
      value: Text(
        ok ? 'OK' : '—',
        style: AppTextStyle.subheadline
            .of(context, emphasized: true)
            .copyWith(color: ok ? colors.success : colors.warning),
      ),
    );
  }

  List<Widget> _buildMatrixRows(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final okColor = colors.success;
    final warnColor = colors.warning;
    final tcpValue = _diag.tcpPortListening
        ? 'TCP ${_diag.tcpPort} OK'
        : (_diag.tcpModeEnabled ? 'TCP ${_diag.tcpPort}' : l.hotspotAutoOff);
    final shizukuValue = _diag.shizukuGranted
        ? 'OK'
        : (_diag.shizukuRunning
              ? l.shizukuStateReady
              : (_diag.shizukuInstalled
                    ? l.shizukuStateNotRunning
                    : l.shizukuStateNotInstalled));

    return [
      ListItem(
        leading: GlyphIcon(
          _isHealthy ? AppGlyphs.checkCircle : AppGlyphs.info,
          color: _isHealthy ? okColor : warnColor,
        ),
        title: Text(_recommendationText(l)),
      ),
      DetailRow(
        title: l.adbDiagSdkRow,
        value: Text(_diag.sdkInt > 0 ? 'Android SDK ${_diag.sdkInt}' : '—'),
      ),
      _buildBoolRow(context, l.adbDiagWifiRow, _diag.wifiConnected),
      _buildBoolRow(context, l.adbDiagPairedRow, _diag.adbPaired),
      _buildBoolRow(context, l.adbDiagUsbDebugRow, _diag.usbDebuggingEnabled),
      _buildBoolRow(context, l.adbDiagDaemonRow, _diag.daemonAlive),
      DetailRow(
        title: l.adbDiagContractRow,
        value: Text(
          'v${_diag.contractVersion} / v${_diag.expectedContractVersion}',
        ),
      ),
      DetailRow(
        title: l.adbDiagTcpRow,
        value: Text(
          tcpValue,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: _diag.tcpPortListening ? okColor : warnColor),
        ),
      ),
      DetailRow(
        title: l.adbDiagWirelessPortRow,
        value: Text(
          _diag.wirelessPort > 0
              ? '${_diag.wirelessHost}:${_diag.wirelessPort}'
              : '—',
        ),
      ),
      DetailRow(title: l.adbDiagShizukuRow, value: Text(shizukuValue)),
      _buildBoolRow(context, l.adbDiagRootRow, _diag.rootAvailable),
      if (!_diag.usbDebuggingEnabled && !_diag.rootAvailable)
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.oemOpenDeveloperOptions),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(
            ref.read(systemActionProvider.notifier).openDeveloperOptions(),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.adbDiagTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.adbDiagRun,
          isLoading: _running,
          onPressed: _running ? null : () => unawaited(_run()),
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
                  generateSection(
                    items: _running
                        ? [
                            ListItem(
                              leading: const ActivityIndicator(size: 18),
                              title: Text(l.adbDiagTitle),
                            ),
                          ]
                        : _buildMatrixRows(context),
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilledButton.icon(
                      style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                      onPressed: _running ? null : () => unawaited(_run()),
                      icon: const GlyphIcon(AppGlyphs.refresh, fill: 1),
                      label: Text(l.adbDiagRun),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
