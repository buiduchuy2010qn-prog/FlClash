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

@Riverpod(keepAlive: true)
class ProxiesAction extends _$ProxiesAction {
  static const _builtinNames = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};
  static final _infoBannerProxyRegex = RegExp(
    r'(剩余流量|套餐到期|距离下次重置|官网|群组|频道|traffic\s*[:：]|expire\s*[:：]|dung\s*lượng\s*[:：]|hạn\s*dùng\s*[:：])',
    caseSensitive: false,
  );

  CoreController get _core => ref.read(coreHandlerProvider);

  _DelayWindow? _delayWindow;

  final Map<String, String> _pendingSelectedRollback = {};

  Future<void>? _groupBuild;

  Future<void>? _nextGroupBuild;

  @override
  void build() {
    ref.onDispose(() => _delayWindow?.cancelled.complete());
    ref.listen<int>(delayTestConcurrencyProvider, (_, next) {
      _delayWindow?.pool.concurrency = next;
    });
    ref.listen<bool>(autoSortAfterDelayTestProvider, (_, _) {});
    ref.listen(coreStatusProvider, (_, next) {
      if (next != CoreStatus.connected) {
        cancelDelayTests();
      }
    });
  }

  void cancelDelayTests() {
    final window = _delayWindow;
    _delayWindow = null;
    window?.cancelled.complete();
    ref.read(pendingDelayTestsProvider.notifier).clear();
  }

  void updateGroupsDebounce([Duration? duration]) {
    debouncer.call(FunctionTag.updateGroups, updateGroups, duration: duration);
  }

  void changeProxyDebounce(String groupName, String proxyName) {
    _pendingSelectedRollback.putIfAbsent(
      groupName,
      () => _currentSelectedName(groupName),
    );
    ref
        .read(profilesActionProvider.notifier)
        .updateCurrentSelectedMap(groupName, proxyName);
    debouncer.call((FunctionTag.changeProxy, groupName), (
      String groupName,
      String proxyName,
    ) async {
      await changeProxy(groupName: groupName, proxyName: proxyName);
      updateGroupsDebounce();
    }, args: [groupName, proxyName]);
  }

  String _currentSelectedName(String groupName) {
    return ref.read(currentProfileProvider)?.selectedMap[groupName] ?? '';
  }

  /// One build at a time; a call ends with the first build begun after it.
  Future<void> updateGroups() {
    if (_nextGroupBuild case final next?) {
      return next;
    }
    final running = _groupBuild;
    if (running == null) {
      return _startGroupBuild();
    }
    return _nextGroupBuild = running.then((_) {
      _nextGroupBuild = null;
      return _startGroupBuild();
    });
  }

  Future<void> _startGroupBuild() =>
      _groupBuild = _buildGroups().whenComplete(() => _groupBuild = null);

  Future<void> _buildGroups() async {
    try {
      final sortType = ref.read(
        proxiesStyleSettingProvider.select((state) => state.sortType),
      );
      final DelayMap delayMap = sortType == ProxiesSortType.delay
          ? ref.read(delayDataSourceProvider)
          : const {};
      final groups = await ref
          .read(proxyWorkerProvider)
          .build(
            sortType: sortType,
            delayMap: delayMap,
            defaultTestUrl: ref.read(
              patchClashConfigProvider.select((state) => state.testUrl),
            ),
            selectedMap: ref.read(
              currentProfileProvider.select(
                (state) => state?.selectedMap ?? {},
              ),
            ),
          );
      if (groups == null || !ref.mounted) {
        return;
      }
      ref.read(groupsProvider.notifier).value = groups;
    } catch (e) {
      commonPrint.log(
        'updateGroups failed: $e',
        logLevel: coreFailureLogLevel(e),
      );
    }
  }

  void updateCurrentGroupName(String groupName) {
    final profile = ref.read(currentProfileProvider);
    if (profile == null || profile.currentGroupName == groupName) return;
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(currentGroupName: groupName));
  }

  void updateCurrentUnfoldSet(Set<String> value) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile == null) return;
    ref
        .read(profilesProvider.notifier)
        .put(currentProfile.copyWith(unfoldSet: value));
  }

  void setDelay(Delay delay) {
    ref.read(delayDataSourceProvider.notifier).setDelay(delay);
  }

  Future<void> changeProxy({
    required String groupName,
    required String proxyName,
  }) async {
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final rollbackName =
        _pendingSelectedRollback.remove(groupName) ??
        _currentSelectedName(groupName);
    profilesAction.updateCurrentSelectedMap(groupName, proxyName);
    final sync = ref.read(coreStateSyncProvider);
    final bool changed;
    sync.selectStarted(groupName);
    try {
      final result = await _core.api.selectProxy(groupName, proxyName);
      sync.selectEnded(groupName, result.seq);
      changed = result.changed;
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
      profilesAction.updateCurrentSelectedMap(groupName, rollbackName);
      sync.selectEnded(groupName, null);
      dialogs.showBanner(
        currentAppLocalizations.changeProxyFailedTip,
        level: BannerLevel.error,
      );
      return;
    }
    if (!changed) {
      return;
    }
    try {
      if (ref.read(appSettingProvider).closeConnections) {
        await _core.api.closeConnections();
      } else {
        await _core.api.resetNetwork();
      }
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) connection reset failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
    // After the reset, which closes the probes out through the tunnel too.
    ref.read(routeTrackerProvider.notifier).markPicked();
  }

  Future<void> updateProvider(
    ExternalProvider provider, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      final clashProvidersAction = ref.read(
        clashProvidersActionProvider.notifier,
      );
      final ruleSet = await clashProvidersAction.remoteProviderOf(provider);
      if (ruleSet != null && !await clashProvidersAction.syncRemote(ruleSet)) {
        return;
      }
      await _core.api.updateProvider(provider.name);
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.api.getExternalProvider(provider.name));
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<void> sideLoadExternalProvider(
    ExternalProvider provider,
    String data, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      await _core.api.sideLoadProvider(provider.name, data);
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.api.getExternalProvider(provider.name));
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<void> addToLocalProxies(String proxyName) async {
    final appLocalizations = currentAppLocalizations;
    final definition = await _core.api.proxyDefinition(proxyName);
    if (definition == null) {
      throw MessageException(
        appLocalizations.customIssueMissingProxies(proxyName),
      );
    }
    final (proxies, groupNames) = await (
      database.customProxiesDao.query().get(),
      database.proxyGroupsDao.names().get(),
    ).wait;
    final (:name, :added) = importProxy(
      definition,
      existing: [for (final proxy in proxies) proxy.definition],
      groupNames: groupNames.toSet(),
    );
    if (added == null) {
      dialogs.showBanner(appLocalizations.alreadyInLocalProxies(name));
      return;
    }
    final order = indexing.generateKeyBetween(
      proxies.map((proxy) => proxy.order).nonNulls.lastOrNull,
      null,
    );
    await database.customProxies.put(
      CustomProxy.fromDefinition(added).copyWith(order: order).toCompanion(),
    );
    dialogs.showBanner(appLocalizations.addedToLocalProxies(name));
  }

  /// A tap on one node does not wait behind the tests already queued.
  Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) {
    return _runDelayTests([
      (proxies: [proxy], testUrl: testUrl),
    ], queued: false);
  }

  Future<void> probeDelayOnly(List<Proxy> proxies, [String? testUrl]) {
    return _runDelayTests([(proxies: proxies, testUrl: testUrl)]);
  }

  Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) async {
    await _runDelayTests([(proxies: proxies, testUrl: testUrl)]);
    if (!ref.mounted) return;
    _applyAutoDelaySortIfEnabled();
    ref.read(sortNumProvider.notifier).add();
  }

  Future<void> delayTestGroups(List<Group> groups) async {
    await _runDelayTests([
      for (final group in groups) (proxies: group.all, testUrl: group.testUrl),
    ]);
    if (!ref.mounted) return;
    _applyAutoDelaySortIfEnabled();
    ref.read(sortNumProvider.notifier).add();
  }

  void _applyAutoDelaySortIfEnabled() {
    if (!ref.mounted || !ref.read(autoSortAfterDelayTestProvider)) return;
    if (ref.read(proxiesStyleSettingProvider).sortType !=
        ProxiesSortType.delay) {
      ref
          .read(proxiesStyleSettingProvider.notifier)
          .update((state) => state.copyWith(sortType: ProxiesSortType.delay));
    }
  }

  Future<void> delayTestPageGroup(
    String groupName, {
    bool matchSearch = true,
  }) async {
    final group = ref.read(groupsProvider).getGroup(groupName);
    if (group == null) {
      return;
    }
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) {
      return;
    }
    try {
      final query = SearchQuery(
        matchSearch ? ref.read(queryProvider(QueryTag.proxies)) : '',
      );
      await delayTest(
        group.all.whereMatches(query, (proxy) => proxy.searchFields).toList(),
        group.testUrl,
      );
    } finally {
      testing.stop(groupName);
    }
  }

  bool isInfoBannerProxyName(String name) =>
      _infoBannerProxyRegex.hasMatch(name.trim());

  Group? _resolvePrimaryLeafSelectorGroup() {
    final groups = ref.read(groupsProvider);
    if (groups.isEmpty) return null;
    final currentGroupName = ref.read(
      currentProfileProvider.select((state) => state?.currentGroupName),
    );
    final groupNames = {for (final g in groups) g.name};
    bool hasLeafNodes(Group g) => g.all.any(
      (p) =>
          !_builtinNames.contains(p.name) &&
          !groupNames.contains(p.name) &&
          !isInfoBannerProxyName(p.name),
    );
    final current = currentGroupName == null
        ? null
        : groups.getGroup(currentGroupName);
    if (current != null &&
        current.type == GroupType.Selector &&
        hasLeafNodes(current)) {
      return current;
    }
    return groups.firstWhere(
      (g) => g.type == GroupType.Selector && hasLeafNodes(g),
      orElse: () => groups.firstWhere(
        (g) => g.type == GroupType.Selector,
        orElse: () => groups.first,
      ),
    );
  }

  Future<void> selectFastestActiveGroup() async {
    final primary = _resolvePrimaryLeafSelectorGroup();
    if (primary == null) return;
    await selectFastestProxy(primary.name, automatic: true);
  }

  List<Proxy> _resolveFastestCandidates(Group group, List<Group> allGroups) {
    final groupNames = {for (final g in allGroups) g.name};
    final nonBuiltin = [
      for (final proxy in group.all)
        if (!_builtinNames.contains(proxy.name)) proxy,
    ];
    final leafOnly = [
      for (final proxy in nonBuiltin)
        if (!groupNames.contains(proxy.name)) proxy,
    ];
    final nonBannerLeaves = [
      for (final proxy in leafOnly)
        if (!isInfoBannerProxyName(proxy.name)) proxy,
    ];
    if (nonBannerLeaves.isNotEmpty) return nonBannerLeaves;
    if (leafOnly.isNotEmpty) return leafOnly;
    if (nonBuiltin.isNotEmpty) return nonBuiltin;
    return group.all;
  }

  ({Proxy proxy, int delay})? _pickFastestCandidate(
    List<Proxy> candidates,
    Group group,
  ) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(
      currentProfileProvider.select((state) => state?.selectedMap ?? {}),
    );
    final defaultTestUrl = ref.read(realTestUrlProvider(group.testUrl));
    final delayMap = ref.read(delayDataSourceProvider);
    Proxy? bestProxy;
    var bestDelay = 1 << 30;
    for (final candidate in candidates) {
      final delay = computeProxyDelayState(
        proxyName: candidate.name,
        testUrl: defaultTestUrl,
        groups: groups,
        selectedMap: selectedMap,
        delayMap: delayMap,
      ).delay;
      if (delay > 0 && delay < bestDelay) {
        bestDelay = delay;
        bestProxy = candidate;
      }
    }
    if (bestProxy == null) return null;
    return (proxy: bestProxy, delay: bestDelay);
  }

  Future<void> selectFastestProxy(
    String groupName, {
    bool automatic = false,
  }) async {
    final allGroups = ref.read(groupsProvider);
    final group = allGroups.getGroup(groupName);
    if (group == null || group.all.isEmpty) return;
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) return;
    try {
      final candidates = _resolveFastestCandidates(group, allGroups);
      await delayTest(candidates, group.testUrl);
      if (!ref.mounted) return;
      final best = _pickFastestCandidate(candidates, group);
      if (best == null) {
        if (!automatic) {
          dialogs.showBanner(
            currentAppLocalizations.noAvailableProxyTip,
            level: BannerLevel.warning,
          );
        }
        return;
      }
      final selectedMap = ref.read(
        currentProfileProvider.select((state) => state?.selectedMap ?? {}),
      );
      final currentName = group.getCurrentSelectedName(
        selectedMap[groupName] ?? '',
      );
      if (best.proxy.name != currentName && group.type == GroupType.Selector) {
        await changeProxy(groupName: groupName, proxyName: best.proxy.name);
        updateGroupsDebounce();
      }
      if (!automatic || best.proxy.name != currentName) {
        final delayLabel = '${best.delay}ms';
        final tip = automatic
            ? currentAppLocalizations.autoFailoverSwitchedTip(
                best.proxy.name,
                delayLabel,
              )
            : currentAppLocalizations.fastestProxySelectedTip(
                best.proxy.name,
                delayLabel,
              );
        dialogs.showBanner(tip, level: BannerLevel.success);
      }
    } finally {
      testing.stop(groupName);
    }
  }

  List<_DelayTestTarget> _resolveDelayTestTargets(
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

  Future<void> _runDelayTests(
    List<_DelayTestBatch> batches, {
    bool queued = true,
  }) async {
    final targets = _resolveDelayTestTargets(batches);
    if (targets.isEmpty) {
      return;
    }
    final window = _delayWindow ??= _DelayWindow(
      ref.read(delayTestConcurrencyProvider),
    );
    final pending = ref.read(pendingDelayTestsProvider.notifier);
    final timeout = ref.read(appSettingProvider).delayTestTimeout;
    final added = [
      for (final target in targets)
        if (!window.probes.containsKey(target.key)) target,
    ];
    pending.queue(added.map((target) => target.key));
    for (final target in added) {
      Future<void> probe() => _probeDelay(window, target, timeout);
      final settled = queued ? window.pool.run(probe) : probe();
      window.probes[target.key] = settled.whenComplete(() {
        window.probes.remove(target.key);
        if (window.cancelled.isCompleted) {
          return;
        }
        pending.finish(target.key);
        if (window.probes.isEmpty) {
          _delayWindow = null;
        }
      });
    }
    await Future.wait([
      for (final target in targets) window.probes[target.key]!,
    ]);
  }

  Future<void> _probeDelay(
    _DelayWindow window,
    _DelayTestTarget target,
    int timeout,
  ) async {
    if (window.cancelled.isCompleted) {
      return;
    }
    ref.read(pendingDelayTestsProvider.notifier).start(target.key);
    try {
      final result = await _core.api.testDelay(
        target.proxyName,
        url: target.testUrl,
        timeout: timeout,
        expected: expectedStatusForTestUrl(target.testUrl),
        abort: window.cancelled.future,
      );
      if (!window.cancelled.isCompleted) {
        setDelay(delayOf(result));
      }
    } catch (error) {
      if (window.cancelled.isCompleted) {
        return;
      }
      commonPrint.log(
        'Delay test failed for ${target.proxyName}: $error',
        logLevel: coreFailureLogLevel(error),
      );
      if (error is CoreMethodException && error.isCoreUnavailable) {
        cancelDelayTests();
        return;
      }
      setDelay(
        Delay(
          name: target.proxyName,
          url: target.testUrl,
          value: delayTimedOutValue,
        ),
      );
    }
  }
}
