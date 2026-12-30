part of '../action.dart';

typedef BackupDelivery = Future<bool> Function(String archivePath);

/// Returns the archive to restore, or null when the user backed out. A source
/// that downloads writes to [downloadPath], which is removed afterwards.
typedef BackupFetch = Future<String?> Function(String downloadPath);

@Riverpod(keepAlive: true)
class BackupAction extends _$BackupAction {
  static const _customWallpaperEntry = 'custom_wallpaper.img';

  @override
  void build() {}

  Future<bool> backup(BackupDelivery deliver) {
    return _withWorkDir((workDir) async {
      return deliver(await _createArchive(workDir));
    });
  }

  Future<bool> restore(RestoreOption option, BackupFetch fetch) {
    return _withWorkDir((workDir) async {
      final archivePath = await fetch(join(workDir, 'download.zip'));
      if (archivePath == null) {
        return false;
      }
      final stagingDirPath = join(workDir, 'staging');
      final MigrationData data;
      try {
        data = await restoreTask((
          archivePath: archivePath,
          stagingDirPath: stagingDirPath,
        ));
      } on BackupException catch (e) {
        throw _backupError(e);
      }
      await applyRestore(data, option, stagingDirPath: stagingDirPath);
      return true;
    });
  }

  Future<bool> _withWorkDir(Future<bool> Function(String workDir) run) async {
    final workDir = Directory(join(await appPath.tempPath, 'backup$uniqueId'));
    await workDir.create(recursive: true);
    try {
      return await run(workDir.path);
    } finally {
      await workDir.safeDelete(recursive: true);
      await _discardLegacyStaging();
    }
  }

  /// Earlier versions staged restores in the home directory and never removed
  /// the downloaded archive.
  Future<void> _discardLegacyStaging() async {
    final homeDirPath = await appPath.homeDirPath;
    await File(join(homeDirPath, 'backup.zip')).safeDelete();
    await Directory(join(homeDirPath, 'restore')).safeDelete(recursive: true);
  }

  MessageException _backupError(BackupException error) {
    return MessageException(switch (error.failure) {
      BackupFailure.invalid => currentAppLocalizations.invalidBackupFile,
      BackupFailure.newerVersion =>
        currentAppLocalizations.backupFromNewerVersion,
      BackupFailure.tooManyEntries =>
        currentAppLocalizations.backupTooManyFiles(maxBackupEntries),
      BackupFailure.tooLarge => currentAppLocalizations.backupTooLarge(
        maxBackupExtractedBytes ~/ (1024 * 1024),
      ),
    });
  }

  Future<String> _createArchive(String workDir) async {
    final databaseSnapshotPath = join(workDir, backupDatabaseName);
    await database.customStatement('VACUUM INTO ?', [databaseSnapshotPath]);
    final (profileIds, scriptIds, providers, mitmModules) = await (
      database.profilesDao.query().map((item) => item.id).get(),
      database.scriptsDao.query().map((item) => item.id).get(),
      database.clashProvidersDao.query().get(),
      database.mitmModulesDao.query().get(),
    ).wait;
    final config = ref.read(configProvider);
    final configMap = config.copyWith.tailscale(authKey: '').toJson();
    configMap['version'] = await preferences.getVersion();
    await ref.read(dailyTrafficProvider.notifier).flush();
    final plugin = ref.read(mobileAppPluginProvider);
    configMap[SmartHubBackupCodec.key] = await SmartHubBackupCodec.exportExtras(
      exportHotspotState: plugin?.exportHotspotState,
      exportBankPrivacyState: plugin?.exportBankPrivacyState,
      hideTimeoutProxies: config.proxiesStyleProps.hideTimeoutProxies,
    );
    final archivePath = join(workDir, 'backup.zip');
    final homeDirPath = await appPath.homeDirPath;
    final entries = [
      ...BackupEntries.of(
        profileIds: profileIds,
        scriptIds: scriptIds,
        providers: providers,
        mitmModules: mitmModules,
      ),
      if (await File(
        BackupEntries.resolve(homeDirPath, _customWallpaperEntry),
      ).exists())
        _customWallpaperEntry,
    ];
    try {
      await backupTask((
        archivePath: archivePath,
        configMap: configMap,
        databaseSnapshotPath: databaseSnapshotPath,
        homeDirPath: homeDirPath,
        entries: entries,
      ));
    } on BackupException catch (e) {
      throw _backupError(e);
    }
    return archivePath;
  }

