import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:riverpod/misc.dart' show Override;

import '../helpers/app_paths.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const appChannel = MethodChannel('$packageName/app');
  late Directory home;

  setUpAll(() async {
    loadAppLocalizations(const Locale('en'));
    home = Directory.systemTemp.createTempSync('flclash-smarthub-backup-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  setUp(() async {
    await mockPreferences({'version': 1});
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appChannel, null);
  });

  ProviderContainer buildContainer({List<Override> overrides = const []}) {
    final container = ProviderContainer(overrides: overrides)
      ..listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  group('SmartHubBackupCodec', () {
    test('round-trips Phase 1 settings, snapshots, SNI, and bank', () async {
      final trustedPayload = json.encode({
        'v': 1,
        'entries': {
          '385053499433422848': ['mitmEnabled'],
        },
      });
      final opt4gSnap = json.encode({
        'clash': {'ipv6': true},
        'vpn': {'ipv6': true},
        'network': {'bypassPrivateRoute': false},
      });
      final speedSnap = json.encode({
        'clash': {
          'tun': {'mtu': 1460, 'congestion-controller': 'reno'},
        },
      });
      final bankJson = json.encode({
        'enabled': true,
        'packages': ['com.bank'],
      });
      final hotspotJson = json.encode({
        'clientLimit': 5,
        'blockedMacs': ['aa:bb:cc:dd:ee:ff'],
      });

      await preferences.setAdBlockShield(true);
      await preferences.setAutoDecoySni(true);
      await preferences.setCustomDecoySni('  Free.Viettel.VN. ');
      await preferences.setDecoyMethod('swap');
      await preferences.setDecoyTtl(7);
      await preferences.setTlsFragment(true);
      const dpiAdv = DpiAdvancedConfig(
        decoyDropMode: 'ipopt',
        decoyHex: '1603010010aabbcc',
        fragmentLength: '30-60',
        fragmentInterval: '0',
        fragmentMaxSplit: 4,
        rawTcpSplit: true,
      );
      await preferences.setDpiAdvancedConfig(dpiAdv);
      await preferences.setSmartGroupUpgrade(true);
      await preferences.setOptimize4gPreset(true);
      await preferences.setSpeedBoostPreset(true);
      await preferences.setAutoFailover(true);
      await preferences.setPrivacyScreenShield(true);
      await preferences.setAutoVpnOnCellular(true);
      await preferences.setAutoVpnOffWifi(true);
      await preferences.setAutoStartOnBoot(true);
      await preferences.setAutoVpnTrustedWifiOnly(true);
      await preferences.setAutoVpnOnUntrustedWifi(true);
      await preferences.setAutoVpnStandbyOnWifi(true);
      await preferences.setOomGuardRoot(true);
      final samplePin = 'a' * 64;
      await preferences.setCertPins({'panel.example.com': samplePin});
      await preferences.setTetherPreferredShareMode('proxyLan');
      final todayKey = dailyTrafficDayKey(DateTime.now());
      final historyPayload = const DailyTrafficLedger()
          .recordDelta(upDelta: 1024, downDelta: 2048)
          .encode();
      await preferences.setExpiryAlertsEnabled(false);
      await preferences.setDailyTrafficEnabled(false);
      await preferences.setDailyTrafficHistory(historyPayload);
      await preferences.setAutoTestAfterSubUpdate(true);
      await preferences.setAutoSortAfterDelayTest(true);
      await preferences.setMobileDelayTestConcurrency(10);
      await preferences.setAutoShareOnVpn(true);
      await preferences.setTetherIncludeUsb(true);
      await preferences.setAutoSwitchNodeByNetwork(true);
      await preferences.setRootHotspotShare(true);
      await preferences.setExpertMode(true);
      await preferences.setSingleDeviceGuard(true);
      final guardSnap = json.encode({
        'autoFailover': true,
        'closeConnections': false,
        'ipv6': true,
      });
      await preferences.setSingleDeviceGuardSnapshot(guardSnap);
      await preferences.setWallpaperQuality('ultra8k');
      await preferences.setWallpaperScrimOpacity(0.55);
      await preferences.setTrustedSecurityProfiles(trustedPayload);
      await preferences.setSubscriptionInsights(
        const SubscriptionInsightsLedger()
            .withEntry(
              7,
              const SubscriptionDeviceMeta(
                onlineDevices: 2,
                deviceLimit: 5,
                portalUrl: 'https://portal.example.com',
                planName: 'VIP 4G',
                source: DeviceMetaSource.portal,
              ),
            )
            .encode(),
      );
      await preferences.setPortalAccounts(
        const PortalAccountsLedger()
            .withEntry(
              7,
              PortalAccountBinding(
                origin: 'https://portal.example.com',
                email: 'user@example.com',
                authToken: 'super-secret-jwt-token',
                lastSyncedAt: DateTime.fromMillisecondsSinceEpoch(
                  1700000000000,
                ),
              ),
            )
            .encode(),
      );
      await preferences.setPortalRememberLogin(true);
      await preferences.setPortalSavedOrigin('https://portal.example.com/path');
      await preferences.setPortalSavedEmail('  user@example.com  ');
      await preferences.setOptimize4gSnapshot(opt4gSnap);
      await preferences.setSpeedBoostSnapshot(speedSnap);
      await preferences.setCustomSniOverride('  CDN.Example.COM. ');

      final exported = await SmartHubBackupCodec.exportExtras(
        exportHotspotState: () async => hotspotJson,
        exportBankPrivacyState: () async => bankJson,
        hideTimeoutProxies: true,
      );
      expect(exported['v'], SmartHubBackupCodec.schemaVersion);
      expect(exported['customSniOverride'], 'cdn.example.com');
      expect(exported['autoDecoySni'], isTrue);
      expect(exported['customDecoySni'], 'free.viettel.vn');
      expect(exported['decoyMethod'], 'swap');
      expect(exported['decoyTtl'], 7);
      expect(exported['tlsFragment'], isTrue);
      expect(exported['dpiAdvancedConfig'], dpiAdv.toJson());
      expect(exported['smartGroupUpgrade'], isTrue);
      expect(exported['autoVpnStandbyOnWifi'], isTrue);
      expect(exported['oomGuardRoot'], isTrue);
      expect(exported['certPins'], {'panel.example.com': samplePin});
      expect(exported['tetherPreferredShareMode'], 'proxyLan');
      expect(exported['tetherIncludeUsb'], isTrue);
      expect(exported['expertMode'], isTrue);
      expect(exported['singleDeviceGuard'], isTrue);
      expect(exported['singleDeviceGuardSnapshot'], guardSnap);
      expect(exported['hotspotStateJson'], hotspotJson);
      expect(exported['bankPrivacyStateJson'], bankJson);
      expect(exported['hideTimeoutProxies'], isTrue);
      expect(exported['dailyTrafficEnabled'], isFalse);
      expect(exported['mobileDelayTestConcurrency'], 10);
      expect(exported['wallpaperQuality'], 'ultra8k');
      expect(exported['wallpaperScrimOpacity'], 0.55);
      expect(exported['portalRememberLogin'], isTrue);
      expect(exported['portalSavedOrigin'], 'https://portal.example.com');
      expect(exported['portalSavedEmail'], 'user@example.com');
      final exportedPortalJson = exported['portalAccounts'] as String;
      expect(exportedPortalJson.contains('super-secret-jwt-token'), isFalse);
      expect(exportedPortalJson.contains('authToken'), isFalse);

      await preferences.clearPreferences();
      String? importedHotspot;
      String? importedBank;
      bool? importedHideTimeout;
      await SmartHubBackupCodec.restoreExtras(
        exported,
        importHotspotState: (raw) async => importedHotspot = raw,
        importBankPrivacyState: (raw) async => importedBank = raw,
        setHideTimeoutProxies: (value) => importedHideTimeout = value,
      );

      expect(await preferences.getAdBlockShield(), isTrue);
      expect(await preferences.getAutoDecoySni(), isTrue);
      expect(await preferences.getCustomDecoySni(), 'free.viettel.vn');
      expect(await preferences.getDecoyMethod(), 'swap');
      expect(await preferences.getDecoyTtl(), 7);
      expect(await preferences.getTlsFragment(), isTrue);
      expect(await preferences.getDpiAdvancedConfig(), dpiAdv);
      expect(await preferences.getSmartGroupUpgrade(), isTrue);
      expect(await preferences.getAutoVpnStandbyOnWifi(), isTrue);
      expect(await preferences.getOomGuardRoot(), isTrue);
      expect(await preferences.getCertPins(), {'panel.example.com': samplePin});
      expect(await preferences.getTetherPreferredShareMode(), 'proxyLan');
      expect(await preferences.getOptimize4gPreset(), isTrue);
      // Presets are mutually exclusive: 4G preset takes precedence when both
      // flags were true in an older/corrupted backup.
      expect(await preferences.getSpeedBoostPreset(), isFalse);
      expect(await preferences.getAutoFailover(), isTrue);
      expect(await preferences.getPrivacyScreenShield(), isTrue);
      expect(await preferences.getAutoVpnOnCellular(), isTrue);
      expect(await preferences.getAutoVpnOffWifi(), isTrue);
      expect(await preferences.getAutoStartOnBoot(), isTrue);
      expect(await preferences.getAutoVpnTrustedWifiOnly(), isTrue);
      expect(await preferences.getAutoVpnOnUntrustedWifi(), isTrue);
      expect(await preferences.getExpiryAlertsEnabled(), isFalse);
      expect(await preferences.getDailyTrafficEnabled(), isFalse);
      expect(await preferences.getDailyTrafficHistory(), historyPayload);
      expect(
        DailyTrafficLedger.decode(
          await preferences.getDailyTrafficHistory(),
        ).days[todayKey]?.total,
        3072,
      );
      expect(await preferences.getAutoTestAfterSubUpdate(), isTrue);
      expect(await preferences.getAutoSortAfterDelayTest(), isTrue);
      expect(await preferences.getMobileDelayTestConcurrency(), 10);
      expect(await preferences.getAutoShareOnVpn(), isTrue);
      expect(await preferences.getTetherIncludeUsb(), isTrue);
      expect(await preferences.getBetltone0dSyncV0936(), isTrue);
      expect(await preferences.getAutoSwitchNodeByNetwork(), isTrue);
      expect(await preferences.getRootHotspotShare(), isTrue);
      expect(await preferences.getExpertMode(), isTrue);
      expect(await preferences.getSingleDeviceGuard(), isTrue);
      expect(await preferences.getSingleDeviceGuardSnapshot(), guardSnap);
      expect(await preferences.getWallpaperQuality(), 'ultra8k');
      expect(await preferences.getWallpaperScrimOpacity(), 0.55);
      expect(importedHideTimeout, isTrue);
      expect(await preferences.getTrustedSecurityProfiles(), trustedPayload);
      final restoredInsights = SubscriptionInsightsLedger.decode(
        await preferences.getSubscriptionInsights(),
      );
      expect(restoredInsights[7]?.onlineDevices, 2);
      expect(restoredInsights[7]?.deviceLimit, 5);
      expect(restoredInsights[7]?.planName, 'VIP 4G');
      final restoredAccounts = PortalAccountsLedger.decode(
        await preferences.getPortalAccounts(),
      );
      expect(restoredAccounts[7]?.origin, 'https://portal.example.com');
      expect(restoredAccounts[7]?.email, 'user@example.com');
      expect(restoredAccounts[7]?.authExpired, isTrue);
      expect(restoredAccounts[7]?.authToken, isNot('super-secret-jwt-token'));
      expect(await preferences.getPortalRememberLogin(), isTrue);
      expect(
        await preferences.getPortalSavedOrigin(),
        'https://portal.example.com',
      );
      expect(await preferences.getPortalSavedEmail(), 'user@example.com');
      expect(await preferences.getOptimize4gSnapshot(), opt4gSnap);
      expect(await preferences.getSpeedBoostSnapshot(), speedSnap);
      expect(await preferences.getCustomSniOverride(), 'cdn.example.com');
      expect(importedHotspot, hotspotJson);
      expect(importedBank, bankJson);
    });

    test(
      'restores legacy v0.9.67 backup ignoring retired keys and sanitizing snapshots',
      () async {
        final legacyOpt4gSnap = json.encode({
          'clash': {
            'ipv6': true,
            'tun': {
              'enable': false,
              'stack': 'mips',
              'mtu': 1440,
              'congestion-controller': 'bbr3',
            },
            'tunOverrideKeys': ['stack', 'gso', 'mtu'],
          },
          'vpn': {'ipv6': true},
          'network': {'routeMode': 'config', 'appendSystemDns': true},
        });
        final legacyBackup = <String, dynamic>{
          'v': 2,
          'adBlockShield': true,
          'optimize4gPreset': true,
          'speedBoostPreset': false,
          'autoFailover': true,
          'coreMemoryMode': 'low',
          'mobileDelayTestConcurrency': 8,
          'privacyScreenShield': true,
          'rootHotspotShare': true,
          'autoTestAfterSubUpdate': true,
          'autoSortAfterDelayTest': true,
          'autoVpnOnCellular': true,
          'autoVpnOffWifi': false,
          'autoStartOnBoot': true,
          'autoVpnTrustedWifiOnly': true,
          'autoVpnOnUntrustedWifi': false,
          'autoShareOnVpn': true,
          'tetherIncludeUsb': true,
          'autoSwitchNodeByNetwork': true,
          'expiryAlertsEnabled': false,
          'dailyTrafficEnabled': true,
          'dailyTrafficHistory': '{"2026-12-09":123}',
          'hotspotStateJson': '{"enabled":true}',
          'optimize4gSnapshot': legacyOpt4gSnap,
          'customSniOverride': 'M.TikTok.COM.',
        };

        await SmartHubBackupCodec.restoreExtras(legacyBackup);

        expect(await preferences.getAdBlockShield(), isTrue);
        expect(await preferences.getOptimize4gPreset(), isTrue);
        expect(await preferences.getAutoFailover(), isTrue);
        expect(await preferences.getPrivacyScreenShield(), isTrue);
        expect(await preferences.getAutoVpnOnCellular(), isTrue);
        expect(await preferences.getAutoStartOnBoot(), isTrue);
        expect(await preferences.getAutoVpnTrustedWifiOnly(), isTrue);
        expect(await preferences.getExpiryAlertsEnabled(), isFalse);
        expect(await preferences.getMobileDelayTestConcurrency(), 8);
        expect(await preferences.getRootHotspotShare(), isTrue);
        expect(await preferences.getAutoTestAfterSubUpdate(), isTrue);
        expect(await preferences.getAutoSortAfterDelayTest(), isTrue);
        expect(await preferences.getAutoShareOnVpn(), isTrue);
        expect(await preferences.getAutoSwitchNodeByNetwork(), isTrue);
        expect(await preferences.getDailyTrafficEnabled(), isTrue);
        expect(
          await preferences.getDailyTrafficHistory(),
          '{"2026-12-09":123}',
        );
        expect(await preferences.getCustomSniOverride(), 'm.tiktok.com');
        expect(await preferences.getOptimize4gSnapshot(), legacyOpt4gSnap);

        final container = buildContainer();
        await container
            .read(optimize4gPresetProvider.notifier)
            .disablePresetAndRestore();
        final clash = container.read(patchClashConfigProvider);
        expect(clash.ipv6, isTrue);
        expect(clash.tun.mtu, 1440);
        expect(clash.tun.congestionController, defaultCongestionController);
        expect(
          container.read(networkSettingProvider).bypassPrivateRoute,
          isFalse,
        );
      },
    );

    test(
      'clears omitted optional fields on schemaV >= 2 and preserves them on schemaV < 2',
      () async {
        final trusted = json.encode({'v': 1, 'entries': {}});
        final snap = json.encode({'clash': {}});
        await preferences.setTrustedSecurityProfiles(trusted);
        await preferences.setOptimize4gSnapshot(snap);
        await preferences.setSpeedBoostSnapshot(snap);
        await preferences.setCustomSniOverride('keep.example.com');

        await SmartHubBackupCodec.restoreExtras({
          'v': 1,
          'adBlockShield': true,
        });
        expect(await preferences.getAdBlockShield(), isTrue);
        expect(await preferences.getTrustedSecurityProfiles(), trusted);
        expect(await preferences.getOptimize4gSnapshot(), snap);
        expect(await preferences.getSpeedBoostSnapshot(), snap);
        expect(await preferences.getCustomSniOverride(), 'keep.example.com');

        await SmartHubBackupCodec.restoreExtras({
          'v': 2,
          'adBlockShield': false,
        });
        expect(await preferences.getAdBlockShield(), isFalse);
        expect(await preferences.getTrustedSecurityProfiles(), isNull);
        expect(await preferences.getOptimize4gSnapshot(), isNull);
        expect(await preferences.getSpeedBoostSnapshot(), isNull);
        expect(await preferences.getCustomSniOverride(), isNull);

        await SmartHubBackupCodec.restoreExtras({
          'v': 2,
          'mobileDelayTestConcurrency': double.nan,
          'trustedSecurityProfiles': '{not-json',
          'optimize4gSnapshot': '[1, 2]',
          'speedBoostSnapshot': '   ',
          'customSniOverride': '1.2.3.4',
        });
        expect(await preferences.getTrustedSecurityProfiles(), isNull);
        expect(await preferences.getOptimize4gSnapshot(), isNull);
        expect(await preferences.getSpeedBoostSnapshot(), isNull);
        expect(await preferences.getCustomSniOverride(), isNull);
      },
    );

    test(
      'preserves v0.9.95 wave fields when overriding from legacy v0.9.94 (v=2) archive and clears them on v=3',
      () async {
        const dpi = DpiAdvancedConfig(
          decoyDropMode: 'md5',
          fragmentLength: '20-40',
          rawTcpSplit: true,
        );
        final pin = 'c' * 64;
        await preferences.setDpiAdvancedConfig(dpi);
        await preferences.setCertPins({'keep.example.org': pin});
        await preferences.setTetherPreferredShareMode('rootIptables');

        await SmartHubBackupCodec.restoreExtras(const {
          'v': 2,
          'autoVpnOnCellular': true,
        }, isOverride: true);
        expect(await preferences.getAutoVpnOnCellular(), isTrue);
        expect(await preferences.getCertPins(), {'keep.example.org': pin});
        expect(await preferences.getTetherPreferredShareMode(), 'rootIptables');
        expect(await preferences.getDpiAdvancedConfig(), dpi);

        await SmartHubBackupCodec.restoreExtras(const {
          'v': 3,
          'autoVpnOnCellular': false,
        }, isOverride: true);
        expect(await preferences.getAutoVpnOnCellular(), isFalse);
        expect(await preferences.getCertPins(), isEmpty);
        expect(await preferences.getTetherPreferredShareMode(), isNull);
        expect((await preferences.getDpiAdvancedConfig()).isDefault, isTrue);
      },
    );
  });

  group('BackupAction Smart Hub integration', () {
    setUp(() {
      useTestDatabase();
    });

    test(
      'applyRestore refreshes providers and triggers a single syncAutoVpnSettings call',
      () async {
        final autoVpnCalls = <Map<Object?, Object?>>[];
        final shieldCalls = <bool>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(appChannel, (call) async {
              if (call.method == 'syncAutoVpnSettings') {
                autoVpnCalls.add(call.arguments as Map<Object?, Object?>);
                return true;
              }
              if (call.method == 'setPrivacyScreenShield') {
                shieldCalls.add(
                  (call.arguments as Map<Object?, Object?>)['enabled'] as bool,
                );
                return true;
              }
              return null;
            });

        final trustedJson = json.encode({
          'v': 1,
          'entries': {
            '42': ['mitmEnabled'],
          },
        });
        final source = buildContainer();
        source.read(excludeSSIDsProvider.notifier).value = [
          'HomeWiFi',
          'OfficeWiFi',
        ];
        final configMap =
            jsonDecode(jsonEncode(source.read(configProvider).toJson()))
                as Map<String, Object?>;
        final patchClash = Map<String, Object?>.from(
          configMap['patchClashConfig']! as Map,
        );
        patchClash['tun'] = {
          'enable': false,
          'stack': 'mips',
          'mtu': 1440,
          'congestion-controller': 'bbr3',
        };
        configMap['patchClashConfig'] = patchClash;
        configMap['networkProps'] = {
          'routeMode': 'config',
          'appendSystemDns': true,
        };
        final todayKey = dailyTrafficDayKey(DateTime.now());
        final restoredHistory = const DailyTrafficLedger()
            .recordDelta(upDelta: 500, downDelta: 1500)
            .encode();
        final pin64 = 'b' * 64;
        configMap[SmartHubBackupCodec.key] = {
          'v': 2,
          'adBlockShield': true,
          'smartGroupUpgrade': true,
          'dpiAdvancedConfig': {
            'decoyDropMode': 'md5',
            'fragmentLength': '10-20',
            'fragmentInterval': '10-20',
            'rawTcpSplit': true,
          },
          'optimize4gPreset': true,
          'speedBoostPreset': false,
          'autoFailover': true,
          'privacyScreenShield': true,
          'autoVpnOnCellular': true,
          'autoVpnOffWifi': true,
          'autoStartOnBoot': true,
          'autoVpnTrustedWifiOnly': false,
          'autoVpnOnUntrustedWifi': true,
          'autoVpnStandbyOnWifi': true,
          'oomGuardRoot': true,
          'certPins': {'sub.example.org': pin64, 'bad.host': 'not-a-pin'},
          'tetherPreferredShareMode': 'rootIptables',
          'expiryAlertsEnabled': false,
          'dailyTrafficEnabled': false,
          'dailyTrafficHistory': restoredHistory,
          'autoTestAfterSubUpdate': true,
          'autoSortAfterDelayTest': true,
          'hideTimeoutProxies': true,
          'mobileDelayTestConcurrency': 4,
          'autoShareOnVpn': true,
          'autoSwitchNodeByNetwork': true,
          'rootHotspotShare': true,
          'expertMode': true,
          'singleDeviceGuard': true,
          'wallpaperQuality': 'standard',
          'wallpaperScrimOpacity': 0.6,
          'trustedSecurityProfiles': trustedJson,
          'customSniOverride': 'edge.example.org',
          'coreMemoryMode': 'low',
          'hotspotStateJson': '{"enabled":true}',
        };

        final target = buildContainer(
          overrides: [
            mobileAppPluginProvider.overrideWithValue(App()),
            presetPlatformIsAndroidProvider.overrideWithValue(false),
            presetPlatformIsDesktopProvider.overrideWithValue(true),
          ],
        );
        await target
            .read(backupActionProvider.notifier)
            .applyRestore(
              MigrationData(configMap: configMap),
              RestoreOption.all,
            );

        expect(target.read(adBlockShieldProvider), isTrue);
        expect(target.read(optimize4gPresetProvider), isTrue);
        // Single-device guard lockdown disables autoFailover and closes
        // connections on switch so restored devices don't trip session caps.
        expect(target.read(autoFailoverProvider), isFalse);
        expect(target.read(appSettingProvider).closeConnections, isTrue);
        expect(target.read(privacyScreenShieldProvider), isTrue);
        expect(target.read(customSniOverrideProvider), 'edge.example.org');
        expect(target.read(expiryAlertsEnabledProvider), isFalse);
        expect(target.read(trustedSecurityProfilesProvider), {
          42: {'mitmEnabled'},
        });
        expect(target.read(autoVpnOnCellularProvider), isTrue);
        expect(target.read(autoVpnOffWifiProvider), isTrue);
        expect(target.read(autoStartOnBootProvider), isTrue);
        expect(target.read(autoVpnTrustedWifiOnlyProvider), isFalse);
        expect(target.read(autoVpnOnUntrustedWifiProvider), isTrue);
        expect(target.read(autoVpnStandbyOnWifiProvider), isTrue);
        expect(target.read(oomGuardRootProvider), isTrue);
        expect(target.read(smartGroupUpgradeProvider), isTrue);
        expect(target.read(dpiAdvancedConfigProvider).decoyDropMode, 'md5');
        expect(target.read(dpiAdvancedConfigProvider).rawTcpSplit, isTrue);
        expect(target.read(certPinsProvider), {'sub.example.org': pin64});
        expect(target.read(tetherPreferredShareModeProvider), 'rootIptables');
        expect(target.read(dailyTrafficEnabledProvider), isFalse);
        expect(target.read(dailyTrafficProvider).days[todayKey]?.total, 2000);
        expect(target.read(autoTestAfterSubUpdateProvider), isTrue);
        expect(target.read(autoSortAfterDelayTestProvider), isTrue);
        expect(
          target.read(proxiesStyleSettingProvider).hideTimeoutProxies,
          isTrue,
        );
        expect(target.read(mobileDelayTestConcurrencyProvider), 4);
        expect(target.read(autoShareOnVpnProvider), isTrue);
        expect(target.read(autoSwitchNodeByNetworkProvider), isTrue);
        expect(target.read(rootHotspotShareProvider), isTrue);
        expect(target.read(expertModeProvider), isTrue);
        expect(target.read(singleDeviceGuardProvider), isTrue);
        expect(
          target.read(wallpaperProvider).quality,
          WallpaperQuality.standard,
        );
        expect(target.read(wallpaperProvider).scrimOpacity, 0.6);

        expect(autoVpnCalls, hasLength(1));
        expect(autoVpnCalls.single, {
          'onCellular': true,
          'offWifi': true,
          'startOnBoot': true,
          'trustedWifiOnly': false,
          'onUntrustedWifi': true,
          'trustedSsids': ['HomeWiFi', 'OfficeWiFi'],
          'standbyOnWifi': true,
        });
        expect(shieldCalls, contains(true));
        final restoredClash = target.read(patchClashConfigProvider);
        expect(restoredClash.tun.mtu, defaultTunMtu);
        expect(
          restoredClash.tun.congestionController,
          defaultCongestionController,
        );
        expect(restoredClash.dns.defaultNameserver, isNot(contains('system')));
        final restoredNet = target.read(networkSettingProvider);
        expect(restoredNet.bypassPrivateRoute, isTrue);
        expect(restoredNet.appendSystemDns, isFalse);
      },
    );

    test(
      'cross-OS restore re-applies active preset DNS/MTU for target OS and '
      'wakes subscriptionInsights & redacted portalAccounts providers',
      () async {
        final insightsJson = const SubscriptionInsightsLedger()
            .withEntry(
              11,
              const SubscriptionDeviceMeta(onlineDevices: 1, deviceLimit: 3),
            )
            .encode();
        final maliciousPortalJson = json.encode({
          'v': 1,
          'entries': {
            '11': {
              'origin': 'https://panel.carrier.vn',
              'email': ' victim@carrier.vn ',
              'authToken': 'attacker-injected-token',
              'authExpired': false,
            },
          },
        });
        final source = buildContainer(
          overrides: [
            presetPlatformIsAndroidProvider.overrideWithValue(true),
            presetPlatformIsDesktopProvider.overrideWithValue(false),
          ],
        );
        await source.read(optimize4gPresetProvider.notifier).enablePreset();
        expect(
          source.read(patchClashConfigProvider).dns.defaultNameserver,
          const ['system'],
        );
        expect(source.read(patchClashConfigProvider).tun.mtu, 1400);

        final configMap =
            jsonDecode(jsonEncode(source.read(configProvider).toJson()))
                as Map<String, Object?>;
        configMap[SmartHubBackupCodec.key] = {
          'v': 2,
          'optimize4gPreset': true,
          'speedBoostPreset': true,
          'subscriptionInsights': insightsJson,
          'portalAccounts': maliciousPortalJson,
        };

        final desktopTarget = buildContainer(
          overrides: [
            presetPlatformIsAndroidProvider.overrideWithValue(false),
            presetPlatformIsDesktopProvider.overrideWithValue(true),
          ],
        );
        await desktopTarget
            .read(backupActionProvider.notifier)
            .applyRestore(
              MigrationData(configMap: configMap),
              RestoreOption.all,
            );
        await pumpEventQueue();

        final clash = desktopTarget.read(patchClashConfigProvider);
        expect(clash.tun.mtu, defaultTunMtu);
        expect(clash.dns.defaultNameserver, const [
          '1.1.1.1',
          '8.8.8.8',
          '223.5.5.5',
        ]);
        expect(clash.dns.nameserver, const [
          '1.1.1.1',
          '8.8.8.8',
          'https://1.1.1.1/dns-query',
          'https://8.8.8.8/dns-query',
        ]);
        expect(desktopTarget.read(networkSettingProvider).systemProxy, isTrue);

        expect(
          desktopTarget.read(subscriptionInsightsProvider)[11]?.deviceLimit,
          3,
        );
        final binding = desktopTarget.read(portalAccountsProvider)[11];
        expect(binding, isNotNull);
        expect(binding!.origin, 'https://panel.carrier.vn');
        expect(binding.email, 'victim@carrier.vn');
        expect(binding.authExpired, isTrue);
        expect(binding.authToken, isNot('attacker-injected-token'));
      },
    );

    test(
      'backup embeds smartHubExtras and onlyProfiles restore skips it',
      () async {
        await preferences.setAdBlockShield(true);
        await preferences.setCustomSniOverride('sni.example.net');
        final source = buildContainer();
        await source
            .read(dailyTrafficEnabledProvider.notifier)
            .ensureHydrated();
        await source.read(dailyTrafficProvider.notifier).ensureHydrated();
        source
            .read(dailyTrafficProvider.notifier)
            .recordTotalSample(up: 0, down: 0);
        source
            .read(dailyTrafficProvider.notifier)
            .recordTotalSample(up: 400, down: 600);
        final kept = Directory.systemTemp.createTempSync('flclash-backup-v2-');
        addTearDown(() => kept.deleteSync(recursive: true));
        final archivePath = join(kept.path, 'v2.zip');

        final delivered = await source
            .read(backupActionProvider.notifier)
            .backup((path) async {
              File(path).copySync(archivePath);
              return true;
            });
        expect(delivered, isTrue);

        final archive = ZipDecoder().decodeBytes(
          File(archivePath).readAsBytesSync(),
        );
        final configEntry = archive.files.firstWhere(
          (f) => f.name == configJsonName,
        );
        final decoded =
            jsonDecode(utf8.decode(configEntry.content as List<int>))
                as Map<String, Object?>;
        final extras =
            decoded[SmartHubBackupCodec.key] as Map<String, Object?>?;
        expect(extras, isNotNull);
        expect(extras!['v'], SmartHubBackupCodec.schemaVersion);
        expect(extras['adBlockShield'], isTrue);
        expect(extras['customSniOverride'], 'sni.example.net');
        expect(
          DailyTrafficLedger.decode(
            extras['dailyTrafficHistory'] as String?,
          ).today().total,
          1000,
        );

        await preferences.setAdBlockShield(false);
        final target = buildContainer();
        await target
            .read(backupActionProvider.notifier)
            .applyRestore(
              MigrationData(configMap: decoded),
              RestoreOption.onlyProfiles,
            );
        expect(await preferences.getAdBlockShield(), isFalse);
      },
    );
  });
}
