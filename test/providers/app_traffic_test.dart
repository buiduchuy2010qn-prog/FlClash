import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('app_traffic', () {
    test('resolveAppDisplayName maps desktop and Android app names cleanly', () {
      expect(
        resolveAppDisplayName(
          process: 'chrome.exe',
          processPath: r'C:\Program Files\Google\Chrome\Application\chrome.exe',
          androidLabels: const {},
          systemFallback: 'System / Other',
        ),
        'Google Chrome',
      );
      expect(
        resolveAppDisplayName(
          process: 'com.zing.zalo',
          processPath: '',
          androidLabels: const {'com.zing.zalo': 'Zalo'},
          systemFallback: 'System / Other',
        ),
        'Zalo',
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
      expect(
        resolveAppDisplayName(
          process: 'mihomo',
          processPath: '',
          androidLabels: const {},
          systemFallback: 'System / Other',
        ),
        'FlClash Core',
      );
      expect(
        resolveAppDisplayName(
          process: ':System',
          processPath: '',
          androidLabels: const {},
          systemFallback: 'System / Other',
        ),
        'Windows System',
      );
      expect(
        resolveAppDisplayName(
          process: 'Antigravity.exe',
          processPath:
              r'C:\Users\alice\AppData\Local\Programs\Antigravity\Antigravity.exe',
          androidLabels: const {},
          systemFallback: 'System / Other',
        ),
        'Antigravity',
      );
      expect(
        resolveAppDisplayName(
          process: 'com.follow.clash',
          processPath: '',
          androidLabels: const {},
          systemFallback: 'System / Other',
        ),
        'FlClash',
      );
      expect(resolveAppIconId(const Metadata(process: ':System')), '');
    });

    test(
      'AppTrafficLedgerNotifier re-attributes system bytes when late metadata arrives',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final notifier = container.read(appTrafficLedgerProvider.notifier);

        notifier.ingestTrafficUpdate({
          'late-1': (upload: 400, download: 4096),
        }, ConnectionLog(100));

        final beforeMeta = notifier.buildEntries(
          allConnections: const [],
          androidLabels: const {},
          systemFallback: 'System / Other',
          sortBySpeed: false,
        );
        expect(beforeMeta, hasLength(1));
        expect(beforeMeta.single.displayName, 'System / Other');
        expect(beforeMeta.single.totalBytes, 4496);

        final resolved = TrackerInfo(
          id: 'late-1',
          upload: 600,
          download: 5000,
          uploadSpeed: 50,
          downloadSpeed: 500,
          start: DateTime(2026, 11, 29, 9, 5),
          metadata: const Metadata(
            process: 'chrome.exe',
            processPath:
                r'C:\Program Files\Google\Chrome\Application\chrome.exe',
          ),
          chains: const ['PROXY'],
          rule: 'MATCH',
          rulePayload: '',
        );
        notifier.ingestConnections([resolved]);

        final afterMeta = notifier.buildEntries(
          allConnections: [resolved],
          androidLabels: const {},
          systemFallback: 'System / Other',
          sortBySpeed: false,
        );
        expect(afterMeta, hasLength(1));
        expect(afterMeta.single.displayName, 'Google Chrome');
        expect(afterMeta.single.totalUpload, 600);
        expect(afterMeta.single.totalDownload, 5000);
      },
    );

    test(
      'AppTrafficLedgerNotifier tracks monotonic deltas, sorts cleanly, and resets to baseline',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final notifier = container.read(appTrafficLedgerProvider.notifier);

        final now = DateTime(2026, 11, 29, 9, 0);
        final chromeConn1 = TrackerInfo(
          id: 'c1',
          upload: 1000,
          download: 5000,
          uploadSpeed: 100,
          downloadSpeed: 900,
          start: now,
          metadata: const Metadata(
            process: 'chrome.exe',
            processPath:
                r'C:\Program Files\Google\Chrome\Application\chrome.exe',
          ),
          chains: const ['PROXY'],
          rule: 'MATCH',
          rulePayload: '',
        );
        final curlConn = TrackerInfo(
          id: 'c2',
          upload: 500,
          download: 50000,
          uploadSpeed: 200,
          downloadSpeed: 12000,
          start: now,
          metadata: const Metadata(
            process: 'curl.exe',
            processPath: r'C:\Windows\System32\curl.exe',
          ),
          chains: const ['PROXY'],
          rule: 'MATCH',
          rulePayload: '',
        );

        notifier.ingestConnections([chromeConn1, curlConn]);
        // Re-ingesting the same snapshot must not double-count.
        notifier.ingestConnections([chromeConn1, curlConn]);

        // Incremental tick grows monotonically.
        notifier.ingestTrafficUpdate({
          'c1': (upload: 1500, download: 7500),
        }, ConnectionLog(100));

        final updatedChrome = chromeConn1.copyWith(
          upload: 1500,
          download: 7500,
          closedAt: now.add(const Duration(seconds: 5)),
        );
        final bySpeed = notifier.buildEntries(
          allConnections: [updatedChrome, curlConn],
          androidLabels: const {},
          systemFallback: 'System / Other',
          sortBySpeed: true,
        );
        expect(bySpeed.map((e) => e.displayName), [
          'curl.exe',
          'Google Chrome',
        ]);
        expect(bySpeed.first.totalDownload, 50000);
        expect(bySpeed.first.downloadSpeed, 12000);
        expect(bySpeed.first.activeConnections, 1);
        expect(bySpeed.last.totalUpload, 1500);
        expect(bySpeed.last.totalDownload, 7500);
        expect(bySpeed.last.activeConnections, 0);

        // Reset zeroes session totals while capturing ongoing baselines.
        notifier.reset([curlConn]);
        final afterReset = notifier.buildEntries(
          allConnections: [curlConn],
          androidLabels: const {},
          systemFallback: 'System / Other',
          sortBySpeed: false,
        );
        expect(afterReset, hasLength(1));
        expect(afterReset.single.displayName, 'curl.exe');
        expect(afterReset.single.totalBytes, 0);
        expect(afterReset.single.activeConnections, 1);

        // New bytes after reset accumulate strictly above the baseline.
        final curlMore = curlConn.copyWith(upload: 750, download: 55000);
        notifier.ingestConnections([curlMore]);
        final incremented = notifier.buildEntries(
          allConnections: [curlMore],
          androidLabels: const {},
          systemFallback: 'System / Other',
          sortBySpeed: false,
        );
        expect(incremented.single.totalUpload, 250);
        expect(incremented.single.totalDownload, 5000);
      },
    );
  });
}
