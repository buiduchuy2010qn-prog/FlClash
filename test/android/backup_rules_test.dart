import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';

import '../helpers/app_paths.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;
  late Set<String> files;
  const sensitivePrefs = {
    'flclash_adb_helper.xml',
    'flclash_shizuku_tether.xml',
    'flclash_dev_privacy.xml',
    'flclash_quick_action_auth.xml',
  };

  setUpAll(() async {
    home = Directory.systemTemp.createTempSync('flclash-backup-rules-');
    await useAppPaths(home);
    final name = basename(await appPath.usageDatabasePath);
    files = {
      name,
      '$name-wal',
      '$name-shm',
      '$name-journal',
      'adbpair',
      'mitm',
    };
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  String read(String path) =>
      File(join('android/app/src/main', path)).readAsStringSync();

  Set<String> excluded(String xml, String section, {String domain = 'file'}) {
    final block = RegExp('<$section>(.*?)</$section>', dotAll: true);
    final scope = block.firstMatch(xml)?.group(1) ?? '';
    return RegExp(
      '<exclude domain="$domain" path="([^"]+)"',
    ).allMatches(scope).map((match) => match.group(1)!).toSet();
  }

  test(
    'traffic statistics and device-bound secrets stay out of Android backups',
    () {
      final manifest = read('AndroidManifest.xml');
      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );

      final backupRules = read('res/xml/backup_rules.xml');
      expect(excluded(backupRules, 'full-backup-content'), files);
      expect(
        excluded(backupRules, 'full-backup-content', domain: 'sharedpref'),
        sensitivePrefs,
      );
      final extraction = read('res/xml/data_extraction_rules.xml');
      expect(excluded(extraction, 'cloud-backup'), files);
      expect(excluded(extraction, 'device-transfer'), files);
      expect(
        excluded(extraction, 'cloud-backup', domain: 'sharedpref'),
        sensitivePrefs,
      );
      expect(
        excluded(extraction, 'device-transfer', domain: 'sharedpref'),
        sensitivePrefs,
      );
    },
  );
}
