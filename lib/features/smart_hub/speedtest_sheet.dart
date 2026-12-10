import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef SpeedtestRunner =
    Future<ActiveSpeedtestResult> Function({required int mixedPort});

Future<void> showSpeedtestSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const SpeedtestSheet());
}

class SpeedtestSheet extends ConsumerStatefulWidget {
  const SpeedtestSheet({super.key, this.speedtestRunner});

  final SpeedtestRunner? speedtestRunner;

  @override
  ConsumerState<SpeedtestSheet> createState() => _SpeedtestSheetState();
}

class _SpeedtestSheetState extends ConsumerState<SpeedtestSheet> {
  var _running = false;
  ActiveSpeedtestResult? _result;

  Future<ActiveSpeedtestResult> _defaultRunner({required int mixedPort}) {
    return runActiveProxySpeedtest(
      mixedPort: mixedPort,
      proxyCredential: ref.read(hostCredentialProvider),
    );
  }

  Future<void> _runTest() async {
    if (_running) return;
    final l = context.appLocalizations;
    final isStart = ref.read(isStartProvider);
    final mixedPort = ref.read(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    if (!isStart || mixedPort <= 0) {
      dialogs.showBanner(l.speedtestVpnRequired, level: BannerLevel.warning);
      return;
    }
    setState(() => _running = true);
    try {
      final runner = widget.speedtestRunner ?? _defaultRunner;
      final result = await runner(mixedPort: mixedPort);
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _result = ActiveSpeedtestResult(
          endpoint: defaultSpeedtestEndpoints.first.toString(),
          error: compactError(error),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _running = false);
      }
    }
  }

  Widget _buildStatusSection(
    BuildContext context, {
    required bool isStart,
    required int mixedPort,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ready = isStart && mixedPort > 0;
    return generateSection(
      title: l.status,
      items: [
        ListItem(
          leading: _running
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  ready ? AppGlyphs.speed : AppGlyphs.warning,
                  color: ready ? colors.primary : colors.warning,
                ),
          title: Text(
            _running
                ? l.speedtestRunning
                : ready
                ? l.speedtestTitle
                : l.speedtestVpnRequired,
          ),
          subtitle: Text(l.speedtestSubtitle),
        ),
      ],
    );
  }

  Widget _buildRunButton(BuildContext context) {
    final l = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: ButtonStyle.from(minimumSize: const Size(64, 44)),
          onPressed: _running ? null : () => unawaited(_runTest()),
          icon: _running
              ? const ActivityIndicator(size: 16)
              : const GlyphIcon(AppGlyphs.speed, fill: 1),
          label: Text(_running ? l.speedtestRunning : l.speedtestRun),
        ),
      ),
    );
  }

  Widget _buildResultSection(
    BuildContext context,
    ActiveSpeedtestResult result,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (!result.ok) {
      return generateSection(
        title: l.speedtestFailedLabel,
        items: [
          DetailRow.stacked(
            title: l.speedtestFailedLabel,
            value: result.error.isEmpty ? l.speedtestFailedLabel : result.error,
            leading: GlyphIcon(AppGlyphs.error, color: colors.error),
          ),
        ],
      );
    }
    final endpointHost = Uri.tryParse(result.endpoint)?.host ?? result.endpoint;
    return generateSection(
      title: l.speedtestTitle,
      items: [
        DetailRow(
          title: l.speedtestThroughputLabel,
          value: Text(
            '${result.mbps.toStringAsFixed(2)} Mbps',
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: colors.success)
                .toTabular,
          ),
        ),
        DetailRow(
          title: l.speedtestTtfbLabel,
          value: Text(
            '${result.ttfbMs} ms',
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .toTabular,
          ),
        ),
        DetailRow(
          title: l.speedtestTransferredLabel,
          value: Text(result.bytesDownloaded.traffic.show),
        ),
        DetailRow.text(title: l.speedtestEndpointLabel, value: endpointHost),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final isStart = ref.watch(isStartProvider);
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final result = _result;

    return Scaffold(
      title: l.speedtestTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.speedtestRun,
          isLoading: _running,
          onPressed: _running ? null : () => unawaited(_runTest()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  _buildStatusSection(
                    context,
                    isStart: isStart,
                    mixedPort: mixedPort,
                  ),
                  _buildRunButton(context),
                  if (result != null) _buildResultSection(context, result),
                  ListFooter(text: l.speedtestActiveNote, last: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
