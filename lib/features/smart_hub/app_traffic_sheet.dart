import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/connection/connection_poller.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showAppTrafficSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const _AppTrafficSheet(),
  );
}

class _AppTrafficSheet extends ConsumerStatefulWidget {
  const _AppTrafficSheet();

  @override
  ConsumerState<_AppTrafficSheet> createState() => _AppTrafficSheetState();
}

class _AppTrafficSheetState extends ConsumerState<_AppTrafficSheet> {
  final _poller = ConnectionPoller();
  Timer? _timer;
  bool _sortBySpeed = true;
  bool _polling = false;
  FindProcessMode? _previousProcessMode;
  void Function(PatchClashConfig Function(PatchClashConfig))?
  _updateClashConfig;

  @override
  void initState() {
    super.initState();
    if (system.isAndroid) {
      final configNotifier = ref.read(patchClashConfigProvider.notifier);
      final currentMode = ref.read(patchClashConfigProvider).findProcessMode;
      if (currentMode != FindProcessMode.always) {
        _previousProcessMode = currentMode;
        _updateClashConfig = configNotifier.update;
        Future<void>.microtask(() {
          if (!mounted) return;
          configNotifier.update(
            (state) => state.copyWith(findProcessMode: FindProcessMode.always),
          );
        });
      }
      if (ref.read(packagesProvider).isEmpty) {
        unawaited(ref.read(systemActionProvider.notifier).getPackages());
      }
    }
    unawaited(_pollNow());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted ||
          !ref.read(appVisibleProvider) ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      unawaited(_pollNow());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    final restoreMode = _previousProcessMode;
    final updateFn = _updateClashConfig;
    if (restoreMode != null && updateFn != null) {
      Future<void>.microtask(() {
        try {
          updateFn((state) => state.copyWith(findProcessMode: restoreMode));
        } catch (_) {}
      });
    }
    super.dispose();
  }