  @visibleForTesting
  Future<void> applyRestore(
    MigrationData data,
    RestoreOption option, {
    String? stagingDirPath,
  }) async {
    final configMap = data.configMap;
    final config = option == RestoreOption.onlyProfiles || configMap == null
        ? null
        : Config.fromJson(configMap);
    final isOverride =
        ref.read(appSettingProvider).restoreStrategy ==
        RestoreStrategy.override;
    final previousProviders = await database.clashProvidersDao.query().get();
    final putBack = stagingDirPath == null
        ? null
        : await _copyStagedFiles(
            data,
            stagingDirPath,
            includeSettingsFiles: config != null,
          );
    try {
      await database.restore(
        data.profiles,
        data.scripts,
        data.rules,
        data.disabledRules,
        data.proxyGroups,
        clashProviders: data.clashProviders,
        customProxies: data.customProxies,
        proxyDialers: data.proxyDialers,
        mitmModules: data.mitmModules,
        isOverride: isOverride,
      );
    } catch (_) {
      await putBack?.call();
      rethrow;
    }
    await _clearReplacedProviderCaches(previousProviders);
    await _clearOutdatedCompiledRuleSets(data.clashProviders);
    if (config == null) {
      await _restoreMitmModules();
      return;
    }
    await _syncRestoredWallpaper(
      stagingDirPath: stagingDirPath,
      isOverride: isOverride,
    );
    final rawExtras = switch (configMap?[SmartHubBackupCodec.key]) {
      final Map map => Map<String, dynamic>.from(map),
      _ => null,
    };
    bool? restoredHideTimeout;
    if (rawExtras != null) {
      restoredHideTimeout = await _restoreSmartHubExtras(
        rawExtras,
        isOverride: isOverride,
      );
    }
    if (!ref.mounted) {
      return;
    }
    // A desktop backup carries no package lists; the apps picked here stay.
    final accessControlProps = config.vpnProps.accessControlProps.hasPackages
        ? config.vpnProps.accessControlProps
        : ref.read(vpnSettingProvider).accessControlProps;
    writeConfig(
      ref,
      config.copyWith(
        davProps: config.davProps ?? ref.read(davSettingProvider),
        // A backup carries no auth key; the one entered here stays.
        tailscale: config.tailscale.copyWith(
          authKey: ref.read(tailscaleSettingProvider).authKey,
        ),
        proxiesStyleProps: restoredHideTimeout == null
            ? config.proxiesStyleProps
            : config.proxiesStyleProps.copyWith(
                hideTimeoutProxies: restoredHideTimeout,
              ),
        vpnProps: config.vpnProps.copyWith(
          accessControlProps: accessControlProps,
        ),
      ),
    );
    if (unusableMixedPort(configMap?['patchClashConfig']) case final value?) {
      dialogs.showMixedPortReset(value, config.patchClashConfig.mixedPort);
    }
    if (rawExtras != null && ref.mounted) {
      await _wakeRestoredSmartHubProviders();
    } else if (ref.mounted) {
      ref.invalidate(wallpaperProvider);
      await ref.read(wallpaperProvider.notifier).ensureHydrated();
    }
    if (!ref.mounted) {
      return;
    }
    await _restoreMitmModules();
  }

  Future<void> _syncRestoredWallpaper({
    required String? stagingDirPath,
    required bool isOverride,
  }) async {
    if (stagingDirPath == null) return;
    final homeDirPath = await appPath.homeDirPath;
    final targetPath = BackupEntries.resolve(
      homeDirPath,
      _customWallpaperEntry,
    );
    final staged = File(
      BackupEntries.resolve(stagingDirPath, _customWallpaperEntry),
    );
    if (await staged.exists()) {
      await preferences.setWallpaperPath(targetPath);
      evictWallpaperImageCache(targetPath);
    } else if (isOverride) {
      await File(targetPath).safeDelete();
      await preferences.setWallpaperPath(null);
      evictWallpaperImageCache(targetPath);
    }
  }

