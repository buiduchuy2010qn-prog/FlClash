part of '../action.dart';

@Riverpod(keepAlive: true)
class CommonAction extends _$CommonAction {
  CoreController get _core => ref.read(coreHandlerProvider);
  StreamSubscription<TrafficSample>? _trafficSubscription;
  var _trafficFeed = TrafficFeed.off;
  var _trafficFeedGeneration = 0;
  bool _isUpdateDialogOpen = false;
  CancelToken? _updateCancelToken;

  @override
  void build() {
    ref.onDispose(() => _trafficSubscription?.cancel());
    ref.listen(coreStatusProvider, (_, _) => _syncTrafficFeed());
    ref.listen(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
      (prev, next) {
        if (prev != next) {
          ref.read(dailyTrafficProvider.notifier).clearSessionBaseline();
        }
        _syncTrafficFeed();
      },
    );
  }

  void toggleRunning() {
    final running = !ref.read(isStartProvider);
    if (running && ref.read(coreStatusProvider) == CoreStatus.disconnected) {
      ref.read(setupActionProvider.notifier).resumeOnRestart();
      unawaited(
        globalState.safeRun(ref.read(coreActionProvider.notifier).restartCore),
      );
      return;
    }
    unawaited(
      globalState.safeRun(
        () => ref
            .read(setupActionProvider.notifier)
            .setRunning(
              running,
              initialize: running && !ref.read(initProvider),
            ),
      ),
    );
  }

