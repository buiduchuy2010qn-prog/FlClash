import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const appChannel = MethodChannel('$packageName/app');

  setUp(() async {
    await mockPreferences();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appChannel, null);
  });

  group('Bank & Tether models parity', () {
    test('BankPrivacyStatus exposes all 13 legacy fields & 5 getters', () {
      final status = BankPrivacyStatus.fromMap({
        'supported': true,
        'sdkInt': 34,
        'hasWriteSecureSettings': true,
        'usbDebuggingEnabled': true,
        'wirelessDebuggingEnabled': false,
        'developerOptionsEnabled': true,
        'waitForDebuggerEnabled': true,
        'hotspotSafeHidden': false,
        'hasWifi': true,
        'hasSnapshot': true,
        'savedUsbDebugging': true,
        'savedWirelessDebugging': false,
        'hotspotActive': true,
        'stealthMode': 'debug_only',
        'autoRestoreMinutes': 15,
        'autoRestoreDeadlineMs': 1700000000000,
        'enabledAccessibilityServices': [
          {'packageName': 'com.a', 'label': 'Svc'},
        ],
        'customSafeApps': ['com.VCB'],
        'canPinShortcuts': true,
        'persistentGuardEnabled': true,
        'hasUsageStatsPermission': true,
        'hasNotificationPermission': true,
      });

      expect(status.isDebugOnlyMode, isTrue);
      expect(status.isKeepHotspotMode, isFalse);
      expect(status.isFullMode, isFalse);
      expect(status.debugExposedCount, 2);
      expect(status.isBankReady, isFalse);
      expect(status.waitForDebuggerEnabled, isTrue);
      expect(status.hasSnapshot, isTrue);
      expect(status.savedUsbDebugging, isTrue);
      expect(status.autoRestoreMinutes, 15);
      expect(status.enabledAccessibilityServices, hasLength(1));
      expect(status.enabledAccessibilityServices.first.packageName, 'com.a');
      expect(status.customSafeApps, ['com.VCB']);
      expect(status.canPinShortcuts, isTrue);
      expect(status.persistentGuardEnabled, isTrue);
      expect(status.hasUsageStatsPermission, isTrue);
      expect(status.hasNotificationPermission, isTrue);
      expect(status.isHiddenForCurrentMode, isFalse);
    });

    test('ShizukuTetherStatus parses clients, history, and automation', () {
      final status = ShizukuTetherStatus.fromMap({
        'state': 'ready',
        'active': true,
        'wifiHotspotActive': true,
        'adbTcpMode': true,
        'adbTcpPort': 5555,
        'strictKillSwitch': true,
        'connectedClients': [
          {
            'ip': '192.168.43.2',
            'mac': 'aa:bb:cc:dd:ee:ff',
            'hostname': 'Pixel',
            'rxBytes': 1024,
            'txBytes': 2048,
            'blocked': false,
          },
        ],
        'dailyClientHistory': [
          {
            'dayKey': '2026-12-11',
            'deviceCount': 2,
            'totalBytes': 1200,
            'totalOnlineSeconds': 600,
          },
        ],
        'automationConfig': {
          'notifyNewClient': true,
          'batteryGuardPercent': 15,
          'guestTimeLimitMinutes': 60,
        },
      });

      expect(status.state, ShizukuState.ready);
      expect(status.active, isTrue);
      expect(status.adbTcpPort, 5555);
      expect(status.connectedClients, hasLength(1));
      expect(status.connectedClients.first.ip, '192.168.43.2');
      expect(status.dailyClientHistory, hasLength(1));
      expect(status.dailyClientHistory.first.deviceCount, 2);
      expect(status.automationConfig.batteryGuardPercent, 15);
      expect(status.automationConfig.guestTimeLimitMinutes, 60);
    });
  });

  group('App plugin MethodChannel bridge & Android notifier sync', () {
    test('invokes Tether, Bank Privacy, and Misc channel methods', () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(appChannel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'getShizukuTetherStatus' ||
              'syncAutoShareOnVpn' ||
              'setTetherStrictKillSwitch' ||
              'setHotspotClientLimit' ||
              'setHotspotClientBlocked' => <String, Object?>{
                'state': 'active',
                'active': true,
              },
              'getSoftApConfig' => <String, Object?>{
                'supported': true,
                'ssid': 'FlClashAP',
              },
              'runAdbDiagnostic' => <String, Object?>{
                'adbPaired': true,
                'daemonAlive': true,
              },
              'resetCellularIp' => <String, Object?>{
                'ok': true,
                'mode': 'airplane',
                'beforeIp': '10.1.2.3',
                'afterIp': '10.4.5.6',
                'ipChanged': true,
                'onWifi': false,
              },
              'exportHotspotState' => '{"v":1}',
              'importHotspotState' => <String, Object?>{
                'ok': true,
                'status': {'state': 'ready', 'active': false},
              },
              'getHotspotLanGatewayIp' => '192.168.43.1',
              'launchBankAppWithStealth' ||
              'pinSafeBankShortcut' ||
              'grantBankUsageAccess' ||
              'setBankStealthModePreference' ||
              'setDeveloperPrivacyFlag' ||
              'setBankAutoRestoreMinutes' ||
              'setBankCustomSafeApp' ||
              'setBankPersistentGuard' => <String, Object?>{'ok': true},
              _ => true,
            };
          });

      final plugin = App();
      expect((await plugin.getShizukuTetherStatus()).active, isTrue);
      expect(
        (await plugin.syncAutoShareOnVpn(
          autoShareOnVpn: true,
          includeUsb: true,
        )).active,
        isTrue,
      );
      expect(
        (await plugin.setTetherStrictKillSwitch(enabled: true)).active,
        isTrue,
      );
      expect(await plugin.prepareHotspotForVpnRestart(), isTrue);
      expect(
        (await plugin.setHotspotClientLimit(
          mac: 'aa:bb',
          timeLimitMinutes: 30,
          dataLimitMb: 500,
        )).active,
        isTrue,
      );
      expect(
        (await plugin.setHotspotClientBlocked(
          mac: 'aa:bb',
          blocked: true,
        )).active,
        isTrue,
      );
      expect((await plugin.getSoftApConfig()).ssid, 'FlClashAP');
      expect((await plugin.runAdbDiagnostic()).adbPaired, isTrue);
      expect(await plugin.exportHotspotState(), '{"v":1}');
      expect((await plugin.importHotspotState('{"v":1}')).ok, isTrue);
      final cellularReset = await plugin.resetCellularIp();
      expect(cellularReset.mode, 'airplane');
      expect(cellularReset.beforeIp, '10.1.2.3');
      expect(cellularReset.afterIp, '10.4.5.6');
      expect(cellularReset.ipChanged, isTrue);
      expect(cellularReset.onWifi, isFalse);
      final resetCall = calls.lastWhere((c) => c.method == 'resetCellularIp');
      expect(resetCall.arguments, {'airplaneMode': true, 'holdMs': 3200});
      expect(await plugin.getHotspotLanGatewayIp(), '192.168.43.1');
      expect(
        (await plugin.launchBankAppWithStealth(packageName: 'com.VCB')).ok,
        isTrue,
      );
      expect(
        (await plugin.pinSafeBankShortcut(
          packageName: 'com.VCB',
          label: 'VCB',
        )).ok,
        isTrue,
      );
      expect((await plugin.grantBankUsageAccess()).ok, isTrue);
      expect(await plugin.setAppLocale('vi'), isTrue);
      expect(
        await plugin.showAlertNotification(id: 1, title: 'T', body: 'B'),
        isTrue,
      );
      expect(await plugin.openApnSettings(), isTrue);
      expect(await plugin.openDateSettings(), isTrue);
      expect(await plugin.setAutoFailover(true), isTrue);

      final names = calls.map((c) => c.method).toSet();
      expect(
        names,
        containsAll([
          'getShizukuTetherStatus',
          'syncAutoShareOnVpn',
          'setTetherStrictKillSwitch',
          'prepareHotspotForVpnRestart',
          'setHotspotClientLimit',
          'setHotspotClientBlocked',
          'getSoftApConfig',
          'runAdbDiagnostic',
          'exportHotspotState',
          'importHotspotState',
          'resetCellularIp',
          'getHotspotLanGatewayIp',
          'launchBankAppWithStealth',
          'pinSafeBankShortcut',
          'grantBankUsageAccess',
          'setAppLocale',
          'showAlertNotification',
          'openApnSettings',
          'openDateSettings',
          'setAutoFailover',
        ]),
      );
    });

    test(
      'tetherIncludeUsb, autoShareOnVpn, and autoFailover sync to plugin',
      () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(appChannel, (call) async {
              calls.add(call);
              return call.method == 'syncAutoShareOnVpn'
                  ? <String, Object?>{'state': 'ready', 'active': false}
                  : true;
            });

        final container = ProviderContainer(
          overrides: [mobileAppPluginProvider.overrideWithValue(App())],
        );
        addTearDown(container.dispose);

        container.read(autoShareOnVpnProvider.notifier).value = true;
        container.read(tetherIncludeUsbProvider.notifier).value = true;
        container.read(autoFailoverProvider.notifier).setEnabled(true);
        await pumpEventQueue();

        expect(
          calls.any(
            (c) =>
                c.method == 'syncAutoShareOnVpn' &&
                (c.arguments as Map)['autoShareOnVpn'] == true &&
                (c.arguments as Map)['includeUsb'] == true,
          ),
          isTrue,
        );
        expect(
          calls.any(
            (c) =>
                c.method == 'setAutoFailover' &&
                (c.arguments as Map)['enabled'] == true,
          ),
          isTrue,
        );

        // Switching preferred share mode to proxyLan or rootIptables must disable
        // native TestTUN auto-start while keeping Dart's autoShareOnVpn preference.
        calls.clear();
        container.read(tetherPreferredShareModeProvider.notifier).value =
            'proxyLan';
        await pumpEventQueue();
        expect(container.read(autoShareOnVpnProvider), isTrue);
        expect(
          calls.any(
            (c) =>
                c.method == 'syncAutoShareOnVpn' &&
                (c.arguments as Map)['autoShareOnVpn'] == false &&
                (c.arguments as Map)['includeUsb'] == true,
          ),
          isTrue,
        );

        calls.clear();
        container.read(tetherPreferredShareModeProvider.notifier).value =
            'autoTesttun';
        await pumpEventQueue();
        expect(
          calls.any(
            (c) =>
                c.method == 'syncAutoShareOnVpn' &&
                (c.arguments as Map)['autoShareOnVpn'] == true &&
                (c.arguments as Map)['includeUsb'] == true,
          ),
          isTrue,
        );
      },
    );
  });
}
