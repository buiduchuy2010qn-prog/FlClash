part of '../action.dart';

@Riverpod(keepAlive: true)
class ProxiesAction extends _$ProxiesAction {
  static const _resumeCheckCooldown = Duration(seconds: 30);
  static const _autoSubRefreshCooldown = Duration(minutes: 15);

  CoreController get _core => ref.read(coreHandlerProvider);
  _DelayWindow? _delayWindow;
  final Map<(int, String), String> _pendingSelectedRollback = {};
  final Map<(int, String), int> _latestSelectionSeq = {};
  var _selectionSeq = 0;
  final Map<int, DateTime> _lastAutoSubRefreshAt = {};
  Timer? _autoPingTimer;
  int _lastAutoPingEpoch = -1;
  DateTime? _lastAutoCheckAt;
  ProxiesSortType? _sortTypeBeforeAutoSort;
  bool _applyingAutoDelaySort = false;
  Future<void>? _groupBuild;
  Future<void>? _nextGroupBuild;

  @override
  void build() {
    ref.onDispose(() {
      _autoPingTimer?.cancel();
      _delayWindow?.cancelled.complete();
    });
    unawaited(_hydrateSortTypeBeforeAutoSort());
    ref.listen<int>(delayTestConcurrencyProvider, (_, next) {
      _delayWindow?.pool.concurrency = next;
    });
    ref.listen<ProxiesSortType>(
      proxiesStyleSettingProvider.select((state) => state.sortType),
      (prev, next) {
        if (!_applyingAutoDelaySort && prev != next) {
          _sortTypeBeforeAutoSort = null;
          unawaited(preferences.setSortTypeBeforeAutoSort(null));
        }
      },
    );
    ref.listen<bool>(autoSortAfterDelayTestProvider, (prev, next) {
      if (prev == true && !next) {
        final saved = _sortTypeBeforeAutoSort;
        _sortTypeBeforeAutoSort = null;
        unawaited(preferences.setSortTypeBeforeAutoSort(null));
        if (saved != null &&
            ref.read(proxiesStyleSettingProvider).sortType ==
                ProxiesSortType.delay) {
          ref
              .read(proxiesStyleSettingProvider.notifier)
              .update((state) => state.copyWith(sortType: saved));
        }
      }
    });
    ref.listen(coreStatusProvider, (_, next) {
      if (next != CoreStatus.connected) {
        _resetAutoPingState();
        cancelDelayTests();
      }
    });
    ref.listen(runTimeProvider.select((state) => state != null), (prev, next) {
      if (!next) {
        _resetAutoPingState();
      } else if (prev != true) {
        _scheduleAutoPing();
      }
    });
    ref.listen(appVisibleProvider, (prev, next) {
      if (prev == next || ref.read(runTimeProvider) == null) return;
      if (next &&
          (_lastAutoCheckAt == null ||
              DateTime.now().difference(_lastAutoCheckAt!) >=
                  _resumeCheckCooldown)) {
        _scheduleAutoPing();
      }
    });
    ref.listen(groupsProvider, (prev, next) {
      if ((prev == null || prev.isEmpty) &&
          next.isNotEmpty &&
          ref.read(runTimeProvider) != null) {
        _scheduleAutoPing();
      }
    });
    ref.listen(routeTrackerProvider.select((state) => state.coreEpoch), (
      prev,
      next,
    ) {
      if (next != prev &&
          next != _lastAutoPingEpoch &&
          ref.read(runTimeProvider) != null) {
        _lastAutoPingEpoch = next;
        _scheduleAutoPing();
      }
    });
    ref.listen(routeTrackerProvider.select((state) => state.routeVersion), (
      prev,
      next,
    ) {
      if (next != prev && ref.read(runTimeProvider) != null) {
        updateGroupsDebounce();
      }
    });
  }

  Future<void> _hydrateSortTypeBeforeAutoSort() async {
    final saved = await preferences.getSortTypeBeforeAutoSort();
    if (!ref.mounted || _sortTypeBeforeAutoSort != null) return;
    _sortTypeBeforeAutoSort = saved;
  }

  void _resetAutoPingState() {
    _autoPingTimer?.cancel();
    _autoPingTimer = null;
    _lastAutoPingEpoch = -1;
    _lastAutoCheckAt = null;
  }

