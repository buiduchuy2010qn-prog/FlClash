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
  final scored = rawLeaves.map((proxy) {
    final delay = computeProxyDelayState(
      proxyName: proxy.name,
      testUrl: testUrl,
      groups: groups,
      selectedMap: selectedMap,
      delayMap: delayMap,
    ).delay;
    return (proxy: proxy, delay: delay);
  }).toList();

  scored.sort((a, b) {
    final aAlive = a.delay > 0;
    final bAlive = b.delay > 0;
    if (aAlive != bAlive) return aAlive ? -1 : 1;
    if (aAlive && bAlive) return a.delay.compareTo(b.delay);
    return 0;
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
    final candidates = selectSpeedtestCandidates(
      group: group,
      groups: groups,
      selectedMap: selectedMap,
      delayMap: delayMap,
      testUrl: testUrl,
    );
    if (candidates.isEmpty) {
      dialogs.showBanner(l.speedtestNoNodes, level: BannerLevel.warning);
      return;
    }
    setState(() {
      _running = true;
      _testedCount = 0;
      _totalCount = candidates.length;
      _targetGroupName = group.name;
      _results = const [];
    });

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
    if (!mounted) return;
    setState(() => _running = false);
  }

  Future<void> _switchTo(ProxySpeedtestResult result) async {
    final groupName = _targetGroupName ?? _resolveLeafSelectorGroup()?.name;
    if (groupName == null) return;
    final l = context.appLocalizations;
    await ref
        .read(proxiesActionProvider.notifier)
        .changeProxy(groupName: groupName, proxyName: result.name);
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
        builder: (context) => ListView(
          shrinkWrap: true,
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            generateSection(
              items: [
                ListItem(
                  leading: _running
                      ? const ActivityIndicator(size: 18)
                      : GlyphIcon(
                          best != null ? AppGlyphs.speed : AppGlyphs.bolt,
                          color: best != null ? colors.success : colors.primary,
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
    );
  }
}
