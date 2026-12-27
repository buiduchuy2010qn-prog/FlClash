import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:fl_clash/common/preset_snapshot.dart';

const _androidZeroDongTunMtu = 1400;

const _presetDirectDns = ['1.1.1.1', '8.8.8.8'];

const _sharedPresetDnsOverrideKeys = {
  DnsOverrideKey.enable,
  DnsOverrideKey.ipv6,
  DnsOverrideKey.preferH3,
  DnsOverrideKey.useHosts,
  DnsOverrideKey.respectRules,
  DnsOverrideKey.enhancedMode,
  DnsOverrideKey.nameserver,
  DnsOverrideKey.defaultNameserver,
  DnsOverrideKey.proxyServerNameserver,
  DnsOverrideKey.directNameserver,
};

@visibleForTesting
final presetPlatformIsAndroidProvider = Provider<bool>((_) => system.isAndroid);

@visibleForTesting
final presetPlatformIsDesktopProvider = Provider<bool>((_) => system.isDesktop);

List<String> _presetDnsResolvers(bool isDesktop) => isDesktop
    ? const [
        '1.1.1.1',
        '8.8.8.8',
        'https://1.1.1.1/dns-query',
        'https://8.8.8.8/dns-query',
      ]
    : const [
        'tcp://1.1.1.1:53',
        'tcp://8.8.8.8:53',
        'https://1.1.1.1/dns-query',
        'https://8.8.8.8/dns-query',
      ];

List<String> _presetBootstrapDns(bool isDesktop) =>
    isDesktop ? const ['1.1.1.1', '8.8.8.8', '223.5.5.5'] : const ['system'];

final _presetSchedulerProvider = Provider<SerialTaskScheduler>(
  (_) => SerialTaskScheduler(),
);

String _capturePresetBaseline(Ref ref) => json.encode({
  'clash': ref.read(patchClashConfigProvider).toJson(),
  'vpn': ref.read(vpnSettingProvider).toJson(),
  'network': ref.read(networkSettingProvider).toJson(),
});

void _restorePresetSnapshot(
  Ref ref,
  PresetSnapshot snapshot, {
  required bool isDesktop,
}) {
  final savedClash = snapshot.clash;
  final savedVpn = snapshot.vpn;
  final savedNetwork = snapshot.network;
  ref.read(patchClashConfigProvider.notifier).update((state) {
    return state.copyWith(
      mode: savedClash.mode,
      ipv6: savedClash.ipv6,
      unifiedDelay: savedClash.unifiedDelay,
      tcpConcurrent: savedClash.tcpConcurrent,
      disableKeepAlive: savedClash.disableKeepAlive,
      keepAliveInterval: savedClash.keepAliveInterval,
      keepAliveIdle: savedClash.keepAliveIdle,
      findProcessMode: savedClash.findProcessMode,
      generalOverrideKeys: savedClash.generalOverrideKeys,
      tun: state.tun.copyWith(
        enable: savedClash.tun.enable,
        mtu: savedClash.tun.mtu,
        congestionController: savedClash.tun.congestionController,
      ),
      tunOverride: savedClash.tunOverride,
      tunOverrideKeys: savedClash.tunOverrideKeys,
      dns: savedClash.dns,
      dnsOverrideKeys: savedClash.dnsOverrideKeys,
    );
  });
  ref.read(vpnSettingProvider.notifier).update((state) {
    return state.copyWith(
      enable: savedVpn.enable,
      systemProxy: savedVpn.systemProxy,
      ipv6: savedVpn.ipv6,
      dnsHijacking: savedVpn.dnsHijacking,
      allowBypass: savedVpn.allowBypass,
    );
  });
  ref.read(networkSettingProvider.notifier).update((state) {
    return state.copyWith(
      bypassPrivateRoute: savedNetwork.bypassPrivateRoute,
      appendSystemDns: savedNetwork.appendSystemDns,
      systemProxy: isDesktop ? savedNetwork.systemProxy : state.systemProxy,
    );
  });
}

Dns _applyPresetDns(
  Dns dns, {
  required bool preferH3,
  required bool isDesktop,
}) => dns.copyWith(
  enable: true,
  ipv6: false,
  preferH3: preferH3,
  useHosts: true,
  respectRules: true,
  enhancedMode: DnsMode.fakeIp,
  nameserver: _presetDnsResolvers(isDesktop),
  defaultNameserver: _presetBootstrapDns(isDesktop),
  proxyServerNameserver: _presetBootstrapDns(isDesktop),
  directNameserver: isDesktop ? _presetDirectDns : const [],
);