  void _scheduleAutoPing() {
    if (!ref.read(autoPingOnStartProvider)) return;
    _autoPingTimer?.cancel();
    _autoPingTimer = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(_autoTestActiveGroup()),
    );
  }

  bool _isQuarantined(String proxyName) => ref
      .read(smartFailoverControllerProvider.notifier)
      .isQuarantined(proxyName);

  Group? _resolvePrimaryLeafSelectorGroup() => resolvePrimarySelectorGroup(
    visible: ref.read(visibleGroupsStateProvider).value,
    allGroups: ref.read(groupsProvider),
    selectedMap: ref.read(
      currentProfileProvider.select((state) => state?.selectedMap ?? {}),
    ),
    preferGlobal: ref.read(patchClashConfigProvider).mode == Mode.global,
    allowNonSelectorFallback: true,
  );

  bool get _isRunningAndConnected =>
      ref.mounted &&
      ref.read(runTimeProvider) != null &&
      ref.read(coreStatusProvider) == CoreStatus.connected;

  Future<void> _autoTestActiveGroup() async {
    if (!_isRunningAndConnected || !ref.read(autoPingOnStartProvider)) return;
    final primary = _resolvePrimaryLeafSelectorGroup();
    if (primary == null || primary.all.isEmpty) return;
    _lastAutoCheckAt = DateTime.now();
    final leafProxy = resolveActiveLeafProxy(
      primary: primary,
      groups: ref.read(groupsProvider),
      selectedMap: ref.read(selectedMapProvider),
    );
    if (leafProxy == null) return;
    final testUrl = ref.read(realTestUrlProvider(primary.testUrl));
    await _runDelayTests([
      (proxies: [leafProxy], testUrl: testUrl),
    ]);
  }

  int _currentDelayOf(String proxyName, String testUrl) =>
      computeProxyDelayState(
        proxyName: proxyName,
        testUrl: testUrl,
        groups: ref.read(groupsProvider),
        selectedMap: ref.read(selectedMapProvider),
        delayMap: ref.read(delayDataSourceProvider),
      ).delay;

  Future<bool> _tryRecoverDeadSubscription() async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null ||
        profile.type != ProfileType.url ||
        profile.url.isEmpty) {
      return false;
    }
    final now = DateTime.now();
    final last = _lastAutoSubRefreshAt[profile.id];
    if (last != null && now.difference(last) < _autoSubRefreshCooldown) {
      return false;
    }
    _lastAutoSubRefreshAt[profile.id] = now;
    try {
      await ref.read(profilesActionProvider.notifier).updateProfile(profile);
      if (!ref.mounted) return false;
      await updateGroups();
      return true;
    } catch (e) {
      commonPrint.log(
        'auto subscription recovery failed: $e',
        logLevel: LogLevel.warning,
      );
      return false;
    }
  }

  Future<void> selectFastestActiveGroup({
    bool automatic = false,
    bool manualHeal = false,
  }) async {
    final primary = _resolvePrimaryLeafSelectorGroup();
    if (primary == null) return;
    await selectFastestProxy(
      primary.name,
      automatic: automatic,
      manualHeal: manualHeal,
    );
  }

  Future<void> selectFastestProxy(
    String groupName, {
    bool automatic = false,
    bool manualHeal = false,
    bool allowSubscriptionRecovery = true,
  }) async {
    final startedProfileId = ref.read(currentProfileIdProvider);
    final allGroups = ref.read(groupsProvider);
    final group = allGroups.getGroup(groupName);
    if (group == null || group.all.isEmpty) return;
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) return;
    var recoverNeeded = false;
    try {
      final testUrl = ref.read(realTestUrlProvider(group.testUrl));
      final probed = await probeFastestProxyCandidates(
        group: group,
        allGroups: allGroups,
        selectedMap: ref.read(selectedMapProvider),
        candidates: filterFastestProxyCandidates(group, allGroups),
        automatic: automatic,
        manualHeal: manualHeal,
        autoFailoverEnabled: ref.read(autoFailoverProvider),
        isMounted: () => ref.mounted,
        isQuarantined: _isQuarantined,
        delayTest: (batch) => delayTest(batch, group.testUrl),
        delayOf: (name) => _currentDelayOf(name, testUrl),
      );
      if (!ref.mounted ||
          ref.read(currentProfileIdProvider) != startedProfileId) {
        return;
      }
      if (automatic || manualHeal) {
        final failover = ref.read(smartFailoverControllerProvider.notifier);
        for (final proxy in probed) {
          if (_currentDelayOf(proxy.name, testUrl) <= 0) {
            failover.quarantineNode(proxy.name);
          }
        }
      }
      final picked = pickBestProbedProxy(
        probed: probed,
        delayOf: (name) => _currentDelayOf(name, testUrl),
        automatic: automatic,
        isQuarantined: _isQuarantined,
      );
      if (picked == null) {
        recoverNeeded =
            allowSubscriptionRecovery && await _tryRecoverDeadSubscription();
        if (!recoverNeeded && !automatic && !manualHeal) {
          dialogs.showBanner(
            currentAppLocalizations.noAvailableProxyTip,
            level: BannerLevel.warning,
          );
        }
      } else {
        await _applyFastestPick(
          group: group,
          picked: picked,
          testUrl: testUrl,
          automatic: automatic,
          manualHeal: manualHeal,
          profileId: startedProfileId,
        );
      }
    } finally {
      testing.stop(groupName);
    }
    if (recoverNeeded &&
        ref.mounted &&
        ref.read(currentProfileIdProvider) == startedProfileId) {
      await selectFastestProxy(
        groupName,
        automatic: automatic,
        manualHeal: manualHeal,
        allowSubscriptionRecovery: false,
      );
    }
  }

  Future<void> _applyFastestPick({
    required Group group,
    required ({Proxy proxy, int delay}) picked,
    required String testUrl,
    required bool automatic,
    required bool manualHeal,
    int? profileId,
  }) async {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final currentName = group.getCurrentSelectedName(
      selectedMap[group.name] ?? '',
    );
    final switched = picked.proxy.name != currentName;
    if ((automatic || manualHeal) && switched) {
      final lookup = resolveCurrentLeafName(
        group: group,
        groups: groups,
        selectedMap: selectedMap,
      );
      if (!shouldAcceptAutoSwitchDelay(
        currentDelay: _currentDelayOf(lookup, testUrl),
        candidateDelay: picked.delay,
        manualHeal: manualHeal,
      )) {
        return;
      }
    }
    if (switched && group.type == GroupType.Selector) {
      final ok = await changeProxy(
        groupName: group.name,
        proxyName: picked.proxy.name,
        profileId: profileId,
      );
      if (!ok || !ref.mounted) return;
      updateGroupsDebounce();
    }
    if (manualHeal || (automatic && !switched)) return;
    final label = '${picked.delay}ms';
    final l10n = currentAppLocalizations;
    dialogs.showBanner(
      automatic
          ? l10n.autoFailoverSwitchedTip(picked.proxy.name, label)
          : l10n.fastestProxySelectedTip(picked.proxy.name, label),
      level: BannerLevel.success,
    );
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
    final profileId = ref.read(currentProfileIdProvider);
    final key = (profileId ?? -1, groupName);
    _pendingSelectedRollback.putIfAbsent(
      key,
      () => _selectedNameFor(profileId, groupName),
    );
    _writeProfileSelection(profileId, groupName, proxyName);
    debouncer.call((FunctionTag.changeProxy, profileId, groupName), (
      String groupName,
      String proxyName,
      int? profileId,
    ) async {
      final ok = await changeProxy(
        groupName: groupName,
        proxyName: proxyName,
        profileId: profileId,
      );
      if (ok) updateGroupsDebounce();
    }, args: [groupName, proxyName, profileId]);
  }

  String currentSelectedName(String groupName) =>
      _currentSelectedName(groupName);

  String _currentSelectedName(String groupName) =>
      ref.read(currentProfileProvider)?.selectedMap[groupName] ?? '';

  String _selectedNameFor(int? profileId, String groupName) => profileId == null
      ? _currentSelectedName(groupName)
      : (ref
                .read(profilesProvider)
                .getProfile(profileId)
                ?.selectedMap[groupName] ??
            '');

  void _writeProfileSelection(
    int? profileId,
    String groupName,
    String proxyName,
  ) {
    final action = ref.read(profilesActionProvider.notifier);
    if (profileId != null) {
      action.setSelection(profileId, groupName, proxyName);
    } else {
      action.updateCurrentSelectedMap(groupName, proxyName);
    }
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

  Future<bool> changeProxy({
    required String groupName,
    required String proxyName,
    int? profileId,
  }) async {
    final targetProfileId = profileId ?? ref.read(currentProfileIdProvider);
    final key = (targetProfileId ?? -1, groupName);
    if (profileId != null && ref.read(currentProfileIdProvider) != profileId) {
      final rollback = _pendingSelectedRollback.remove(key);
      if (rollback != null) {
        _writeProfileSelection(profileId, groupName, rollback);
      }
      return false;
    }
    final rollbackName = _pendingSelectedRollback.putIfAbsent(
      key,
      () => _selectedNameFor(targetProfileId, groupName),
    );
    final token = ++_selectionSeq;
    _latestSelectionSeq[key] = token;
    _writeProfileSelection(targetProfileId, groupName, proxyName);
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
      sync.selectEnded(groupName, null);
      if (_latestSelectionSeq[key] != token) return false;
      _pendingSelectedRollback.remove(key);
      _writeProfileSelection(targetProfileId, groupName, rollbackName);
      dialogs.showBanner(
        currentAppLocalizations.changeProxyFailedTip,
        level: BannerLevel.error,
      );
      return false;
    }
    if (_latestSelectionSeq[key] != token) return false;
    _pendingSelectedRollback.remove(key);
    if (!changed) return true;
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
    ref.read(routeTrackerProvider.notifier).markPicked();
    return true;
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
    final current = ref.read(proxiesStyleSettingProvider).sortType;
    if (current != ProxiesSortType.delay) {
      if (_sortTypeBeforeAutoSort == null) {
        _sortTypeBeforeAutoSort = current;
        unawaited(preferences.setSortTypeBeforeAutoSort(current));
      }
      _applyingAutoDelaySort = true;
      try {
        ref
            .read(proxiesStyleSettingProvider.notifier)
            .update((state) => state.copyWith(sortType: ProxiesSortType.delay));
      } finally {
        _applyingAutoDelaySort = false;
      }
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

  List<_DelayTestTarget> _resolveDelayTestTargets(
    List<_DelayTestBatch> batches,
  ) => _collectDelayTestTargets(ref, batches);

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
