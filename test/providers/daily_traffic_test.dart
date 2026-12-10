import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

void main() {
  setUp(() async {
    await mockPreferences();
  });

  test('dailyTrafficEnabledProvider persists toggle state', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(dailyTrafficEnabledProvider), isTrue);
    container.read(dailyTrafficEnabledProvider.notifier).value = false;
    await pumpEventQueue();

    expect(container.read(dailyTrafficEnabledProvider), isFalse);
    expect(await preferences.getDailyTrafficEnabled(), isFalse);
  });

  test('dailyTrafficProvider tracks deltas, resets, and clear', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(dailyTrafficProvider.notifier);
    await pumpEventQueue();

    final day = DateTime(2026, 6, 10, 12);
    notifier.recordTotalSample(up: 100, down: 200, now: day);
    expect(container.read(dailyTrafficProvider).today(now: day).total, 0);

    notifier.recordTotalSample(up: 250, down: 500, now: day);
    var today = container.read(dailyTrafficProvider).today(now: day);
    expect(today.up, 150);
    expect(today.down, 300);

    notifier.recordTotalSample(up: 40, down: 60, now: day);
    today = container.read(dailyTrafficProvider).today(now: day);
    expect(today.up, 190);
    expect(today.down, 360);

    notifier.resetSessionBaseline();
    notifier.recordTotalSample(up: 10, down: 20, now: day);
    today = container.read(dailyTrafficProvider).today(now: day);
    expect(today.up, 200);
    expect(today.down, 380);

    container.read(dailyTrafficEnabledProvider.notifier).value = false;
    notifier.recordTotalSample(up: 999, down: 999, now: day);
    expect(container.read(dailyTrafficProvider).today(now: day).total, 580);

    notifier.clearHistory();
    expect(container.read(dailyTrafficProvider).days, isEmpty);
    notifier.discardPendingSave();
  });

  test('currentQuotaForecastProvider combines profile and ledger', () async {
    const gib = 1024 * 1024 * 1024;
    final expire =
        DateTime.now().add(const Duration(days: 10)).millisecondsSinceEpoch ~/
        1000;
    final profile = Profile.normal(label: 'Primary').copyWith(
      subscriptionInfo: SubscriptionInfo(
        total: 20 * gib,
        download: 4 * gib,
        expire: expire,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(dailyTrafficProvider.notifier);
    await pumpEventQueue();
    notifier.resetSessionBaseline();
    notifier.recordTotalSample(up: 0, down: gib);

    final forecast = container.read(currentQuotaForecastProvider);
    expect(forecast, isNotNull);
    expect(forecast!.remainingBytes, 16 * gib);
    expect(forecast.avgDailyBytes, gib);
    expect(forecast.estimatedDaysLeft, 16);
    expect(forecast.status, QuotaBurnStatus.comfortable);
    notifier.discardPendingSave();
  });
}