Dns _restorePresetDnsFallback(Dns current) => current.copyWith(
  enable: defaultDns.enable,
  ipv6: defaultDns.ipv6,
  preferH3: defaultDns.preferH3,
  useHosts: defaultDns.useHosts,
  useSystemHosts: defaultDns.useSystemHosts,
  respectRules: defaultDns.respectRules,
  enhancedMode: defaultDns.enhancedMode,
  nameserver: defaultDns.nameserver,
  defaultNameserver: defaultDns.defaultNameserver,
  proxyServerNameserver: defaultDns.proxyServerNameserver,
  directNameserver: defaultDns.directNameserver,
);

void _applyPresetVpn(Ref ref, {required bool isAndroid}) {
  ref.read(vpnSettingProvider.notifier).update((state) {
    if (isAndroid) {
      return state.copyWith(
        enable: true,
        systemProxy: false,
        ipv6: false,
        dnsHijacking: true,
        allowBypass: false,
      );
    }
    return state.copyWith(ipv6: false);
  });
}

void _restoreVpnAndNetworkFallback(
  Ref ref, {
  required bool isAndroid,
  required bool isDesktop,
}) {
  if (isAndroid) {
    ref.read(vpnSettingProvider.notifier).update((state) {
      return state.copyWith(dnsHijacking: false, allowBypass: true);
    });
  }
  ref.read(networkSettingProvider.notifier).update((state) {
    return state.copyWith(
      bypassPrivateRoute: defaultNetworkProps.bypassPrivateRoute,
      appendSystemDns: defaultNetworkProps.appendSystemDns,
      systemProxy: isDesktop
          ? defaultNetworkProps.systemProxy
          : state.systemProxy,
    );
  });
}

String _defaultPresetBaselineJson() => json.encode({
  'clash': defaultClashConfig.toJson(),
  'vpn': defaultVpnProps.toJson(),
  'network': defaultNetworkProps.toJson(),
});

abstract class _SerializedPresetNotifier extends PersistedBoolNotifier {
  String _initialBaseline = '';

  bool get _isAndroid => ref.read(presetPlatformIsAndroidProvider);

  bool get _isDesktop => ref.read(presetPlatformIsDesktopProvider);

  @override
  bool build() {
    _initialBaseline = _capturePresetBaseline(ref);
    return super.build();
  }

  @override
  Future<void> onOverriddenDuringHydrate() async {
    if (isDisposed || !state) return;
    final own = await readOwnSnapshot();
    if (isDisposed) return;
    if (own != null && decodeSafePresetSnapshot(own) != null) {
      return;
    }
    final sibling = await readSiblingSnapshot();
    if (isDisposed) return;
    if (sibling != null && decodeSafePresetSnapshot(sibling) != null) {
      await writeOwnSnapshot(sibling);
      return;
    }
    final fallback = (!isSiblingActive && _initialBaseline.isNotEmpty)
        ? _initialBaseline
        : _defaultPresetBaselineJson();
    await writeOwnSnapshot(fallback);
  }

  Future<void> _runSerialized(Future<void> Function() task) =>
      ref.read(_presetSchedulerProvider).run(task);

  Future<String?> readOwnSnapshot();

  Future<void> writeOwnSnapshot(String? value);

  Future<String?> readSiblingSnapshot();

  Future<bool> ensureSiblingHydrated();

  bool get isSiblingActive;

  void applyOwnPreset();

  void reapplySibling();

  void restoreFallback();

  Future<void> enablePreset() => _runSerialized(() async {
    await ensureHydrated();
    if (isDisposed) return;
    await ensureSiblingHydrated();
    if (isDisposed) return;
    if (await readOwnSnapshot() == null) {
      if (isDisposed) return;
      final existingBaseline = await readSiblingSnapshot();
      if (isDisposed) return;
      if (existingBaseline != null) {
        await writeOwnSnapshot(existingBaseline);
      } else if (!isSiblingActive) {
        await writeOwnSnapshot(_capturePresetBaseline(ref));
      }
    }
    if (isDisposed) return;
    value = true;
    applyOwnPreset();
  });

  Future<void> disablePresetAndRestore() => _runSerialized(() async {
    await ensureHydrated();
    if (isDisposed) return;
    await ensureSiblingHydrated();
    if (isDisposed) return;
    value = false;
    final raw = await readOwnSnapshot();
    await writeOwnSnapshot(null);
    if (isDisposed) return;
    final snapshot = raw == null ? null : decodeSafePresetSnapshot(raw);
    if (snapshot != null) {
      _restorePresetSnapshot(ref, snapshot, isDesktop: _isDesktop);
    } else {
      restoreFallback();
    }
    if (isSiblingActive) {
      reapplySibling();
    }
    if (ref.read(singleDeviceGuardProvider)) {
      ref.read(singleDeviceGuardProvider.notifier).reapplyLockdown();
    }
  });

