import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSpeedtestSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const SpeedtestSheet());
}

List<Proxy> selectSpeedtestCandidates({
  required Group group,
  required List<Group> groups,
  required Map<String, String> selectedMap,
  required Map<String, Map<String, int?>> delayMap,
  required String testUrl,
  String? currentProxyName,
  int limit = 5,
}) {
  const builtinNames = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};
  final groupNames = {for (final g in groups) g.name};
  final rawLeaves = [
    for (final proxy in group.all)
      if (!builtinNames.contains(proxy.name) &&
          !groupNames.contains(proxy.name) &&
          !ProxiesAction.isInfoBannerProxyName(proxy.name))
        proxy,
  ];
  final scored = [
    for (final (idx, proxy) in rawLeaves.indexed)
      (
        idx: idx,
        proxy: proxy,
        delay: computeProxyDelayState(
          proxyName: proxy.name,
          testUrl: testUrl,
          groups: groups,
          selectedMap: selectedMap,
          delayMap: delayMap,
        ).delay,
      ),
  ];

  scored.sort((a, b) {
    final aAlive = a.delay > 0;
    final bAlive = b.delay > 0;
    if (aAlive != bAlive) return aAlive ? -1 : 1;
    if (aAlive && bAlive) {
      final cmp = a.delay.compareTo(b.delay);
      if (cmp != 0) return cmp;
    } else if (currentProxyName != null && currentProxyName.isNotEmpty) {
      final aCur = a.proxy.name == currentProxyName;
      final bCur = b.proxy.name == currentProxyName;
      if (aCur != bCur) return aCur ? -1 : 1;
    }
    return a.idx.compareTo(b.idx);
  });
  return [for (final entry in scored.take(limit)) entry.proxy];
}

class SpeedtestSheet extends ConsumerStatefulWidget {
  const SpeedtestSheet({super.key});

  @override
  ConsumerState<SpeedtestSheet> createState() => _SpeedtestSheetState();
}

class _SpeedtestSheetState extends ConsumerState<SpeedtestSheet> {
  bool _running = false;
  int _testedCount = 0;
  int _totalCount = 0;
  String? _targetGroupName;
  List<ProxySpeedtestResult> _results = const [];

  Group? _resolveLeafSelectorGroup() {
    final visible = ref.read(visibleGroupsStateProvider).value;
    final allGroups = ref.read(groupsProvider);
    if (visible.isEmpty && allGroups.isEmpty) return null;
    final selectedMap = ref.read(selectedMapProvider);
    final seed =
        visible.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        allGroups.firstWhereOrNull((g) => g.type == GroupType.Selector) ??
        visible.firstOrNull ??
        allGroups.firstOrNull;
    if (seed == null) return null;
    var current = allGroups.getGroup(seed.name) ?? seed;
    final visited = <String>{current.name};
    for (var i = 0; i < 8; i++) {
      final pick = current.getCurrentSelectedName(
        selectedMap[current.name] ?? '',
      );
      if (pick.isEmpty || visited.contains(pick)) break;
      final next = allGroups.getGroup(pick);
      if (next == null || next.type != GroupType.Selector) break;
      visited.add(pick);
      current = next;
    }
    return current;
  }

