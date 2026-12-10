import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await mockPreferences();
  });

  test('SpeedBoost restores tun.enable and TUN settings on disable', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        tun: state.tun.copyWith(
          enable: false,
          mtu: 1460,
          congestionController: 'reno',
        ),
        dns: state.dns.copyWith(preferH3: false, enhancedMode: DnsMode.normal),
      );
    });
    expect(container.read(patchClashConfigProvider).tun.enable, isFalse);

    final notifier = container.read(speedBoostPresetProvider.notifier);
    await notifier.enablePreset();

    final boosted = container.read(patchClashConfigProvider);
    expect(container.read(speedBoostPresetProvider), isTrue);
    expect(boosted.tun.enable, isTrue);
    expect(boosted.tun.congestionController, 'bbr');
    expect(boosted.tun.mtu, system.isDesktop ? defaultTunMtu : 1500);
    expect(boosted.tunOverride.strictRoute, isTrue);
    expect(boosted.dns.enable, isTrue);
    expect(boosted.dns.preferH3, isTrue);
    expect(boosted.dns.enhancedMode, DnsMode.fakeIp);

    await notifier.disablePresetAndRestore();

    final restored = container.read(patchClashConfigProvider);
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(restored.tun.enable, isFalse);
    expect(restored.tun.mtu, 1460);
    expect(restored.tun.congestionController, 'reno');
    expect(restored.dns.preferH3, isFalse);
    expect(restored.dns.enhancedMode, DnsMode.normal);
    expect(await preferences.getSpeedBoostSnapshot(), isNull);
  });

  test('FIFO toggling Optimize4g and SpeedBoost preserves baseline', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: true,
        tun: state.tun.copyWith(
          enable: false,
          mtu: 1480,
          congestionController: 'reno',
        ),
      );
    });
    container.read(vpnSettingProvider.notifier).update((state) {
      return state.copyWith(ipv6: true);
    });
    container.read(networkSettingProvider.notifier).update((state) {
      return state.copyWith(bypassPrivateRoute: false, appendSystemDns: true);
    });

    final opt4g = container.read(optimize4gPresetProvider.notifier);
    final speed = container.read(speedBoostPresetProvider.notifier);

    await opt4g.enablePreset();
    await speed.enablePreset();
    expect(container.read(patchClashConfigProvider).ipv6, isFalse);
    expect(container.read(vpnSettingProvider).ipv6, isFalse);

    await opt4g.disablePresetAndRestore();
    expect(container.read(optimize4gPresetProvider), isFalse);
    expect(container.read(speedBoostPresetProvider), isTrue);
    expect(
      container.read(patchClashConfigProvider).tun.congestionController,
      'bbr',
    );

    await speed.disablePresetAndRestore();
    final restored = container.read(patchClashConfigProvider);
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(restored.ipv6, isTrue);
    expect(restored.tun.enable, isFalse);
    expect(restored.tun.mtu, 1480);
    expect(restored.tun.congestionController, 'reno');
    expect(container.read(vpnSettingProvider).ipv6, isTrue);
    expect(container.read(networkSettingProvider).bypassPrivateRoute, isFalse);
    expect(container.read(networkSettingProvider).appendSystemDns, isTrue);
  });

  test('LIFO toggling Optimize4g and SpeedBoost preserves baseline', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: true,
        tun: state.tun.copyWith(enable: false, mtu: 1420),
      );
    });

    final opt4g = container.read(optimize4gPresetProvider.notifier);
    final speed = container.read(speedBoostPresetProvider.notifier);

    await opt4g.enablePreset();
    await speed.enablePreset();

    await speed.disablePresetAndRestore();
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(container.read(optimize4gPresetProvider), isTrue);
    expect(container.read(patchClashConfigProvider).dns.preferH3, isFalse);

    await opt4g.disablePresetAndRestore();
    final restored = container.read(patchClashConfigProvider);
    expect(container.read(optimize4gPresetProvider), isFalse);
    expect(restored.ipv6, isTrue);
    expect(restored.tun.enable, isFalse);
    expect(restored.tun.mtu, 1420);
  });

  test('legacy v0.9.67 snapshot restores via Concord defaults', () async {
    final legacySnapshot = json.encode({
      'core_memory_mode_v1': 'low',
      'clash': {
        'mode': 'rule',
        'ipv6': true,
        'tun': {
          'enable': false,
          'stack': 'mips',
          'mtu': 1440,
          'congestion-controller': 'bbr3',
        },
        'tunOverrideKeys': ['stack', 'gso', 'auto-route', 'mtu'],
        'dns': {'enable': true, 'enhanced-mode': 'legacy-unknown'},
        'dnsOverrideKeys': ['enable', 'removed-legacy-key', 'nameserver'],
      },
      'vpn': {'ipv6': true, 'dnsHijacking': false},
      'network': {'routeMode': 'config', 'appendSystemDns': true},
    });

    final decoded = decodeSafePresetSnapshot(legacySnapshot);
    expect(decoded, isNotNull);
    expect(decoded!.clash.tun.mtu, 1440);
    expect(decoded.clash.tun.congestionController, defaultCongestionController);
    expect(decoded.clash.tunOverrideKeys, {TunOverrideKey.mtu});
    expect(decoded.clash.dns.enhancedMode, DnsMode.fakeIp);
    expect(decoded.clash.dnsOverrideKeys, {
      DnsOverrideKey.enable,
      DnsOverrideKey.nameserver,
    });
    expect(decoded.vpn.ipv6, isTrue);
    expect(decoded.network.bypassPrivateRoute, isFalse);
    expect(decoded.network.appendSystemDns, isTrue);

    await mockPreferences({
      'speed_boost_preset_v1': true,
      'speed_boost_snapshot_v1': legacySnapshot,
      'core_memory_mode_v1': 'low',
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final speed = container.read(speedBoostPresetProvider.notifier);
    await speed.disablePresetAndRestore();

    final clash = container.read(patchClashConfigProvider);
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(clash.ipv6, isTrue);
    expect(clash.tun.enable, isFalse);
    expect(clash.tun.mtu, 1440);
    expect(clash.tun.congestionController, defaultCongestionController);
    expect(clash.tunOverrideKeys, {TunOverrideKey.mtu});
    expect(clash.dns.enhancedMode, DnsMode.fakeIp);
    expect(container.read(networkSettingProvider).bypassPrivateRoute, isFalse);
  });

  test('corrupted snapshots return null and disable restores safely', () async {
    expect(decodeSafePresetSnapshot(''), isNull);
    expect(decodeSafePresetSnapshot('{not-json'), isNull);
    expect(decodeSafePresetSnapshot('[1, 2, 3]'), isNull);
    expect(decodeSafePresetSnapshot('{}'), isNull);

    final partialCorrupt = decodeSafePresetSnapshot(
      json.encode({
        'clash': {'tun': 'corrupt', 'mixed-port': 'bad'},
        'vpn': {'ipv6': true},
        'network': {'bypassPrivateRoute': false},
      }),
    );
    expect(partialCorrupt, isNotNull);
    expect(partialCorrupt!.vpn.ipv6, isTrue);
    expect(partialCorrupt.network.bypassPrivateRoute, isFalse);

    await mockPreferences({
      'optimize_4g_preset': true,
      'optimize_4g_snapshot_v1': '{corrupted',
      'speed_boost_preset_v1': true,
      'speed_boost_snapshot_v1': '{corrupted',
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(speedBoostPresetProvider.notifier)
        .disablePresetAndRestore();
    await container
        .read(optimize4gPresetProvider.notifier)
        .disablePresetAndRestore();

    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(container.read(optimize4gPresetProvider), isFalse);
    expect(await preferences.getSpeedBoostSnapshot(), isNull);
    expect(await preferences.getOptimize4gSnapshot(), isNull);
  });

  test('concurrent preset toggles serialize without losing baseline', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(tun: state.tun.copyWith(enable: false, mtu: 1472));
    });

    final speed = container.read(speedBoostPresetProvider.notifier);
    await Future.wait([speed.enablePreset(), speed.disablePresetAndRestore()]);

    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
    expect(container.read(patchClashConfigProvider).tun.mtu, 1472);
  });

  test('customSniOverrideProvider sanitizes on set and hydrate', () async {
    await mockPreferences({'custom_sni_override_v1': '  M.TikTok.COM. '});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(customSniOverrideProvider.notifier);
    expect(await notifier.ensureHydrated(), 'm.tiktok.com');

    notifier.value = '1.2.3.4';
    expect(container.read(customSniOverrideProvider), isEmpty);

    notifier.value = 'CDN.Example.ORG.';
    expect(container.read(customSniOverrideProvider), 'cdn.example.org');
  });
}