  Future<void> restoreState({
    required bool enabled,
    required String? snapshot,
  }) => _runSerialized(() async {
    await ensureHydrated();
    if (isDisposed) return;
    value = enabled;
    await writeValue(enabled);
    await writeOwnSnapshot(snapshot);
  });
}

class Optimize4gPresetNotifier extends _SerializedPresetNotifier {
  static const _presetTunOverrideKeys = {
    TunOverrideKey.strictRoute,
    TunOverrideKey.mtu,
  };
  static const _presetGeneralOverrideKeys = {
    GeneralOverrideKey.ipv6,
    GeneralOverrideKey.tcpConcurrent,
    GeneralOverrideKey.unifiedDelay,
  };

  var _migratedOnRead = false;

  @override
  bool get defaultValue => _isAndroid;

  @override
  Future<bool> readValue() async {
    _migratedOnRead = false;
    if (_isAndroid && !(await preferences.getBetltone0dSyncV0936())) {
      final existingOwn = await preferences.getOptimize4gSnapshot();
      final existingSibling = await preferences.getSpeedBoostSnapshot();
      final baseline =
          (existingOwn != null && decodeSafePresetSnapshot(existingOwn) != null)
          ? existingOwn
          : (existingSibling != null &&
                decodeSafePresetSnapshot(existingSibling) != null)
          ? existingSibling
          : (_initialBaseline.isNotEmpty
                ? _initialBaseline
                : _defaultPresetBaselineJson());
      await preferences.setOptimize4gSnapshot(baseline);
      await preferences.setOptimize4gPreset(true);
      await preferences.setBetltone0dSyncV0936(true);
      _migratedOnRead = true;
      return true;
    }
    return preferences.getOptimize4gPreset();
  }

  @override
  Future<void> writeValue(bool value) => preferences.setOptimize4gPreset(value);

  @override
  Future<void> onOverriddenDuringHydrate() async {
    if (_migratedOnRead && !state) {
      _migratedOnRead = false;
      await writeValue(false);
      await writeOwnSnapshot(null);
      return;
    }
    _migratedOnRead = false;
    await super.onOverriddenDuringHydrate();
  }

  @override
  void onHydrated(bool saved) {
    if (!saved) return;
    if (_migratedOnRead) {
      _migratedOnRead = false;
      applyMobilePreset();
      return;
    }
    final clash = ref.read(patchClashConfigProvider);
    if (!clash.unifiedDelay ||
        !clash.generalOverrideKeys.contains(GeneralOverrideKey.unifiedDelay)) {
      ref.read(patchClashConfigProvider.notifier).update((state) {
        return state.copyWith(
          unifiedDelay: true,
          generalOverrideKeys: {
            ...state.generalOverrideKeys,
            GeneralOverrideKey.unifiedDelay,
          },
        );
      });
    }
  }

  @override
  Future<String?> readOwnSnapshot() => preferences.getOptimize4gSnapshot();

  @override
  Future<void> writeOwnSnapshot(String? value) =>
      preferences.setOptimize4gSnapshot(value);

  @override
  Future<String?> readSiblingSnapshot() => preferences.getSpeedBoostSnapshot();

  @override
  Future<bool> ensureSiblingHydrated() =>
      ref.read(speedBoostPresetProvider.notifier).ensureHydrated();

  @override
  bool get isSiblingActive => ref.read(speedBoostPresetProvider);

  @override
  void applyOwnPreset() => applyMobilePreset();

  @override
  void reapplySibling() =>
      ref.read(speedBoostPresetProvider.notifier).applySpeedPreset();

