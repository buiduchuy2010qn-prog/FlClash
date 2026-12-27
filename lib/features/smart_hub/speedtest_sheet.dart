import 'dart:async';

import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef SpeedtestRunner =
    Future<ActiveSpeedtestResult> Function({required int mixedPort});

const _multiNodeMaxBytes = 1024 * 1024;
const _multiNodeCandidatePool = 12;
const _multiNodeTopCount = 5;

@immutable
class NodeSpeedtestResult {
  const NodeSpeedtestResult({
    required this.name,
    this.mbps = 0,
    this.ttfbMs = 0,
    this.delayMs = 0,
    this.bytesDownloaded = 0,
    this.endpoint = '',
    this.error = '',
    this.quarantined = false,
  });

  final String name;
  final double mbps;
  final int ttfbMs;
  final int delayMs;
  final int bytesDownloaded;
  final String endpoint;
  final String error;
  final bool quarantined;

  bool get ok =>
      error.isEmpty && bytesDownloaded >= minSpeedtestBytes && mbps > 0;

  static int compareByQuality(NodeSpeedtestResult a, NodeSpeedtestResult b) {
    if (a.ok != b.ok) return a.ok ? -1 : 1;
    if (a.quarantined != b.quarantined) return a.quarantined ? 1 : -1;
    if (a.ok && b.ok) {
      final mbpsDiff = b.mbps - a.mbps;
      if (mbpsDiff.abs() >= 0.05) return mbpsDiff > 0 ? 1 : -1;
      final aLatency = a.delayMs > 0 ? a.delayMs : a.ttfbMs;
      final bLatency = b.delayMs > 0 ? b.delayMs : b.ttfbMs;
      if (aLatency > 0 && bLatency > 0) {
        final cmp = aLatency.compareTo(bLatency);
        if (cmp != 0) return cmp;
      }
    }
    return a.name.compareTo(b.name);
  }
}