  Future<void> _pollNow() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      await _poller.read(ref, reader: null, mounted: () => mounted);
      if (!mounted) return;
      ref
          .read(appTrafficLedgerProvider.notifier)
          .ingestConnections(ref.read(requestsProvider).list);
      if (mounted) {
        setState(() {});
      }
    } finally {
      _polling = false;
    }
  }

  void _handleReset() {
    final l = context.appLocalizations;
    ref
        .read(appTrafficLedgerProvider.notifier)
        .reset(ref.read(requestsProvider).list);
    dialogs.showBanner(l.appTrafficResetDone);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    ref.watch(appTrafficLedgerProvider);
    final log = ref.read(requestsProvider);
    final packages = ref.watch(packagesProvider);
    final androidLabels = {
      for (final pkg in packages)
        if (pkg.packageName.isNotEmpty && pkg.label.isNotEmpty)
          pkg.packageName: pkg.label,
    };
    final entries = ref
        .read(appTrafficLedgerProvider.notifier)
        .buildEntries(
          allConnections: log.list,
          androidLabels: androidLabels,
          systemFallback: l.appTrafficSystemTraffic,
          sortBySpeed: _sortBySpeed,
        );

    var liveDown = 0;
    var liveUp = 0;
    var sumDown = 0;
    var sumUp = 0;
    var activeApps = 0;
    var maxBytes = 0;
    for (final entry in entries) {
      liveDown += entry.downloadSpeed;
      liveUp += entry.uploadSpeed;
      sumDown += entry.totalDownload;
      sumUp += entry.totalUpload;
      if (entry.activeConnections > 0) activeApps++;
      maxBytes = math.max(maxBytes, entry.totalBytes);
    }

    return Scaffold(
      title: l.appTrafficTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.appTrafficRefresh,
          onPressed: () => unawaited(_pollNow()),
        ),
        IconButtonData(
          glyph: AppGlyphs.reset,
          tooltip: l.appTrafficReset,
          onPressed: _handleReset,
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
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: generateSection(
                      items: [
                        DetailRow(
                          title: l.appTrafficActiveApps(activeApps),
                          value: Text(
                            '↓ ${liveDown.traffic.show}/s · ↑ ${liveUp.traffic.show}/s',
                            style: AppTextStyle.subheadline
                                .of(context, emphasized: true)
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: (liveDown + liveUp) > 0
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                          ),
                        ),
                        DetailRow(
                          title: l.total,
                          value: Text(
                            '↓ ${sumDown.traffic.show} · ↑ ${sumUp.traffic.show}',
                            style: AppTextStyle.subheadline
                                .of(context)
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        GroupedSectionItem(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: ConnectedButtonGroup(
                            children: [
                              for (final (index, isSpeedSort, label) in [
                                (0, true, l.appTrafficSortSpeed),
                                (1, false, l.appTrafficSortTotal),
                              ])
                                Expanded(
                                  child: ConnectedButton(
                                    selected: _sortBySpeed == isSpeedSort,
                                    first: index == 0,
                                    last: index == 1,
                                    outer: 12,
                                    inner: 6,
                                    background: colors.surfaceContainerHighest,
                                    semanticLabel: label,
                                    onTap: () => setState(
                                      () => _sortBySpeed = isSpeedSort,
                                    ),
                                    builder: (foreground) => SizedBox(
                                      height: 44,
                                      child: Center(
                                        child: Text(
                                          label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyle.footnote
                                              .of(context, emphasized: true)
                                              .copyWith(color: foreground),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (entries.isEmpty)
                    SliverToBoxAdapter(
                      child: generateSection(
                        title: l.appTrafficListTitle,
                        items: [
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.info,
                              color: colors.onSurfaceVariant,
                            ),
                            title: Text(l.appTrafficEmptyTitle),
                            subtitle: Text(l.appTrafficEmptyDesc),
                          ),
                        ],
                      ),
                    )
                  else
                    generateSliverSection<AppTrafficEntry>(
                      title: l.appTrafficListTitle,
                      items: entries,
                      itemBuilder: (entry) =>
                          _AppTrafficRow(entry: entry, maxBytes: maxBytes),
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

class _AppTrafficRow extends StatelessWidget {
  final AppTrafficEntry entry;
  final int maxBytes;

  const _AppTrafficRow({required this.entry, required this.maxBytes});

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final hasSpeed = entry.totalSpeed > 0;
    final speedText = (hasSpeed || entry.activeConnections > 0)
        ? '↓ ${entry.downloadSpeed.traffic.show}/s · ↑ ${entry.uploadSpeed.traffic.show}/s'
        : l.appTrafficIdle;
    final connSuffix = entry.activeConnections > 0
        ? ' · ${l.appTrafficConns(entry.activeConnections)}'
        : '';
    final bytesDetail =
        '↓ ${entry.totalDownload.traffic.show} · ↑ ${entry.totalUpload.traffic.show}$connSuffix';
    final ratio = maxBytes > 0
        ? (entry.totalBytes / maxBytes).clamp(0.02, 1.0)
        : 0.02;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 12,
        children: [
          _AppIconBadge(entry: entry, size: 40),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        entry.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.body.of(context, emphasized: true),
                      ),
                    ),
                    Text(
                      entry.totalBytes.traffic.show,
                      maxLines: 1,
                      style: AppTextStyle.subheadline
                          .of(context, emphasized: true)
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        speedText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: hasSpeed
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        bytesDetail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTextStyle.caption1
                            .of(context)
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Container(
                  height: 4,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: ShapeDecoration(
                    color: colors.surfaceContainerHighest,
                    shape: AppShape.all(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: ratio,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: hasSpeed ? colors.primary : colors.outline,
                        shape: AppShape.all(2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppIconBadge extends StatelessWidget {
  final AppTrafficEntry entry;
  final double size;

  const _AppIconBadge({required this.entry, required this.size});

  Widget _buildFallback(BuildContext context) {
    final colors = context.colorScheme;
    final initial = entry.displayName.characters.firstOrNull?.toUpperCase();
    if (entry.iconId.isEmpty || initial == null) {
      return Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: colors.surfaceContainerHighest,
          shape: AppShape.all(10),
        ),
        child: Center(
          child: GlyphIcon(
            AppGlyphs.dns,
            size: 18,
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }
    return InsetWell(
      size: size,
      label: initial,
      style: AppTextStyle.body.of(context, emphasized: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final iconWidget = entry.iconId.isEmpty
        ? _buildFallback(context)
        : OwnPackageIcon(
            packageName: entry.iconId,
            size: size,
            builder: (context, widget) => Container(
              width: size,
              height: size,
              clipBehavior: Clip.antiAlias,
              decoration: ShapeDecoration(shape: AppShape.all(10)),
              child: widget is Image ? widget : _buildFallback(context),
            ),
          );
    if (entry.activeConnections <= 0) {
      return iconWidget;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        PositionedDirectional(
          end: -1,
          bottom: -1,
          child: Container(
            width: 10,
            height: 10,
            decoration: ShapeDecoration(
              color: colors.success,
              shape: CircleBorder(
                side: BorderSide(
                  color: context.raisedSurfaceLevel.colorOf(colors),
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
