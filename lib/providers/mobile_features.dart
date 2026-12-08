import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class _PersistedBoolNotifier extends Notifier<bool> {
  var _disposed = false;
  var _overridden = false;
  Completer<bool>? _hydratedCompleter;

  bool get defaultValue => false;
  bool get syncAndroidAutoVpn => false;

  Future<bool> readValue();
  Future<void> writeValue(bool value);
  void onHydrated(bool saved) {}

  Future<bool> ensureHydrated() =>
      _hydratedCompleter?.future ?? Future<bool>.value(state);

  @override
  bool build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<bool>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(defaultValue);
      }
    });
    unawaited(_hydrate(completer));
    return defaultValue;
  }

  Future<void> _hydrate(Completer<bool> completer) async {
    var result = defaultValue;
    try {
      final saved = await readValue();
      if (_disposed) return;
      if (_overridden) {
        result = state;
        return;
      }
      state = saved;
      result = saved;
      onHydrated(saved);
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  bool get value => state;

  set value(bool next) {
    _overridden = true;
    if (state == next) return;
    state = next;
    unawaited(writeValue(next));
    if (syncAndroidAutoVpn) {
      pushAutoVpnSettings();
    }
  }

  void pushAutoVpnSettings() {
    unawaited(
      app?.syncAutoVpnSettings(
        onCellular: ref.read(autoVpnOnCellularProvider),
        offWifi: ref.read(autoVpnOffWifiProvider),
        startOnBoot: ref.read(autoStartOnBootProvider),
        trustedWifiOnly: ref.read(autoVpnTrustedWifiOnlyProvider),
        onUntrustedWifi: ref.read(autoVpnOnUntrustedWifiProvider),
        trustedSsids: ref.read(excludeSSIDsProvider),
      ),
    );
  }
}

class AutoVpnOnCellularNotifier extends _PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOnCellular();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnOnCellular(value);
}

final autoVpnOnCellularProvider =
    NotifierProvider<AutoVpnOnCellularNotifier, bool>(
      AutoVpnOnCellularNotifier.new,
    );

class AutoVpnOffWifiNotifier extends _PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOffWifi();

  @override
  Future<void> writeValue(bool value) => preferences.setAutoVpnOffWifi(value);
}

final autoVpnOffWifiProvider = NotifierProvider<AutoVpnOffWifiNotifier, bool>(
  AutoVpnOffWifiNotifier.new,
);

class AutoStartOnBootNotifier extends _PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoStartOnBoot();

  @override
  Future<void> writeValue(bool value) => preferences.setAutoStartOnBoot(value);
}

final autoStartOnBootProvider = NotifierProvider<AutoStartOnBootNotifier, bool>(
  AutoStartOnBootNotifier.new,
);

class AutoVpnTrustedWifiOnlyNotifier extends _PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnTrustedWifiOnly();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnTrustedWifiOnly(value);
}

final autoVpnTrustedWifiOnlyProvider =
    NotifierProvider<AutoVpnTrustedWifiOnlyNotifier, bool>(
      AutoVpnTrustedWifiOnlyNotifier.new,
    );

class AutoVpnOnUntrustedWifiNotifier extends _PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOnUntrustedWifi();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnOnUntrustedWifi(value);
}

final autoVpnOnUntrustedWifiProvider =
    NotifierProvider<AutoVpnOnUntrustedWifiNotifier, bool>(
      AutoVpnOnUntrustedWifiNotifier.new,
    );

class AdBlockShieldNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAdBlockShield();

  @override
  Future<void> writeValue(bool value) => preferences.setAdBlockShield(value);
}

final adBlockShieldProvider = NotifierProvider<AdBlockShieldNotifier, bool>(
  AdBlockShieldNotifier.new,
);

class RootHotspotShareNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getRootHotspotShare();

  @override
  Future<void> writeValue(bool value) => preferences.setRootHotspotShare(value);
}

final rootHotspotShareProvider =
    NotifierProvider<RootHotspotShareNotifier, bool>(
      RootHotspotShareNotifier.new,
    );