  Future<bool?> _restoreSmartHubExtras(
    Map<String, dynamic> rawExtras, {
    required bool isOverride,
  }) async {
    final plugin = ref.read(mobileAppPluginProvider);
    ref.read(dailyTrafficProvider.notifier).discardPendingSave();
    bool? restoredHideTimeout;
    try {
      await SmartHubBackupCodec.restoreExtras(
        rawExtras,
        isOverride: isOverride,
        exportHotspotState: plugin?.exportHotspotState,
        importHotspotState: plugin == null
            ? null
            : (rawJson) async {
                await plugin.importHotspotState(rawJson);
              },
        exportBankPrivacyState: plugin?.exportBankPrivacyState,
        importBankPrivacyState: plugin == null
            ? null
            : (rawJson) => plugin.importBankPrivacyState(rawJson),
        setHideTimeoutProxies: (value) => restoredHideTimeout = value,
      );
    } finally {
      if (ref.mounted) {
        ref.invalidate(dailyTrafficProvider);
      }
    }
    if (!ref.mounted) {
      return restoredHideTimeout;
    }
    ref.invalidate(adBlockShieldProvider);
    ref.invalidate(autoDecoySniProvider);
    ref.invalidate(customDecoySniProvider);
    ref.invalidate(decoyMethodProvider);
    ref.invalidate(decoyTtlProvider);
    ref.invalidate(tlsFragmentProvider);
    ref.invalidate(dpiAdvancedConfigProvider);
    ref.invalidate(smartGroupUpgradeProvider);
    ref.invalidate(optimize4gPresetProvider);
    ref.invalidate(speedBoostPresetProvider);
    ref.invalidate(autoFailoverProvider);
    ref.invalidate(privacyScreenShieldProvider);
    ref.invalidate(customSniOverrideProvider);
    ref.invalidate(expiryAlertsEnabledProvider);
    ref.invalidate(trustedSecurityProfilesProvider);
    ref.invalidate(hardenedSecurityProfilesProvider);
    ref.invalidate(autoVpnOnCellularProvider);
    ref.invalidate(autoVpnOffWifiProvider);
    ref.invalidate(autoStartOnBootProvider);
    ref.invalidate(autoVpnTrustedWifiOnlyProvider);
    ref.invalidate(autoVpnOnUntrustedWifiProvider);
    ref.invalidate(autoVpnStandbyOnWifiProvider);
    ref.invalidate(oomGuardRootProvider);
    ref.invalidate(certPinsProvider);
    ref.invalidate(tetherPreferredShareModeProvider);
    ref.invalidate(dailyTrafficEnabledProvider);
    ref.invalidate(autoTestAfterSubUpdateProvider);
    ref.invalidate(autoSortAfterDelayTestProvider);
    ref.invalidate(mobileDelayTestConcurrencyProvider);
    ref.invalidate(autoShareOnVpnProvider);
    ref.invalidate(tetherIncludeUsbProvider);
    ref.invalidate(autoSwitchNodeByNetworkProvider);
    ref.invalidate(rootHotspotShareProvider);
    ref.invalidate(expertModeProvider);
    ref.invalidate(singleDeviceGuardProvider);
    ref.invalidate(subscriptionInsightsProvider);
    ref.invalidate(portalAccountsProvider);
    ref.invalidate(wallpaperProvider);
    return restoredHideTimeout;
  }

