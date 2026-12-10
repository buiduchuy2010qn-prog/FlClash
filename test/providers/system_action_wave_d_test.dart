import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

const _appChannel = MethodChannel('$packageName/app');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_appChannel, null);
  });

  group('SystemAction Wave D fallbacks when Android plugin is absent', () {
    test('returns safe typed defaults on desktop/non-Android hosts', () async {
      final container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);
      final actions = container.read(systemActionProvider.notifier);

      final carrier = await actions.probeCarrierPlans();
      expect(carrier.ok, isFalse);
      expect(carrier.state, 'no_cellular');
      expect(carrier.detectedPlans, isEmpty);

      final customHost = await actions.probeCustomCarrierHost('tv360.vn');
      expect(customHost.ok, isFalse);
      expect(customHost.anyPortOpen, isFalse);

      final oem = await actions.getOemCompatInfo();
      expect(oem.oem, 'standard');
      expect(oem.wirelessAdbSupported, isFalse);

      expect(await actions.openOemBackgroundSettings(), isFalse);
      expect(await actions.setRootHotspotShare(true), isFalse);
      expect(await actions.isRootHotspotActive(), isFalse);

      final startAdb = await actions.startAdbPairing();
      expect(startAdb.supported, isFalse);
      expect(startAdb.state, 'unsupported');
      expect(await actions.cancelAdbPairing(), isFalse);

      final submitAdb = await actions.submitAdbPairingCode(code: '123456');
      expect(submitAdb.ok, isFalse);

      final adbStatus = await actions.getAdbPairingStatus();
      expect(adbStatus.supported, isFalse);
      expect(adbStatus.hasDiscoveredPort, isFalse);

      final grant = await actions.autoGrantBankPermissionViaAdb();
      expect(grant.ok, isFalse);
      expect(await actions.openWirelessDebuggingSettings(), isFalse);
    });
  });

  group('SystemAction Wave D MethodChannel bridge', () {
    late ProviderContainer container;
    late SystemAction actions;

    setUp(() {
      container = ProviderContainer(
        overrides: [mobileAppPluginProvider.overrideWithValue(App())],
      );
      actions = container.read(systemActionProvider.notifier);
    });

    tearDown(() {
      container.dispose();
    });

    test('forwards carrier, OEM, root hotspot, and ADB calls', () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_appChannel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'probeCarrierPlans' => <String, Object?>{
                'ok': true,
                'state': 'plan_hosts_reachable',
                'carrier': 'iTel',
                'hostCarrier': 'VinaPhone',
                'recommendedApn': 'm3-world',
                'networkGeneration': '4G',
                'hasGeneralData': false,
                'http80Open': true,
                'http80LatencyMs': 42,
                'cellularValidated': false,
                'dnsWorks': true,
                'dnsCount': 2,
                'captivePortalDetected': false,
                'apnHttpProxy': '10.0.0.1:8080',
                'hasIpv4': false,
                'hasIpv6': true,
                'mtu': 1420,
                'clockSkewSeconds': 125,
                'detectedPlans': [
                  {
                    'id': 'tiktok',
                    'host': 'm.tiktok.com',
                    'protocol': 'TLS 443',
                    'reachable': true,
                    'latencyMs': 35,
                  },
                  {
                    'id': 'youtube',
                    'host': 'm.youtube.com',
                    'protocol': '',
                    'reachable': false,
                    'latencyMs': -1,
                  },
                ],
              },
              'probeCustomCarrierHost' => <String, Object?>{
                'ok': true,
                'host': 'tv360.vn',
                'carrier': 'Viettel',
                'networkGeneration': '5G',
                'dnsResolved': true,
                'resolvedIp': '125.235.4.59',
                'tls443Ok': true,
                'tls443Ms': 28,
                'http80Ok': false,
                'http80Ms': -1,
                'captiveDetected': false,
              },
              'getOemCompatInfo' => <String, Object?>{
                'oem': 'xiaomi',
                'manufacturer': 'Xiaomi',
                'model': '23049PCD8G',
                'sdkInt': 34,
                'tetherSupported': true,
                'wirelessAdbSupported': true,
                'batteryUnrestricted': false,
                'usbDebuggingEnabled': true,
                'needsExtraDeveloperToggle': true,
              },
              'openOemBackgroundSettings' => true,
              'setRootHotspotShare' => call.arguments['enabled'] == true,
              'isRootHotspotActive' => true,
              'startAdbPairing' => <String, Object?>{
                'supported': true,
                'sdkInt': 34,
                'paired': false,
                'pairingServiceRunning': true,
                'shown': true,
                'state': 'searching',
                'discoveredHost': '',
                'discoveredPort': -1,
                'hasWriteSecureSettings': false,
              },
              'cancelAdbPairing' => true,
              'submitAdbPairingCode' => <String, Object?>{
                'ok': true,
                'message': 'Wireless ADB paired (192.168.1.9:37123)',
                'host': '192.168.1.9',
                'port': 37123,
                'paired': true,
                'permissionGranted': true,
                'status': {
                  'supported': true,
                  'sdkInt': 34,
                  'paired': true,
                  'pairingServiceRunning': false,
                  'shown': false,
                  'state': 'paired',
                  'discoveredHost': '',
                  'discoveredPort': -1,
                  'hasWriteSecureSettings': true,
                },
              },
              'getAdbPairingStatus' => <String, Object?>{
                'supported': true,
                'sdkInt': 34,
                'paired': false,
                'pairingServiceRunning': true,
                'shown': true,
                'state': 'port_detected',
                'discoveredHost': '192.168.1.9',
                'discoveredPort': 37123,
                'hasWriteSecureSettings': false,
              },
              'autoGrantBankPermissionViaAdb' => <String, Object?>{
                'ok': true,
                'permissionRequired': false,
                'alreadyGranted': false,
                'needsPairing': false,
                'message': 'One-time permission granted!',
                'error': '',
                'status': {
                  'supported': true,
                  'sdkInt': 34,
                  'hasWriteSecureSettings': true,
                  'developerOptionsEnabled': true,
                  'usbDebuggingEnabled': true,
                  'wirelessDebuggingEnabled': true,
                  'exposedCount': 3,
                  'isBankSafe': false,
                  'debugOnlyHidden': false,
                  'stealthMode': 'debug_only',
                  'stealthActive': false,
                  'adbPaired': true,
                  'canAutoGrant': true,
                  'oem': 'xiaomi',
                },
              },
              'openWirelessDebuggingSettings' => true,
              _ => null,
            };
          });

      final carrier = await actions.probeCarrierPlans();
      expect(carrier.ok, isTrue);
      expect(carrier.state, 'plan_hosts_reachable');
      expect(carrier.carrierDisplayLabel, 'iTel (VinaPhone) 4G');
      expect(carrier.effectiveCarrierFamily, 'VinaPhone');
      expect(carrier.reachablePlans, hasLength(1));
      expect(carrier.reachablePlans.single.id, 'tiktok');
      expect(carrier.hasApnProxyIssue, isTrue);
      expect(carrier.missingClatIpv4, isTrue);
      expect(carrier.hasClockSkewIssue, isTrue);

      final custom = await actions.probeCustomCarrierHost('tv360.vn');
      expect(custom.ok, isTrue);
      expect(custom.anyPortOpen, isTrue);
      expect(custom.tls443Ms, 28);

      final oem = await actions.getOemCompatInfo();
      expect(oem.oem, 'xiaomi');
      expect(oem.sdkInt, 34);
      expect(oem.wirelessAdbSupported, isTrue);
      expect(oem.batteryUnrestricted, isFalse);
      expect(oem.needsExtraDeveloperToggle, isTrue);

      expect(await actions.openOemBackgroundSettings(), isTrue);
      expect(await actions.setRootHotspotShare(true), isTrue);
      expect(await actions.setRootHotspotShare(false), isFalse);
      expect(await actions.isRootHotspotActive(), isTrue);

      final started = await actions.startAdbPairing();
      expect(started.supported, isTrue);
      expect(started.shown, isTrue);
      expect(started.state, 'searching');
      expect(await actions.cancelAdbPairing(), isTrue);

      final submitted = await actions.submitAdbPairingCode(
        code: '654321',
        host: '192.168.1.9',
        port: 37123,
      );
      expect(submitted.ok, isTrue);
      expect(submitted.paired, isTrue);
      expect(submitted.permissionGranted, isTrue);
      expect(submitted.status?.hasWriteSecureSettings, isTrue);

      final status = await actions.getAdbPairingStatus();
      expect(status.hasDiscoveredPort, isTrue);
      expect(status.discoveredPort, 37123);
      expect(status.state, 'port_detected');

      final grant = await actions.autoGrantBankPermissionViaAdb();
      expect(grant.ok, isTrue);
      expect(grant.permissionRequired, isFalse);
      expect(grant.status?.adbPaired, isTrue);
      expect(grant.status?.canAutoGrant, isTrue);
      expect(grant.status?.oem, 'xiaomi');

      expect(await actions.openWirelessDebuggingSettings(), isTrue);

      expect(calls.map((c) => c.method).toList(), [
        'probeCarrierPlans',
        'probeCustomCarrierHost',
        'getOemCompatInfo',
        'openOemBackgroundSettings',
        'setRootHotspotShare',
        'setRootHotspotShare',
        'isRootHotspotActive',
        'startAdbPairing',
        'cancelAdbPairing',
        'submitAdbPairingCode',
        'getAdbPairingStatus',
        'autoGrantBankPermissionViaAdb',
        'openWirelessDebuggingSettings',
      ]);
      expect(calls[1].arguments, {'host': 'tv360.vn'});
      expect(calls[9].arguments, {
        'code': '654321',
        'host': '192.168.1.9',
        'port': 37123,
      });
    });

    test(
      'degrades cleanly on null, MissingPlugin, and PlatformException',
      () async {
        Future<void> verifySafeFallbacks() async {
          expect((await actions.probeCarrierPlans()).ok, isFalse);
          expect(
            (await actions.probeCustomCarrierHost('zalo.me')).ok,
            isFalse,
          );
          expect((await actions.getOemCompatInfo()).oem, 'standard');
          expect(await actions.openOemBackgroundSettings(), isFalse);
          expect(await actions.setRootHotspotShare(true), isFalse);
          expect(await actions.isRootHotspotActive(), isFalse);
          expect((await actions.startAdbPairing()).supported, isFalse);
          expect(await actions.cancelAdbPairing(), isFalse);
          expect(
            (await actions.submitAdbPairingCode(code: '000000')).ok,
            isFalse,
          );
          expect((await actions.getAdbPairingStatus()).supported, isFalse);
          expect((await actions.autoGrantBankPermissionViaAdb()).ok, isFalse);
          expect(await actions.openWirelessDebuggingSettings(), isFalse);
        }

        // MissingPluginException (no mock handler registered)
        await verifySafeFallbacks();

        // Null replies from channel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_appChannel, (_) async => null);
        await verifySafeFallbacks();

        // PlatformException from channel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_appChannel, (_) async {
              throw PlatformException(code: 'PLATFORM_ERROR');
            });
        await verifySafeFallbacks();
      },
    );
  });
}