const _androidZeroDongTunMtu = 1400;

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
    : const ['system'];

const _presetDirectDns = ['1.1.1.1', '8.8.8.8'];

class Optimize4gPresetNotifier extends _PersistedBoolNotifier {
  static const _presetTunOverrideKeys = {
    TunOverrideKey.strictRoute,
    TunOverrideKey.mtu,
  };
  static const _presetDnsOverrideKeys = {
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

  var _migratedOnRead = false;
  Future<void> _presetSerial = Future<void>.value();

  Future<void> _runSerialized(Future<void> Function() task) {
    final next = _presetSerial.then((_) => task(), onError: (_) => task());
    _presetSerial = next.catchError((_) {});
    return next;
  }

  String _captureCurrentBaseline() => json.encode({
    'clash': ref.read(patchClashConfigProvider).toJson(),
    'vpn': ref.read(vpnSettingProvider).toJson(),
    'network': ref.read(networkSettingProvider).toJson(),
  });

  @override
  bool get defaultValue => system.isAndroid;

  @override
  Future<bool> readValue() async {
    _migratedOnRead = false;
    if (system.isAndroid && !(await preferences.getBetltone0dSyncV0936())) {
      await preferences.setBetltone0dSyncV0936(true);
      await preferences.setOptimize4gSnapshot(null);
      await preferences.setOptimize4gPreset(true);
      _migratedOnRead = true;
      return true;
    }
    return preferences.getOptimize4gPreset();
  }

  @override
  Future<void> writeValue(bool value) => preferences.setOptimize4gPreset(value);

  @override
  void onHydrated(bool saved) {
    if (saved && _migratedOnRead) {
      _migratedOnRead = false;
      final baseline = _captureCurrentBaseline();
      unawaited(preferences.setOptimize4gSnapshot(baseline));
      applyMobilePreset();
    }
  }

  Future<void> enablePreset() => _runSerialized(() async {
    await ensureHydrated();
    if (_disposed) return;
    if (await preferences.getOptimize4gSnapshot() == null) {
      if (_disposed) return;
      final existingBaseline = await preferences.getSpeedBoostSnapshot();
      if (_disposed) return;
      final speedBoostActive = ref.read(speedBoostPresetProvider);
      if (existingBaseline != null) {
        await preferences.setOptimize4gSnapshot(existingBaseline);
      } else if (!speedBoostActive) {
        await preferences.setOptimize4gSnapshot(_captureCurrentBaseline());
      }
    }
    if (_disposed) return;
    value = true;
    applyMobilePreset();
  });

  Future<void> disablePresetAndRestore() => _runSerialized(() async {
    await ensureHydrated();
    if (_disposed) return;
    value = false;
    final raw = await preferences.getOptimize4gSnapshot();
    await preferences.setOptimize4gSnapshot(null);
    if (_disposed) return;
    if (raw != null) {
      try {
        final decoded = json.decode(raw) as Map<String, Object?>;
        final savedClash = PatchClashConfig.fromJson(
          Map<String, Object?>.from(decoded['clash']! as Map),
        );
        final savedVpn = VpnProps.fromJson(
          Map<String, Object?>.from(decoded['vpn']! as Map),
        );
        final savedNetwork = NetworkProps.fromJson(
          Map<String, Object?>.from(decoded['network']! as Map),
        );
        ref.read(patchClashConfigProvider.notifier).update((state) {
          return state.copyWith(
            mode: savedClash.mode,
            ipv6: savedClash.ipv6,
            findProcessMode: savedClash.findProcessMode,
            generalOverrideKeys: savedClash.generalOverrideKeys,
            tun: state.tun.copyWith(
              enable: savedClash.tun.enable,
              stack: savedClash.tun.stack,
              mtu: savedClash.tun.mtu,
            ),
            tunOverride: savedClash.tunOverride,
            tunOverrideKeys: savedClash.tunOverrideKeys,
            dns: savedClash.dns,
            dnsOverrideKeys: savedClash.dnsOverrideKeys,
          );
        });
        if (system.isAndroid) {
          ref.read(vpnSettingProvider.notifier).update((state) {
            return state.copyWith(
              enable: savedVpn.enable,
              systemProxy: savedVpn.systemProxy,
              ipv6: savedVpn.ipv6,
              dnsHijacking: savedVpn.dnsHijacking,
              allowBypass: savedVpn.allowBypass,
            );
          });
        }
        ref.read(networkSettingProvider.notifier).update((state) {
          return state.copyWith(
            bypassPrivateRoute: savedNetwork.bypassPrivateRoute,
            appendSystemDns: savedNetwork.appendSystemDns,
          );
        });
        if (ref.read(speedBoostPresetProvider)) {
          ref.read(speedBoostPresetProvider.notifier).applySpeedPreset();
        }
        return;
      } catch (_) {}
    }

    final restoreMtu = system.isAndroid
        ? _androidZeroDongTunMtu
        : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        mode: Mode.rule,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (key != GeneralOverrideKey.ipv6) key,
        },
        tun: state.tun.copyWith(stack: TunStack.mips, mtu: restoreMtu),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: false,
          mtu: restoreMtu,
        ),
        tunOverrideKeys: {
          for (final key in state.tunOverrideKeys)
            if (!_presetTunOverrideKeys.contains(key)) key,
        },
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_presetDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    if (system.isAndroid) {
      ref.read(vpnSettingProvider.notifier).update((state) {
        return state.copyWith(dnsHijacking: false, allowBypass: true);
      });
    }
    ref.read(networkSettingProvider.notifier).update((state) {
      return state.copyWith(appendSystemDns: true);
    });
    if (ref.read(speedBoostPresetProvider)) {
      ref.read(speedBoostPresetProvider.notifier).applySpeedPreset();
    }
  });

  void applyMobilePreset() {
    if (_disposed) return;
    final targetMtu = system.isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        mode: Mode.global,
        ipv6: false,
        findProcessMode: FindProcessMode.strict,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? true : state.tun.enable,
          stack: TunStack.mixed,
          mtu: targetMtu,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: system.isDesktop ? true : state.tunOverride.strictRoute,
          mtu: targetMtu,
        ),
        tunOverrideKeys: {
          ...state.tunOverrideKeys,
          TunOverrideKey.mtu,
          if (system.isDesktop) TunOverrideKey.strictRoute,
        },
        dns: state.dns.copyWith(
          enable: true,
          ipv6: false,
          preferH3: false,
          useHosts: true,
          respectRules: true,
          enhancedMode: DnsMode.fakeIp,
          nameserver: _presetDnsResolvers,
          defaultNameserver: _presetBootstrapDns,
          proxyServerNameserver: _presetBootstrapDns,
          directNameserver: system.isDesktop ? _presetDirectDns : const [],
        ),
        dnsOverrideKeys: {...state.dnsOverrideKeys, ..._presetDnsOverrideKeys},
      );
    });
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              enable: true,
              systemProxy: false,
              ipv6: false,
              dnsHijacking: true,
              allowBypass: false,
            ),
          );
    }
    ref
        .read(networkSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(bypassPrivateRoute: true, appendSystemDns: false),
        );
  }
}

