import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/macos_update.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show PlatformException;
import 'package:path/path.dart' hide windows;
import 'package:url_launcher/url_launcher.dart';

sealed class UpdateDownload {
  const UpdateDownload(this.tag);

  final String tag;
}

final class UpdateDownloading extends UpdateDownload {
  const UpdateDownloading(
    super.tag, {
    this.received = 0,
    this.total = 0,
    this.speedBytesPerSec = 0,
  });

  final int received;

  /// Zero until the server reports a length.
  final int total;

  final int speedBytesPerSec;
}

final class UpdateVerifying extends UpdateDownload {
  const UpdateVerifying(super.tag, {this.total = 0});

  final int total;
}

final class UpdateInstalling extends UpdateDownload {
  const UpdateInstalling(super.tag, this.path);

  final String path;
}

final class UpdateReady extends UpdateDownload {
  const UpdateReady(super.tag, this.path, {this.sha256});

  final String path;
  final String? sha256;
}

const int packageInstallHandedOffStatus = 100;

bool packageInstallSucceeded(int status) => status == 0;

bool packageInstallAborted(int status) => status == 3;

bool packageInstallHandedOff(int status) =>
    status == packageInstallHandedOffStatus;

@visibleForTesting
SelfUpdateAsset? Function() resolveSelfUpdateAsset = () => selfUpdateAssetFor(
  Abi.current(),
  replaceable: system.isWindows
      ? isInstalledWindowsBuild
      : macosAppUpdate?.canReplace ?? false,
);

final MacosAppUpdate? macosAppUpdate = switch (system.isMacOS
    ? appBundleOf(Platform.resolvedExecutable)
    : null) {
  final bundle? => MacosAppUpdate(bundle),
  null => null,
};

Future<String> get macosInstallFailurePath async {
  return join(await appPath.updateDirPath, 'install-failed');
}

SelfUpdateAsset? get selfUpdateAsset => resolveSelfUpdateAsset();

@visibleForTesting
ReleaseOs? Function() resolveCurrentReleaseOs = () =>
    releaseOsForAbi(Abi.current());

ReleaseOs? get currentReleaseOs => resolveCurrentReleaseOs();

bool releaseHasAsset(Map<String, dynamic> release, SelfUpdateAsset asset) {
  final tag = release['tag_name'];
  if (tag is! String || tag.isEmpty || !namesReleaseFiles(tag)) {
    return false;
  }
  final assets = release['assets'];
  if (assets is! List || assets.isEmpty) {
    return false;
  }
  final expected = updateAssetName(tag, asset);
  return assets.any((item) => item is Map && item['name'] == expected);
}

bool releaseSupportsPlatform(
  Map<String, dynamic> release, {
  SelfUpdateAsset? asset,
  ReleaseOs? os,
  ReleaseArch? arch,
}) {
  if (asset != null) {
    return releaseHasAsset(release, asset);
  }
  if (os == null) {
    return false;
  }
  final tag = release['tag_name'];
  if (tag is! String || tag.isEmpty || !namesReleaseFiles(tag)) {
    return false;
  }
  final assets = release['assets'];
  if (assets is! List || assets.isEmpty) {
    return false;
  }
  final version = releaseVersionOfTag(tag);
  final prefix = arch == null
      ? '$releaseFilePrefix-$version-${os.name}-'
      : '$releaseFilePrefix-$version-${os.name}-${arch.name}';
  return assets.any((item) {
    final name = item is Map ? item['name'] : null;
    return name is String && name.startsWith(prefix);
  });
}

@visibleForTesting
Future<bool> Function(Uri uri) launchReleasePage = launchUrl;

const _builtReleaseTag = String.fromEnvironment('RELEASE_TAG');

/// A prerelease build carries only `X.Y.Z` as its version name, so the tag
/// tool/package.dart writes into env.json is what tells it apart.
ReleaseVersion installedReleaseVersion(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) {
  return ReleaseVersion.tryParse(builtTag) ??
      ReleaseVersion.tryParse(packageVersion) ??
      const ReleaseVersion(0, 0, 0);
}

