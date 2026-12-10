import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/preferences.dart';

String _decodeUtf16LeBase64(String encoded) {
  final bytes = base64Decode(encoded);
  final units = <int>[];
  for (var i = 0; i + 1 < bytes.length; i += 2) {
    units.add(bytes[i] | (bytes[i + 1] << 8));
  }
  return String.fromCharCodes(units);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Windows Toast script encoding', () {
    test(
      'encodes XML special chars, shell tokens, and Vietnamese UTF-8 safely',
      () {
        const title =
            'Cảnh báo <script> & "quote" \'single\' \$(calc.exe); `exit`';
        const body = 'Điểm nguy hiểm: 12/100 — Bảo vệ & kiểm tra <tag> ngay!';

        final script = buildWindowsToastScript(title: title, body: body);
        final expectedTitleB64 = base64Encode(utf8.encode(title));
        final expectedBodyB64 = base64Encode(utf8.encode(body));

        expect(script, contains("FromBase64String('$expectedTitleB64')"));
        expect(script, contains("FromBase64String('$expectedBodyB64')"));
        expect(script, contains('CreateTextNode(\$t)'));
        expect(script, contains('CreateTextNode(\$b)'));
        expect(script, isNot(contains('<script>')));
        expect(script, isNot(contains('calc.exe')));
        expect(script, isNot(contains('Cảnh báo')));
        expect(script, isNot(contains('Điểm nguy hiểm')));

        final matches = RegExp(
          r"FromBase64String\('([A-Za-z0-9+/=]+)'\)",
        ).allMatches(script).map((m) => m.group(1)!).toList();
        expect(matches, [expectedTitleB64, expectedBodyB64]);
        expect(utf8.decode(base64Decode(matches[0])), title);
        expect(utf8.decode(base64Decode(matches[1])), body);

        final encodedCommand = encodePowerShellUtf16Base64(script);
        expect(_decodeUtf16LeBase64(encodedCommand), script);
      },
    );

    test(
      'showWindowsAlertNotification skips off Windows and empty payloads',
      () async {
        var calls = 0;
        Future<ProcessResult> runner(String exe, List<String> args) async {
          calls++;
          return ProcessResult(0, 0, '', '');
        }

        expect(
          await showWindowsAlertNotification(
            title: 'Alert',
            body: 'Body',
            runProcess: runner,
            isWindowsOverride: false,
          ),
          isFalse,
        );
        expect(
          await showWindowsAlertNotification(
            title: '   ',
            body: '',
            runProcess: runner,
            isWindowsOverride: true,
          ),
          isFalse,
        );
        expect(calls, 0);
      },
    );

    test('showWindowsAlertNotification invokes hidden PowerShell with '
        '-EncodedCommand and handles errors cleanly', () async {
      String? seenExe;
      List<String>? seenArgs;
      final ok = await showWindowsAlertNotification(
        title: 'Security <Alert>',
        body: 'Kiểm tra hồ sơ & cài đặt',
        isWindowsOverride: true,
        runProcess: (exe, args) async {
          seenExe = exe;
          seenArgs = args;
          return ProcessResult(0, 0, '', '');
        },
      );

      expect(ok, isTrue);
      expect(seenExe, 'powershell.exe');
      expect(seenArgs, isNotNull);
      expect(seenArgs!.sublist(0, 5), const [
        '-NoProfile',
        '-NonInteractive',
        '-WindowStyle',
        'Hidden',
        '-EncodedCommand',
      ]);
      final decodedScript = _decodeUtf16LeBase64(seenArgs![5]);
      expect(
        decodedScript,
        buildWindowsToastScript(
          title: 'Security <Alert>',
          body: 'Kiểm tra hồ sơ & cài đặt',
        ),
      );

      final failedExit = await showWindowsAlertNotification(
        title: 'Alert',
        body: 'Detail',
        isWindowsOverride: true,
        runProcess: (_, _) async => ProcessResult(0, 1, '', 'err'),
      );
      expect(failedExit, isFalse);

      final failedThrow = await showWindowsAlertNotification(
        title: 'Alert',
        body: 'Detail',
        isWindowsOverride: true,
        runProcess: (_, _) async {
          throw const ProcessException('powershell.exe', []);
        },
      );
      expect(failedThrow, isFalse);
    });
  });

  group('Windows privacy screen shield & provider wiring', () {
    setUp(() async {
      await mockPreferences();
      loadAppLocalizations(const Locale('en'));
    });

    test('setWindowsPrivacyScreenShield returns false safely off Windows', () {
      expect(
        setWindowsPrivacyScreenShield(true, isWindowsOverride: false),
        isFalse,
      );
      expect(
        setWindowsPrivacyScreenShield(false, isWindowsOverride: false),
        isFalse,
      );
      if (!Platform.isWindows) {
        expect(setWindowsPrivacyScreenShield(true), isFalse);
        expect(
          WindowsPrivacyShield.setEnabled(true, isWindowsOverride: true),
          isFalse,
        );
      }
    });

    test(
      'PrivacyScreenShieldNotifier calls Windows shield on hydrate and toggle',
      () async {
        await preferences.setPrivacyScreenShield(true);
        final shieldCalls = <bool>[];
        final container = ProviderContainer(
          overrides: [
            mobileAppPluginProvider.overrideWithValue(null),
            windowsPrivacyShieldProvider.overrideWithValue((enabled) {
              shieldCalls.add(enabled);
              return true;
            }),
          ],
        );
        addTearDown(container.dispose);

        final notifier = container.read(privacyScreenShieldProvider.notifier);
        await notifier.ensureHydrated();
        expect(container.read(privacyScreenShieldProvider), isTrue);
        expect(shieldCalls, [true]);

        notifier.value = false;
        expect(container.read(privacyScreenShieldProvider), isFalse);
        expect(shieldCalls, [true, false]);

        notifier.value = true;
        expect(container.read(privacyScreenShieldProvider), isTrue);
        expect(shieldCalls, [true, false, true]);
      },
    );

    test(
      'ProfileSecurityNotifier dispatches Windows alert on dangerous profile',
      () async {
        final home = Directory.systemTemp.createTempSync('flclash-win-alert-');
        addTearDown(() {
          if (home.existsSync()) {
            home.deleteSync(recursive: true);
          }
        });
        await useAppPaths(home);

        final alerts = <({String title, String body})>[];
        Future<bool> recordAlert({
          required String title,
          required String body,
        }) async {
          alerts.add((title: title, body: body));
          return true;
        }

        final container = ProviderContainer(
          overrides: [
            windowsAlertNotificationProvider.overrideWithValue(recordAlert),
          ],
        );
        addTearDown(container.dispose);

        const profile = Profile(
          id: 901,
          type: ProfileType.url,
          label: 'Risky Lab',
          url: 'http://insecure.example.com/sub',
          autoUpdateDuration: Duration.zero,
        );
        File(await appPath.getProfilePath('901'))
          ..createSync(recursive: true)
          ..writeAsStringSync('mitm:\n  enable: true\nallow-lan: true\n');

        final security = container.read(profileSecurityProvider.notifier);
        final report = await security.scanProfile(
          profile,
          notifyIfDangerous: true,
        );
        expect(report?.isDangerous, isTrue);
        expect(alerts, hasLength(1));
        expect(alerts.single.title, contains('Risky Lab'));
      },
    );
  });
}
