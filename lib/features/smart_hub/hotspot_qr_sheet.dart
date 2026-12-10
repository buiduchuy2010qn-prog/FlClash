import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

enum LanProxyScheme { http, socks5 }

String formatLanProxyEndpoint(
  String host,
  int port, {
  LanProxyScheme scheme = LanProxyScheme.http,
}) {
  final prefix = switch (scheme) {
    LanProxyScheme.http => 'http',
    LanProxyScheme.socks5 => 'socks5',
  };
  return '$prefix://${host.trim()}:$port';
}

Future<void> showHotspotQrSheet(
  BuildContext context, {
  required String host,
  required int port,
  LanProxyScheme initialScheme = LanProxyScheme.http,
}) {
  return showNestedSheet<void>(
    context,
    builder: (_) =>
        HotspotQrSheet(host: host, port: port, initialScheme: initialScheme),
  );
}

class HotspotQrSheet extends StatefulWidget {
  const HotspotQrSheet({
    super.key,
    required this.host,
    required this.port,
    this.initialScheme = LanProxyScheme.http,
  });

  final String host;
  final int port;
  final LanProxyScheme initialScheme;

  @override
  State<HotspotQrSheet> createState() => _HotspotQrSheetState();
}

class _HotspotQrSheetState extends State<HotspotQrSheet> {
  late final ScrollController _controller;
  late LanProxyScheme _scheme;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    _scheme = widget.initialScheme;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildQrCard(BuildContext context, String endpoint) {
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
              endpoint,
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

  Widget _buildCopyButton(BuildContext context, String endpoint) {
    final l = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: ButtonStyle.from(minimumSize: const Size(64, 44)),
          onPressed: () => unawaited(dialogs.copy(endpoint)),
          icon: const GlyphIcon(AppGlyphs.copy, fill: 1),
          label: Text(
            l.tetherCopyEndpoint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildGuideSection(BuildContext context) {
    final l = context.appLocalizations;
    final host = widget.host.trim();
    return generateSection(
      title: l.tetherGuideSection,
      footer: l.tetherQrSameWifiNote,
      last: true,
      items: [
        DetailRow.stacked(
          title: l.tetherGuideMobileTitle,
          value: l.tetherGuideMobileSteps(host, widget.port),
        ),
        DetailRow.stacked(
          title: l.tetherGuideDesktopTitle,
          value: l.tetherGuideDesktopSteps(host, widget.port),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final endpoint = formatLanProxyEndpoint(
      widget.host,
      widget.port,
      scheme: _scheme,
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
                  _buildQrCard(context, endpoint),
                  _buildCopyButton(context, endpoint),
                  _buildGuideSection(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
