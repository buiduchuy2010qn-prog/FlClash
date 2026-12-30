import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/macos_update.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/actions/setup_runtime.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

class _StubSetupAction extends SetupAction {
  _StubSetupAction({this.result = true, this.error});

  final bool result;
  final Error? error;

  @override
  void build() {}

  @override
  Future<bool> applyPresetAndSyncTunnel() async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    loadAppLocalizations(const Locale('en'));
  });

  group('OTA pre-install SHA-256 verification (Audit 1.5)', () {
    late Directory tempHome;

    setUp(() async {
      await mockPreferences();
      tempHome = await Directory.systemTemp.createTemp('ota_verify_');
      await useAppPaths(tempHome);
    });

    tearDown(() async {
      if (await tempHome.exists()) {
        await tempHome.delete(recursive: true);
      }
    });

    test('accepts matching file and rejects tampered file', () async {
      final file = File(p.join(tempHome.path, 'FlClash-0.9.102-android.apk'));
      await file.writeAsString('authentic-payload');
      final digest = await fileSha256(file.path);
      final ready = UpdateReady('v0.9.102', file.path, sha256: digest);

      expect(await verifyUpdateTargetIntegrity(ready), isTrue);

      await file.writeAsString('tampered-payload');
      expect(await verifyUpdateTargetIntegrity(ready), isFalse);
    });

    test('falls back to SHA256SUMS lookup when sha256 is absent', () async {
      final previous = lookupReleaseAssetSha256;
      addTearDown(() => lookupReleaseAssetSha256 = previous);

      final file = File(p.join(tempHome.path, 'FlClash-0.9.102-setup.exe'));
      await file.writeAsString('installer-bytes');
      final digest = await fileSha256(file.path);
      final ready = UpdateReady('v0.9.102', file.path);

      lookupReleaseAssetSha256 = (_, _) async => digest;
      expect(await verifyUpdateTargetIntegrity(ready), isTrue);

      lookupReleaseAssetSha256 = (_, _) async => null;
      expect(await verifyUpdateTargetIntegrity(ready), isFalse);

      await file.writeAsString('replaced-bytes');
      lookupReleaseAssetSha256 = (_, _) async => digest;
      expect(await verifyUpdateTargetIntegrity(ready), isFalse);
    });

    test('detects tampering inside a staged directory bundle', () async {
      final bundle = Directory(p.join(tempHome.path, 'FlClash.app'));
      final bin = File(p.join(bundle.path, 'Contents', 'MacOS', 'FlClash'));
      await bin.create(recursive: true);
      await bin.writeAsString('signed-binary');
      final digest = await directorySha256(bundle.path);
      final ready = UpdateReady('v0.9.102', bundle.path, sha256: digest);

      expect(await verifyUpdateTargetIntegrity(ready), isTrue);

      await bin.writeAsString('modified-binary');
      expect(await verifyUpdateTargetIntegrity(ready), isFalse);
    });

    test('installUpdate clears tampered package and resets state', () async {
      final updateDir = Directory(await appPath.updateDirPath);
      await updateDir.create(recursive: true);
      final apk = File(
        p.join(updateDir.path, 'FlClash-0.9.102-android-arm64.apk'),
      );
      await apk.writeAsString('good-apk');
      final digest = await fileSha256(apk.path);
      await apk.writeAsString('evil-apk');

      final mocks = coreMocks();
      final container = ProviderContainer(
        overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
      );
      addTearDown(container.dispose);
      container.read(updateDownloadStateProvider.notifier).value = UpdateReady(
        'v0.9.102',
        apk.path,
        sha256: digest,
      );

      await container.read(commonActionProvider.notifier).installUpdate();

      expect(container.read(updateDownloadStateProvider), isNull);
      expect(apk.existsSync(), isFalse);
    });
  });

  group('MacosAppUpdate codesign continuity (Low #21)', () {
    late Directory temp;
    late String bundle;
    late String staged;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('macos_codesign_');
      bundle = p.join(temp.path, 'FlClash.app');
      staged = p.join(temp.path, 'update', 'FlClash.app');
      await Directory(p.join(bundle, 'Contents')).create(recursive: true);
      await Directory(p.join(staged, 'Contents')).create(recursive: true);
    });

    tearDown(() async {
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });

    test('enforces designated requirement, identifier, and team ID', () async {
      const req =
          'identifier "com.follow.clash.rs" and anchor apple generic and '
          'certificate leaf[subject.OU] = "TEAM123456"';
      final calls = <List<String>>[];
      var stagedTeam = 'TEAM123456';
      var stagedId = 'com.follow.clash.rs';
      var requirementExit = 0;

      Future<ProcessResult> runner(String exe, List<String> args) async {
        calls.add([exe, ...args]);
        if (exe == 'plutil') {
          return ProcessResult(0, 0, 'com.follow.clash.rs\n', '');
        }
        if (exe == 'codesign' && args.contains('-dv')) {
          final isStaged = args.last == staged;
          final id = isStaged ? stagedId : 'com.follow.clash.rs';
          final team = isStaged ? stagedTeam : 'TEAM123456';
          return ProcessResult(
            0,
            0,
            '',
            'Identifier=$id\nTeamIdentifier=$team',
          );
        }
        if (exe == 'codesign' && args.contains('-r-')) {
          return ProcessResult(0, 0, 'designated => $req\n', '');
        }
        if (exe == 'codesign' && args.contains('-R')) {
          return ProcessResult(0, requirementExit, '', 'requirement failed');
        }
        return ProcessResult(0, 0, '', '');
      }

      final updater = MacosAppUpdate(bundle, runProcess: runner);
      await updater.verifyStagedApp(staged);
      expect(calls.any((c) => c.contains('-R') && c.contains('=$req')), isTrue);

      stagedTeam = 'OTHERTEAM9';
      await expectLater(
        updater.verifyStagedApp(staged),
        throwsA(isA<MacosUpdateException>()),
      );

      stagedTeam = 'TEAM123456';
      stagedId = 'com.evil.other';
      await expectLater(
        updater.verifyStagedApp(staged),
        throwsA(isA<MacosUpdateException>()),
      );

      stagedId = 'com.follow.clash.rs';
      requirementExit = 1;
      await expectLater(
        updater.verifyStagedApp(staged),
        throwsA(isA<MacosUpdateException>()),
      );
    });

    test('skips cdhash -R for ad-hoc bundles, checks identifier', () async {
      final calls = <List<String>>[];
      Future<ProcessResult> runner(String exe, List<String> args) async {
        calls.add([exe, ...args]);
        if (exe == 'plutil') {
          return ProcessResult(0, 0, 'com.follow.clash.rs\n', '');
        }
        if (exe == 'codesign' && args.contains('-dv')) {
          return ProcessResult(
            0,
            0,
            '',
            'Identifier=com.follow.clash.rs\n'
                'Signature=adhoc\n'
                'TeamIdentifier=not set\n',
          );
        }
        if (exe == 'codesign' && args.contains('-r-')) {
          return ProcessResult(0, 0, 'designated => cdhash H"deadbeef"\n', '');
        }
        return ProcessResult(0, 0, '', '');
      }

      await MacosAppUpdate(bundle, runProcess: runner).verifyStagedApp(staged);
      expect(calls.any((c) => c.contains('-R')), isFalse);
    });
  });

  group('ProxiesAction shares SmartFailover quarantine (Audit M-01)', () {
    test('selectFastestProxy avoids nodes quarantined by failover', () async {
      await mockPreferences();
      final mocks = coreMocks();
      const testUrl = 'http://delay.test';
      final probed = <String>[];
      when(
        () => mocks.api.testDelay(
          any(),
          url: any(named: 'url'),
          timeout: any(named: 'timeout'),
          expected: any(named: 'expected'),
          abort: any(named: 'abort'),
        ),
      ).thenAnswer((inv) async {
        final name = inv.positionalArguments[0] as String;
        probed.add(name);
        return DelayResult(
          name: name,
          url: testUrl,
          value: name == 'Node-A' ? 20 : 95,
        );
      });
      when(
        () => mocks.api.selectProxy(any(), any()),
      ).thenAnswer((_) async => (changed: true, seq: 1));
      when(mocks.api.closeConnections).thenAnswer((_) async {});
      when(mocks.api.resetNetwork).thenAnswer((_) async {});

      const profile = Profile(
        id: 1,
        label: 'Primary',
        autoUpdateDuration: Duration.zero,
        selectedMap: {'Proxy': 'Current'},
      );
      final now = DateTime(2026, 12, 30, 12);
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => 1),
          smartFailoverControllerProvider.overrideWith(
            () => SmartFailoverController(
              now: () => now,
              enablePeriodicTimer: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(testUrl: testUrl);
      container.read(groupsProvider.notifier).value = const [
        Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: 'Current',
          all: [
            Proxy(name: 'Current', type: 'ss'),
            Proxy(name: 'Node-A', type: 'ss'),
            Proxy(name: 'Node-B', type: 'ss'),
          ],
        ),
      ];

      container
          .read(smartFailoverControllerProvider.notifier)
          .quarantineNode('Node-A');
      await container
          .read(proxiesActionProvider.notifier)
          .selectFastestProxy('Proxy', automatic: true);

      expect(probed, ['Node-B']);
      expect(
        container.read(currentProfileProvider)?.selectedMap['Proxy'],
        'Node-B',
      );
    });
  });

  group('Null navigator context guards (Audit M-13)', () {
    test('checkUpdateResultHandle and dialogs guard null context', () async {
      await mockPreferences();
      final mocks = coreMocks();
      final container = ProviderContainer(
        overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
      );
      addTearDown(container.dispose);

      await container
          .read(commonActionProvider.notifier)
          .checkUpdateResultHandle(
            data: const {'tag_name': 'v0.9.102', 'body': '- fix'},
          );
      expect(
        await dialogs.showCommonDialog<bool>(child: const SizedBox.shrink()),
        isNull,
      );
      expect(
        await dialogs.showMessage(message: const TextSpan(text: 'tip')),
        isNull,
      );
      await dialogs.showFailureDetails(const []);
    });
  });

  group('Backup restore clears stale hardened profiles (Audit M-15)', () {
    late Directory home;

    setUp(() async {
      await mockPreferences({'version': 1});
      home = await Directory.systemTemp.createTemp('backup_hardened_');
      await useAppPaths(home);
      useTestDatabase();
    });

    tearDown(() async {
      if (await home.exists()) {
        await home.delete(recursive: true);
      }
    });

    test('invalidates and clears hardenedSecurityProfilesProvider', () async {
      final container = ProviderContainer()..listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      container.listen(hardenedSecurityProfilesProvider, (_, _) {});

      await container
          .read(trustedSecurityProfilesProvider.notifier)
          .hardenProfile(501);
      expect(container.read(hardenedSecurityProfilesProvider), {501});

      container
          .read(appSettingProvider.notifier)
          .update(
            (state) =>
                state.copyWith(restoreStrategy: RestoreStrategy.override),
          );
      final configMap =
          jsonDecode(jsonEncode(container.read(configProvider).toJson()))
              as Map<String, Object?>;
      configMap[SmartHubBackupCodec.key] = <String, dynamic>{
        'v': SmartHubBackupCodec.schemaVersion,
        'trustedSecurityProfiles': json.encode({
          'v': 1,
          'entries': {
            '1': ['danger'],
          },
        }),
      };

      await container
          .read(backupActionProvider.notifier)
          .applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

      expect(container.read(hardenedSecurityProfilesProvider), isEmpty);
      final notifier = container.read(trustedSecurityProfilesProvider.notifier);
      expect(notifier.hardenedProfileIds, isEmpty);
    });
  });

  group('SystemAction.toggleAutoDecoySni rollback (Audit M-02)', () {
    setUp(() async {
      await mockPreferences();
    });

    test('rolls back autoDecoySniProvider when apply returns false', () async {
      final container = ProviderContainer(
        overrides: [
          setupActionProvider.overrideWith(
            () => _StubSetupAction(result: false),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(autoDecoySniProvider.notifier).ensureHydrated();
      final before = container.read(autoDecoySniProvider);

      await container.read(systemActionProvider.notifier).toggleAutoDecoySni();

      expect(container.read(autoDecoySniProvider), before);
    });

    test('catches error and rolls back when apply throws', () async {
      final container = ProviderContainer(
        overrides: [
          setupActionProvider.overrideWith(
            () => _StubSetupAction(error: StateError('apply failed')),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(autoDecoySniProvider.notifier).ensureHydrated();
      final before = container.read(autoDecoySniProvider);

      await container.read(systemActionProvider.notifier).toggleAutoDecoySni();

      expect(container.read(autoDecoySniProvider), before);
    });
  });

  group('Low fixes #16, #17, #20', () {
    test('WallpaperNotifier preserves path/quality on early edit', () async {
      await mockPreferences();
      final homeDir = await Directory.systemTemp.createTemp('wp_race_');
      addTearDown(() async {
        if (await homeDir.exists()) {
          await homeDir.delete(recursive: true);
        }
      });
      await useAppPaths(homeDir);
      final img = File(p.join(homeDir.path, 'custom_wallpaper.img'));
      await img.writeAsBytes(Uint8List.fromList([1, 2, 3, 4]));
      await preferences.setWallpaperPath(img.path);
      await preferences.setWallpaperQuality(WallpaperQuality.ultra8k.key);
      await preferences.setWallpaperScrimOpacity(0.50);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(wallpaperProvider.notifier);

      await notifier.setScrimOpacity(0.45);
      final state = container.read(wallpaperProvider);

      expect(state.path, img.path);
      expect(state.quality, WallpaperQuality.ultra8k);
      expect(state.scrimOpacity, 0.45);
    });

    test('DailyTrafficNotifier.clearHistory beats _hydrate race', () async {
      await mockPreferences();
      final seeded = const DailyTrafficLedger().recordDelta(
        upDelta: 500,
        downDelta: 1500,
        now: DateTime(2026, 12, 30, 12),
      );
      await preferences.setDailyTrafficHistory(seeded.encode());

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(dailyTrafficProvider.notifier);
      notifier.clearHistory();
      await pumpEventQueue();
      await notifier.ensureHydrated();

      expect(container.read(dailyTrafficProvider).days, isEmpty);
    });

    test('SetupRuntimeTicker stays monotonic when wall clock jumps back', () {
      var current = DateTime(2026, 12, 30, 12, 0, 0);
      withClock(Clock(() => current), () {
        int? runTime;
        final ticker = SetupRuntimeTicker(
          onFeedChanged: (_) {},
          readRunTime: () => runTime,
          writeRunTime: (value) => runTime = value,
        );
        addTearDown(ticker.stop);

        ticker.setRunning(true, feed: () => TrafficFeed.everySecond);
        expect(runTime, 0);

        current = current.add(const Duration(seconds: 1));
        ticker.tickWithTraffic();
        expect(runTime, 1000);

        current = current.add(const Duration(seconds: 1));
        ticker.tickWithTraffic();
        expect(runTime, 2000);

        current = current.subtract(const Duration(hours: 1));
        ticker.tickWithTraffic();
        expect(runTime, 2000);

        current = current.add(const Duration(seconds: 1));
        ticker.tickWithTraffic();
        expect(runTime, 3000);

        ticker.stop();
        runTime = null;
        ticker.restoreStartTime(current.add(const Duration(minutes: 30)));
        ticker.sync(TrafficFeed.everySecond);
        expect(runTime, 0);

        current = current.add(const Duration(seconds: 1));
        ticker.tickWithTraffic();
        expect(runTime, 1000);
      });
    });
  });
}
