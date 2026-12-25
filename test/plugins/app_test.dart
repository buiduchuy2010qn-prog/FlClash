import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/boot_record.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/exception.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('$packageName/app');

  setUp(() {
    App().clearPackageIconCache();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    App().clearPackageIconCache();
  });

  test('requests every package icon from Android only once', () async {
    var iconCallCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          iconCallCount++;
          return '/icons/${call.arguments['packageName']}.png';
        });

    final app = App();
    final results = await Future.wait([
      app.getPackageIcon('com.a'),
      app.getPackageIcon('com.a'),
    ]);
    final cached = await app.getPackageIcon('com.a');

    expect(iconCallCount, 1);
    expect(results.first, isNotNull);
    expect(cached, same(results.first));
    expect(app.getCachedPackageIcon('com.a'), same(results.first));

    await app.getPackageIcon('com.b');

    expect(iconCallCount, 2);
  });

  test(
    'falls back to the default activity icon for unknown packages',
    () async {
      final requested = <String?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final packageName = call.arguments['packageName'] as String?;
            requested.add(packageName);
            return packageName == '' ? '/icons/default_icon.webp' : null;
          });

      final app = App();

      final fallback = await app.getPackageIcon('com.a');
      final defaultIcon = await app.getPackageIcon('');

      expect(fallback, isNotNull);
      expect(fallback, same(defaultIcon));
      expect(requested, ['com.a', '']);

      expect(await app.getPackageIcon('com.b'), same(defaultIcon));
      expect(requested, ['com.a', '', 'com.b']);
    },
  );

  test('a package Android answers with the default icon has none of its '
      'own', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final packageName = call.arguments['packageName'] as String;
          return packageName == 'com.own'
              ? '/icons/com.own.webp'
              : '/icons/default_icon.webp';
        });

    final app = App();
    expect(app.getCachedOwnPackageIcon('com.own'), isNull);
    final own = await app.getOwnPackageIcon('com.own');
    expect(own, isNotNull);
    expect(own, isNot(await app.getPackageIcon('')));
    expect(app.getCachedOwnPackageIcon('com.own')?.icon, same(own));

    expect(app.getCachedOwnPackageIcon('com.gone'), isNull);
    expect(await app.getOwnPackageIcon('com.gone'), isNull);
    expect(app.getCachedOwnPackageIcon('com.gone'), isNotNull);
    expect(app.getCachedOwnPackageIcon('com.gone')?.icon, isNull);
    expect(await app.getOwnPackageIcon(''), isNull);
  });

  test(
    'asks Android for a bounded number of package icons at a time',
    () async {
      var inFlight = 0;
      var peak = 0;
      final release = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            inFlight++;
            peak = max(peak, inFlight);
            await release.future;
            inFlight--;
            return '/icons/${call.arguments['packageName']}.png';
          });

      final app = App();
      final icons = Future.wait([
        for (var i = 0; i < maxConcurrentIconLoads * 2; i++)
          app.getPackageIcon('com.$i'),
      ]);
      await pumpEventQueue();

      expect(inFlight, maxConcurrentIconLoads);

      release.complete();

      expect(await icons, everyElement(isNotNull));
      expect(peak, maxConcurrentIconLoads);
    },
  );

  test('caches a failed package icon lookup', () async {
    var iconCallCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
          iconCallCount++;
          throw PlatformException(code: 'unavailable');
        });

    final app = App();

    expect(await app.getPackageIcon('com.a'), isNull);
    expect(await app.getPackageIcon('com.a'), isNull);
    expect(await app.getPackageIcon(''), isNull);
    expect(iconCallCount, 2);
  });

  test('reads the device name candidates from Android', () async {
    String? method;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          method = call.method;
          return <Object?>['My phone', 'Pixel 8'];
        });

    expect(await App().getDeviceNames(), ['My phone', 'Pixel 8']);
    expect(method, 'getDeviceNames');
  });

  test('names a desktop after the first label of its host name', () {
    expect(
      defaultTailscaleHostname(hostDeviceNames('Johns-MacBook-Pro.fritz.box')),
      'johns-macbook-pro',
    );
  });

  test('answers no device name when Android cannot read one', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
          throw PlatformException(code: 'PLATFORM_ERROR');
        });

    expect(await App().getDeviceNames(), isEmpty);
  });

  test('reads the last process exit info from Android', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          receivedCall = call;
          return <String, Object?>{
            'reason': 10,
            'timestamp': 1234,
            'description': 'user requested',
          };
        });

    final info = await App().getLastExitInfo();

    expect(receivedCall?.method, 'getLastExitInfo');
    expect(info?.reason, AppExitReason.userRequested);
    expect(info?.timestamp, 1234);
    expect(info?.description, 'user requested');
  });

  test('uses no exit info when Android cannot report one', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);

    expect(await App().getLastExitInfo(), isNull);
  });

  test('uses no exit info when the platform call fails', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
          throw PlatformException(code: 'unavailable');
        });

    expect(await App().getLastExitInfo(), isNull);
  });

  test('forwards package change notices from Android', () async {
    var changes = 0;
    final app = App();
    app.onPackagesChanged = () => changes++;
    addTearDown(() => app.onPackagesChanged = null);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(const MethodCall('packagesChanged')),
          (_) {},
        );

    expect(changes, 1);
  });

  test('reports the installed apps permission Android answers with', () async {
    final methods = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          methods.add(call.method);
          return false;
        });

    expect(await App().isInstalledAppsPermissionGranted(), isFalse);
    expect(await App().requestInstalledAppsPermission(), isFalse);
    expect(methods, [
      'isInstalledAppsPermissionGranted',
      'requestInstalledAppsPermission',
    ]);
  });

  test(
    'treats a missing installed apps permission answer as granted',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => null);

      expect(await App().isInstalledAppsPermissionGranted(), isTrue);
      expect(await App().requestInstalledAppsPermission(), isFalse);
    },
  );

  group('downloadFile', () {
    final uri = Uri.https('github.com', '/a.apk');
    late List<MethodCall> calls;

    Map<String, Object?> state(int status, int received, {int reason = 0}) {
      return {
        'status': status,
        'reason': reason,
        'received': received,
        'total': 100,
      };
    }

    void answerQueries(List<Map<String, Object?>?> states) {
      calls = [];
      final pending = [...states];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'enqueueDownload' => 7,
              'queryDownload' =>
                pending.length > 1 ? pending.removeAt(0) : pending.first,
              _ => true,
            };
          });
    }

    Future<void> download({
      CancelToken? cancelToken,
      void Function(int, int)? onReceiveProgress,
    }) {
      return App().downloadFile(
        uri,
        '/files/a.apk',
        title: 'a.apk',
        onReceiveProgress: onReceiveProgress ?? (_, _) {},
        cancelToken: cancelToken ?? CancelToken(),
      );
    }

    Iterable<String> methods() => calls.map((call) => call.method);

    test('follows the system download until it completes', () async {
      answerQueries([state(2, 50), state(8, 100)]);
      final progress = <int>[];

      await download(
        onReceiveProgress: (received, _) => progress.add(received),
      );

      expect(progress, [50, 100]);
      expect(calls.first.arguments, containsPair('path', '/files/a.apk'));
    });

    test('reports why a download failed', () async {
      answerQueries([state(16, 10, reason: 1006)]);

      await expectLater(
        download(),
        throwsA(
          isA<SystemDownloadException>().having(
            (e) => e.reason,
            'reason',
            1006,
          ),
        ),
      );
    });

    test('reports a download removed outside the app', () async {
      answerQueries([null]);

      await expectLater(download(), throwsA(isA<SystemDownloadException>()));
    });

    test('stops following the download once cancelled', () async {
      answerQueries([state(2, 10)]);
      final cancelToken = CancelToken();

      final downloading = download(
        cancelToken: cancelToken,
        onReceiveProgress: (_, _) => cancelToken.cancel(),
      );

      await expectLater(
        downloading,
        throwsA(
          isA<DioException>().having(CancelToken.isCancel, 'isCancel', isTrue),
        ),
      );
      expect(
        methods().where((method) => method == 'queryDownload'),
        hasLength(1),
      );
    });

    test('fails when the download manager is unavailable', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'PLATFORM_ERROR');
          });

      await expectLater(
        download(),
        throwsA(
          isA<SystemDownloadException>().having(
            (e) => e.reason,
            'reason',
            isNull,
          ),
        ),
      );
    });
  });

  group('Android mobile helpers', () {
    test('forwards syncAutoVpnSettings and mobile helpers cleanly', () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'syncAutoVpnSettings' => true,
              'notifyManualVpnAction' => true,
              'setPrivacyScreenShield' => true,
              'consumeCleanedUpdateBytes' => 4096,
              _ => null,
            };
          });

      final app = App();
      expect(
        await app.syncAutoVpnSettings(
          onCellular: true,
          offWifi: false,
          startOnBoot: true,
          trustedWifiOnly: false,
          onUntrustedWifi: true,
          trustedSsids: const ['HomeWiFi'],
        ),
        isTrue,
      );
      await app.notifyManualVpnAction(started: true);
      expect(await app.setPrivacyScreenShield(true), isTrue);
      expect(await app.consumeCleanedUpdateBytes(), 4096);

      expect(calls.map((c) => c.method).toList(), [
        'syncAutoVpnSettings',
        'notifyManualVpnAction',
        'setPrivacyScreenShield',
        'consumeCleanedUpdateBytes',
      ]);
      expect(calls[0].arguments, {
        'onCellular': true,
        'offWifi': false,
        'startOnBoot': true,
        'trustedWifiOnly': false,
        'onUntrustedWifi': true,
        'trustedSsids': ['HomeWiFi'],
        'standbyOnWifi': false,
      });
      expect(calls[1].arguments, {'started': true});
      expect(calls[2].arguments, {'enabled': true});
    });

    test('falls back safely when platform answers null', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => null);

      final app = App();
      expect(
        await app.syncAutoVpnSettings(
          onCellular: false,
          offWifi: false,
          startOnBoot: false,
          trustedWifiOnly: false,
          onUntrustedWifi: false,
          trustedSsids: const [],
        ),
        isFalse,
      );
      await app.notifyManualVpnAction(started: false);
      expect(await app.setPrivacyScreenShield(false), isFalse);
      expect(await app.consumeCleanedUpdateBytes(), 0);
    });

    test('catches MissingPluginException and PlatformException', () async {
      final app = App();

      expect(
        await app.syncAutoVpnSettings(
          onCellular: true,
          offWifi: false,
          startOnBoot: false,
          trustedWifiOnly: false,
          onUntrustedWifi: false,
          trustedSsids: const [],
        ),
        isFalse,
      );
      await app.notifyManualVpnAction(started: true);
      expect(await app.setPrivacyScreenShield(true), isFalse);
      expect(await app.consumeCleanedUpdateBytes(), 0);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            throw PlatformException(code: 'UNAVAILABLE');
          });

      expect(
        await app.syncAutoVpnSettings(
          onCellular: true,
          offWifi: false,
          startOnBoot: false,
          trustedWifiOnly: false,
          onUntrustedWifi: false,
          trustedSsids: const [],
        ),
        isFalse,
      );
      await app.notifyManualVpnAction(started: false);
      expect(await app.setPrivacyScreenShield(true), isFalse);
      expect(await app.consumeCleanedUpdateBytes(), 0);
    });
  });

  group('Bank Privacy and widget platform bridge', () {
    const grantCmd =
        'pm grant $packageName android.permission.WRITE_SECURE_SETTINGS';
    const adbGrantCmd = 'adb shell $grantCmd';

    test(
      'forwards Bank Privacy, widget, and switchFastestProxy calls',
      () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              return switch (call.method) {
                'getBankPrivacyStatus' => <String, Object?>{
                  'supported': true,
                  'sdkInt': 34,
                  'hasWriteSecureSettings': false,
                  'developerOptionsEnabled': true,
                  'usbDebuggingEnabled': true,
                  'wirelessDebuggingEnabled': false,
                  'exposedCount': 2,
                  'isBankSafe': false,
                  'debugOnlyHidden': false,
                  'stealthMode': 'debug_only',
                  'stealthActive': false,
                  'grantCommand': grantCmd,
                  'adbGrantCommand': adbGrantCmd,
                },
                'enableBankPrivacy' => <String, Object?>{
                  'ok': false,
                  'permissionRequired': true,
                  'grantCommand': grantCmd,
                  'adbGrantCommand': adbGrantCmd,
                  'error': 'Permission required',
                  'message': '',
                },
                'disableBankPrivacy' => <String, Object?>{
                  'ok': true,
                  'permissionRequired': false,
                  'message': 'Developer Options restored',
                  'error': '',
                },
                'exportBankPrivacyState' => '{"v":1,"stealthMode":"full"}',
                'importBankPrivacyState' => true,
                'openDeveloperOptions' => true,
                'updateWidgetState' => true,
                _ => null,
              };
            });

        final app = App();
        final status = await app.getBankPrivacyStatus();
        expect(status.supported, isTrue);
        expect(status.sdkInt, 34);
        expect(status.hasWriteSecureSettings, isFalse);
        expect(status.exposedCount, 2);
        expect(status.isHiddenForCurrentMode, isFalse);

        final enableRes = await app.enableBankPrivacy(mode: 'full');
        expect(enableRes.ok, isFalse);
        expect(enableRes.permissionRequired, isTrue);
        expect(enableRes.grantCommand, grantCmd);

        final disableRes = await app.disableBankPrivacy();
        expect(disableRes.ok, isTrue);
        expect(disableRes.message, 'Developer Options restored');

        expect(
          await app.exportBankPrivacyState(),
          '{"v":1,"stealthMode":"full"}',
        );
        expect(
          await app.importBankPrivacyState('{"v":1,"stealthMode":"full"}'),
          isTrue,
        );
        expect(await app.openDeveloperOptions(), isTrue);
        expect(
          await app.updateWidgetState(
            profileName: 'Work',
            activeNode: 'SG-01',
            activeDelayMs: 42,
            onlineDevices: 2,
            deviceLimit: 5,
            expireEpochSec: 1900000000,
            securityLevel: 'safe',
            securityScore: 100,
            speedBoost: true,
          ),
          isTrue,
        );

        expect(calls.map((c) => c.method).toList(), [
          'getBankPrivacyStatus',
          'enableBankPrivacy',
          'disableBankPrivacy',
          'exportBankPrivacyState',
          'importBankPrivacyState',
          'openDeveloperOptions',
          'updateWidgetState',
        ]);
        expect(calls[1].arguments, {'mode': 'full', 'persistMode': true});
        expect(calls[4].arguments, {'rawJson': '{"v":1,"stealthMode":"full"}'});
        expect(calls[6].arguments, containsPair('profileName', 'Work'));
        expect(calls[6].arguments, containsPair('speedBoost', true));

        var fastestCalls = 0;
        app.onSwitchFastestProxy = () => fastestCalls++;
        addTearDown(() => app.onSwitchFastestProxy = null);
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              channel.name,
              channel.codec.encodeMethodCall(
                const MethodCall('switchFastestProxy'),
              ),
              (_) {},
            );
        expect(fastestCalls, 1);
      },
    );

    test('handles null answers cleanly for Bank Privacy and widget', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => null);

      final app = App();
      expect((await app.getBankPrivacyStatus()).supported, isFalse);
      expect((await app.enableBankPrivacy()).ok, isFalse);
      expect((await app.disableBankPrivacy()).ok, isFalse);
      expect(await app.exportBankPrivacyState(), isNull);
      expect(await app.importBankPrivacyState('{}'), isFalse);
      expect(await app.openDeveloperOptions(), isFalse);
      expect(
        await app.updateWidgetState(profileName: 'Work', activeNode: 'SG-01'),
        isFalse,
      );
    });

    test('catches MissingPluginException and PlatformException', () async {
      final app = App();

      expect((await app.getBankPrivacyStatus()).supported, isFalse);
      expect((await app.enableBankPrivacy()).ok, isFalse);
      expect((await app.disableBankPrivacy()).ok, isFalse);
      expect(await app.exportBankPrivacyState(), isNull);
      expect(await app.importBankPrivacyState('{}'), isFalse);
      expect(await app.openDeveloperOptions(), isFalse);
      expect(
        await app.updateWidgetState(profileName: 'Work', activeNode: 'SG-01'),
        isFalse,
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            throw PlatformException(code: 'UNAVAILABLE');
          });

      expect((await app.getBankPrivacyStatus()).supported, isFalse);
      expect((await app.enableBankPrivacy()).ok, isFalse);
      expect((await app.disableBankPrivacy()).ok, isFalse);
      expect(await app.exportBankPrivacyState(), isNull);
      expect(await app.importBankPrivacyState('{}'), isFalse);
      expect(await app.openDeveloperOptions(), isFalse);
      expect(
        await app.updateWidgetState(profileName: 'Work', activeNode: 'SG-01'),
        isFalse,
      );
    });
  });
}