  Future<void> _runSpeedtest() async {
    if (_running) return;
    final l = context.appLocalizations;
    if (!ref.read(isStartProvider)) {
      dialogs.showBanner(l.speedtestVpnRequired, level: BannerLevel.warning);
      return;
    }
    final group = _resolveLeafSelectorGroup();
    if (group == null) {
      dialogs.showBanner(l.speedtestNoNodes, level: BannerLevel.warning);
      return;
    }
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    final currentSelected = group.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    final preCandidates = selectSpeedtestCandidates(
      group: group,
      groups: groups,
      selectedMap: selectedMap,
      delayMap: delayMap,
      testUrl: testUrl,
      currentProxyName: currentSelected,
      limit: 12,
    );
    if (preCandidates.isEmpty) {
      dialogs.showBanner(l.speedtestNoNodes, level: BannerLevel.warning);
      return;
    }
    final hasCachedAlive = preCandidates.any(
      (proxy) =>
          computeProxyDelayState(
            proxyName: proxy.name,
            testUrl: testUrl,
            groups: groups,
            selectedMap: selectedMap,
            delayMap: delayMap,
          ).delay >
          0,
    );
    setState(() {
      _running = true;
      _testedCount = 0;
      _totalCount = preCandidates.length > 5 ? 5 : preCandidates.length;
      _targetGroupName = group.name;
      _results = const [];
    });

    try {
      var candidates = preCandidates.take(5).toList();
      if (!hasCachedAlive) {
        try {
          await ref
              .read(proxiesActionProvider.notifier)
              .delayTest(preCandidates, group.testUrl);
        } catch (_) {}
        if (!mounted) return;
        final latestGroups = ref.read(groupsProvider);
        final latestGroup = latestGroups.getGroup(group.name) ?? group;
        final latestSelectedMap = ref.read(selectedMapProvider);
        final latestDelays = ref.read(delayDataSourceProvider);
        final latestTestUrl = ref.read(
          realTestUrlProvider(latestGroup.testUrl),
        );
        final latestSelected = latestGroup.getCurrentSelectedName(
          latestSelectedMap[latestGroup.name] ?? '',
        );
        candidates = selectSpeedtestCandidates(
          group: latestGroup,
          groups: latestGroups,
          selectedMap: latestSelectedMap,
          delayMap: latestDelays,
          testUrl: latestTestUrl,
          currentProxyName: latestSelected,
          limit: 5,
        );
      }
      if (candidates.length != _totalCount) {
        setState(() => _totalCount = candidates.length);
      }

      final core = ref.read(coreHandlerProvider);
      final collected = <ProxySpeedtestResult>[];
      for (final proxy in candidates) {
        if (!mounted) return;
        try {
          final item = await core.speedtestProxy(proxyName: proxy.name);
          collected.add(item);
        } catch (e) {
          collected.add(
            ProxySpeedtestResult(name: proxy.name, error: e.toString()),
          );
        }
        if (!mounted) return;
        collected.sort(ProxySpeedtestResult.compareByQuality);
        setState(() {
          _testedCount++;
          _results = List<ProxySpeedtestResult>.unmodifiable(collected);
        });
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _switchTo(ProxySpeedtestResult result) async {
    final groupName = _targetGroupName ?? _resolveLeafSelectorGroup()?.name;
    if (groupName == null) return;
    final l = context.appLocalizations;
    await ref
        .read(proxiesActionProvider.notifier)
        .changeProxy(groupName: groupName, proxyName: result.name);
    if (!mounted) return;
    await ref.read(proxiesActionProvider.notifier).updateGroups();
    if (!mounted) return;
    dialogs.showBanner(
      l.speedtestSwitchedTip(result.name, result.mbps.toStringAsFixed(1)),
      level: BannerLevel.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final group = _targetGroupName != null
        ? ref.watch(groupsProvider).getGroup(_targetGroupName!)
        : _resolveLeafSelectorGroup();
    final selectedMap = ref.watch(selectedMapProvider);
    final currentSelected = group == null
        ? ''
        : group.getCurrentSelectedName(selectedMap[group.name] ?? '');
    final best =
        _results.firstWhereOrNull((r) => r.ok && !r.quarantined) ??
        _results.firstWhereOrNull((r) => r.ok);

    return Scaffold(
      title: l.speedtestTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.speedtestRun,
          isLoading: _running,
          onPressed: _running ? null : () => unawaited(_runSpeedtest()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    items: [
                      ListItem(
                        leading: _running
                            ? const ActivityIndicator(size: 18)
                            : GlyphIcon(
                                best != null ? AppGlyphs.speed : AppGlyphs.bolt,
                                color: best != null
                                    ? colors.success
                                    : colors.primary,
                              ),
                        title: Text(
                          _running
                              ? l.speedtestRunning(_testedCount, _totalCount)
                              : (best != null
                                    ? l.speedtestBestBanner(
                                        best.name,
                                        best.mbps.toStringAsFixed(1),
                                      )
                                    : l.speedtestSubtitle),
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        subtitle: group != null ? Text(group.name) : null,
                      ),
                      GroupedSectionItem(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _running
                                ? null
                                : () => unawaited(_runSpeedtest()),
                            icon: const GlyphIcon(AppGlyphs.speed, fill: 1),
                            label: Text(l.speedtestRun),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_results.isNotEmpty) ...[
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      items: [
                        for (final item in _results)
                          ListItem(
                            leading: GlyphIcon(
                              item.ok ? AppGlyphs.checkCircle : AppGlyphs.info,
                              color: item.ok ? colors.success : colors.error,
                            ),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              item.ok
                                  ? '${item.mbps.toStringAsFixed(1)} Mbps · '
                                        '${item.delayMs}ms'
                                        '${item.quarantined ? ' · ${l.speedtestQuarantinedTag}' : ''}'
                                        '${item.name == currentSelected ? ' · ${l.speedtestCurrentBadge}' : ''}'
                                  : (item.error.isNotEmpty
                                        ? '${l.speedtestFailedLabel}: ${item.error}'
                                        : l.speedtestFailedLabel),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            trailing: item.ok && item.name != currentSelected
                                ? FilledButton(
                                    onPressed: () => unawaited(_switchTo(item)),
                                    child: Text(l.speedtestSwitchAction),
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