final optimize4gPresetProvider =
    NotifierProvider<Optimize4gPresetNotifier, bool>(
      Optimize4gPresetNotifier.new,
    );

class ExpiryAlertsEnabledNotifier extends _PersistedBoolNotifier {
  @override
  bool get defaultValue => true;

  @override
  Future<bool> readValue() => preferences.getExpiryAlertsEnabled();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setExpiryAlertsEnabled(value);
}

final expiryAlertsEnabledProvider =
    NotifierProvider<ExpiryAlertsEnabledNotifier, bool>(
      ExpiryAlertsEnabledNotifier.new,
    );

class SpeedBoostPresetNotifier extends _PersistedBoolNotifier {
  static const _speedTunOverrideKeys = {TunOverrideKey.mtu};
  static const _speedGeneralOverrideKeys = {
    GeneralOverrideKey.unifiedDelay,
    GeneralOverrideKey.tcpConcurrent,
  };
  static const _speedDnsOverrideKeys = {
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

  Future<void> _presetSerial = Future<void>.value();

  Future<void> _runSerialized(Future<void> Function() task) {
    final next = _presetSerial.then((_) => task(), onError: (_) => task());
    _presetSerial = next.catchError((_) {});
    return next;
  }

  @override
  Future<bool> readValue() => preferences.getSpeedBoostPreset();

  @override
  Future<void> writeValue(bool value) => preferences.setSpeedBoostPreset(value);

  Future<void> enablePreset() => _runSerialized(() async {
    await ensureHydrated();
    if (_disposed) return;
    if (await preferences.getSpeedBoostSnapshot() == null) {
      if (_disposed) return;
      final existingBaseline = await preferences.getOptimize4gSnapshot();
      if (_disposed) return;
      final optimize4gActive = ref.read(optimize4gPresetProvider);
      if (existingBaseline != null) {
        await preferences.setSpeedBoostSnapshot(existingBaseline);
      } else if (!optimize4gActive) {
        final snapshot = json.encode({
          'clash': ref.read(patchClashConfigProvider).toJson(),
          'vpn': ref.read(vpnSettingProvider).toJson(),
          'network': ref.read(networkSettingProvider).toJson(),
        });
        await preferences.setSpeedBoostSnapshot(snapshot);
      }
    }
    if (_disposed) return;
    value = true;
    applySpeedPreset();
  });

  Future<void> disablePresetAndRestore() => _runSerialized(() async {
    await ensureHydrated();
    if (_disposed) return;
    value = false;
    final raw = await preferences.getSpeedBoostSnapshot();
    await preferences.setSpeedBoostSnapshot(null);
    if (_disposed) return;
    if (raw != null) {
      try {
        final decoded = json.decode(raw) as Map<String, Object?>;
        final savedClash = PatchClashConfig.fromJson(
          Map<String, Object?>.from(decoded['clash']! as Map),
        );
        final savedNetwork = NetworkProps.fromJson(
          Map<String, Object?>.from(decoded['network']! as Map),
        );
        ref.read(patchClashConfigProvider.notifier).update((state) {
          return state.copyWith(
            ipv6: savedClash.ipv6,
            unifiedDelay: savedClash.unifiedDelay,
            tcpConcurrent: savedClash.tcpConcurrent,
            disableKeepAlive: savedClash.disableKeepAlive,
            keepAliveInterval: savedClash.keepAliveInterval,
            keepAliveIdle: savedClash.keepAliveIdle,
            findProcessMode: system.isAndroid
                ? savedClash.findProcessMode
                : state.findProcessMode,
            generalOverrideKeys: savedClash.generalOverrideKeys,
            tun: state.tun.copyWith(
              enable: savedClash.tun.enable,
              stack: savedClash.tun.stack,
              mtu: savedClash.tun.mtu,
              congestionController: savedClash.tun.congestionController,
            ),
            tunOverride: savedClash.tunOverride,
            tunOverrideKeys: savedClash.tunOverrideKeys,
            dns: savedClash.dns,
            dnsOverrideKeys: savedClash.dnsOverrideKeys,
          );
        });
        if (decoded['vpn'] case final Map rawVpn when system.isAndroid) {
          final savedVpn = VpnProps.fromJson(Map<String, Object?>.from(rawVpn));
          ref.read(vpnSettingProvider.notifier).update((state) {
            return state.copyWith(
              enable: savedVpn.enable,
              systemProxy: savedVpn.systemProxy,
              ipv6: savedVpn.ipv6,
              dnsHijacking: savedVpn.dnsHijacking,
              allowBypass: savedVpn.allowBypass,
            );
          });
        }
        ref.read(networkSettingProvider.notifier).update((state) {
          return state.copyWith(
            bypassPrivateRoute: savedNetwork.bypassPrivateRoute,
            appendSystemDns: savedNetwork.appendSystemDns,
            systemProxy: system.isDesktop
                ? savedNetwork.systemProxy
                : state.systemProxy,
          );
        });
        if (ref.read(optimize4gPresetProvider)) {
          ref.read(optimize4gPresetProvider.notifier).applyMobilePreset();
        }
        return;
      } catch (_) {}
    }

    final restoreMtu = system.isAndroid
        ? _androidZeroDongTunMtu
        : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        unifiedDelay: true,
        tcpConcurrent: false,
        disableKeepAlive: false,
        keepAliveInterval: defaultKeepAliveInterval,
        keepAliveIdle: defaultKeepAliveInterval,
        findProcessMode: system.isAndroid
            ? defaultClashConfig.findProcessMode
            : state.findProcessMode,
        generalOverrideKeys: {
          for (final key in state.generalOverrideKeys)
            if (!_speedGeneralOverrideKeys.contains(key) &&
                key != GeneralOverrideKey.ipv6)
              key,
        },
        tun: state.tun.copyWith(
          stack: TunStack.mips,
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
            if (!_speedTunOverrideKeys.contains(key) &&
                key != TunOverrideKey.congestionController &&
                key != TunOverrideKey.mtu &&
                key != TunOverrideKey.strictRoute)
              key,
        },
        dnsOverrideKeys: {
          for (final key in state.dnsOverrideKeys)
            if (!_speedDnsOverrideKeys.contains(key)) key,
        },
      );
    });
    if (!ref.read(optimize4gPresetProvider)) {
      if (system.isAndroid) {
        ref.read(vpnSettingProvider.notifier).update((state) {
          return state.copyWith(dnsHijacking: false, allowBypass: true);
        });
      }
      ref.read(networkSettingProvider.notifier).update((state) {
        return state.copyWith(appendSystemDns: true);
      });
    } else {
      ref.read(optimize4gPresetProvider.notifier).applyMobilePreset();
    }
  });

  void applySpeedPreset() {
    if (_disposed) return;
    final targetMtu = system.isAndroid ? _androidZeroDongTunMtu : defaultTunMtu;
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        unifiedDelay: true,
        tcpConcurrent: false,
        disableKeepAlive: false,
        keepAliveInterval: 15,
        keepAliveIdle: 15,
        findProcessMode: system.isAndroid
            ? FindProcessMode.strict
            : state.findProcessMode,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          ..._speedGeneralOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        tun: state.tun.copyWith(
          enable: system.isDesktop ? true : state.tun.enable,
          stack: TunStack.mixed,
          congestionController: defaultCongestionController,
          mtu: targetMtu,
        ),
        tunOverride: state.tunOverride.copyWith(
          strictRoute: system.isDesktop ? true : state.tunOverride.strictRoute,
          congestionController: defaultCongestionController,
          mtu: targetMtu,
        ),
        tunOverrideKeys: {
          ...state.tunOverrideKeys,
          ..._speedTunOverrideKeys,
          if (system.isDesktop) TunOverrideKey.strictRoute,
        },
        dns: state.dns.copyWith(
          enable: true,
          ipv6: false,
          preferH3: false,
          useHosts: true,
          respectRules: true,
          enhancedMode: DnsMode.fakeIp,
          nameserver: _presetDnsResolvers,
          defaultNameserver: _presetBootstrapDns,
          proxyServerNameserver: _presetBootstrapDns,
          directNameserver: system.isDesktop ? _presetDirectDns : const [],
        ),
        dnsOverrideKeys: {...state.dnsOverrideKeys, ..._speedDnsOverrideKeys},
      );
    });
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              enable: true,
              systemProxy: false,
              ipv6: false,
              dnsHijacking: true,
              allowBypass: false,
            ),
          );
    }
    ref
        .read(networkSettingProvider.notifier)
        .update(
          (state) => state.copyWith(
            bypassPrivateRoute: true,
            appendSystemDns: false,
            systemProxy: system.isDesktop ? true : state.systemProxy,
          ),
        );
  }
}