List<Proxy> selectSpeedtestCandidates({
  required Group group,
  required List<Group> groups,
  required Map<String, String> selectedMap,
  required Map<String, Map<String, int?>> delayMap,
  required String testUrl,
  String? currentProxyName,
  int limit = _multiNodeTopCount,
}) {
  final groupNames = {for (final g in groups) g.name};
  final rawLeaves = [
    for (final proxy in group.all)
      if (!failoverBuiltinOutbounds.contains(proxy.name.toUpperCase()) &&
          !groupNames.contains(proxy.name) &&
          !isDummyInfoProxyName(proxy.name))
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
  var _cancelled = false;
  var _testedCount = 0;
  var _totalCount = 0;
  var _userSwitched = false;
  var _profileSwitched = false;
  var _testGeneration = 0;
  String? _targetGroupName;
  Completer<void>? _activeCancelCompleter;
  ActiveSpeedtestResult? _singleResult;
  List<NodeSpeedtestResult> _results = const [];

  @override
  void initState() {
    super.initState();
    ref.listenManual(currentProfileIdProvider, (prev, next) {
      if (prev != next) {
        _profileSwitched = true;
        _cancelled = true;
        _testGeneration++;
        _completeActiveCancel();
        if (mounted && _running) {
          setState(() {
            _running = false;
            _cancelled = false;
          });
        }
      }
    });
  }

  void _completeActiveCancel() {
    final c = _activeCancelCompleter;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _completeActiveCancel();
    super.dispose();
  }

  void _cancelTest() {
    if (!_running || _cancelled) return;
    setState(() => _cancelled = true);
    _completeActiveCancel();
    try {
      ref.read(proxiesActionProvider.notifier).cancelDelayTests();
    } catch (_) {}
  }

  Future<ActiveSpeedtestResult> _defaultRunner({required int mixedPort}) {
    return runActiveProxySpeedtest(
      mixedPort: mixedPort,
      proxyCredential: ref.read(hostCredentialProvider),
      maxBytes: _multiNodeMaxBytes,
      cancel: _activeCancelCompleter?.future,
    );
  }

  Group? _resolveLeafSelectorGroup() {
    final visible = ref.read(visibleGroupsStateProvider).value;
    final allGroups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    return resolvePrimarySelectorGroup(
      visible: visible,
      allGroups: allGroups,
      selectedMap: selectedMap,
      preferGlobal: ref.read(patchClashConfigProvider).mode == Mode.global,
      allowNonSelectorFallback: false,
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
    final runner = widget.speedtestRunner ?? _defaultRunner;
    final group = _resolveLeafSelectorGroup();
    if (group == null) {
      await _runSingleActiveTest(runner: runner, mixedPort: mixedPort);
      return;
    }
    final preCandidates = _pickCandidatesFor(
      group,
      limit: _multiNodeCandidatePool,
    );
    if (preCandidates.isEmpty) {
      await _runSingleActiveTest(runner: runner, mixedPort: mixedPort);
      return;
    }
    await _runMultiNodeTest(
      group: group,
      preCandidates: preCandidates,
      runner: runner,
      mixedPort: mixedPort,
    );
  }

  List<Proxy> _pickCandidatesFor(Group group, {required int limit}) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    final currentSelected = group.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    return selectSpeedtestCandidates(
      group: group,
      groups: groups,
      selectedMap: selectedMap,
      delayMap: delayMap,
      testUrl: testUrl,
      currentProxyName: currentSelected,
      limit: limit,
    );
  }

  Future<void> _runSingleActiveTest({
    required SpeedtestRunner runner,
    required int mixedPort,
  }) async {
    _activeCancelCompleter = Completer<void>();
    setState(() {
      _running = true;
      _cancelled = false;
      _testedCount = 0;
      _totalCount = 0;
      _results = const [];
    });
    try {
      final result = await runner(mixedPort: mixedPort);
      if (!mounted || _cancelled) return;
      setState(() => _singleResult = result);
    } catch (error) {
      if (!mounted || _cancelled) return;
      setState(
        () => _singleResult = ActiveSpeedtestResult(
          endpoint: defaultSpeedtestEndpoints.first.toString(),
          error: compactError(error),
        ),
      );
    } finally {
      _completeActiveCancel();
      _activeCancelCompleter = null;
      if (mounted) {
        setState(() {
          _running = false;
          _cancelled = false;
        });
      }
    }
  }

  bool _hasCachedAliveProxy({
    required List<Proxy> preCandidates,
    required String testUrl,
    required Map<String, String> selectedMap,
  }) {
    final groups = ref.read(groupsProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    return preCandidates.any(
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
  }

  bool _isTestCurrent(int gen, int? targetProfileId) =>
      mounted &&
      !_cancelled &&
      !_profileSwitched &&
      gen == _testGeneration &&
      ref.read(currentProfileIdProvider) == targetProfileId;

  bool _canRestoreSelection(int gen, int? targetProfileId) =>
      !_userSwitched &&
      !_profileSwitched &&
      gen == _testGeneration &&
      (!mounted || ref.read(currentProfileIdProvider) == targetProfileId);

  Future<void> _runMultiNodeTest({
    required Group group,
    required List<Proxy> preCandidates,
    required SpeedtestRunner runner,
    required int mixedPort,
  }) async {
    final gen = ++_testGeneration;
    _profileSwitched = false;
    final targetProfileId = ref.read(currentProfileIdProvider);
    final proxiesActions = ref.read(proxiesActionProvider.notifier);
    final selectedMap = ref.read(selectedMapProvider);
    final originalSelected = group.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    final testUrl = ref.read(realTestUrlProvider(group.testUrl));
    final hasCachedAlive = _hasCachedAliveProxy(
      preCandidates: preCandidates,
      testUrl: testUrl,
      selectedMap: selectedMap,
    );
    _activeCancelCompleter = Completer<void>();
    setState(() {
      _running = true;
      _cancelled = false;
      _userSwitched = false;
      _singleResult = null;
      _testedCount = 0;
      _totalCount = preCandidates.length > _multiNodeTopCount
          ? _multiNodeTopCount
          : preCandidates.length;
      _targetGroupName = group.name;
      _results = const [];
    });

    var activeNode = originalSelected;
    try {
      var candidates = preCandidates.take(_multiNodeTopCount).toList();
      if (!hasCachedAlive) {
        try {
          await proxiesActions.delayTest(preCandidates, group.testUrl);
        } catch (_) {}
        if (!_isTestCurrent(gen, targetProfileId)) return;
        final latestGroup =
            ref.read(groupsProvider).getGroup(group.name) ?? group;
        candidates = _pickCandidatesFor(latestGroup, limit: _multiNodeTopCount);
      }
      if (!_isTestCurrent(gen, targetProfileId)) return;
      if (candidates.length != _totalCount) {
        setState(() => _totalCount = candidates.length);
      }
      final collected = <NodeSpeedtestResult>[];
      for (final proxy in candidates) {
        if (!_isTestCurrent(gen, targetProfileId)) break;
        if (activeNode != proxy.name) {
          final switched = await proxiesActions.changeProxy(
            groupName: group.name,
            proxyName: proxy.name,
          );
          if (!switched) {
            if (!_isTestCurrent(gen, targetProfileId)) break;
            collected.add(
              NodeSpeedtestResult(
                name: proxy.name,
                error: currentAppLocalizations.changeProxyFailedTip,
              ),
            );
            collected.sort(NodeSpeedtestResult.compareByQuality);
            setState(() {
              _testedCount++;
              _results = List<NodeSpeedtestResult>.unmodifiable(collected);
            });
            continue;
          }
          activeNode = proxy.name;
          if (widget.speedtestRunner == null) {
            await Future<void>.delayed(const Duration(milliseconds: 150));
          }
        }
        if (!_isTestCurrent(gen, targetProfileId)) break;
        final measured = await _measureCandidate(
          proxy: proxy,
          testUrl: testUrl,
          runner: runner,
          mixedPort: mixedPort,
        );
        if (!_isTestCurrent(gen, targetProfileId)) break;
        collected.add(measured);
        collected.sort(NodeSpeedtestResult.compareByQuality);
        setState(() {
          _testedCount++;
          _results = List<NodeSpeedtestResult>.unmodifiable(collected);
        });
      }
    } finally {
      _completeActiveCancel();
      _activeCancelCompleter = null;
      if (_canRestoreSelection(gen, targetProfileId) &&
          originalSelected.isNotEmpty &&
          activeNode != originalSelected &&
          proxiesActions.currentSelectedName(group.name) == activeNode) {
        try {
          await proxiesActions.changeProxy(
            groupName: group.name,
            proxyName: originalSelected,
          );
          if (_canRestoreSelection(gen, targetProfileId)) {
            proxiesActions.updateGroupsDebounce();
          }
        } catch (_) {}
      }
      if (mounted && gen == _testGeneration) {
        setState(() {
          _running = false;
          _cancelled = false;
        });
      }
    }
  }

  Future<NodeSpeedtestResult> _measureCandidate({
    required Proxy proxy,
    required String testUrl,
    required SpeedtestRunner runner,
    required int mixedPort,
  }) async {
    final cachedDelay = computeProxyDelayState(
      proxyName: proxy.name,
      testUrl: testUrl,
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
      delayMap: ref.read(delayDataSourceProvider),
    ).delay;
    try {
      final res = await runner(mixedPort: mixedPort);
      final latency = cachedDelay > 0 ? cachedDelay : res.ttfbMs;
      final quarantined =
          res.ok && (cachedDelay >= failoverSlowDelayMs || res.mbps < 0.8);
      return NodeSpeedtestResult(
        name: proxy.name,
        mbps: res.mbps,
        ttfbMs: res.ttfbMs,
        delayMs: latency,
        bytesDownloaded: res.bytesDownloaded,
        endpoint: res.endpoint,
        error: res.error,
        quarantined: quarantined,
      );
    } catch (error) {
      return NodeSpeedtestResult(name: proxy.name, error: compactError(error));
    }
  }

  Future<void> _switchTo(NodeSpeedtestResult result) async {
    final groupName = _targetGroupName ?? _resolveLeafSelectorGroup()?.name;
    if (groupName == null) return;
    final targetProfileId = ref.read(currentProfileIdProvider);
    _testGeneration++;
    _userSwitched = true;
    if (_running) {
      _cancelled = true;
      _completeActiveCancel();
      setState(() => _running = false);
    }
    final l = context.appLocalizations;
    await ref
        .read(proxiesActionProvider.notifier)
        .changeProxy(groupName: groupName, proxyName: result.name);
    if (!mounted || ref.read(currentProfileIdProvider) != targetProfileId) {
      return;
    }
    await ref.read(proxiesActionProvider.notifier).updateGroups();
    if (!mounted || ref.read(currentProfileIdProvider) != targetProfileId) {
      return;
    }
    dialogs.showBanner(
      l.speedtestSwitchedTip(result.name, result.mbps.toStringAsFixed(1)),
      level: BannerLevel.success,
    );
  }

  Widget _buildStatusSection(
    BuildContext context, {
    required bool isStart,
    required int mixedPort,
    required Group? group,
    required NodeSpeedtestResult? best,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ready = isStart && mixedPort > 0;
    final progressLabel = _totalCount > 0
        ? '$_testedCount/$_totalCount · ${l.speedtestRunning}'
        : l.speedtestRunning;
    final titleText = _running
        ? progressLabel
        : !ready
        ? l.speedtestVpnRequired
        : best != null
        ? l.speedtestBestBanner(best.name, best.mbps.toStringAsFixed(1))
        : l.speedtestTitle;
    return generateSection(
      title: l.status,
      items: [
        ListItem(
          leading: _running
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  !ready
                      ? AppGlyphs.warning
                      : best != null
                      ? AppGlyphs.speed
                      : AppGlyphs.bolt,
                  color: !ready
                      ? colors.warning
                      : best != null
                      ? colors.success
                      : colors.primary,
                ),
          title: Text(
            titleText,
            style: AppTextStyle.subheadline.of(context).toTabular,
          ),
          subtitle: Text(group != null ? group.name : l.speedtestSubtitle),
        ),
      ],
    );
  }

  Widget _buildRunButton(BuildContext context) {
    final l = context.appLocalizations;
    if (_running) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: _cancelled ? null : _cancelTest,
            icon: _cancelled
                ? const ActivityIndicator(size: 16)
                : const GlyphIcon(AppGlyphs.close),
            label: Text(l.cancel),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: ButtonStyle.from(minimumSize: const Size(64, 44)),
          onPressed: () => unawaited(_runTest()),
          icon: const GlyphIcon(AppGlyphs.speed, fill: 1),
          label: Text(l.speedtestRun),
        ),
      ),
    );
  }

  Widget _buildMultiResultsSection(
    BuildContext context, {
    required String currentSelected,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.speedtestTitle,
      items: [
        for (final item in _results)
          ListItem(
            leading: GlyphIcon(
              item.ok ? AppGlyphs.checkCircle : AppGlyphs.info,
              color: item.ok
                  ? (item.quarantined ? colors.warning : colors.success)
                  : colors.error,
            ),
            title: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              _formatNodeSubtitle(context, item, currentSelected),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: colors.onSurfaceVariant)
                  .toTabular,
            ),
            trailing: item.ok && item.name != currentSelected
                ? FilledButton(
                    onPressed: () => unawaited(_switchTo(item)),
                    child: Text(l.speedtestSwitchAction),
                  )
                : null,
          ),
      ],
    );
  }

  String _formatNodeSubtitle(
    BuildContext context,
    NodeSpeedtestResult item,
    String currentSelected,
  ) {
    final l = context.appLocalizations;
    if (!item.ok) {
      return item.error.isNotEmpty
          ? '${l.speedtestFailedLabel}: ${item.error}'
          : l.speedtestFailedLabel;
    }
    final parts = <String>[
      '${item.mbps.toStringAsFixed(1)} Mbps',
      if (item.ttfbMs > 0) 'TTFB ${item.ttfbMs}ms',
      if (item.delayMs > 0 && item.delayMs != item.ttfbMs) '${item.delayMs}ms',
      if (item.quarantined) l.speedtestQuarantinedTag,
      if (item.name == currentSelected) l.speedtestCurrentBadge,
    ];
    return parts.join(' · ');
  }

  Widget _buildSingleResultSection(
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
    final groups = ref.watch(groupsProvider);
    final group = _targetGroupName != null
        ? groups.getGroup(_targetGroupName!)
        : _resolveLeafSelectorGroup();
    final selectedMap = ref.watch(selectedMapProvider);
    final currentSelected = group == null
        ? ''
        : group.getCurrentSelectedName(selectedMap[group.name] ?? '');
    final best =
        _results.firstWhereOrNull((r) => r.ok && !r.quarantined) ??
        _results.firstWhereOrNull((r) => r.ok);
    final singleResult = _singleResult;

    return Scaffold(
      title: l.speedtestTitle,
      iconActions: [
        if (_running)
          IconButtonData(
            glyph: AppGlyphs.close,
            tooltip: l.stop,
            onPressed: _cancelled ? null : _cancelTest,
          )
        else
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.speedtestRun,
            onPressed: () => unawaited(_runTest()),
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
                    group: group,
                    best: best,
                  ),
                  _buildRunButton(context),
                  if (_results.isNotEmpty)
                    _buildMultiResultsSection(
                      context,
                      currentSelected: currentSelected,
                    )
                  else if (singleResult != null)
                    _buildSingleResultSection(context, singleResult),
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