  @override
  void restoreFallback() {
    final isAndroid = _isAndroid;
    final isDesktop = _isDesktop;
    final restoreMtu = isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        mode: Mode.rule,
        unifiedDelay: defaultClashConfig.unifiedDelay,
        disableKeepAlive: false,
        keepAliveInterval: defaultKeepAliveInterval,
        keepAliveIdle: defaultKeepAliveInterval,
        findProcessMode: defaultClashConfig.findProcessMode,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (!_presetGeneralOverrideKeys.contains(key)) key,
        },
        tun: state.tun.copyWith(
          enable: isDesktop ? defaultTun.enable : state.tun.enable,
          mtu: restoreMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: false,
          mtu: restoreMtu,
        ),
        tunOverrideKeys: {
          for (final key in state.tunOverrideKeys)
            if (!_presetTunOverrideKeys.contains(key)) key,
        },
        dns: _restorePresetDnsFallback(state.dns),
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_sharedPresetDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    if (!isSiblingActive) {
      _restoreVpnAndNetworkFallback(
        ref,
        isAndroid: isAndroid,
        isDesktop: isDesktop,
      );
    }
  }

  void applyMobilePreset() {
    if (isDisposed) return;
    final isAndroid = _isAndroid;
    final isDesktop = _isDesktop;
    final targetMtu = isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        mode: Mode.global,
        ipv6: false,
        unifiedDelay: true,
        tcpConcurrent: false,
        disableKeepAlive: false,
        keepAliveInterval: 15,
        keepAliveIdle: 15,
        findProcessMode: FindProcessMode.strict,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          ..._presetGeneralOverrideKeys,
        },
        tun: state.tun.copyWith(
          enable: isDesktop ? true : state.tun.enable,
          mtu: targetMtu,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: isDesktop ? true : state.tunOverride.strictRoute,
          mtu: targetMtu,
        ),
        tunOverrideKeys: {
          ...state.tunOverrideKeys,
          TunOverrideKey.mtu,
          if (isDesktop) TunOverrideKey.strictRoute,
        },
        dns: _applyPresetDns(state.dns, preferH3: false, isDesktop: isDesktop),
        dnsOverrideKeys: {
          ...state.dnsOverrideKeys,
          ..._sharedPresetDnsOverrideKeys,
        },
      );
    });
    _applyPresetVpn(ref, isAndroid: isAndroid);
    ref.read(networkSettingProvider.notifier).update((state) {
      return state.copyWith(bypassPrivateRoute: true, appendSystemDns: false);
    });
  }
}

final optimize4gPresetProvider =
    NotifierProvider<Optimize4gPresetNotifier, bool>(
      Optimize4gPresetNotifier.new,
    );

class SpeedBoostPresetNotifier extends _SerializedPresetNotifier {
  static const _speedTunOverrideKeys = {
    TunOverrideKey.mtu,
    TunOverrideKey.congestionController,
    TunOverrideKey.strictRoute,
  };
  static const _speedGeneralOverrideKeys = {
    GeneralOverrideKey.unifiedDelay,
    GeneralOverrideKey.tcpConcurrent,
    GeneralOverrideKey.ipv6,
  };

  @override
  Future<bool> readValue() => preferences.getSpeedBoostPreset();

  @override
  Future<void> writeValue(bool value) => preferences.setSpeedBoostPreset(value);

  @override
  Future<String?> readOwnSnapshot() => preferences.getSpeedBoostSnapshot();

  @override
  Future<void> writeOwnSnapshot(String? value) =>
      preferences.setSpeedBoostSnapshot(value);

  @override
  Future<String?> readSiblingSnapshot() => preferences.getOptimize4gSnapshot();

  @override
  Future<bool> ensureSiblingHydrated() =>
      ref.read(optimize4gPresetProvider.notifier).ensureHydrated();

  @override
  bool get isSiblingActive => ref.read(optimize4gPresetProvider);

  @override
  void applyOwnPreset() => applySpeedPreset();

  @override
  void reapplySibling() =>
      ref.read(optimize4gPresetProvider.notifier).applyMobilePreset();

  @override
  void restoreFallback() {
    final isAndroid = _isAndroid;
    final isDesktop = _isDesktop;
    final restoreMtu = isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        unifiedDelay: defaultClashConfig.unifiedDelay,
        tcpConcurrent: false,
        disableKeepAlive: false,
        keepAliveInterval: defaultKeepAliveInterval,
        keepAliveIdle: defaultKeepAliveInterval,
        findProcessMode: defaultClashConfig.findProcessMode,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (!_speedGeneralOverrideKeys.contains(key)) key,
        },
        tun: state.tun.copyWith(
          enable: isDesktop ? defaultTun.enable : state.tun.enable,
          mtu: restoreMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: false,
          mtu: restoreMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverrideKeys: {
          for (final key in state.tunOverrideKeys)
            if (!_speedTunOverrideKeys.contains(key)) key,
        },
        dns: _restorePresetDnsFallback(state.dns),
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_sharedPresetDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    if (!isSiblingActive) {
      _restoreVpnAndNetworkFallback(
        ref,
        isAndroid: isAndroid,
        isDesktop: isDesktop,
      );
    }
  }

