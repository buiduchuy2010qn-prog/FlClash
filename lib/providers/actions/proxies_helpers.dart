part of '../action.dart';

class _DelayTestTarget {
  const _DelayTestTarget({
    required this.proxyName,
    required this.testUrl,
    required this.key,
  });

  final String proxyName;
  final String testUrl;
  final String key;
}

typedef _DelayTestBatch = ({List<Proxy> proxies, String? testUrl});

/// The tests queued or running, shared by every request until all have settled.
class _DelayWindow {
  _DelayWindow(int concurrency) : pool = TaskPool(concurrency);

  final TaskPool pool;
  final Map<String, Future<void>> probes = {};
  final Completer<void> cancelled = Completer<void>();
}

List<_DelayTestTarget> _collectDelayTestTargets(
  Ref ref,
  List<_DelayTestBatch> batches,
) {
  final groups = ref.read(groupsProvider);
  final selectedMap = ref.read(
    currentProfileProvider.select((state) => state?.selectedMap ?? {}),
  );
  final seen = <String>{};
  final targets = <_DelayTestTarget>[];
  for (final batch in batches) {
    final fallbackTestUrl = ref.read(realTestUrlProvider(batch.testUrl));
    for (final proxy in batch.proxies) {
      final state = computeRealSelectedProxyState(
        proxy.name,
        groups: groups,
        selectedMap: selectedMap,
      );
      if (state.proxyName.isEmpty) {
        continue;
      }
      final currentTestUrl = state.testUrl.takeFirstValid([fallbackTestUrl]);
      final key = delayTestKey(currentTestUrl, state.proxyName);
      if (!seen.add(key)) {
        continue;
      }
      targets.add(
        _DelayTestTarget(
          proxyName: state.proxyName,
          testUrl: currentTestUrl,
          key: key,
        ),
      );
    }
  }
  return targets;
}