final speedBoostPresetProvider =
    NotifierProvider<SpeedBoostPresetNotifier, bool>(
      SpeedBoostPresetNotifier.new,
    );

class PrivacyScreenShieldNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getPrivacyScreenShield();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setPrivacyScreenShield(value);

  @override
  void onHydrated(bool saved) {
    if (system.isAndroid) {
      unawaited(app?.setSecureScreen(saved));
    } else if (system.isWindows) {
      windows?.setSecureScreen(saved);
    }
  }

  @override
  set value(bool next) {
    super.value = next;
    if (system.isAndroid) {
      unawaited(app?.setSecureScreen(next));
    } else if (system.isWindows) {
      windows?.setSecureScreen(next);
    }
  }
}

final privacyScreenShieldProvider =
    NotifierProvider<PrivacyScreenShieldNotifier, bool>(
      PrivacyScreenShieldNotifier.new,
    );

class AutoShareOnVpnNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAutoShareOnVpn();

  @override
  Future<void> writeValue(bool value) async {
    await preferences.setAutoShareOnVpn(value);
    if (system.isAndroid) {
      unawaited(app?.syncAutoShareOnVpn(autoShareOnVpn: value));
    }
  }

  @override
  void onHydrated(bool saved) {
    if (system.isAndroid) {
      unawaited(app?.syncAutoShareOnVpn(autoShareOnVpn: saved));
    }
  }
}