  void applySpeedPreset() {
    if (isDisposed) return;
    final isAndroid = _isAndroid;
    final isDesktop = _isDesktop;
    final targetMtu = isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        unifiedDelay: true,
        tcpConcurrent: false,
        disableKeepAlive: false,
        keepAliveInterval: 15,
        keepAliveIdle: 15,
        findProcessMode: isAndroid
            ? FindProcessMode.strict
            : state.findProcessMode,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          ..._speedGeneralOverrideKeys,
        },
        tun: state.tun.copyWith(
          enable: isDesktop ? true : state.tun.enable,
          mtu: targetMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: isDesktop ? true : state.tunOverride.strictRoute,
          mtu: targetMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverrideKeys: {
          ...state.tunOverrideKeys,
          TunOverrideKey.mtu,
          TunOverrideKey.congestionController,
          if (isDesktop) TunOverrideKey.strictRoute,
        },
        dns: _applyPresetDns(state.dns, preferH3: false, isDesktop: isDesktop),
        dnsOverrideKeys: {
          ...state.dnsOverrideKeys,
          ..._sharedPresetDnsOverrideKeys,
        },
      );
    });
    _applyPresetVpn(ref, isAndroid: isAndroid);
    ref.read(networkSettingProvider.notifier).update((state) {
      return state.copyWith(
        bypassPrivateRoute: true,
        appendSystemDns: false,
        systemProxy: isDesktop ? true : state.systemProxy,
      );
    });
  }
}

final speedBoostPresetProvider =
    NotifierProvider<SpeedBoostPresetNotifier, bool>(
      SpeedBoostPresetNotifier.new,
    );

enum NetworkModeChoice { standard, optimize4g, speedBoost }

NetworkModeChoice resolveNetworkModeChoice({
  required bool optimize4g,
  required bool speedBoost,
}) {
  if (optimize4g) return NetworkModeChoice.optimize4g;
  if (speedBoost) return NetworkModeChoice.speedBoost;
  return NetworkModeChoice.standard;
}

final currentNetworkModeProvider = Provider<NetworkModeChoice>((ref) {
  final optimize4g = ref.watch(optimize4gPresetProvider);
  final speedBoost = ref.watch(speedBoostPresetProvider);
  return resolveNetworkModeChoice(
    optimize4g: optimize4g,
    speedBoost: speedBoost,
  );
});

Future<bool> applyNetworkModeChoice(
  WidgetRef ref,
  NetworkModeChoice choice, {
  required Future<bool> Function() syncTunnel,
  Future<void> Function()? ensureBatteryExemption,
}) async {
  final opt4g = ref.read(optimize4gPresetProvider.notifier);
  final speed = ref.read(speedBoostPresetProvider.notifier);
  final clashNotifier = ref.read(patchClashConfigProvider.notifier);
  final vpnNotifier = ref.read(vpnSettingProvider.notifier);
  final networkNotifier = ref.read(networkSettingProvider.notifier);

  await opt4g.ensureHydrated();
  await speed.ensureHydrated();
  final prevOpt4g = opt4g.value;
  final prevSpeed = speed.value;
  final prevOpt4gSnapshot = await preferences.getOptimize4gSnapshot();
  final prevSpeedSnapshot = await preferences.getSpeedBoostSnapshot();
  final prevClash = clashNotifier.value;
  final prevVpn = vpnNotifier.value;
  final prevNetwork = networkNotifier.value;

  Future<void> rollback() async {
    await opt4g.restoreState(enabled: prevOpt4g, snapshot: prevOpt4gSnapshot);
    await speed.restoreState(enabled: prevSpeed, snapshot: prevSpeedSnapshot);
    try {
      clashNotifier.value = prevClash;
      vpnNotifier.value = prevVpn;
      networkNotifier.value = prevNetwork;
    } on StateError {
      // Container disposed while tunnel sync was in flight.
    }
  }

  switch (choice) {
    case NetworkModeChoice.standard:
      if (opt4g.value) await opt4g.disablePresetAndRestore();
      if (speed.value) await speed.disablePresetAndRestore();
    case NetworkModeChoice.optimize4g:
      await opt4g.enablePreset();
      if (speed.value) await speed.disablePresetAndRestore();
    case NetworkModeChoice.speedBoost:
      await speed.enablePreset();
      if (opt4g.value) await opt4g.disablePresetAndRestore();
  }

  final bool applied;
  try {
    applied = await syncTunnel();
  } catch (_) {
    await rollback();
    rethrow;
  }
  if (!applied) {
    await rollback();
    return false;
  }
  if (choice != NetworkModeChoice.standard && ensureBatteryExemption != null) {
    unawaited(ensureBatteryExemption());
  }
  return true;
}
