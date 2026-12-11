import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('essential banking & civic bypass helpers', () {
    test('recognizes exact and prefix essential packages', () {
      expect(isEssentialBypassPackage('com.vnid'), isTrue);
      expect(isEssentialBypassPackage('com.VCB'), isTrue);
      expect(isEssentialBypassPackage('com.mbmobile'), isTrue);
      expect(isEssentialBypassPackage('vn.gov.customapp'), isTrue);
      expect(isEssentialBypassPackage('com.vnpay.ewallet'), isTrue);
      expect(isEssentialBypassPackage('org.example.browser'), isFalse);
    });

    test('applies, counts, and removes bypass in rejectSelected mode', () {
      const installed = ['com.vnid', 'com.mbmobile', 'org.example.social'];
      const base = AccessControlProps(
        enable: false,
        mode: AccessControlMode.rejectSelected,
        rejectList: ['com.existing.other'],
      );

      final applied = applyEssentialAppsBypass(base, installed);
      expect(applied.matchedCount, 2);
      expect(applied.props.enable, isTrue);
      expect(applied.props.mode, AccessControlMode.rejectSelected);
      expect(
        applied.props.rejectList,
        containsAll(['com.existing.other', 'com.vnid', 'com.mbmobile']),
      );
      expect(countBypassedEssentialApps(applied.props, installed), 2);

      final removed = removeEssentialAppsBypass(applied.props, installed);
      expect(removed.removedCount, 2);
      expect(removed.props.enable, isTrue);
      expect(removed.props.rejectList, ['com.existing.other']);
      expect(countBypassedEssentialApps(removed.props, installed), 0);
    });

    test(
      'preserves acceptSelected mode by removing and restoring bypass apps',
      () {
        const installed = ['com.vnid', 'com.VCB', 'com.chat.app'];
        const base = AccessControlProps(
          enable: true,
          mode: AccessControlMode.acceptSelected,
          acceptList: ['com.vnid', 'com.VCB', 'com.chat.app'],
        );

        final applied = applyEssentialAppsBypass(base, installed);
        expect(applied.matchedCount, 2);
        expect(applied.props.mode, AccessControlMode.acceptSelected);
        expect(applied.props.acceptList, ['com.chat.app']);
        expect(countBypassedEssentialApps(applied.props, installed), 2);

        final removed = removeEssentialAppsBypass(applied.props, installed);
        expect(removed.removedCount, 2);
        expect(
          removed.props.acceptList,
          containsAll(['com.chat.app', 'com.vnid', 'com.VCB']),
        );
      },
    );
  });

  group('subscription health alert evaluation and cooldown', () {
    final now = DateTime.utc(2026, 12, 10, 12, 0);

    test('flags expired or exhausted subscriptions first', () {
      final expired = SubscriptionInfo(
        total: 1000,
        download: 100,
        expire:
            now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/
            1000,
      );
      expect(
        evaluateSubscriptionAlert(expired, now: now)?.kind,
        SubscriptionAlertKind.expiredOrExhausted,
      );

      final exhausted = SubscriptionInfo(
        total: 1000,
        upload: 400,
        download: 600,
        expire:
            now.add(const Duration(days: 10)).millisecondsSinceEpoch ~/ 1000,
      );
      expect(
        evaluateSubscriptionAlert(exhausted, now: now)?.kind,
        SubscriptionAlertKind.expiredOrExhausted,
      );
    });

    test('flags device limit exceeded when traffic is healthy', () {
      final info = SubscriptionInfo(
        total: 1000,
        download: 100,
        expire:
            now.add(const Duration(days: 20)).millisecondsSinceEpoch ~/ 1000,
      );
      const meta = SubscriptionDeviceMeta(onlineDevices: 4, deviceLimit: 3);
      final alert = evaluateSubscriptionAlert(info, deviceMeta: meta, now: now);
      expect(alert?.kind, SubscriptionAlertKind.deviceLimitExceeded);
      expect(alert?.onlineDevices, 4);
      expect(alert?.deviceLimit, 3);
    });

    test('flags low quota (>=90% used) and expiring soon (<5d)', () {
      final lowQuota = SubscriptionInfo(
        total: 1000,
        download: 950,
        expire:
            now.add(const Duration(days: 15)).millisecondsSinceEpoch ~/ 1000,
      );
      final lowAlert = evaluateSubscriptionAlert(lowQuota, now: now);
      expect(lowAlert?.kind, SubscriptionAlertKind.lowQuota);
      expect(lowAlert?.remainingPercent, 5);

      final expiringHours = SubscriptionInfo(
        total: 1000,
        download: 100,
        expire:
            now.add(const Duration(hours: 10)).millisecondsSinceEpoch ~/ 1000,
      );
      final hourAlert = evaluateSubscriptionAlert(expiringHours, now: now);
      expect(hourAlert?.kind, SubscriptionAlertKind.expiringSoon);
      expect(hourAlert?.hoursLeft, 10);
      expect(hourAlert?.daysLeft, 1);
    });

    test('enforces ledger cooldown and allows severity escalation', () {
      const lowAlert = SubscriptionAlert(
        kind: SubscriptionAlertKind.lowQuota,
        remainingPercent: 8,
      );
      const expiredAlert = SubscriptionAlert(
        kind: SubscriptionAlertKind.expiredOrExhausted,
      );

      final ledger = recordDispatchedSubscriptionAlert(
        null,
        42,
        lowAlert,
        now: now,
      );
      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          42,
          lowAlert,
          now: now.add(const Duration(hours: 3)),
        ),
        isFalse,
      );
      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          42,
          lowAlert,
          now: now.add(const Duration(hours: 13)),
        ),
        isTrue,
      );
      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          42,
          expiredAlert,
          now: now.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );
      expect(
        shouldDispatchSubscriptionAlert('not-json', 42, lowAlert, now: now),
        isTrue,
      );
    });
  });
}