  void updateSpeedStatistics() {
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(showTrayTitle: !state.showTrayTitle));
  }

  void updateMonochromeTrayIcon() {
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(monochromeTrayIcon: !state.monochromeTrayIcon),
        );
  }

  void updateMode() {
    ref.read(patchClashConfigProvider.notifier).update((state) {
      final index = Mode.values.indexWhere((item) => item == state.mode);
      if (index == -1) return state;
      final nextIndex = index + 1 > Mode.values.length - 1 ? 0 : index + 1;
      return state.copyWith(mode: Mode.values[nextIndex]);
    });
  }

  /// The subscription ends with [TrafficFeed.off], so a feed nobody shows
  /// costs the Core nothing.
  void setTrafficFeed(TrafficFeed feed) {
    if (_trafficFeed == feed) {
      return;
    }
    _trafficFeed = feed;
    _syncTrafficFeed();
  }

  void _syncTrafficFeed() {
    final generation = ++_trafficFeedGeneration;
    unawaited(_trafficSubscription?.cancel());
    _trafficSubscription = null;
    if (_trafficFeed == TrafficFeed.off ||
        ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    final onlyProxy = ref.read(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
    );
    _trafficSubscription = _core.api
        .watchTraffic(
          intervalMs: 1000,
          onlyProxy: onlyProxy,
          changesOnly: _trafficFeed == TrafficFeed.changesOnly,
        )
        .listen(
          (sample) {
            if (generation != _trafficFeedGeneration ||
                _trafficFeed == TrafficFeed.off) {
              return;
            }
            ref
                .read(trafficsProvider.notifier)
                .addTraffic(trafficOf(sample.up, sample.down));
            final total = trafficOf(sample.totalUp, sample.totalDown);
            ref.read(totalTrafficProvider.notifier).value = total;
            ref
                .read(dailyTrafficProvider.notifier)
                .recordTotalSample(
                  up: total.up.toInt(),
                  down: total.down.toInt(),
                );
          },
          onError: (Object error) => commonPrint.log(
            'traffic feed error: ${compactError(error)}',
            logLevel: coreFailureLogLevel(error),
          ),
        );
  }

  Future<bool> autoCheckUpdate() async {
    final setting = ref.read(appSettingProvider);
    if (!setting.autoCheckUpdate) return false;
    final Map<String, dynamic>? res;
    try {
      res = await request.checkForUpdate(setting.updateChannel);
    } catch (error) {
      commonPrint.log(
        'checkForUpdate failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return false;
    }
    await checkUpdateResultHandle(data: res);
    return res != null;
  }

  TextSpan _releaseSpan(BuildContext context, String tagName, String? body) {
    final version = parseReleaseChangelog(body);
    return TextSpan(
      text: '$tagName \n',
      style: AppTextStyle.title2.of(context),
      children: version == null
          ? [
              TextSpan(text: '\n', style: AppTextStyle.subheadline.of(context)),
              for (final submit in parseReleaseBody(body))
                TextSpan(
                  text: '- $submit \n',
                  style: AppTextStyle.subheadline.of(context),
                ),
            ]
          : _changelogSpans(context, version),
    );
  }

  List<TextSpan> _changelogSpans(
    BuildContext context,
    ChangelogVersion version,
  ) {
    return [
      for (final group in version.visibleGroups) ...[
        TextSpan(
          text:
              '\n${changelogGroupTitle(currentAppLocalizations, group.type)}\n',
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(
                color: group.type == ChangelogType.breaking
                    ? context.colorScheme.error
                    : context.colorScheme.primary,
              ),
        ),
        for (final entry in group.entries)
          TextSpan(
            text: '• ${entry.text}\n',
            style: AppTextStyle.subheadline.of(context),
          ),
      ],
    ];
  }

  Future<void> checkUpdateResultHandle({
    Map<String, dynamic>? data,
    bool isUser = false,
  }) async {
    if (data != null) {
      final tag = data['tag_name'] as String;
      var existing = ref.read(updateDownloadStateProvider);
      if (existing is UpdateReady && !updateTargetExistsSync(existing.path)) {
        ref.read(updateDownloadStateProvider.notifier).value = null;
        existing = null;
      }
      if (existing is UpdateReady && existing.tag == tag) {
        if (isUser) {
          unawaited(installUpdate());
        }
        return;
      }
      if (existing != null && existing.tag == tag) {
        if (isUser) {
          dialogs.showBanner(
            existing is UpdateInstalling
                ? currentAppLocalizations.updateInstalling
                : currentAppLocalizations.updateDownloadStarted,
          );
        }
        return;
      }
      final context = globalState.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      if (_isUpdateDialogOpen) return;
      _isUpdateDialogOpen = true;
      final bool? res;
      final asset = selfUpdateAsset;
      try {
        res = await dialogs.showMessage(
          title: currentAppLocalizations.discoverNewVersion,
          message: _releaseSpan(context, tag, data['body'] as String?),
          confirmText: asset == null
              ? currentAppLocalizations.goDownload
              : currentAppLocalizations.update,
          cancelText: isUser ? null : currentAppLocalizations.noLongerRemind,
        );
      } finally {
        _isUpdateDialogOpen = false;
      }
      if (res == true) {
        if (asset == null) {
          _openReleasePage(tag);
        } else {
          unawaited(_downloadUpdate(tag, updateAssetName(tag, asset)));
        }
      } else if (!isUser && res == false) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(autoCheckUpdate: false));
      }
    } else if (isUser) {
      unawaited(
        dialogs.showAlert(
          title: currentAppLocalizations.checkUpdate,
          message: TextSpan(text: currentAppLocalizations.checkUpdateError),
        ),
      );
    }
  }

  void _openReleasePage(String tag) {
    unawaited(openReleasePage(tag));
  }

  /// Downloads the latest release for this build even when it is not newer.
  Future<void> testUpdateDownload() async {
    final asset = selfUpdateAsset;
    if (asset == null || ref.read(updateDownloadStateProvider) != null) {
      return;
    }
    final channel = ref.read(appSettingProvider).updateChannel;
    final release = await globalState.loadingRun(
      () => switch (channel) {
        UpdateChannel.stable => request.latestPlatformRelease(
          asset: asset,
          os: currentReleaseOs,
        ),
        UpdateChannel.pre => request.newestOfAllReleases(
          asset: asset,
          os: currentReleaseOs,
        ),
      },
      title: currentAppLocalizations.updateDownloadTest,
      tag: LoadingTag.checkUpdate,
    );
    if (release == null) return;
    final tag = release['tag_name'] as String;
    await _downloadUpdate(tag, updateAssetName(tag, asset));
  }

  Future<void> _prepareUpdateDir(String directory, String keepName) async {
    final updateDir = Directory(directory);
    if (await updateDir.exists()) {
      await for (final entity in updateDir.list(followLinks: false)) {
        if (basename(entity.path) != keepName) {
          await safeDeletePath(entity.path);
        }
      }
    } else {
      await updateDir.create(recursive: true);
    }
  }

  Future<void> _downloadUpdate(String tag, String name) async {
    final download = ref.read(updateDownloadStateProvider.notifier);
    final existing = download.value;
    if (existing != null) {
      if (existing is UpdateReady &&
          existing.tag == tag &&
          updateTargetExistsSync(existing.path)) {
        unawaited(installUpdate());
        return;
      }
      if (existing.tag == tag || existing is UpdateInstalling) {
        return;
      }
      cancelUpdateDownload();
    }
    final cancelToken = CancelToken();
    _updateCancelToken = cancelToken;
    download.value = UpdateDownloading(tag);
    dialogs.showBanner(currentAppLocalizations.updateDownloadStarted);
    try {
      final directory = await appPath.updateDirPath;
      await _prepareUpdateDir(directory, name);
      var shown = 0;
      var lastTotal = 0;
      var lastSampleAt = DateTime.now();
      var lastSampleBytes = 0;
      var smoothedSpeed = 0;
      final path = await request.downloadVerifiedRelease(
        tag: tag,
        name: name,
        directory: directory,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (!identical(_updateCancelToken, cancelToken)) {
            return;
          }
          lastTotal = total;
          final now = DateTime.now();
          final elapsedMs = now.difference(lastSampleAt).inMilliseconds;
          if (elapsedMs >= 250 || (received == total && elapsedMs > 0)) {
            final delta = received - lastSampleBytes;
            if (delta > 0 && elapsedMs > 0) {
              final instant = (delta * 1000) ~/ elapsedMs;
              smoothedSpeed = smoothedSpeed == 0
                  ? instant
                  : (smoothedSpeed * 6 + instant * 4) ~/ 10;
            }
            lastSampleAt = now;
            lastSampleBytes = received;
          }
          // Every chunk would otherwise rebuild the status on its own frame.
          final step = total > 0 ? total / 100 : 1 << 20;
          if (received - shown < step && elapsedMs < 250 && received != total) {
            return;
          }
          shown = received;
          download.value = UpdateDownloading(
            tag,
            received: received,
            total: total,
            speedBytesPerSec: smoothedSpeed,
          );
        },
        onVerifying: () {
          if (!identical(_updateCancelToken, cancelToken)) {
            return;
          }
          download.value = UpdateVerifying(tag, total: lastTotal);
        },
      );
      final ready = switch (macosAppUpdate) {
        final macos? => await macos.stage(path, directory),
        null => path,
      };
      final verifiedSha256 = await updateIntegritySha256(ready);
      if (cancelToken.cancelError case final cancelled?) throw cancelled;
      if (!identical(_updateCancelToken, cancelToken)) {
        return;
      }
      download.value = UpdateReady(tag, ready, sha256: verifiedSha256);
      final isResumed =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (system.isAndroid && app != null && isResumed) {
        unawaited(installUpdate());
      } else {
        dialogs.showBanner(
          currentAppLocalizations.updateReadyTip,
          level: BannerLevel.success,
          onTap: () => unawaited(installUpdate()),
        );
      }
    } catch (error) {
      if (!identical(_updateCancelToken, cancelToken)) {
        return;
      }
      download.value = null;
      await clearUpdateDownloads();
      await _handleDownloadError(tag, error);
    } finally {
      if (identical(_updateCancelToken, cancelToken)) {
        _updateCancelToken = null;
      }
    }
  }

  Future<void> _handleDownloadError(String tag, Object error) async {
    if (error is DioException && CancelToken.isCancel(error)) {
      return;
    }
    if (error is ReleaseFileMissingException) {
      _openReleasePage(tag);
      dialogs.showBanner(currentAppLocalizations.updateFileMissing);
      return;
    }
    commonPrint.log(
      'Update download failed: ${compactError(error)}',
      logLevel: LogLevel.warning,
    );
    await _showUpdateFailure(
      tag,
      userFacingErrorMessage(error, currentAppLocalizations),
    );
  }

  void cancelUpdateDownload() {
    _updateCancelToken?.cancel();
  }

  Future<void> discardUpdate() async {
    if (ref.read(updateDownloadStateProvider) is! UpdateReady) return;
    ref.read(updateDownloadStateProvider.notifier).value = null;
    await clearUpdateDownloads();
  }

  Future<bool> _verifyReadyUpdate(
    UpdateReady download, {
    MacosAppUpdate? macos,
  }) async {
    ref.read(updateDownloadStateProvider.notifier).value = UpdateVerifying(
      download.tag,
    );
    var verified = await verifyUpdateTargetIntegrity(download);
    if (!ref.mounted) return false;
    if (verified && macos != null) {
      try {
        await macos.verifyStagedApp(download.path);
      } catch (error) {
        commonPrint.log(
          'Pre-install macOS codesign check failed: ${compactError(error)}',
          logLevel: LogLevel.warning,
        );
        verified = false;
      }
      if (!ref.mounted) return false;
    }
    if (verified) {
      ref.read(updateDownloadStateProvider.notifier).value = UpdateInstalling(
        download.tag,
        download.path,
      );
      return true;
    }
    commonPrint.log(
      'Pre-install update verification failed for ${download.tag}',
      logLevel: LogLevel.warning,
    );
    ref.read(updateDownloadStateProvider.notifier).value = null;
    await safeDeletePath(download.path);
    await clearUpdateDownloads();
    if (!ref.mounted) return false;
    await _showUpdateFailure(
      download.tag,
      currentAppLocalizations.updateNotVerified,
    );
    return false;
  }

  Future<void> installUpdate() async {
    final download = ref.read(updateDownloadStateProvider);
    if (download is! UpdateReady) return;
    ref.read(updateDownloadStateProvider.notifier).value = UpdateInstalling(
      download.tag,
      download.path,
    );
    if (system.isAndroid) {
      final android = app;
      if (android != null && !await _mayInstallApk(android, download.tag)) {
        ref.read(updateDownloadStateProvider.notifier).value =
            updateTargetExistsSync(download.path) ? download : null;
        return;
      }
      if (!await _verifyReadyUpdate(download)) {
        return;
      }
      final status = await android?.installPackage(download.path);
      if (status == null ||
          packageInstallAborted(status) ||
          packageInstallHandedOff(status)) {
        ref.read(updateDownloadStateProvider.notifier).value =
            updateTargetExistsSync(download.path) ? download : null;
        return;
      }
      if (packageInstallSucceeded(status)) {
        ref.read(updateDownloadStateProvider.notifier).value = null;
        await clearUpdateDownloads();
        return;
      }
      ref.read(updateDownloadStateProvider.notifier).value =
          updateTargetExistsSync(download.path) ? download : null;
      await _showUpdateFailure(
        download.tag,
        currentAppLocalizations.updateInstallFailed,
      );
      return;
    }
    if (macosAppUpdate case final macos?) {
      await _installMacosUpdate(macos, download);
      return;
    }
    if (windows case final win?) {
      if (!await _verifyReadyUpdate(download)) {
        return;
      }
      final exitCode = await win.runas(
        download.path,
        windowsUpdateArguments(pid),
      );
      if (exitCode != null) {
        await ref.read(systemActionProvider.notifier).handleExit();
      } else {
        ref.read(updateDownloadStateProvider.notifier).value =
            updateTargetExistsSync(download.path) ? download : null;
        await _showUpdateFailure(
          download.tag,
          currentAppLocalizations.updateInstallFailed,
        );
      }
    } else {
      if (!await _verifyReadyUpdate(download)) {
        return;
      }
      ref.read(updateDownloadStateProvider.notifier).value =
          updateTargetExistsSync(download.path) ? download : null;
    }
  }

  Future<bool> _mayInstallApk(App android, String tag) async {
    try {
      if (await android.canRequestPackageInstalls()) return true;
      final open = await dialogs.showMessage(
        title: currentAppLocalizations.updateInstallPermissionRequired,
        message: TextSpan(
          text: currentAppLocalizations.updateInstallPermissionDesc,
        ),
        confirmText: currentAppLocalizations.openSettings,
      );
      if (open != true || await android.openInstallPermissionSettings()) {
        return false;
      }
    } catch (error) {
      commonPrint.log(
        'Update install failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    unawaited(
      _showUpdateFailure(tag, currentAppLocalizations.updateInstallFailed),
    );
    return false;
  }

  Future<void> _installMacosUpdate(
    MacosAppUpdate macos,
    UpdateReady download,
  ) async {
    if (!await _verifyReadyUpdate(download, macos: macos)) {
      return;
    }
    try {
      final started = await macos.install(
        staged: download.path,
        tag: download.tag,
        marker: await macosInstallFailurePath,
      );
      if (!started) {
        ref.read(updateDownloadStateProvider.notifier).value =
            updateTargetExistsSync(download.path) ? download : null;
        return;
      }
    } catch (error) {
      commonPrint.log(
        'Update install failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      ref.read(updateDownloadStateProvider.notifier).value =
          updateTargetExistsSync(download.path) ? download : null;
      await _showUpdateFailure(
        download.tag,
        currentAppLocalizations.updateInstallFailed,
      );
      return;
    }
    await ref.read(systemActionProvider.notifier).handleExit();
  }

  /// Clears what an earlier update left behind and reports a macOS install
  /// that could not finish after the app quit.
  Future<void> settleUpdateDownloads() async {
    final failure = system.isMacOS
        ? await takeMacosInstallFailure(await macosInstallFailurePath)
        : null;
    final freed = await app?.consumeCleanedUpdateBytes() ?? 0;
    if (freed > 0) {
      commonPrint.log('Cleaned previous update APK ($freed bytes)');
    }
    await cleanObsoleteUpdateDownloads(
      installedVersionName(globalState.packageInfo.version),
    );
    if (failure == null) return;
    commonPrint.log(
      'Update install failed: ${failure.reason}',
      logLevel: LogLevel.warning,
    );
    await _showUpdateFailure(
      failure.tag,
      currentAppLocalizations.updateInstallFailed,
    );
  }

  Future<void> _showUpdateFailure(String tag, String message) async {
    final res = await dialogs.showMessage(
      title: currentAppLocalizations.updateFailed,
      message: TextSpan(text: message),
      confirmText: currentAppLocalizations.goDownload,
    );
    if (res == true) {
      _openReleasePage(tag);
    }
  }
}