  Future<void> _wakeRestoredSmartHubProviders() async {
    final cellular = ref.read(autoVpnOnCellularProvider.notifier);
    await Future.wait<Object?>([
      ref.read(privacyScreenShieldProvider.notifier).ensureHydrated(),
      ref.read(adBlockShieldProvider.notifier).ensureHydrated(),
      ref.read(autoDecoySniProvider.notifier).ensureHydrated(),
      ref.read(customDecoySniProvider.notifier).ensureHydrated(),
      ref.read(decoyMethodProvider.notifier).ensureHydrated(),
      ref.read(decoyTtlProvider.notifier).ensureHydrated(),
      ref.read(tlsFragmentProvider.notifier).ensureHydrated(),
      ref.read(dpiAdvancedConfigProvider.notifier).ensureHydrated(),
      ref.read(smartGroupUpgradeProvider.notifier).ensureHydrated(),
      ref.read(autoFailoverProvider.notifier).ensureHydrated(),
      ref.read(customSniOverrideProvider.notifier).ensureHydrated(),
      ref.read(expiryAlertsEnabledProvider.notifier).ensureHydrated(),
      ref.read(optimize4gPresetProvider.notifier).ensureHydrated(),
      ref.read(speedBoostPresetProvider.notifier).ensureHydrated(),
      ref.read(trustedSecurityProfilesProvider.notifier).ensureHydrated(),
      cellular.ensureHydrated(),
      ref.read(autoVpnOffWifiProvider.notifier).ensureHydrated(),
      ref.read(autoStartOnBootProvider.notifier).ensureHydrated(),
      ref.read(autoVpnTrustedWifiOnlyProvider.notifier).ensureHydrated(),
      ref.read(autoVpnOnUntrustedWifiProvider.notifier).ensureHydrated(),
      ref.read(autoVpnStandbyOnWifiProvider.notifier).ensureHydrated(),
      ref.read(oomGuardRootProvider.notifier).ensureHydrated(),
      ref.read(certPinsProvider.notifier).ensureHydrated(),
      ref.read(tetherPreferredShareModeProvider.notifier).ensureHydrated(),
      ref.read(dailyTrafficEnabledProvider.notifier).ensureHydrated(),
      ref.read(dailyTrafficProvider.notifier).ensureHydrated(),
      ref.read(autoTestAfterSubUpdateProvider.notifier).ensureHydrated(),
      ref.read(autoSortAfterDelayTestProvider.notifier).ensureHydrated(),
      ref.read(mobileDelayTestConcurrencyProvider.notifier).ensureHydrated(),
      ref.read(autoShareOnVpnProvider.notifier).ensureHydrated(),
      ref.read(tetherIncludeUsbProvider.notifier).ensureHydrated(),
      ref.read(autoSwitchNodeByNetworkProvider.notifier).ensureHydrated(),
      ref.read(rootHotspotShareProvider.notifier).ensureHydrated(),
      ref.read(expertModeProvider.notifier).ensureHydrated(),
      ref.read(singleDeviceGuardProvider.notifier).ensureHydrated(),
      ref.read(wallpaperProvider.notifier).ensureHydrated(),
    ]);
    if (!ref.mounted) {
      return;
    }
    ref.invalidate(subscriptionInsightsProvider);
    ref.invalidate(portalAccountsProvider);
    ref.read(subscriptionInsightsProvider);
    ref.read(portalAccountsProvider);
    if (ref.read(optimize4gPresetProvider)) {
      ref.read(optimize4gPresetProvider.notifier).applyOwnPreset();
    } else if (ref.read(speedBoostPresetProvider)) {
      ref.read(speedBoostPresetProvider.notifier).applyOwnPreset();
    }
    if (ref.read(singleDeviceGuardProvider)) {
      ref.read(singleDeviceGuardProvider.notifier).reapplyLockdown();
    }
    if (ref.read(mobileAppPluginProvider) != null) {
      await cellular.pushAutoVpnSettings();
      if (!ref.mounted) {
        return;
      }
    }
    if (ref.read(initProvider)) {
      ref
          .read(setupActionProvider.notifier)
          .applyProfileDebounce(force: true, silence: true);
    }
  }

  Future<void> _restoreMitmModules() async {
    final action = ref.read(mitmModulesActionProvider.notifier);
    await action.recheckConsent();
    await action.clean();
    if (ref.mounted) {
      unawaited(action.autoUpdate());
    }
  }

  /// The files go in before the rows that name them, so the returned callback
  /// is how a restore whose rows fail takes them back out.
  Future<Future<void> Function()> _copyStagedFiles(
    MigrationData data,
    String stagingDirPath, {
    required bool includeSettingsFiles,
  }) async {
    final homeDirPath = await appPath.homeDirPath;
    final replacedDirPath = join(stagingDirPath, 'replaced');
    final copied = <String, bool>{};
    Future<void> putBack() async {
      for (final MapEntry(key: entry, value: replaced) in copied.entries) {
        final target = BackupEntries.resolve(homeDirPath, entry);
        if (replaced) {
          await File(
            BackupEntries.resolve(replacedDirPath, entry),
          ).safeCopy(target);
        } else {
          await File(target).safeDelete();
        }
      }
    }

    final entries = [
      ...BackupEntries.ofData(data),
      if (includeSettingsFiles) _customWallpaperEntry,
    ];
    try {
      for (final entry in entries) {
        final staged = File(BackupEntries.resolve(stagingDirPath, entry));
        if (!await staged.exists()) {
          continue;
        }
        final target = File(BackupEntries.resolve(homeDirPath, entry));
        final replaced = await target.exists();
        if (replaced) {
          await target.safeCopy(BackupEntries.resolve(replacedDirPath, entry));
        }
        copied[entry] = replaced;
        await staged.safeCopy(target.path);
      }
    } catch (_) {
      await putBack();
      rethrow;
    }
    return putBack;
  }

  Future<void> _clearReplacedProviderCaches(
    List<ClashProvider> previousProviders,
  ) async {
    final kept = (await database.clashProvidersDao.fileNames().get()).toSet();
    for (final provider in previousProviders) {
      if (kept.contains(provider.fileName)) {
        continue;
      }
      await File(await provider.path).safeDelete();
      await File(await provider.compiledPath).safeDelete();
    }
  }

  /// A restored source outdates the mrs compiled from the one it replaced.
  Future<void> _clearOutdatedCompiledRuleSets(
    List<ClashProvider> restored,
  ) async {
    for (final provider in restored) {
      if (!provider.isRemote) {
        await File(await provider.compiledPath).safeDelete();
      }
    }
  }
}