final autoShareOnVpnProvider = NotifierProvider<AutoShareOnVpnNotifier, bool>(
  AutoShareOnVpnNotifier.new,
);

class TetherIncludeUsbNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getTetherIncludeUsb();

  @override
  Future<void> writeValue(bool value) async {
    await preferences.setTetherIncludeUsb(value);
    if (system.isAndroid) {
      unawaited(app?.syncAutoShareOnVpn(includeUsb: value));
    }
  }

  @override
  void onHydrated(bool saved) {
    if (system.isAndroid) {
      unawaited(app?.syncAutoShareOnVpn(includeUsb: saved));
    }
  }
}

final tetherIncludeUsbProvider =
    NotifierProvider<TetherIncludeUsbNotifier, bool>(
      TetherIncludeUsbNotifier.new,
    );

class AutoTestAfterSubUpdateNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAutoTestAfterSubUpdate();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoTestAfterSubUpdate(value);
}

final autoTestAfterSubUpdateProvider =
    NotifierProvider<AutoTestAfterSubUpdateNotifier, bool>(
      AutoTestAfterSubUpdateNotifier.new,
    );

class AutoSortAfterDelayTestNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAutoSortAfterDelayTest();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoSortAfterDelayTest(value);
}

final autoSortAfterDelayTestProvider =
    NotifierProvider<AutoSortAfterDelayTestNotifier, bool>(
      AutoSortAfterDelayTestNotifier.new,
    );

