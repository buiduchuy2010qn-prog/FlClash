import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/app_traffic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

TrackerInfo _conn({
  required int id,
  String process = '',
  String processPath = '',
  int upload = 0,
  int download = 0,
  int? uploadSpeed,
  int? downloadSpeed,
  DateTime? start,
  DateTime? closedAt,
}) {
  return TrackerInfo(
    id: id,
    upload: upload,
    download: download,
    uploadSpeed: uploadSpeed,
    downloadSpeed: downloadSpeed,
    start: start ?? DateTime(2026, 6, 10, 12),
    closedAt: closedAt,
    metadata: Metadata(process: process, processPath: processPath),
    chains: const ['DIRECT'],
    rule: 'MATCH',
    rulePayload: '',
  );
}

void main() {
  test('resolveAppDisplayName maps Concord core and Android labels', () {
    expect(
      resolveAppDisplayName(
        process: 'concord.exe',
        processPath: '',
        androidLabels: const {},
        systemFallback: 'System',
      ),
      'FlClash Core',
    );
    expect(
      resolveAppDisplayName(
        process: 'com.example.chat',
        processPath: '',
        androidLabels: const {'com.example.chat': 'Example Chat'},
        systemFallback: 'System',
      ),
      'Example Chat',
    );
    expect(
      resolveAppDisplayName(
        process: '',
        processPath: '',
        androidLabels: const {},
        systemFallback: 'System / Other',
      ),
      'System / Other',
    );
  });

  test('AppTrafficLedgerNotifier tracks int IDs, sorts, and resets', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(appTrafficLedgerProvider.notifier);
    final log = ConnectionLog(64);
    notifier.ingestTrafficUpdate({1: (upload: 100, download: 400)}, log);

    final chrome = _conn(
      id: 1,
      process: 'chrome.exe',
      upload: 150,
      download: 600,
      uploadSpeed: 10,
      downloadSpeed: 90,
    );
    final firefox = _conn(
      id: 2,
      process: 'firefox.exe',
      upload: 500,
      download: 2000,
      uploadSpeed: 5,
      downloadSpeed: 15,
    );
    final updatedLog = log.open([chrome, firefox]);
    notifier.ingestConnections(updatedLog.list);

    final bySpeed = notifier.buildEntries(
      allConnections: updatedLog.list,
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: true,
    );
    expect(bySpeed.map((e) => e.displayName), [
      'Google Chrome',
      'Mozilla Firefox',
    ]);
    expect(bySpeed.first.totalUpload, 150);
    expect(bySpeed.first.totalDownload, 600);
    expect(bySpeed.first.totalSpeed, 100);

    final byTotal = notifier.buildEntries(
      allConnections: updatedLog.list,
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: false,
    );
    expect(byTotal.map((e) => e.displayName), [
      'Mozilla Firefox',
      'Google Chrome',
    ]);

    notifier.reset(updatedLog.list);
    final afterReset = notifier.buildEntries(
      allConnections: updatedLog.list,
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: false,
    );
    expect(afterReset.every((e) => e.totalBytes == 0), isTrue);

    notifier.ingestTrafficUpdate({1: (upload: 200, download: 700)}, updatedLog);
    final afterDelta = notifier.buildEntries(
      allConnections: updatedLog.list,
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: false,
    );
    final chromeEntry = afterDelta.firstWhere(
      (e) => e.displayName == 'Google Chrome',
    );
    expect(chromeEntry.totalUpload, 50);
    expect(chromeEntry.totalDownload, 100);
  });

  test('resetConnectionIds handles Core restart ID reuse safely', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(appTrafficLedgerProvider.notifier);
    final beforeRestart = _conn(
      id: 1,
      process: 'chrome.exe',
      upload: 500,
      download: 2000,
    );
    notifier.ingestConnections([beforeRestart]);

    notifier.resetConnectionIds();

    final reusedByOtherApp = _conn(
      id: 1,
      process: 'firefox.exe',
      upload: 100,
      download: 300,
    );
    final nextChrome = _conn(
      id: 2,
      process: 'chrome.exe',
      upload: 50,
      download: 100,
    );
    notifier.ingestConnections([reusedByOtherApp, nextChrome]);

    final entries = notifier.buildEntries(
      allConnections: [reusedByOtherApp, nextChrome],
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: false,
    );
    final chromeEntry = entries.firstWhere(
      (e) => e.displayName == 'Google Chrome',
    );
    final firefoxEntry = entries.firstWhere(
      (e) => e.displayName == 'Mozilla Firefox',
    );
    expect(chromeEntry.totalUpload, 550);
    expect(chromeEntry.totalDownload, 2100);
    expect(firefoxEntry.totalUpload, 100);
    expect(firefoxEntry.totalDownload, 300);

    final uningested = _conn(
      id: 99,
      process: 'zalo.exe',
      upload: 999,
      download: 999,
    );
    final readOnly = notifier.buildEntries(
      allConnections: [reusedByOtherApp, nextChrome, uningested],
      androidLabels: const {},
      systemFallback: 'System / Other',
      sortBySpeed: false,
    );
    final zaloEntry = readOnly.firstWhere((e) => e.displayName == 'Zalo');
    expect(zaloEntry.totalBytes, 0);
  });
}
