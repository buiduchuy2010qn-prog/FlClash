import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:yaml/yaml.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

class _RecordingSetupAction extends SetupAction {
  var applyCalls = 0;
  bool? lastForce;
  bool? lastSilence;

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    applyCalls++;
    lastForce = force;
    lastSilence = silence;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const appChannel = MethodChannel('$packageName/app');

  ProviderContainer createPresetContainer({
    List<Override> overrides = const [],
  }) {
    final container = ProviderContainer(overrides: overrides);
    container.listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    await mockPreferences();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appChannel, null);
  });

  test('SpeedBoost restores tun.enable and TUN settings on disable', () async {
    final container = createPresetContainer();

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
    expect(boosted.tun.enable, system.isDesktop);
    expect(boosted.tun.congestionController, defaultCongestionController);
    expect(boosted.tun.mtu, system.isDesktop ? defaultTunMtu : 1400);
    expect(boosted.tunOverride.strictRoute, system.isDesktop);
    expect(boosted.tcpConcurrent, isFalse);
    expect(boosted.keepAliveInterval, 15);
    expect(boosted.keepAliveIdle, 15);
    expect(boosted.disableKeepAlive, isFalse);
    expect(boosted.dns.enable, isTrue);
    expect(boosted.dns.preferH3, isFalse);
    expect(boosted.dns.respectRules, isTrue);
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
    final container = createPresetContainer();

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
    expect(container.read(patchClashConfigProvider).disableKeepAlive, isFalse);
    expect(container.read(patchClashConfigProvider).keepAliveInterval, 15);
    expect(container.read(patchClashConfigProvider).keepAliveIdle, 15);
    await speed.enablePreset();
    expect(container.read(patchClashConfigProvider).ipv6, isFalse);
    expect(container.read(vpnSettingProvider).ipv6, isFalse);

    await opt4g.disablePresetAndRestore();
    expect(container.read(optimize4gPresetProvider), isFalse);
    expect(container.read(speedBoostPresetProvider), isTrue);
    expect(
      container.read(patchClashConfigProvider).tun.congestionController,
      defaultCongestionController,
    );
    expect(container.read(patchClashConfigProvider).unifiedDelay, isTrue);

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
    final container = createPresetContainer();

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: true,
        tun: state.tun.copyWith(enable: false, mtu: 1420),
      );
    });

    final opt4g = container.read(optimize4gPresetProvider.notifier);
    final speed = container.read(speedBoostPresetProvider.notifier);

    await opt4g.enablePreset();
    expect(container.read(patchClashConfigProvider).disableKeepAlive, isFalse);
    expect(container.read(patchClashConfigProvider).keepAliveInterval, 15);
    expect(container.read(patchClashConfigProvider).keepAliveIdle, 15);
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
    expect(decoded.clash.tunOverride.mtu, 1440);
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

    final container = createPresetContainer();

    final speed = container.read(speedBoostPresetProvider.notifier);
    await speed.disablePresetAndRestore();

    final clash = container.read(patchClashConfigProvider);
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(clash.ipv6, isTrue);
    expect(clash.tun.enable, isFalse);
    expect(clash.tun.mtu, 1440);
    expect(clash.tunOverride.mtu, 1440);
    expect(clash.tun.congestionController, defaultCongestionController);
    expect(clash.tunOverrideKeys, {TunOverrideKey.mtu});
    expect(clash.dns.enhancedMode, DnsMode.fakeIp);
    expect(container.read(networkSettingProvider).bypassPrivateRoute, isFalse);
  });

  test('corrupted snapshots salvage fields and fall back safely', () async {
    expect(decodeSafePresetSnapshot(''), isNull);
    expect(decodeSafePresetSnapshot('{not-json'), isNull);
    expect(decodeSafePresetSnapshot('[1, 2, 3]'), isNull);
    expect(decodeSafePresetSnapshot('{}'), isNull);

    final partialCorrupt = decodeSafePresetSnapshot(
      json.encode({
        'clash': {
          'ipv6': true,
          'allow-lan': 'not-a-bool',
          'tun': {'mtu': 1430},
        },
        'vpn': {'ipv6': true, 'allowBypass': 'bad-bool'},
        'network': {'bypassPrivateRoute': false, 'appendSystemDns': 'bad-bool'},
      }),
    );
    expect(partialCorrupt, isNotNull);
    expect(partialCorrupt!.clash.ipv6, isTrue);
    expect(partialCorrupt.clash.tun.mtu, 1430);
    expect(partialCorrupt.vpn.ipv6, isTrue);
    expect(partialCorrupt.network.bypassPrivateRoute, isFalse);

    await mockPreferences({
      'optimize_4g_preset': true,
      'optimize_4g_snapshot_v1': '{corrupted',
      'speed_boost_preset_v1': true,
      'speed_boost_snapshot_v1': '{corrupted',
    });

    final container = createPresetContainer();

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

  test('concurrent cross-preset toggles serialize cleanly', () async {
    final container = createPresetContainer();

    container.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(tun: state.tun.copyWith(enable: false, mtu: 1472));
    });

    final opt4g = container.read(optimize4gPresetProvider.notifier);
    final speed = container.read(speedBoostPresetProvider.notifier);
    await Future.wait([
      opt4g.enablePreset(),
      speed.enablePreset(),
      opt4g.disablePresetAndRestore(),
      speed.disablePresetAndRestore(),
    ]);

    expect(container.read(optimize4gPresetProvider), isFalse);
    expect(container.read(speedBoostPresetProvider), isFalse);
    expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
    expect(container.read(patchClashConfigProvider).tun.mtu, 1472);
  });

  test('customSniOverrideProvider sanitizes on set and hydrate', () async {
    await mockPreferences({'custom_sni_override_v1': '  M.TikTok.COM. '});
    final container = createPresetContainer();

    final notifier = container.read(customSniOverrideProvider.notifier);
    expect(await notifier.ensureHydrated(), 'm.tiktok.com');

    notifier.value = '1.2.3.4';
    expect(container.read(customSniOverrideProvider), isEmpty);

    notifier.value = 'CDN.Example.ORG.';
    expect(container.read(customSniOverrideProvider), 'cdn.example.org');
  });

  test('Auto-VPN notifiers hydrate siblings before syncing channel', () async {
    final synced = <Map<Object?, Object?>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appChannel, (call) async {
          if (call.method == 'syncAutoVpnSettings') {
            synced.add(call.arguments as Map<Object?, Object?>);
            return true;
          }
          return null;
        });

    await mockPreferences({
      'auto_vpn_on_cellular': true,
      'auto_vpn_off_wifi': true,
      'auto_start_on_boot': true,
      'auto_vpn_trusted_wifi_only_v1': true,
      'auto_vpn_on_untrusted_wifi_v1': false,
    });

    final container = createPresetContainer(
      overrides: [mobileAppPluginProvider.overrideWithValue(App())],
    );
    container.read(excludeSSIDsProvider.notifier).value = ['OfficeWiFi'];

    final untrusted = container.read(autoVpnOnUntrustedWifiProvider.notifier);
    untrusted.value = true;
    await untrusted.pushAutoVpnSettings();

    expect(synced, isNotEmpty);
    expect(synced.last, {
      'onCellular': true,
      'offWifi': true,
      'startOnBoot': true,
      'trustedWifiOnly': true,
      'onUntrustedWifi': true,
      'trustedSsids': ['OfficeWiFi'],
      'standbyOnWifi': false,
    });

    container.read(autoVpnOnCellularProvider.notifier).value = false;
    container.read(autoVpnOffWifiProvider.notifier).value = false;
    container.read(autoStartOnBootProvider.notifier).value = false;
    container.read(autoVpnTrustedWifiOnlyProvider.notifier).value = false;
    await pumpEventQueue();

    expect(await preferences.getAutoVpnOnCellular(), isFalse);
    expect(await preferences.getAutoVpnOffWifi(), isFalse);
    expect(await preferences.getAutoStartOnBoot(), isFalse);
    expect(await preferences.getAutoVpnTrustedWifiOnly(), isFalse);
    expect(await preferences.getAutoVpnOnUntrustedWifi(), isTrue);
  });

  test('AutoFailover, PrivacyShield and ExpiryAlerts persist state', () async {
    final shieldCalls = <bool>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appChannel, (call) async {
          if (call.method == 'setPrivacyScreenShield') {
            shieldCalls.add(
              (call.arguments as Map<Object?, Object?>)['enabled'] as bool,
            );
            return true;
          }
          return null;
        });

    await mockPreferences({'privacy_screen_shield': true});
    final container = createPresetContainer(
      overrides: [mobileAppPluginProvider.overrideWithValue(App())],
    );

    final failover = container.read(autoFailoverProvider.notifier);
    expect(await failover.ensureHydrated(), isFalse);
    failover.toggle();
    expect(container.read(autoFailoverProvider), isTrue);
    failover.setEnabled(false);
    expect(container.read(autoFailoverProvider), isFalse);

    final shield = container.read(privacyScreenShieldProvider.notifier);
    expect(await shield.ensureHydrated(), isTrue);
    shield.value = false;
    await pumpEventQueue();
    expect(shieldCalls, [true, false]);
    expect(await preferences.getPrivacyScreenShield(), isFalse);

    final expiry = container.read(expiryAlertsEnabledProvider.notifier);
    expect(await expiry.ensureHydrated(), isTrue);
    expiry.value = false;
    await pumpEventQueue();
    expect(await preferences.getExpiryAlertsEnabled(), isFalse);
  });

  test('applyPresetAndSyncTunnel forces a silent profile apply', () async {
    final recorder = _RecordingSetupAction();
    final container = createPresetContainer(
      overrides: [setupActionProvider.overrideWith(() => recorder)],
    );

    await container
        .read(setupActionProvider.notifier)
        .applyPresetAndSyncTunnel();

    expect(recorder.applyCalls, 1);
    expect(recorder.lastForce, isTrue);
    expect(recorder.lastSilence, isTrue);
  });

  test('Optimize4g Android migration and zero-rated Vina 0d preset', () async {
    final container = createPresetContainer(
      overrides: [
        presetPlatformIsAndroidProvider.overrideWithValue(true),
        presetPlatformIsDesktopProvider.overrideWithValue(false),
      ],
    );

    final notifier = container.read(optimize4gPresetProvider.notifier);
    expect(container.read(optimize4gPresetProvider), isTrue);
    expect(await notifier.ensureHydrated(), isTrue);
    expect(await preferences.getBetltone0dSyncV0936(), isTrue);

    final clash = container.read(patchClashConfigProvider);
    expect(clash.mode, Mode.global);
    expect(clash.ipv6, isFalse);
    expect(clash.tcpConcurrent, isFalse);
    expect(clash.findProcessMode, FindProcessMode.strict);
    expect(clash.tun.mtu, 1400);
    expect(clash.tunOverride.mtu, 1400);
    expect(clash.tunOverride.strictRoute, isFalse);
    expect(clash.tunOverrideKeys, contains(TunOverrideKey.mtu));
    expect(clash.tunOverrideKeys, isNot(contains(TunOverrideKey.strictRoute)));
    expect(clash.dns.enable, isTrue);
    expect(clash.dns.ipv6, isFalse);
    expect(clash.dns.preferH3, isFalse);
    expect(clash.dns.respectRules, isTrue);
    expect(clash.dns.defaultNameserver, const ['system']);
    expect(clash.dns.proxyServerNameserver, const ['system']);
    expect(clash.dns.nameserver, const [
      'tcp://1.1.1.1:53',
      'tcp://8.8.8.8:53',
      'https://1.1.1.1/dns-query',
      'https://8.8.8.8/dns-query',
    ]);

    final vpn = container.read(vpnSettingProvider);
    expect(vpn.enable, isTrue);
    expect(vpn.systemProxy, isFalse);
    expect(vpn.ipv6, isFalse);
    expect(vpn.dnsHijacking, isTrue);
    expect(vpn.allowBypass, isFalse);

    final net = container.read(networkSettingProvider);
    expect(net.bypassPrivateRoute, isTrue);
    expect(net.appendSystemDns, isFalse);
  });

  test(
    'SpeedBoost on Android keeps cubic, 1400 MTU, and system bootstrap',
    () async {
      await mockPreferences({'betltone_0d_sync_v0936': true});
      final container = createPresetContainer(
        overrides: [
          presetPlatformIsAndroidProvider.overrideWithValue(true),
          presetPlatformIsDesktopProvider.overrideWithValue(false),
        ],
      );
      await container.read(speedBoostPresetProvider.notifier).enablePreset();

      final clash = container.read(patchClashConfigProvider);
      expect(clash.tcpConcurrent, isFalse);
      expect(clash.unifiedDelay, isTrue);
      expect(clash.keepAliveInterval, 15);
      expect(clash.keepAliveIdle, 15);
      expect(clash.disableKeepAlive, isFalse);
      expect(clash.findProcessMode, FindProcessMode.strict);
      expect(clash.tun.mtu, 1400);
      expect(clash.tun.congestionController, 'cubic');
      expect(clash.tunOverride.strictRoute, isFalse);
      expect(clash.dns.preferH3, isFalse);
      expect(clash.dns.respectRules, isTrue);
      expect(clash.dns.defaultNameserver, const ['system']);
    },
  );

  test(
    'Optimize4g migration saves baseline snapshot and restoreFallback resets '
    'dns, findProcessMode, bypassPrivateRoute, and desktop systemProxy',
    () async {
      final migContainer = createPresetContainer(
        overrides: [
          presetPlatformIsAndroidProvider.overrideWithValue(true),
          presetPlatformIsDesktopProvider.overrideWithValue(false),
        ],
      );
      await migContainer
          .read(optimize4gPresetProvider.notifier)
          .ensureHydrated();
      final savedSnap = await preferences.getOptimize4gSnapshot();
      expect(savedSnap, isNotNull);
      expect(decodeSafePresetSnapshot(savedSnap!), isNotNull);
      expect(await preferences.getBetltone0dSyncV0936(), isTrue);

      // Verify overriding during hydrate still writes a fallback snapshot.
      await mockPreferences({'betltone_0d_sync_v0936': true});
      final overrideContainer = createPresetContainer(
        overrides: [
          presetPlatformIsAndroidProvider.overrideWithValue(false),
          presetPlatformIsDesktopProvider.overrideWithValue(true),
        ],
      );
      overrideContainer.read(speedBoostPresetProvider.notifier).value = true;
      await pumpEventQueue();
      expect(await preferences.getSpeedBoostSnapshot(), isNotNull);

      // Verify restoreFallback resets dns, findProcessMode, bypassPrivateRoute, systemProxy.
      await mockPreferences({
        'speed_boost_preset_v1': true,
        'speed_boost_snapshot_v1': '{corrupted',
      });
      final fbContainer = createPresetContainer(
        overrides: [
          presetPlatformIsAndroidProvider.overrideWithValue(false),
          presetPlatformIsDesktopProvider.overrideWithValue(true),
        ],
      );
      fbContainer.read(speedBoostPresetProvider.notifier).applySpeedPreset();
      fbContainer.read(patchClashConfigProvider.notifier).update((s) {
        return s.copyWith(findProcessMode: FindProcessMode.always);
      });
      expect(fbContainer.read(networkSettingProvider).bypassPrivateRoute, true);
      expect(fbContainer.read(networkSettingProvider).systemProxy, true);

      await fbContainer
          .read(speedBoostPresetProvider.notifier)
          .disablePresetAndRestore();
      final clash = fbContainer.read(patchClashConfigProvider);
      final net = fbContainer.read(networkSettingProvider);
      expect(clash.dns, defaultDns);
      expect(clash.findProcessMode, defaultClashConfig.findProcessMode);
      expect(net.bypassPrivateRoute, defaultNetworkProps.bypassPrivateRoute);
      expect(net.systemProxy, defaultNetworkProps.systemProxy);
    },
  );

  test(
    'SetupAction.applyProfile hydrates presets before reading PatchClashConfig '
    'and records preset flags in AppliedInputs',
    () async {
      final tempDir = Directory.systemTemp.createTempSync('preset_apply_test');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      await useAppPaths(tempDir);
      useTestDatabase();
      loadAppLocalizations(const Locale('en'));
      globalState.packageInfo = PackageInfo(
        appName: appName,
        packageName: packageName,
        version: '0.9.68',
        buildNumber: '1',
      );
      addTearDown(() => globalState.appliedConfig = const AppliedUnknown());

      final profilePath = await appPath.getProfilePath('1');
      File(profilePath)
        ..createSync(recursive: true)
        ..writeAsStringSync('proxies: []\n');

      registerFallbackValue(const CoreOptionsArg(testUrl: ''));
      final mocks = coreMocks();
      String? capturedSentYaml;
      when(() => mocks.api.inspectProfile(any())).thenAnswer(
        (_) async => const ProfileInspect(
          config: {},
          digest: 'd1',
          matchRules: ['MATCH,DIRECT'],
          proxies: 0,
          proxyGroups: 0,
          rules: 1,
        ),
      );
      when(
        () => mocks.api.applyConfig(
          profilePath: any(named: 'profilePath'),
          overlay: any(named: 'overlay'),
          selection: any(named: 'selection'),
          options: any(named: 'options'),
          host: any(named: 'host'),
          generation: any(named: 'generation'),
        ),
      ).thenAnswer((invocation) async {
        final overlay =
            invocation.namedArguments[#overlay] as Map<String, dynamic>?;
        if (overlay != null) {
          capturedSentYaml = json.encode(overlay);
        }
        return const [];
      });
      when(() => mocks.api.lastWarnings()).thenAnswer((_) async => const []);

      const profile = Profile(
        id: 1,
        label: 'First Launch',
        autoUpdateDuration: Duration.zero,
      );
      final container = createPresetContainer(
        overrides: [
          presetPlatformIsAndroidProvider.overrideWithValue(true),
          presetPlatformIsDesktopProvider.overrideWithValue(false),
          coreHandlerProvider.overrideWithValue(mocks.controller),
          profilesProvider.overrideWith(() => TestProfiles(const [profile])),
          setupActionProvider.overrideWith(SetupAction.new),
        ],
      );
      container.read(currentProfileIdProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;

      // Before applyProfile, PatchClashConfig still has default Mode.rule because
      // Optimize4gPresetNotifier has not been read or hydrated yet!
      expect(container.read(patchClashConfigProvider).mode, Mode.rule);

      final applied = await container
          .read(setupActionProvider.notifier)
          .applyProfile(silence: true);
      expect(applied, isTrue);

      expect(container.read(patchClashConfigProvider).mode, Mode.global);
      if (capturedSentYaml != null) {
        final overlayMap =
            json.decode(capturedSentYaml!) as Map<String, dynamic>;
        expect(overlayMap['mode'], 'global');
      } else {
        final configFile = File(await appPath.configFilePath);
        final sentYaml = loadYaml(configFile.readAsStringSync()) as YamlMap;
        expect(sentYaml['mode'], 'global');
      }

      final running = globalState.appliedConfig;
      expect(running, isA<AppliedRunning>());
      final inputs = (running as AppliedRunning).inputs;
      expect(inputs, isNotNull);
      expect(inputs!.$7, isTrue);
      expect(inputs.$8, isFalse);
    },
  );

  test(
    'restoreFallback preserves unrelated user DNS fields such as fakeIpFilter and fallback',
    () async {
      final container = createPresetContainer();
      const customFilters = ['+.corp.internal'];
      const customFallback = ['https://9.9.9.9/dns-query'];
      container.read(patchClashConfigProvider.notifier).update((state) {
        return state.copyWith(
          dns: state.dns.copyWith(
            fakeIpFilter: customFilters,
            fallback: customFallback,
            nameserver: const ['https://8.8.8.8/dns-query'],
          ),
        );
      });

      container.read(optimize4gPresetProvider.notifier).restoreFallback();
      var dns = container.read(patchClashConfigProvider).dns;
      expect(dns.fakeIpFilter, customFilters);
      expect(dns.fallback, customFallback);
      expect(dns.nameserver, defaultDns.nameserver);

      container.read(speedBoostPresetProvider.notifier).restoreFallback();
      dns = container.read(patchClashConfigProvider).dns;
      expect(dns.fakeIpFilter, customFilters);
      expect(dns.fallback, customFallback);
      expect(dns.nameserver, defaultDns.nameserver);
    },
  );

  test(
    'Optimize4gPreset enforces unifiedDelay override and restores cleanly',
    () async {
      final container = createPresetContainer();
      container.read(patchClashConfigProvider.notifier).update((state) {
        return state.copyWith(
          unifiedDelay: false,
          generalOverrideKeys: const {},
        );
      });

      final opt4g = container.read(optimize4gPresetProvider.notifier);
      await opt4g.enablePreset();

      final active = container.read(patchClashConfigProvider);
      expect(active.unifiedDelay, isTrue);
      expect(
        active.generalOverrideKeys,
        contains(GeneralOverrideKey.unifiedDelay),
      );

      await opt4g.disablePresetAndRestore();

      final restored = container.read(patchClashConfigProvider);
      expect(restored.unifiedDelay, isFalse);
      expect(
        restored.generalOverrideKeys,
        isNot(contains(GeneralOverrideKey.unifiedDelay)),
      );
    },
  );
}
