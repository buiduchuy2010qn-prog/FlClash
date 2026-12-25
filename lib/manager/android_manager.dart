import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

class AndroidManager extends ConsumerStatefulWidget {
  final Widget child;

  const AndroidManager({super.key, required this.child});

  @override
  ConsumerState<AndroidManager> createState() => _AndroidContainerState();
}

class _AndroidContainerState extends ConsumerState<AndroidManager>
    with ServiceListener {
  Timer? _widgetSyncTimer;

  @override
  void initState() {
    super.initState();
    ref.listenManual(appSettingProvider.select((state) => state.hidden), (
      prev,
      next,
    ) {
      app?.updateExcludeFromRecents(next);
    }, fireImmediately: true);
    ref.listenManual(loadedLocaleProvider, (prev, next) {
      if (prev != null && prev != next && !safeModeBuild) {
        app?.initShortcuts();
      }
    });
    ref.listenManual(sharedStateProvider, (prev, next) {
      if (prev != next) {
        debouncer.call(FunctionTag.saveSharedFile, () async {
          await preferences.saveShareState(next);
        }, duration: const Duration(seconds: 1));
        if (prev?.needSyncSharedState != next.needSyncSharedState) {
          service?.syncState(next.needSyncSharedState);
        }
      }
    });
    ref.listenManual(
      appSettingProvider.select((state) => state.trafficStatistics),
      (_, next) => _setUsageRecording(next),
      fireImmediately: true,
    );
    _listenWidgetInputs();
    service?.addListener(this);
    app?.onPackagesChanged = _reloadPackages;
    app?.onSwitchFastestProxy = _switchFastestProxy;
    unawaited(_hydrateStartupAndroidSettings());
    ref.listenManual(excludeSSIDsProvider, (_, _) {
      unawaited(
        ref.read(autoVpnOnCellularProvider.notifier).pushAutoVpnSettings(),
      );
    });
  }

  void _listenWidgetInputs() {
    ref.listenManual(
      currentProfileProvider,
      (_, _) => _scheduleWidgetSync(),
      fireImmediately: true,
    );
    ref.listenManual(
      activeProxyTargetProvider,
      (_, _) => _scheduleWidgetSync(),
    );
    ref.listenManual(delayDataSourceProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(
      subscriptionInsightsProvider,
      (_, _) => _scheduleWidgetSync(),
    );
    ref.listenManual(profileSecurityProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(speedBoostPresetProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(optimize4gPresetProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(autoDecoySniProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(customDecoySniProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(tlsFragmentProvider, (_, _) => _scheduleWidgetSync());
    ref.listenManual(
      expiryAlertsEnabledProvider,
      (_, _) => _scheduleWidgetSync(),
    );
    ref.listenManual(isStartProvider, (_, _) => _scheduleWidgetSync());
  }

  Future<void> _hydrateStartupAndroidSettings() async {
    await Future.wait<Object?>([
      ref.read(autoVpnOnCellularProvider.notifier).ensureHydrated(),
      ref.read(autoVpnOffWifiProvider.notifier).ensureHydrated(),
      ref.read(autoStartOnBootProvider.notifier).ensureHydrated(),
      ref.read(autoVpnTrustedWifiOnlyProvider.notifier).ensureHydrated(),
      ref.read(autoVpnOnUntrustedWifiProvider.notifier).ensureHydrated(),
      ref.read(customSniOverrideProvider.notifier).ensureHydrated(),
      ref.read(autoFailoverProvider.notifier).ensureHydrated(),
      ref.read(autoShareOnVpnProvider.notifier).ensureHydrated(),
      ref.read(tetherIncludeUsbProvider.notifier).ensureHydrated(),
      ref.read(tetherPreferredShareModeProvider.notifier).ensureHydrated(),
      ref.read(rootHotspotShareProvider.notifier).ensureHydrated(),
      ref.read(certPinsProvider.notifier).ensureHydrated(),
      ref.read(expertModeProvider.notifier).ensureHydrated(),
      ref.read(singleDeviceGuardProvider.notifier).ensureHydrated(),
      ref.read(mobileDelayTestConcurrencyProvider.notifier).ensureHydrated(),
    ]);
    if (!mounted) return;
    await ref.read(autoVpnOnCellularProvider.notifier).pushAutoVpnSettings();
  }

  void _scheduleWidgetSync() {
    _widgetSyncTimer?.cancel();
    _widgetSyncTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(_syncWidgetNow());
    });
  }

  Future<void> _syncWidgetNow() async {
    if (!mounted) return;
    final profile = ref.read(currentProfileProvider);
    final target = ref.read(activeProxyTargetProvider);
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(selectedMapProvider);
    final delayMap = ref.read(delayDataSourceProvider);
    final delayMs = target == null
        ? null
        : computeProxyDelayState(
            proxyName: target.proxyName,
            testUrl: target.testUrl,
            groups: groups,
            selectedMap: selectedMap,
            delayMap: delayMap,
          ).delay;
    final deviceMeta = profile == null
        ? null
        : ref.read(effectiveProfileDeviceMetaProvider(profile.id));
    final security = profile == null
        ? null
        : ref.read(profileSecurityProvider)[profile.id];
    final expireSec = profile?.subscriptionInfo?.expire;
    await app?.updateWidgetState(
      profileName: profile?.realLabel ?? '',
      activeNode: target?.proxyName ?? '',
      activeDelayMs: delayMs != null && delayMs > 0 ? delayMs : null,
      onlineDevices: deviceMeta?.onlineDevices,
      deviceLimit: deviceMeta?.deviceLimit,
      expireEpochSec: expireSec != null && expireSec > 0 ? expireSec : null,
      securityLevel: security?.level.name ?? 'safe',
      securityScore: security?.score ?? 100,
      speedBoost: ref.read(speedBoostPresetProvider),
      expiryAlertsEnabled: ref.read(expiryAlertsEnabledProvider),
      optimize4gPreset: ref.read(optimize4gPresetProvider),
      autoDecoySni:
          ref.read(autoDecoySniProvider) ||
          ref.read(customDecoySniProvider).trim().isNotEmpty ||
          ref.read(tlsFragmentProvider),
    );
  }

  void _switchFastestProxy() {
    unawaited(
      ref.read(proxiesActionProvider.notifier).selectFastestActiveGroup(),
    );
  }

  /// What a close kept is stored once the service has answered it.
  void _setUsageRecording(bool on) {
    service?.setUsageRecording(on).then(
      (_) {
        if (mounted) {
          ref.read(usageActionProvider.notifier).collect();
        }
      },
      onError: (Object error) => commonPrint.log(
        'usage recording not switched: ${compactError(error)}',
        logLevel: LogLevel.warning,
      ),
    );
  }

  /// A reload reads every installed app's label, and a round of store updates
  /// reports each app on its own.
  void _reloadPackages() {
    if (ref.read(packagesProvider).isEmpty) {
      return;
    }
    debouncer.call(FunctionTag.reloadPackages, () async {
      if (mounted) {
        await ref.read(systemActionProvider.notifier).getPackages();
      }
    }, duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _widgetSyncTimer?.cancel();
    _widgetSyncTimer = null;
    debouncer.cancel(FunctionTag.reloadPackages);
    if (app?.onPackagesChanged == _reloadPackages) {
      app?.onPackagesChanged = null;
    }
    if (app?.onSwitchFastestProxy == _switchFastestProxy) {
      app?.onSwitchFastestProxy = null;
    }
    service?.removeListener(this);
    super.dispose();
  }

  @override
  void onServiceStopped(
    int revision, [
    ServiceStartFailure? failure,
    String? failureMessage,
  ]) {
    unawaited(_adoptServiceStop(revision, failure, failureMessage));
    super.onServiceStopped(revision, failure, failureMessage);
  }

  Future<void> _adoptServiceStop(
    int revision,
    ServiceStartFailure? failure,
    String? failureMessage,
  ) async {
    final adopted = await ref
        .read(setupActionProvider.notifier)
        .adoptServiceStop(revision);
    if (adopted && failure != null) {
      final message = [
        failure.label,
        if (failureMessage != null && failureMessage.isNotEmpty) failureMessage,
      ].join('\n');
      dialogs.showBanner(message, level: BannerLevel.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
