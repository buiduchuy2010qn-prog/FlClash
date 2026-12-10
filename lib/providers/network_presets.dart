import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/preset_snapshot.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:fl_clash/common/preset_snapshot.dart';

const _androidCellularTunMtu = 1400;
const _mobileSpeedTunMtu = 1500;
const _speedCongestionController = 'bbr';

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

List<String> get _presetDnsResolvers => system.isDesktop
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

List<String> get _presetBootstrapDns => system.isDesktop
    ? const ['1.1.1.1', '8.8.8.8', '223.5.5.5']
    : const ['system', '1.1.1.1'];

final _presetSchedulerProvider = Provider<SerialTaskScheduler>(
  (_) => SerialTaskScheduler(),
);

String _capturePresetBaseline(Ref ref) => json.encode({
  'clash': ref.read(patchClashConfigProvider).toJson(),
  'vpn': ref.read(vpnSettingProvider).toJson(),
  'network': ref.read(networkSettingProvider).toJson(),
});

void _restorePresetSnapshot(Ref ref, PresetSnapshot snapshot) {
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
      systemProxy: system.isDesktop
          ? savedNetwork.systemProxy
          : state.systemProxy,
    );
  });
}

Dns _applyPresetDns(Dns dns, {required bool preferH3}) => dns.copyWith(
  enable: true,
  ipv6: false,
  preferH3: preferH3,
  useHosts: true,
  respectRules: false,
  enhancedMode: DnsMode.fakeIp,
  nameserver: _presetDnsResolvers,
  defaultNameserver: _presetBootstrapDns,
  proxyServerNameserver: _presetBootstrapDns,
  directNameserver: system.isDesktop ? _presetDirectDns : const [],
);

void _applyPresetVpn(Ref ref) {
  ref.read(vpnSettingProvider.notifier).update((state) {
    if (system.isAndroid) {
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

void _restoreVpnAndNetworkFallback(Ref ref) {
  if (system.isAndroid) {
    ref.read(vpnSettingProvider.notifier).update((state) {
      return state.copyWith(dnsHijacking: false, allowBypass: true);
    });
  }
  ref.read(networkSettingProvider.notifier).update((state) {
    return state.copyWith(appendSystemDns: false);
  });
}

abstract class _SerializedPresetNotifier extends PersistedBoolNotifier {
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
      _restorePresetSnapshot(ref, snapshot);
    } else {
      restoreFallback();
    }
    if (isSiblingActive) {
      reapplySibling();
    }
  });
}

class Optimize4gPresetNotifier extends _SerializedPresetNotifier {
  static const _presetTunOverrideKeys = {
    TunOverrideKey.strictRoute,
    TunOverrideKey.mtu,
  };

  @override
  Future<bool> readValue() => preferences.getOptimize4gPreset();

  @override
  Future<void> writeValue(bool value) => preferences.setOptimize4gPreset(value);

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
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        mode: Mode.rule,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (key != GeneralOverrideKey.ipv6) key,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? defaultTun.enable : state.tun.enable,
          mtu: defaultTunMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: false,
          mtu: defaultTunMtu,
        ),
        tunOverrideKeys: {
          for (final key in state.tunOverrideKeys)
            if (!_presetTunOverrideKeys.contains(key)) key,
        },
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_sharedPresetDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    _restoreVpnAndNetworkFallback(ref);
  }

  void applyMobilePreset() {
    if (isDisposed) return;
    final targetMtu = system.isAndroid ? _androidCellularTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        findProcessMode: FindProcessMode.strict,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? true : state.tun.enable,
          mtu: targetMtu,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: true,
          mtu: targetMtu,
        ),
        tunOverrideKeys: {...state.tunOverrideKeys, ..._presetTunOverrideKeys},
        dns: _applyPresetDns(state.dns, preferH3: false),
        dnsOverrideKeys: {
          ...state.dnsOverrideKeys,
          ..._sharedPresetDnsOverrideKeys,
        },
      );
    });
    _applyPresetVpn(ref);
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
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        unifiedDelay: defaultClashConfig.unifiedDelay,
        tcpConcurrent: defaultClashConfig.tcpConcurrent,
        disableKeepAlive: defaultClashConfig.disableKeepAlive,
        keepAliveInterval: defaultKeepAliveInterval,
        keepAliveIdle: defaultClashConfig.keepAliveIdle,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (!_speedGeneralOverrideKeys.contains(key)) key,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? defaultTun.enable : state.tun.enable,
          mtu: defaultTunMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: false,
          mtu: defaultTunMtu,
          congestionController: defaultCongestionController,
        ),
        tunOverrideKeys: {
          for (final key in state.tunOverrideKeys)
            if (!_speedTunOverrideKeys.contains(key)) key,
        },
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_sharedPresetDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    if (!isSiblingActive) {
      _restoreVpnAndNetworkFallback(ref);
    }
  }

  void applySpeedPreset() {
    if (isDisposed) return;
    final targetMtu = system.isDesktop ? defaultTunMtu : _mobileSpeedTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        unifiedDelay: true,
        tcpConcurrent: true,
        disableKeepAlive: false,
        keepAliveInterval: 15,
        keepAliveIdle: 15,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          ..._speedGeneralOverrideKeys,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? true : state.tun.enable,
          mtu: targetMtu,
          congestionController: _speedCongestionController,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: true,
          mtu: targetMtu,
          congestionController: _speedCongestionController,
        ),
        tunOverrideKeys: {...state.tunOverrideKeys, ..._speedTunOverrideKeys},
        dns: _applyPresetDns(state.dns, preferH3: true),
        dnsOverrideKeys: {
          ...state.dnsOverrideKeys,
          ..._sharedPresetDnsOverrideKeys,
        },
      );
    });
    _applyPresetVpn(ref);
    ref.read(networkSettingProvider.notifier).update((state) {
      return state.copyWith(
        bypassPrivateRoute: true,
        appendSystemDns: false,
        systemProxy: system.isDesktop ? true : state.systemProxy,
      );
    });
  }
}

final speedBoostPresetProvider =
    NotifierProvider<SpeedBoostPresetNotifier, bool>(
      SpeedBoostPresetNotifier.new,
    );
