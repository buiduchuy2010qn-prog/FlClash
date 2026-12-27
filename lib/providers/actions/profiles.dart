part of '../action.dart';

@Riverpod(keepAlive: true)
class ProfilesAction extends _$ProfilesAction {
  static const _portalRefreshCooldown = Duration(seconds: 15);

  CoreController get _core => ref.read(coreHandlerProvider);

  @override
  void build() {}

  Future<void> checkCurrentProfileAlerts() async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null) return;
    await _maybeNotifySubscriptionHealth(profile);
    if (!ref.mounted ||
        ref.read(profileSecurityProvider).containsKey(profile.id)) {
      return;
    }
    final sec = ref.read(profileSecurityProvider.notifier);
    unawaited(sec.scanProfile(profile, notifyIfDangerous: true));
  }

  Future<void> _maybeNotifySubscriptionHealth(Profile profile) =>
      dispatchSubscriptionHealthAlert(ref, profile);

  Future<PortalSubscribeSnapshot> connectPortalAccount({
    required Profile profile,
    required String origin,
    required String email,
    required String password,
  }) async {
    final normalizedOrigin = derivePortalOrigin(origin);
    if (normalizedOrigin == null) {
      throw MessageException(currentAppLocalizations.portalInvalidUrl);
    }
    final client = ref.read(portalApiClientProvider);
    final token = await client.login(
      origin: normalizedOrigin,
      email: email,
      password: password,
    );
    final snapshot = await client.fetchStatus(
      origin: normalizedOrigin,
      authToken: token,
    );
    if (!ref.mounted) return snapshot;
    _savePortalSyncResult(
      profile: profile,
      origin: normalizedOrigin,
      email: email.trim(),
      authToken: token,
      snapshot: snapshot,
    );
    return snapshot;
  }

  Future<({Profile? profile, PortalSubscribeSnapshot snapshot})>
  loginAndSyncPortalAccount({
    required String origin,
    required String email,
    required String password,
    Profile? existingProfile,
  }) async {
    final normalizedOrigin = derivePortalOrigin(origin);
    if (normalizedOrigin == null) {
      throw MessageException(currentAppLocalizations.portalInvalidUrl);
    }
    final client = ref.read(portalApiClientProvider);
    final token = await client.login(
      origin: normalizedOrigin,
      email: email,
      password: password,
    );
    final snapshot = await client.fetchStatus(
      origin: normalizedOrigin,
      authToken: token,
    );
    if (!ref.mounted) {
      return (profile: existingProfile, snapshot: snapshot);
    }
    var target = existingProfile != null
        ? (ref.read(profilesProvider).getProfile(existingProfile.id) ??
              existingProfile)
        : null;
    final subUrl = snapshot.subscribeUrl?.trim() ?? '';
    final subUri = Uri.tryParse(subUrl);
    final hasValidSubUrl =
        subUri != null &&
        subUri.host.isNotEmpty &&
        (subUri.scheme == 'http' || subUri.scheme == 'https');
    if (target == null && hasValidSubUrl) {
      target = await _findOrDownloadPortalProfile(
        subUrl: subUrl,
        email: email,
        planName: snapshot.deviceMeta.planName,
      );
      if (!ref.mounted) {
        return (profile: target, snapshot: snapshot);
      }
    }
    if (target != null) {
      target = _savePortalSyncResult(
        profile: target,
        origin: normalizedOrigin,
        email: (snapshot.email ?? email).trim(),
        authToken: token,
        snapshot: snapshot,
      );
    }
    return (profile: target, snapshot: snapshot);
  }

  Future<Profile?> _findOrDownloadPortalProfile({
    required String subUrl,
    required String email,
    required String? planName,
  }) async {
    for (final item in ref.read(profilesProvider)) {
      if (item.url.trim() == subUrl) {
        return item;
      }
    }
    final fallback = email.contains('@') ? email.split('@').first : 'Portal';
    final label = (planName?.trim().isNotEmpty ?? false)
        ? planName!.trim()
        : fallback;
    final downloaded = await _withAgeSecretKey(
      Profile.normal(label: label, url: subUrl),
      _download,
    );
    if (!ref.mounted) return downloaded;
    putProfile(downloaded);
    _afterProfileSaved(downloaded);
    return downloaded;
  }

  Profile _savePortalSyncResult({
    required Profile profile,
    required String origin,
    required String email,
    required String authToken,
    required PortalSubscribeSnapshot snapshot,
  }) {
    final binding = PortalAccountBinding(
      origin: origin,
      email: email,
      authToken: authToken,
      lastSyncedAt: DateTime.now(),
      authExpired: false,
    );
    ref.read(portalAccountsProvider.notifier).setBinding(profile.id, binding);
    ref
        .read(subscriptionInsightsProvider.notifier)
        .setMeta(profile.id, snapshot.deviceMeta);
    final latest = ref.read(profilesProvider).getProfile(profile.id) ?? profile;
    if (snapshot.subscriptionInfo == null) {
      return latest;
    }
    final nextProfile = latest.copyWith(
      subscriptionInfo: snapshot.subscriptionInfo,
    );
    ref.read(profilesProvider.notifier).put(nextProfile);
    unawaited(_maybeNotifySubscriptionHealth(nextProfile));
    return nextProfile;
  }

  Future<bool> refreshPortalStatus(
    Profile profile, {
    bool force = false,
  }) async {
    final binding = ref.read(portalAccountsProvider)[profile.id];
    if (binding == null || binding.authExpired) {
      return false;
    }
    if (!force &&
        binding.lastSyncedAt != null &&
        DateTime.now().difference(binding.lastSyncedAt!) <
            _portalRefreshCooldown) {
      return false;
    }
    try {
      final client = ref.read(portalApiClientProvider);
      final snapshot = await client.fetchStatus(
        origin: binding.origin,
        authToken: binding.authToken,
      );
      if (!ref.mounted) return false;
      _savePortalSyncResult(
        profile: profile,
        origin: binding.origin,
        email: binding.email,
        authToken: binding.authToken,
        snapshot: snapshot,
      );
      return true;
    } on PortalAuthExpiredException {
      if (!ref.mounted) return false;
      final expired = binding.copyWith(authExpired: true);
      ref.read(portalAccountsProvider.notifier).setBinding(profile.id, expired);
      dialogs.showBanner(
        currentAppLocalizations.portalSessionExpired,
        level: BannerLevel.warning,
      );
      return false;
    } catch (error) {
      commonPrint.log(
        'refreshPortalStatus(${profile.id}) failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return false;
    }
  }

  void disconnectPortalAccount(int profileId) {
    ref.read(portalAccountsProvider.notifier).remove(profileId);
    ref.read(subscriptionInsightsProvider.notifier).clearPortalMeta(profileId);
  }

  void updateCurrentSelectedMap(String groupName, String proxyName) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile != null &&
        currentProfile.selectedMap[groupName] != proxyName) {
      final selectedMap = Map<String, String>.from(currentProfile.selectedMap)
        ..[groupName] = proxyName;
      ref
          .read(profilesProvider.notifier)
          .put(currentProfile.copyWith(selectedMap: selectedMap));
    }
  }

  /// An empty [proxyName] forgets the group's pick.
  void setSelection(int profileId, String groupName, String proxyName) {
    final profile = ref.read(profilesProvider).getProfile(profileId);
    if (profile == null ||
        (profile.selectedMap[groupName] ?? '') == proxyName) {
      return;
    }
    final selectedMap = Map<String, String>.from(profile.selectedMap);
    if (proxyName.isEmpty) {
      selectedMap.remove(groupName);
    } else {
      selectedMap[groupName] = proxyName;
    }
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(selectedMap: selectedMap));
  }

  Future<void> deleteProfile(int id) async {
    await ref.read(profilesProvider.notifier).del(id);
    if (!ref.mounted) return;
    ref.read(portalAccountsProvider.notifier).remove(id);
    ref.read(subscriptionInsightsProvider.notifier).remove(id);
    ref.read(profileSecurityProvider.notifier).remove(id);
    await clearEffect(id);
    if (!ref.mounted) return;
    if (ref.read(currentProfileIdProvider) == id) {
      final firstId = ref.read(profilesProvider).firstOrNull?.id;
      ref.read(currentProfileIdProvider.notifier).value = firstId;
    }
  }

  Future<String?> validateConfigWithData(
    List<int> data, {
    String ageSecretKey = '',
  }) => _core.validateConfigWithData(data, ageSecretKey: ageSecretKey);

  Future<void> autoUpdateProfiles() async {
    for (final id in [
      for (final profile in ref.read(profilesProvider)) profile.id,
    ]) {
      final profile = ref.read(profilesProvider).getProfile(id);
      if (profile == null || !profile.autoUpdate) continue;
      final isNotNeedUpdate = profile.lastUpdateDate
          ?.add(profile.autoUpdateDuration)
          .isBeforeNow;
      if (isNotNeedUpdate == false || profile.type != ProfileType.url) {
        continue;
      }
      try {
        await updateProfile(profile);
      } catch (e) {
        commonPrint.log(compactError(e), logLevel: LogLevel.warning);
      }
    }
  }

  Profile? getProfile(int id) => ref.read(profilesProvider).getProfile(id);

  void putProfile(Profile profile) {
    ref.read(profilesProvider.notifier).put(profile);
    if (ref.read(currentProfileIdProvider) != null) return;
    ref.read(currentProfileIdProvider.notifier).value = profile.id;
  }

  Future<List<Profile>> providerUsers(Profile profile) async {
    if (profile.type == ProfileType.custom) return const [];
    final action = ref.read(clashProvidersActionProvider.notifier);
    final users = await action.profilesReferencing(
      ProviderKind.proxy,
      profile.realLabel,
    );
    return [
      for (final user in users)
        if (user.id != profile.id) user,
    ];
  }

  /// Where a profile's own group takes a name, the name stands for that group.
  Future<List<Profile>> proxyUsers(Set<String> names) async {
    final (ruleTargets, dialerTargets) = await (
      database.rulesDao.targetsNaming(names),
      database.proxyDialersDao.targetsNaming(names),
    ).wait;
    final users = <Profile>[];
    for (final profile in ref.read(profilesProvider)) {
      if (profile.type != ProfileType.custom) {
        continue;
      }
      final groups = await database.proxyGroupsDao.query(profile.id).get();
      final inUse = proxyNamesInUse(
        names.difference({for (final group in groups) group.name}),
        groups: groups,
        ruleTargets: ruleTargets[profile.id] ?? const {},
        dialerTargets: dialerTargets[profile.id] ?? const {},
        overrides: profile.overrides,
      );
      if (inUse.isNotEmpty) {
        users.add(profile);
      }
    }
    return users;
  }

  Future<Set<String>> groupsInUse(int profileId, Set<int> groupIds) async {
    final groups = await database.proxyGroupsDao.query(profileId).get();
    final names = {
      for (final group in groups)
        if (groupIds.contains(group.id)) group.name,
    };
    final (ruleTargets, dialerTargets) = await (
      database.rulesDao.targetsNaming(names),
      database.proxyDialersDao.targetsNaming(names),
    ).wait;
    return proxyNamesInUse(
      names,
      groups: groups.where((group) => !groupIds.contains(group.id)),
      ruleTargets: ruleTargets[profileId] ?? const {},
      dialerTargets: dialerTargets[profileId] ?? const {},
      overrides:
          ref.read(profilesProvider).getProfile(profileId)?.overrides ??
          const ProfileOverrides(),
    );
  }

  Future<void> updateProfiles() async {
    for (final id in [
      for (final profile in ref.read(profilesProvider)) profile.id,
    ]) {
      final profile = ref.read(profilesProvider).getProfile(id);
      if (profile == null || profile.type != ProfileType.url) continue;
      await updateProfile(profile, showLoading: true);
    }
  }

  Future<void> updateProfile(
    Profile profile, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref.read(updatingKeysProvider.notifier).start(profile.updatingKey)
        : null;
    try {
      ref.read(profilesProvider.notifier).put(profile);
      final updated = await _download(profile);
      // The download can take minutes; edits and deletes made meanwhile win.
      final latest = ref.read(profilesProvider).getProfile(profile.id);
      if (latest == null) {
        await clearEffect(profile.id);
        return;
      }
      final newProfile = latest.copyWith(
        label: latest.label.takeFirstValid([updated.label]),
        subscriptionInfo: updated.subscriptionInfo,
        lastUpdateDate: updated.lastUpdateDate,
      );
      ref.read(profilesProvider.notifier).put(newProfile);
      _afterProfileSaved(newProfile);
      if (profile.id == ref.read(currentProfileIdProvider)) {
        final autoTest = await ref
            .read(autoTestAfterSubUpdateProvider.notifier)
            .ensureHydrated();
        if (!ref.mounted) return;
        if (autoTest && profile.id == ref.read(currentProfileIdProvider)) {
          ref
              .read(pendingSubUpdateAutoTestProvider.notifier)
              .schedule(profile.id);
        }
        ref
            .read(setupActionProvider.notifier)
            .applyProfileDebounce(silence: true);
      } else {
        final label = ref
            .read(profilesProvider.notifier)
            .labeled(newProfile)
            .realLabel;
        final providers = ref.read(clashProvidersActionProvider.notifier);
        unawaited(
          providers.applyIfReferenced(ProviderKind.proxy, {label}, force: true),
        );
      }
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(profile.updatingKey, operation);
      }
    }
  }

  void _afterProfileSaved(Profile profile) {
    unawaited(_maybeNotifySubscriptionHealth(profile));
    final sec = ref.read(profileSecurityProvider.notifier);
    unawaited(sec.scanProfile(profile, notifyIfDangerous: true));
  }

  Future<void> addProfileFormFile() async {
    final platformFile = await globalState.safeRun(picker.pickerFile);
    if (platformFile == null) return;
    final bytes = await platformFile.readBytes();
    globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    ref.read(currentPageLabelProvider.notifier).toProfiles();
    final profile = await globalState.loadingRun(
      tag: LoadingTag.profiles,
      () => _withAgeSecretKey(
        Profile.normal(label: platformFile.name),
        (profile) => profile.saveFile(
          bytes,
          validate: (path, key) => _core.validateProfile(path, key),
        ),
      ),
      title: currentAppLocalizations.addProfile,
    );
    if (profile != null) {
      putProfile(profile);
      _afterProfileSaved(profile);
    }
  }

  int addCustomProfile(String label) {
    final profile = Profile.custom(label: label);
    putProfile(profile);
    return profile.id;
  }

  void touchProfile(int id) {
    final profile = ref.read(profilesProvider).getProfile(id);
    if (profile == null) return;
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(lastUpdateDate: DateTime.now()));
  }

  Future<CustomProfileImport> readCustomImport(
    int profileId,
    Uint8List bytes,
  ) async {
    final profiles = ref.read(profilesProvider);
    final (ruleProviders, proxies, groupNames) = await (
      database.clashProvidersDao.query().get(),
      database.customProxiesDao.query().get(),
      database.proxyGroupsDao.names(except: profileId).get(),
    ).wait;
    final CustomImportApp app = (
      profileLabels: {
        for (final profile in profiles) ...[profile.label, profile.realLabel],
      },
      profileSources: {
        for (final profile in profiles)
          if (profile.type == ProfileType.url)
            (url: profile.url, ageSecretKey: profile.ageSecretKey):
                profile.realLabel,
      },
      ruleProviderLabels: {
        for (final provider in ruleProviders) provider.label,
      },
      ruleProviderSources: {
        for (final provider in ruleProviders)
          if (provider.isRemote)
            (url: provider.url, ageSecretKey: ''): provider.label,
      },
      proxies: [for (final proxy in proxies) proxy.definition],
      groupNames: groupNames.toSet(),
    );
    try {
      return await compute(readCustomProfileImport, (bytes: bytes, app: app));
    } on CustomImportException catch (error) {
      final appLocalizations = currentAppLocalizations;
      throw MessageException(switch (error.issue) {
        CustomImportIssue.unreadable => appLocalizations.importConfigInvalid,
        CustomImportIssue.ruleType => appLocalizations.failedItem(
          error.item,
          appLocalizations.ruleTextInvalid,
        ),
        CustomImportIssue.entry => appLocalizations.failedItem(
          error.item,
          error.detail,
        ),
      });
    }
  }

  /// [config] replaces what [profileId] holds. The providers it adds are saved
  /// before the groups and rules naming them, and loaded afterwards; the
  /// future completes once they have loaded.
  Future<void> importCustomProfile(int profileId, CustomProfileImport config) {
    final profiles = ref.read(profilesProvider.notifier);
    final clashProviders = ref.read(clashProvidersProvider.notifier);
    final loads = <({String label, Future<void> Function() load})>[];
    for (final (:label, :url, :ageSecretKey, :content)
        in config.proxyProviders) {
      final profile = Profile.normal(
        label: label,
        url: url,
      ).copyWith(ageSecretKey: ageSecretKey);
      profiles.put(profile);
      loads.add((
        label: label,
        load: url.isNotEmpty
            ? () => updateProfile(profile, showLoading: true)
            : () async => profiles.put(
                await profile.saveFile(
                  utf8.encode(content),
                  validate: (path, key) => _core.validateProfile(path, key),
                ),
              ),
      ));
    }
    for (final (:label, :url, ageSecretKey: _, :content)
        in config.ruleProviders) {
      final provider = ClashProvider.create(label: label, url: url);
      clashProviders.put(provider);
      loads.add((
        label: label,
        load: url.isNotEmpty
            ? () => ref
                  .read(resourcesActionProvider.notifier)
                  .updateRuleProvider(provider)
            : () => ref
                  .read(clashProvidersActionProvider.notifier)
                  .putProvider(provider, content: utf8.encode(content)),
      ));
    }
    final customProxies = ref.read(customProxiesProvider.notifier);
    customProxies.putAll([
      for (final definition in config.proxies)
        CustomProxy.fromDefinition(definition),
    ]);
    final proxyIds = {
      for (final proxy in customProxies.value) proxy.name: proxy.id,
    };
    ref.read(proxyGroupsProvider(profileId).notifier).setAll([
      for (final group in config.proxyGroups) group.copyWith(id: snowflake.id),
    ]);
    ref.read(profileRulesProvider(profileId).notifier).setAll([
      for (final rule in config.rules) rule.copyWith(id: snowflake.id),
    ]);
    ref.read(proxyDialersProvider(profileId).notifier).setAll({
      for (final MapEntry(:key, :value) in config.dialers.entries)
        ?proxyIds[key]: value,
    });
    profiles.updateProfile(
      profileId,
      (profile) => profile.copyWith(overrides: config.overrides),
    );
    return globalState.batchRun(
      loads,
      (item) => item.load(),
      label: (item) => item.label,
      concurrency: maxConcurrentImports,
      tag: null,
    );
  }

  void _showProfiles() {
    if (globalState.navigatorKey.currentState?.canPop() ?? false) {
      globalState.navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    ref.read(currentPageLabelProvider.notifier).value = PageLabel.profiles;
  }

  Future<void> addProfileFromLink(
    String link, {
    String? label,
    String ageSecretKey = '',
  }) async {
    _showProfiles();
    final isShare = link.isShareLink || isCompatShareLink(link);
    final profile = await globalState.loadingRun(
      tag: LoadingTag.profiles,
      () => isShare
          ? _fromShareLinks(Profile.normal(label: label), [link])
          : _withAgeSecretKey(
              Profile.normal(
                label: label,
                url: link,
              ).copyWith(ageSecretKey: ageSecretKey),
              _download,
            ),
      title: currentAppLocalizations.addProfile,
    );
    if (profile != null) {
      putProfile(profile);
      _afterProfileSaved(profile);
    }
  }

  /// Ids are taken up front so the list keeps the order of [links]; the share
  /// links among them make up one profile, in the place of the first.
  Future<void> addProfilesFromLinks(List<String> links) async {
    _showProfiles();
    bool isShare(String link) => link.isShareLink || isCompatShareLink(link);
    final shareLinks = [
      for (final link in links)
        if (isShare(link)) link,
    ];
    await globalState.batchRun(
      [
        for (final link in links)
          if (!isShare(link))
            (profile: Profile.normal(url: link), shareLinks: const <String>[])
          else if (link == shareLinks.first)
            (profile: Profile.normal(), shareLinks: shareLinks),
      ],
      (item) async => putProfile(
        await (item.shareLinks.isEmpty
            ? _download(item.profile)
            : _fromShareLinks(item.profile, item.shareLinks)),
      ),
      label: (item) => item.shareLinks.firstOrNull ?? item.profile.url,
      concurrency: maxConcurrentImports,
      tag: LoadingTag.profiles,
    );
  }

  Future<Profile> _download(Profile profile) => profile.update(
    validate: (path, key) => _core.validateProfile(path, key),
    onDeviceMeta: (meta) {
      if (ref.mounted) {
        ref
            .read(subscriptionInsightsProvider.notifier)
            .setMeta(profile.id, meta);
      }
    },
  );

  Future<Profile> _withAgeSecretKey(
    Profile profile,
    Future<Profile> Function(Profile profile) save,
  ) async {
    try {
      return await save(profile);
    } on AgeSecretKeyRequiredException {
      final key = (await dialogs.showAgeSecretKeyInput())?.trim();
      if (key == null || key.isEmpty) {
        rethrow;
      }
      return save(profile.copyWith(ageSecretKey: key));
    }
  }

  Future<Profile> _fromShareLinks(Profile profile, List<String> links) async {
    final l10n = currentAppLocalizations;
    final perLink = List.generate(
      links.length,
      (_) => <Map<String, dynamic>>[],
    );
    final coreInputs = <({int owner, String link})>[];
    for (final (index, link) in links.indexed) {
      if (isCompatShareLink(link)) {
        final compat = decodeCompatShareLine(link);
        perLink[index].addAll(compat.proxies);
        for (final inner in compat.innerLinks) {
          coreInputs.add((owner: index, link: inner));
        }
      } else {
        coreInputs.add((owner: index, link: link));
      }
    }
    if (coreInputs.isNotEmpty) {
      final decoded = await _core.decodeShareLinks([
        for (final item in coreInputs) item.link,
      ]);
      for (var i = 0; i < decoded.length && i < coreInputs.length; i++) {
        perLink[coreInputs[i].owner].addAll(decoded[i]);
      }
    }
    final taken = {...reservedCustomProxyNames};
    final proxies = <Map<String, dynamic>>[];
    for (final (index, definitions) in perLink.indexed) {
      if (definitions.isEmpty) {
        throw MessageException(
          links.length == 1
              ? l10n.shareLinksInvalid
              : l10n.shareLinkUnreadable(links[index]),
        );
      }
      for (final definition in definitions) {
        final name = freeProxyName(linkProxyName(definition), taken);
        proxies.add({...definition, 'name': name});
      }
    }
    final first = proxies.first['name'] as String;
    final label = proxies.length == 1
        ? first
        : l10n.proxiesProfileLabel(first, proxies.length);
    final config = await encodeYamlTask({'proxies': proxies});
    return profile
        .copyWith(label: profile.label.takeFirstValid([label]))
        .saveFile(
          utf8.encode(config),
          validate: (path, _) => _core.validateConfig(path),
        );
  }

  Future<void> addProfileFormQrCode() async {
    final url = await globalState.safeRun(picker.pickerConfigQRCode);
    if (url != null) unawaited(addProfileFromLink(url));
  }

  Future<WarpGeneratedProfile?> addCloudflareWarpProfile({
    WarpTransportMode mode = WarpTransportMode.wireguard,
    Future<WarpGeneratedProfile> Function()? register,
  }) async {
    _showProfiles();
    final appLocalizations = currentAppLocalizations;
    dialogs.showBanner(appLocalizations.warpBackupGenerating);
    final loading = ref.read(loadingProvider(LoadingTag.profiles).notifier)
      ..start();
    try {
      final generated = await switch ((register, mode)) {
        (final fn?, _) => fn(),
        (null, WarpTransportMode.masque) => registerCloudflareMasqueProfile(),
        (null, WarpTransportMode.amneziaWg) => registerCloudflareWarpProfile(
          amneziaWg: true,
        ),
        (null, WarpTransportMode.wireguard) => registerCloudflareWarpProfile(),
      };
      if (!ref.mounted) return null;
      final label = switch (mode) {
        WarpTransportMode.wireguard => 'Cloudflare WARP',
        WarpTransportMode.amneziaWg => 'Cloudflare WARP AmneziaWG',
        WarpTransportMode.masque => 'Cloudflare WARP MASQUE',
      };
      final profile = await Profile.normal(label: label).saveFile(
        generated.yamlBytes,
        validate: (path, key) => _core.validateProfile(path, key),
      );
      if (!ref.mounted) return null;
      putProfile(profile);
      dialogs.showBanner(
        appLocalizations.warpProfileCreatedTip(generated.ipv4),
        level: BannerLevel.success,
      );
      return generated;
    } catch (error, stackTrace) {
      commonPrint.log(
        'addCloudflareWarpProfile failed: ${compactError(error)}, $stackTrace',
        logLevel: LogLevel.warning,
      );
      final detail = userFacingErrorMessage(error, appLocalizations);
      dialogs.showBanner(
        appLocalizations.warpProfileFailedTip(detail),
        level: BannerLevel.error,
      );
      return null;
    } finally {
      if (ref.mounted) unawaited(loading.stop());
    }
  }

  Future<void> clearEffect(int profileId) async {
    final file = File(await appPath.getProfilePath(profileId.toString()));
    if (await file.exists()) await file.safeDelete(recursive: true);
    try {
      await _core.api.clearEffect(profileId);
    } catch (error) {
      final level = coreFailureLogLevel(error);
      commonPrint.log(
        'clearEffect($profileId) failed: $error',
        logLevel: level,
      );
    }
  }
}
