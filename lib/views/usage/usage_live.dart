import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/connection/connection_poller.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UsageLivePanel extends ConsumerStatefulWidget {
  const UsageLivePanel({super.key, required this.header});

  final Widget header;

  @override
  ConsumerState<UsageLivePanel> createState() => _UsageLivePanelState();
}

class _UsageLivePanelState extends ConsumerState<UsageLivePanel>
    with ConnectionCountersMixin<UsageLivePanel> {
  late final ScrollController _controller;
  Timer? _timer;
  bool _sortBySpeed = true;
  FindProcessMode? _previousProcessMode;
  void Function(PatchClashConfig Function(PatchClashConfig))?
  _updateClashConfig;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bootstrapAndroidMetadata();
      _pollNow();
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted ||
          !ref.read(appVisibleProvider) ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _pollNow();
    });
  }

  void _bootstrapAndroidMetadata() {
    if (!system.isAndroid) return;
    final configNotifier = ref.read(patchClashConfigProvider.notifier);
    final currentMode = ref.read(patchClashConfigProvider).findProcessMode;
    if (currentMode != FindProcessMode.always) {
      _previousProcessMode = currentMode;
      _updateClashConfig = configNotifier.update;
      configNotifier.update(
        (state) => state.copyWith(findProcessMode: FindProcessMode.always),
      );
    }
    if (ref.read(packagesProvider).isEmpty) {
      unawaited(ref.read(systemActionProvider.notifier).getPackages());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    final restoreMode = _previousProcessMode;
    final updateFn = _updateClashConfig;
    if (restoreMode != null && updateFn != null) {
      scheduleMicrotask(() {
        try {
          updateFn((state) => state.copyWith(findProcessMode: restoreMode));
        } catch (_) {}
      });
    }
    super.dispose();
  }

  void _pollNow() {
    if (!mounted) return;
    pollConnections(ref);
    ref
        .read(appTrafficLedgerProvider.notifier)
        .ingestConnections(ref.read(requestsProvider).list);
    setState(() {});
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

    return Builder(
      builder: (context) => CustomScrollView(
        controller: _controller,
        slivers: [
          SliverPadding(
            padding: context.listInsets.page(
              top: context.contentTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(child: widget.header),
                SliverToBoxAdapter(
                  child: _buildLiveSummary(
                    context,
                    activeApps: activeApps,
                    liveDown: liveDown,
                    liveUp: liveUp,
                    sumDown: sumDown,
                    sumUp: sumUp,
                  ),
                ),
                _buildEntriesSliver(
                  context,
                  entries: entries,
                  maxBytes: maxBytes,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveSummary(
    BuildContext context, {
    required int activeApps,
    required int liveDown,
    required int liveUp,
    required int sumDown,
    required int sumUp,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: generateSection(
        footer: l.trafficSourceLiveHint,
        items: [
          DetailRow(
            title: l.appTrafficActiveApps(activeApps),
            value: Text(
              '↓ ${liveDown.traffic.show}/s · ↑ ${liveUp.traffic.show}/s',
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .toTabular
                  .copyWith(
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
              style: AppTextStyle.subheadline.of(context).toTabular,
            ),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.sort),
            title: Text(
              _sortBySpeed ? l.appTrafficSortSpeed : l.appTrafficSortTotal,
            ),
            trailing: OutlinedButton(
              style: ButtonStyle.from(minimumSize: const Size(64, 36)),
              onPressed: _handleReset,
              child: Text(l.appTrafficReset),
            ),
            onTap: () => setState(() => _sortBySpeed = !_sortBySpeed),
          ),
        ],
      ),
    );
  }

  Widget _buildEntriesSliver(
    BuildContext context, {
    required List<AppTrafficEntry> entries,
    required int maxBytes,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (entries.isEmpty) {
      return SliverToBoxAdapter(
        child: generateSection(
          title: l.appTrafficListTitle,
          last: true,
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
      );
    }
    return generateSliverSection<AppTrafficEntry>(
      title: l.appTrafficListTitle,
      last: true,
      items: entries,
      itemBuilder: (entry) => _LiveAppRow(entry: entry, maxBytes: maxBytes),
    );
  }
}

class _LiveAppRow extends StatelessWidget {
  const _LiveAppRow({required this.entry, required this.maxBytes});

  final AppTrafficEntry entry;
  final int maxBytes;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final hasSpeed = entry.totalSpeed > 0;
    final speedText = (hasSpeed || entry.activeConnections > 0)
        ? '↓ ${entry.downloadSpeed.traffic.show}/s · ↑ ${entry.uploadSpeed.traffic.show}/s'
        : l.appTrafficIdle;
    final ratio = maxBytes > 0
        ? (entry.totalBytes / maxBytes).clamp(0.02, 1.0)
        : 0.02;

    return GroupedSectionItem(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                style: AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .toTabular,
              ),
            ],
          ),
          Text(
            speedText,
            style: AppTextStyle.caption1
                .of(context)
                .toTabular
                .copyWith(
                  color: hasSpeed ? colors.primary : colors.onSurfaceVariant,
                ),
          ),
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
    );
  }
}