/// About names a prerelease by its tag, which its version name leaves out.
String installedVersionLabel(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) => ReleaseVersion.tryParse(builtTag)?.toString() ?? 'v$packageVersion';

/// The installed version as the update card sets it beside a tag without its
/// leading `v`.
String installedVersionName(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) => installedVersionLabel(
  packageVersion,
  builtTag: builtTag,
).replaceFirst(RegExp('^v'), '');

Future<bool> openReleasePage(String tag) {
  return launchReleasePage(
    Uri.https('github.com', '/$repository/releases/tag/$tag'),
  );
}

Uri releaseAssetUri(String tag, String name) {
  return Uri.https('github.com', '/$repository/releases/download/$tag/$name');
}

Future<String> fileSha256(String path) {
  return Isolate.run(() async {
    final digest = await sha256.bind(File(path).openRead()).first;
    return digest.toString();
  });
}

final class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

Future<String> directorySha256(String dirPath) {
  return Isolate.run(() async {
    final root = Directory(dirPath);
    final entries = await root
        .list(recursive: true, followLinks: false)
        .toList();
    final keyed = <({String rel, FileSystemEntity entity})>[
      for (final entity in entries)
        (
          rel: posix.joinAll(split(relative(entity.path, from: dirPath))),
          entity: entity,
        ),
    ];
    keyed.sort((a, b) => a.rel.compareTo(b.rel));
    final digestSink = _DigestSink();
    final input = sha256.startChunkedConversion(digestSink);
    try {
      for (final entry in keyed) {
        final entity = entry.entity;
        if (entity is File) {
          final length = await entity.length();
          input.add(utf8.encode('F:${entry.rel}\n$length\n'));
          await for (final chunk in entity.openRead()) {
            input.add(chunk);
          }
          input.add(const [10]);
        } else if (entity is Link) {
          final target = await entity.target();
          input.add(utf8.encode('L:${entry.rel}->$target\n'));
        } else if (entity is Directory) {
          input.add(utf8.encode('D:${entry.rel}\n'));
        }
      }
    } finally {
      input.close();
      digestSink.close();
    }
    return digestSink.value!.toString();
  });
}

bool updateTargetExistsSync(String path) =>
    FileSystemEntity.typeSync(path, followLinks: false) !=
    FileSystemEntityType.notFound;

Future<String> updateIntegritySha256(String path) async {
  final type = await FileSystemEntity.type(path, followLinks: false);
  if (type == FileSystemEntityType.file) {
    return fileSha256(path);
  }
  if (type == FileSystemEntityType.directory) {
    return directorySha256(path);
  }
  throw FileSystemException('Update target is missing', path);
}

final _sha256Hex = RegExp(r'^[0-9a-fA-F]{64}$');

bool isValidSha256Hex(String? value) =>
    value != null && _sha256Hex.hasMatch(value.trim());

Future<String?> fetchReleaseAssetSha256(String tag, String assetName) async {
  final dio = Dio(
    BaseOptions(
      headers: {'User-Agent': browserUa},
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.plain,
    ),
  );
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      client.badCertificateCallback = (_, _, _) => false;
      return client;
    },
  );
  try {
    final response = await dio.getUri<String>(
      releaseAssetUri(tag, updateChecksumsName(tag)),
    );
    return releaseChecksum(response.data ?? '', assetName);
  } catch (_) {
    return null;
  } finally {
    dio.close();
  }
}

typedef ReleaseSha256Lookup =
    Future<String?> Function(String tag, String assetName);

@visibleForTesting
ReleaseSha256Lookup lookupReleaseAssetSha256 = fetchReleaseAssetSha256;