class AutoSwitchNodeByNetworkNotifier extends _PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAutoSwitchNodeByNetwork();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoSwitchNodeByNetwork(value);
}

final autoSwitchNodeByNetworkProvider =
    NotifierProvider<AutoSwitchNodeByNetworkNotifier, bool>(
      AutoSwitchNodeByNetworkNotifier.new,
    );

class CustomSniOverrideNotifier extends Notifier<String> {
  var _disposed = false;
  var _overridden = false;
  Completer<String>? _hydratedCompleter;

  Future<String> ensureHydrated() =>
      _hydratedCompleter?.future ?? Future<String>.value(state);

  @override
  String build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<String>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete('');
      }
    });
    unawaited(_hydrate(completer));
    return '';
  }

  Future<void> _hydrate(Completer<String> completer) async {
    var result = '';
    try {
      final saved = (await preferences.getCustomSniOverride())?.trim() ?? '';
      if (_disposed) return;
      if (_overridden) {
        result = state;
        return;
      }
      state = saved.toLowerCase();
      result = state;
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  String get value => state;

  set value(String next) {
    _overridden = true;
    final clean = next.trim().toLowerCase();
    if (state == clean) return;
    state = clean;
    unawaited(preferences.setCustomSniOverride(clean.isEmpty ? null : clean));
  }
}

final customSniOverrideProvider =
    NotifierProvider<CustomSniOverrideNotifier, String>(
      CustomSniOverrideNotifier.new,
    );

enum CoreMemoryMode {
  low('low'),
  balanced('balanced'),
  maximum('maximum');

  const CoreMemoryMode(this.wireName);

  final String wireName;

  static CoreMemoryMode fromWireName(String raw) => switch (raw
      .trim()
      .toLowerCase()) {
    'low' => CoreMemoryMode.low,
    'maximum' => CoreMemoryMode.maximum,
    'balanced' => CoreMemoryMode.balanced,
    _ => system.isAndroid ? CoreMemoryMode.balanced : CoreMemoryMode.maximum,
  };
}

class CoreMemoryModeNotifier extends Notifier<CoreMemoryMode> {
  var _disposed = false;
  var _overridden = false;

  @override
  CoreMemoryMode build() {
    _disposed = false;
    _overridden = false;
    ref.onDispose(() => _disposed = true);
    ref.listen(coreStatusProvider, (prev, next) {
      if (next == CoreStatus.connected && prev != CoreStatus.connected) {
        _syncPlatformMemoryMode(state);
      }
    });
    unawaited(_hydrate());
    return system.isAndroid ? CoreMemoryMode.balanced : CoreMemoryMode.maximum;
  }

  void _syncPlatformMemoryMode(CoreMemoryMode mode) {
    if (system.isAndroid) {
      unawaited(service?.setMemoryMode(mode.wireName));
    }
    if (ref.read(coreStatusProvider) == CoreStatus.connected) {
      try {
        unawaited(
          ref
              .read(coreHandlerProvider)
              .setMemoryMode(mode.wireName)
              .catchError((_) {}),
        );
      } catch (_) {}
    }
  }

  Future<void> _hydrate() async {
    final savedRaw = await preferences.getCoreMemoryMode();
    if (_disposed || _overridden) return;
    final saved = CoreMemoryMode.fromWireName(savedRaw);
    if (state != saved) {
      state = saved;
    }
    _syncPlatformMemoryMode(saved);
  }

  void setMode(CoreMemoryMode next) {
    _overridden = true;
    if (state != next) {
      state = next;
    }
    unawaited(preferences.setCoreMemoryMode(next.wireName));
    _syncPlatformMemoryMode(next);
  }
}

final coreMemoryModeProvider =
    NotifierProvider<CoreMemoryModeNotifier, CoreMemoryMode>(
      CoreMemoryModeNotifier.new,
    );

class MobileDelayTestConcurrencyNotifier extends Notifier<int> {
  var _disposed = false;
  var _overridden = false;

  @override
  int build() {
    _disposed = false;
    _overridden = false;
    ref.onDispose(() => _disposed = true);
    unawaited(_hydrate());
    return maxConcurrentMobileDelayTests;
  }

  Future<void> _hydrate() async {
    final saved = await preferences.getMobileDelayTestConcurrency();
    if (_disposed || _overridden) return;
    state = saved;
  }

  void setConcurrency(int next) {
    final valid = mobileDelayTestConcurrencyOptions.contains(next)
        ? next
        : maxConcurrentMobileDelayTests;
    _overridden = true;
    if (state == valid) return;
    state = valid;
    unawaited(preferences.setMobileDelayTestConcurrency(valid));
  }
}

final mobileDelayTestConcurrencyProvider =
    NotifierProvider<MobileDelayTestConcurrencyNotifier, int>(
      MobileDelayTestConcurrencyNotifier.new,
    );
