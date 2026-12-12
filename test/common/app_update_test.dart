import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? nameOn(Abi abi, {required bool replaceable}) {
    final asset = selfUpdateAssetFor(abi, replaceable: replaceable);
    return asset == null ? null : updateAssetName('v0.9.4', asset);
  }

  group('selfUpdateAssetFor', () {
    test('names the APK built for the running ABI', () {
      expect(
        nameOn(Abi.androidArm64, replaceable: false),
        'FlClash-0.9.4-android-arm64.apk',
      );
      expect(
        nameOn(Abi.androidArm, replaceable: false),
        'FlClash-0.9.4-android-armv7.apk',
      );
      expect(
        nameOn(Abi.androidX64, replaceable: false),
        'FlClash-0.9.4-android-amd64.apk',
      );
    });

    test('names the Windows installer only for an installed build', () {
      expect(
        nameOn(Abi.windowsX64, replaceable: true),
        'FlClash-0.9.4-windows-amd64-setup.exe',
      );
      expect(
        nameOn(Abi.windowsArm64, replaceable: true),
        'FlClash-0.9.4-windows-arm64-setup.exe',
      );
      expect(nameOn(Abi.windowsX64, replaceable: false), isNull);
    });

    test('names the macOS dmg only for a bundle the updater can replace', () {
      expect(
        nameOn(Abi.macosArm64, replaceable: true),
        'FlClash-0.9.4-macos-arm64.dmg',
      );
      expect(
        nameOn(Abi.macosX64, replaceable: true),
        'FlClash-0.9.4-macos-amd64.dmg',
      );
      expect(nameOn(Abi.macosArm64, replaceable: false), isNull);
    });

    test('leaves Linux to the release page', () {
      for (final abi in [Abi.linuxX64, Abi.linuxArm64]) {
        expect(nameOn(abi, replaceable: true), isNull);
      }
    });
  });

  test('asks for the files a rebuild tag published', () {
    final asset = selfUpdateAssetFor(Abi.androidArm64, replaceable: false)!;

    expect(
      updateAssetName('v0.9.4-pre.1+2', asset),
      'FlClash-0.9.4-pre.1.2-android-arm64.apk',
    );
    expect(
      updateChecksumsName('v0.9.4-pre.1+2'),
      'FlClash-0.9.4-pre.1.2-SHA256SUMS',
    );
  });

  test('a test runner outside an app bundle has nothing to replace', () {
    expect(selfUpdateAsset, isNull);
  });

  group('releaseChecksum', () {
    const digest =
        'ff6a953c0f5c12e6bdc97b49428b565b64c4a62d85e50081823ba297407529b1';

    test('reads the entry sha256sum wrote for a file', () {
      final sums =
          '$digest  FlClash-0.9.5-android-arm64.apk\n'
          '${'0' * 64}  FlClash-0.9.5-windows-amd64-setup.exe\n';

      expect(releaseChecksum(sums, 'FlClash-0.9.5-android-arm64.apk'), digest);
    });

    test('accepts the binary marker, upper case and CRLF', () {
      final sums = '${digest.toUpperCase()} *FlClash.apk\r\n';

      expect(releaseChecksum(sums, 'FlClash.apk'), digest);
    });

    test('answers null for a file the listing does not name', () {
      expect(releaseChecksum('$digest  other.apk\n', 'FlClash.apk'), isNull);
      expect(releaseChecksum('not a listing', 'FlClash.apk'), isNull);
    });
  });

  test('fileSha256 hashes the file on disk', () async {
    final directory = await Directory.systemTemp.createTemp('app_update');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/package');
    await file.writeAsString('package');

    expect(
      await fileSha256(file.path),
      sha256.convert(utf8.encode('package')).toString(),
    );
  });

  test('windowsUpdateArguments installs silently on behalf of a pid', () {
    final arguments = windowsUpdateArguments(4242).split(' ');

    expect(arguments, containsAll(['/SILENT', '/SUPPRESSMSGBOXES']));
    expect(arguments, contains('/updatefrom=4242'));
  });

  test('cleanObsoleteUpdateFilesIn keeps newer installer only', () async {
    final directory = await Directory.systemTemp.createTemp('update_clean');
    addTearDown(() => directory.delete(recursive: true));
    final older = File('${directory.path}/FlClash-0.9.7-android-arm64.apk')
      ..writeAsStringSync('old');
    final same = File('${directory.path}/FlClash-0.9.8-android-arm64.apk')
      ..writeAsStringSync('same');
    final newer = File('${directory.path}/FlClash-0.9.9-android-arm64.apk')
      ..writeAsStringSync('newer');

    final result = await cleanObsoleteUpdateFilesIn(directory.path, '0.9.8');

    expect(older.existsSync(), isFalse);
    expect(same.existsSync(), isFalse);
    expect(newer.existsSync(), isTrue);
    expect(result.keptNewer, isTrue);
    expect(result.freedBytes, 7);
  });

  test(
    'cleanObsoleteUpdateFilesIn compares prerelease versions accurately',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'update_pre_clean',
      );
      addTearDown(() => directory.delete(recursive: true));
      final samePre = File(
        '${directory.path}/FlClash-0.9.65-pre.1-android-arm64.apk',
      )..writeAsStringSync('same');
      final newerPre = File(
        '${directory.path}/FlClash-0.9.65-pre.2-android-arm64.apk',
      )..writeAsStringSync('newer');
      final newerStable = File(
        '${directory.path}/FlClash-0.9.65-android-arm64.apk',
      )..writeAsStringSync('stable');

      final result = await cleanObsoleteUpdateFilesIn(
        directory.path,
        '0.9.65-pre.1',
      );

      expect(samePre.existsSync(), isFalse);
      expect(newerPre.existsSync(), isTrue);
      expect(newerStable.existsSync(), isTrue);
      expect(result.keptNewer, isTrue);
      expect(result.freedBytes, 4);
    },
  );

  test(
    'cleanObsoleteUpdateFilesIn handles prerelease rebuild tags (+M -> .M)',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'update_rebuild_clean',
      );
      addTearDown(() => directory.delete(recursive: true));
      final olderRebuild = File(
        '${directory.path}/FlClash-0.9.65-pre.1.1-android-arm64.apk',
      )..writeAsStringSync('old');
      final sameRebuild = File(
        '${directory.path}/FlClash-0.9.65-pre.1.2-android-arm64.apk',
      )..writeAsStringSync('same');
      final newerRebuild = File(
        '${directory.path}/FlClash-0.9.65-pre.1.3-android-arm64.apk',
      )..writeAsStringSync('new');

      final result = await cleanObsoleteUpdateFilesIn(
        directory.path,
        'v0.9.65-pre.1+2',
      );

      expect(olderRebuild.existsSync(), isFalse);
      expect(sameRebuild.existsSync(), isFalse);
      expect(newerRebuild.existsSync(), isTrue);
      expect(result.keptNewer, isTrue);
      expect(result.freedBytes, 7);
    },
  );

  test(
    'cleanObsoleteUpdateFilesIn handles +build versions accurately',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'update_build_clean',
      );
      addTearDown(() => directory.delete(recursive: true));
      final olderPre = File(
        '${directory.path}/FlClash-0.9.68-pre.1-android-arm64.apk',
      )..writeAsStringSync('old');
      final olderRelease = File(
        '${directory.path}/FlClash-0.9.68-android-arm64.apk',
      )..writeAsStringSync('same');
      final newerPre = File(
        '${directory.path}/FlClash-0.9.69-pre.1-android-arm64.apk',
      )..writeAsStringSync('new');

      final result = await cleanObsoleteUpdateFilesIn(
        directory.path,
        '0.9.68+2026121001',
      );

      expect(olderPre.existsSync(), isFalse);
      expect(olderRelease.existsSync(), isFalse);
      expect(newerPre.existsSync(), isTrue);
      expect(result.keptNewer, isTrue);
      expect(result.freedBytes, 7);
    },
  );

  test('releaseHasAsset skips updates missing the current platform binary', () {
    final windowsAsset = selfUpdateAssetFor(Abi.windowsX64, replaceable: true)!;
    final androidAsset = selfUpdateAssetFor(
      Abi.androidArm64,
      replaceable: false,
    )!;
    final apkOnlyRelease = {
      'tag_name': 'v0.9.13',
      'assets': [
        {'name': 'FlClash-0.9.13-android-arm64.apk'},
        {'name': 'FlClash-0.9.13-SHA256SUMS'},
      ],
    };

    expect(releaseHasAsset(apkOnlyRelease, androidAsset), isTrue);
    expect(releaseHasAsset(apkOnlyRelease, windowsAsset), isFalse);
    expect(releaseHasAsset({'tag_name': 'v0.9.13'}, windowsAsset), isFalse);
  });

  test('releaseOsForAbi maps supported platforms', () {
    expect(releaseOsForAbi(Abi.androidArm64), ReleaseOs.android);
    expect(releaseOsForAbi(Abi.windowsX64), ReleaseOs.windows);
    expect(releaseOsForAbi(Abi.windowsArm64), ReleaseOs.windows);
    expect(releaseOsForAbi(Abi.macosArm64), ReleaseOs.macos);
    expect(releaseOsForAbi(Abi.linuxX64), ReleaseOs.linux);
  });

  test('releaseAssetNamesFromChecksums extracts every asset name', () {
    const digest =
        'ff6a953c0f5c12e6bdc97b49428b565b64c4a62d85e50081823ba297407529b1';
    final sums =
        '$digest  FlClash-0.9.26-android-arm64.apk\n'
        '${'a' * 64} *FlClash-0.9.10-windows-amd64-setup.exe\r\n';

    expect(releaseAssetNamesFromChecksums(sums), [
      'FlClash-0.9.26-android-arm64.apk',
      'FlClash-0.9.10-windows-amd64-setup.exe',
    ]);
  });

  test('releaseSupportsPlatform filters installed, portable, and arch', () {
    final installedWindows = selfUpdateAssetFor(
      Abi.windowsX64,
      replaceable: true,
    )!;
    final apkOnly = {
      'tag_name': 'v0.9.26',
      'assets': [
        {'name': 'FlClash-0.9.26-android-arm64.apk'},
        {'name': 'FlClash-0.9.26-SHA256SUMS'},
      ],
    };
    final windowsPortableOnly = {
      'tag_name': 'v0.9.10',
      'assets': [
        {'name': 'FlClash-0.9.10-windows-amd64-portable.zip'},
        {'name': 'FlClash-0.9.10-SHA256SUMS'},
      ],
    };
    final windowsBoth = {
      'tag_name': 'v0.9.10',
      'assets': [
        {'name': 'FlClash-0.9.10-windows-amd64-portable.zip'},
        {'name': 'FlClash-0.9.10-windows-amd64-setup.exe'},
        {'name': 'FlClash-0.9.10-SHA256SUMS'},
      ],
    };

    expect(releaseSupportsPlatform(apkOnly, os: ReleaseOs.windows), isFalse);
    expect(
      releaseSupportsPlatform(
        apkOnly,
        os: ReleaseOs.android,
        arch: ReleaseArch.armv7,
      ),
      isFalse,
    );
    expect(
      releaseSupportsPlatform(
        apkOnly,
        os: ReleaseOs.android,
        arch: ReleaseArch.arm64,
      ),
      isTrue,
    );
    expect(
      releaseSupportsPlatform(
        apkOnly,
        asset: installedWindows,
        os: ReleaseOs.windows,
      ),
      isFalse,
    );
    expect(
      releaseSupportsPlatform(windowsPortableOnly, os: ReleaseOs.windows),
      isTrue,
    );
    expect(
      releaseSupportsPlatform(
        windowsPortableOnly,
        asset: installedWindows,
        os: ReleaseOs.windows,
      ),
      isFalse,
    );
    expect(
      releaseSupportsPlatform(
        windowsBoth,
        asset: installedWindows,
        os: ReleaseOs.windows,
      ),
      isTrue,
    );
  });

  test(
    'packageInstallHandedOff is non-failing and prerelease cleanup uses built tag',
    () async {
      expect(packageInstallSucceeded(0), isTrue);
      expect(packageInstallSucceeded(3), isFalse);
      expect(packageInstallSucceeded(100), isFalse);
      expect(packageInstallSucceeded(4), isFalse);
      expect(packageInstallHandedOff(100), isTrue);
      expect(packageInstallHandedOff(0), isFalse);
      expect(packageInstallFailed(100), isFalse);
      expect(packageInstallFailed(3), isFalse);
      expect(packageInstallFailed(0), isFalse);
      expect(packageInstallFailed(1), isTrue);

      final builtCurrent = installedVersionName(
        '0.9.73',
        builtTag: 'v0.9.73-pre.1',
      );
      expect(builtCurrent, '0.9.73-pre.1');

      final directory = await Directory.systemTemp.createTemp('pre_ota_clean');
      addTearDown(() => directory.delete(recursive: true));
      final currentPre = File(
        '${directory.path}/FlClash-0.9.73-pre.1-android-arm64.apk',
      )..writeAsStringSync('cur');
      final nextPre = File(
        '${directory.path}/FlClash-0.9.73-pre.2-android-arm64.apk',
      )..writeAsStringSync('next');
      final nextStable = File(
        '${directory.path}/FlClash-0.9.73-android-arm64.apk',
      )..writeAsStringSync('stable');

      final result = await cleanObsoleteUpdateFilesIn(
        directory.path,
        builtCurrent,
      );
      expect(currentPre.existsSync(), isFalse);
      expect(nextPre.existsSync(), isTrue);
      expect(nextStable.existsSync(), isTrue);
      expect(result.keptNewer, isTrue);
    },
  );
}