Future<bool> verifyUpdateTargetIntegrity(UpdateReady download) async {
  final type = await FileSystemEntity.type(download.path, followLinks: false);
  if (type == FileSystemEntityType.notFound) {
    return false;
  }
  var expected = download.sha256?.trim().toLowerCase();
  if (expected == null) {
    if (type != FileSystemEntityType.file) {
      return false;
    }
    final lookedUp = await lookupReleaseAssetSha256(
      download.tag,
      basename(download.path),
    );
    expected = lookedUp?.trim().toLowerCase();
  }
  if (!isValidSha256Hex(expected)) {
    return false;
  }
  try {
    final actual = await updateIntegritySha256(download.path);
    return actual.trim().toLowerCase() == expected;
  } catch (_) {
    return false;
  }
}

final _updateAssetVersion = RegExp(
  r'^FlClash-(\d+\.\d+\.\d+(?:-[0-9A-Za-z.]+)?)-(?:android|windows|macos|linux)-',
);

@visibleForTesting
Future<({int freedBytes, bool keptNewer})> cleanObsoleteUpdateFilesIn(
  String directory,
  String currentVersion,
) async {
  var freedBytes = 0;
  var keptNewer = false;
  final updateDir = Directory(directory);
  if (!await updateDir.exists()) {
    return (freedBytes: 0, keptNewer: false);
  }
  final normalizedCurrent = releaseVersionOfTag(currentVersion);
  final current =
      ReleaseVersion.tryParse(normalizedCurrent) ??
      ReleaseVersion.tryParse(currentVersion);
  await for (final entity in updateDir.list(followLinks: false)) {
    if (entity is! File) {
      await safeDeletePath(entity.path);
      continue;
    }
    final match = _updateAssetVersion.firstMatch(basename(entity.path));
    final version = match?.group(1);
    final isNewer = switch (version) {
      final v? => () {
        final remote = ReleaseVersion.tryParse(v);
        if (remote != null && current != null) {
          return remote > current;
        }
        return compareVersions(v, currentVersion) > 0;
      }(),
      null => false,
    };
    if (isNewer) {
      keptNewer = true;
      continue;
    }
    freedBytes += await entity.length();
    await safeDeletePath(entity.path);
  }
  return (freedBytes: freedBytes, keptNewer: keptNewer);
}

Future<int> cleanObsoleteUpdateDownloads(String currentVersion) async {
  var freedBytes = 0;
  try {
    final result = await cleanObsoleteUpdateFilesIn(
      await appPath.updateDirPath,
      currentVersion,
    );
    freedBytes = result.freedBytes;
    if (!result.keptNewer) {
      await app?.clearDownloads();
    }
  } on PlatformException catch (error) {
    commonPrint.log(
      'Clearing obsolete system downloads failed: ${compactError(error)}',
      logLevel: LogLevel.warning,
    );
  } on FileSystemException catch (error) {
    commonPrint.log(
      'Clearing obsolete update downloads failed: ${compactError(error)}',
      logLevel: LogLevel.warning,
    );
  }
  return freedBytes;
}

// The installer that relaunched the app may still hold its file open.
Future<void> clearUpdateDownloads() async {
  try {
    await app?.clearDownloads();
  } on PlatformException catch (error) {
    commonPrint.log(
      'Clearing system downloads failed: ${compactError(error)}',
      logLevel: LogLevel.warning,
    );
  }
  try {
    await safeDeletePath(await appPath.updateDirPath);
  } on FileSystemException catch (error) {
    commonPrint.log(
      'Clearing update downloads failed: ${compactError(error)}',
      logLevel: LogLevel.warning,
    );
  }
}

// Inno Setup writes unins000.exe beside the app; the portable zip has none.
bool get isInstalledWindowsBuild {
  return File(join(appPath.executableDirPath, 'unins000.exe')).existsSync();
}

// inno_setup.iss waits for `updatefrom` to exit, then relaunches the app.
String windowsUpdateArguments(int pid) {
  return '/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /updatefrom=$pid';
}
