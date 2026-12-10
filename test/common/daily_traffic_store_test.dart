import 'package:fl_clash/common/daily_traffic_store.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dailyTrafficDayKey & parseDailyTrafficDayKey', () {
    test('formats and parses valid calendar dates', () {
      final date = DateTime(2026, 4, 9, 15, 30);
      expect(dailyTrafficDayKey(date), '2026-04-09');
      expect(parseDailyTrafficDayKey('2026-04-09'), DateTime(2026, 4, 9));
    });

    test('rejects malformed or out-of-range keys', () {
      expect(parseDailyTrafficDayKey(''), isNull);
      expect(parseDailyTrafficDayKey('2026-13-01'), isNull);
      expect(parseDailyTrafficDayKey('2026-00-10'), isNull);
      expect(parseDailyTrafficDayKey('2026-04-32'), isNull);
      expect(parseDailyTrafficDayKey('not-a-date'), isNull);
    });
  });

  group('DailyTrafficLedger', () {
    test('accumulates positive deltas and ignores negative inputs', () {
      final day1 = DateTime(2026, 6, 10, 10);
      final day2 = DateTime(2026, 6, 11, 8);
      var ledger = const DailyTrafficLedger();

      ledger = ledger.recordDelta(upDelta: 100, downDelta: 300, now: day1);
      ledger = ledger.recordDelta(upDelta: 50, downDelta: -20, now: day1);
      ledger = ledger.recordDelta(upDelta: 200, downDelta: 400, now: day2);

      final today = ledger.today(now: day2);
      expect(today.dayKey, '2026-06-11');
      expect(today.up, 200);
      expect(today.down, 400);
      expect(today.total, 600);

      final sum = ledger.sumDays(7, now: day2);
      expect(sum.up, 350);
      expect(sum.down, 700);
      expect(sum.total, 1050);

      final recent = ledger.recentDays(3, now: day2);
      expect(recent.map((d) => d.dayKey), [
        '2026-06-09',
        '2026-06-10',
        '2026-06-11',
      ]);
      expect(recent[0].total, 0);
      expect(recent[1].total, 450);
      expect(recent[2].total, 600);
    });

    test('prunes entries older than 400 days and round-trips JSON', () {
      final anchor = DateTime(2026, 6, 10);
      final tooOld = anchor.subtract(const Duration(days: 405));
      final boundary = anchor.subtract(const Duration(days: 399));

      var ledger = const DailyTrafficLedger();
      ledger = ledger.recordDelta(upDelta: 10, downDelta: 20, now: tooOld);
      ledger = ledger.recordDelta(upDelta: 30, downDelta: 40, now: boundary);
      ledger = ledger.recordDelta(upDelta: 50, downDelta: 60, now: anchor);

      expect(ledger.days.containsKey(dailyTrafficDayKey(tooOld)), isFalse);
      expect(ledger.days.containsKey(dailyTrafficDayKey(boundary)), isTrue);
      expect(ledger.days.containsKey(dailyTrafficDayKey(anchor)), isTrue);

      final decoded = DailyTrafficLedger.decode(ledger.encode(), now: anchor);
      expect(decoded.days.length, 2);
      expect(decoded.today(now: anchor).total, 110);
      expect(DailyTrafficLedger.decode('not-json').days, isEmpty);
      expect(DailyTrafficLedger.decode(null).days, isEmpty);
    });
  });

  group('forecastSubscriptionQuota', () {
    final now = DateTime(2026, 6, 10, 12);
    const gib = 1024 * 1024 * 1024;

    test('returns null when subscription info is missing or unlimited', () {
      expect(
        forecastSubscriptionQuota(null, const DailyTrafficLedger(), now: now),
        isNull,
      );
      expect(
        forecastSubscriptionQuota(
          const SubscriptionInfo(total: 0),
          const DailyTrafficLedger(),
          now: now,
        ),
        isNull,
      );
    });

    test('classifies comfortable, tight, critical, and exhausted states', () {
      final ledger = const DailyTrafficLedger().recordDelta(
        upDelta: 0,
        downDelta: 2 * gib,
        now: now,
      );
      final expireIn10Days =
          now.add(const Duration(days: 10)).millisecondsSinceEpoch ~/ 1000;

      final comfortable = forecastSubscriptionQuota(
        SubscriptionInfo(
          total: 50 * gib,
          download: 10 * gib,
          expire: expireIn10Days,
        ),
        ledger,
        now: now,
      )!;
      expect(comfortable.status, QuotaBurnStatus.comfortable);
      expect(comfortable.estimatedDaysLeft, 20);

      final tight = forecastSubscriptionQuota(
        SubscriptionInfo(
          total: 50 * gib,
          download: 38 * gib,
          expire: expireIn10Days,
        ),
        ledger,
        now: now,
      )!;
      expect(tight.status, QuotaBurnStatus.tight);
      expect(tight.estimatedDaysLeft, 6);

      final critical = forecastSubscriptionQuota(
        SubscriptionInfo(
          total: 50 * gib,
          download: 46 * gib,
          expire: expireIn10Days,
        ),
        ledger,
        now: now,
      )!;
      expect(critical.status, QuotaBurnStatus.critical);

      final exhausted = forecastSubscriptionQuota(
        SubscriptionInfo(
          total: 50 * gib,
          download: 50 * gib,
          expire: expireIn10Days,
        ),
        ledger,
        now: now,
      )!;
      expect(exhausted.status, QuotaBurnStatus.exhausted);
      expect(exhausted.estimatedDaysLeft, 0);
    });
  });
}
