import 'package:fl_clash/common/security_utils.dart';
import 'package:fl_clash/common/subscription_insights.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('security_utils', () {
    test('maskIfHidden obscures value only when hideIp is enabled', () {
      expect(maskIfHidden('192.168.1.5', hideIp: true), maskedSensitiveValue);
      expect(maskIfHidden('192.168.1.5', hideIp: false), '192.168.1.5');
    });

    test('parseCloudflareTrace extracts trimmed key-value fields', () {
      final parsed = parseCloudflareTrace(
        'fl=123\nip=203.0.113.5\nloc=SG\ntls=TLSv1.3\n\n',
      );
      expect(parsed['ip'], '203.0.113.5');
      expect(parsed['loc'], 'SG');
      expect(parsed['tls'], 'TLSv1.3');
    });

    test('applyEssentialAppsBypass rejects essential apps cleanly', () {
      const initial = AccessControlProps(
        enable: false,
        mode: AccessControlMode.rejectSelected,
        rejectList: ['com.existing.app'],
      );
      final res = applyEssentialAppsBypass(initial, const [
        'com.VCB',
        'com.vnid',
        'com.vnpay.bidv',
        'com.example.browser',
      ]);
      expect(res.matchedCount, 3);
      expect(res.props.enable, isTrue);
      expect(res.props.mode, AccessControlMode.rejectSelected);
      expect(
        res.props.rejectList,
        containsAll([
          'com.existing.app',
          'com.VCB',
          'com.vnid',
          'com.vnpay.bidv',
        ]),
      );
      expect(res.props.rejectList, isNot(contains('com.example.browser')));

      const whitelist = AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
        acceptList: ['com.VCB', 'com.example.browser'],
      );
      final wlRes = applyEssentialAppsBypass(whitelist, const [
        'com.VCB',
        'com.example.browser',
      ]);
      expect(wlRes.matchedCount, 1);
      expect(wlRes.props.mode, AccessControlMode.acceptSelected);
      expect(wlRes.props.acceptList, ['com.example.browser']);

      final countReject = countBypassedEssentialApps(res.props, const [
        'com.VCB',
        'com.vnid',
        'com.vnpay.bidv',
        'com.example.browser',
      ]);
      expect(countReject, 3);

      final removed = removeEssentialAppsBypass(res.props, const [
        'com.VCB',
        'com.vnid',
        'com.vnpay.bidv',
        'com.example.browser',
      ]);
      expect(removed.removedCount, 3);
      expect(removed.props.rejectList, ['com.existing.app']);
      expect(removed.props.enable, isTrue);

      final removedEmpty = removeEssentialAppsBypass(
        const AccessControlProps(
          enable: true,
          mode: AccessControlMode.rejectSelected,
          rejectList: [
            'com.vib.myvib2',
            'com.vetc.customer',
            'com.viettel.etc.epass',
          ],
        ),
        const ['com.vib.myvib2', 'com.vetc.customer', 'com.viettel.etc.epass'],
      );
      expect(removedEmpty.removedCount, 3);
      expect(removedEmpty.props.enable, isFalse);
      expect(removedEmpty.props.rejectList, isEmpty);
    });

    test('isEssentialBypassPackage matches newly added VN bank/wallet IDs', () {
      const addedPackages = [
        'vn.com.vng.zalopay',
        'xyz.be.cake',
        'com.msb.digibank.retail',
        'com.pvcombank.retail',
        'vn.com.lpbank.digibank',
        'vn.abbank.retail',
        'vn.bankhub.mobile',
      ];
      for (final pkg in addedPackages) {
        expect(isEssentialBypassPackage(pkg), isTrue, reason: pkg);
      }
      final res = applyEssentialAppsBypass(
        const AccessControlProps(enable: false),
        addedPackages,
      );
      expect(res.matchedCount, addedPackages.length);
      expect(res.props.rejectList, containsAll(addedPackages));
    });

    test(
      'evaluateSubscriptionAlert detects low quota, expiry, and healthy',
      () {
        final now = DateTime.utc(2026, 11, 25, 12);
        final healthy = SubscriptionInfo(
          upload: 100,
          download: 200,
          total: 10000,
          expire:
              now.add(const Duration(days: 15)).millisecondsSinceEpoch ~/ 1000,
        );
        expect(evaluateSubscriptionAlert(healthy, now: now), isNull);

        final lowQuota = SubscriptionInfo(
          upload: 4000,
          download: 5500,
          total: 10000,
          expire:
              now.add(const Duration(days: 15)).millisecondsSinceEpoch ~/ 1000,
        );
        final lowAlert = evaluateSubscriptionAlert(lowQuota, now: now);
        expect(lowAlert?.kind, SubscriptionAlertKind.lowQuota);
        expect(lowAlert?.remainingPercent, 5);

        final expiringSoon = SubscriptionInfo(
          upload: 100,
          download: 100,
          total: 10000,
          expire:
              now.add(const Duration(hours: 36)).millisecondsSinceEpoch ~/ 1000,
        );
        final expAlert = evaluateSubscriptionAlert(expiringSoon, now: now);
        expect(expAlert?.kind, SubscriptionAlertKind.expiringSoon);
        expect(expAlert?.daysLeft, 2);

        final exhausted = SubscriptionInfo(
          upload: 6000,
          download: 4000,
          total: 10000,
          expire:
              now.add(const Duration(days: 10)).millisecondsSinceEpoch ~/ 1000,
        );
        expect(
          evaluateSubscriptionAlert(exhausted, now: now)?.kind,
          SubscriptionAlertKind.expiredOrExhausted,
        );

        final withinDevices = evaluateSubscriptionAlert(
          healthy,
          deviceMeta: const SubscriptionDeviceMeta(
            onlineDevices: 2,
            deviceLimit: 2,
          ),
          now: now,
        );
        expect(withinDevices, isNull);

        final overDevices = evaluateSubscriptionAlert(
          healthy,
          deviceMeta: const SubscriptionDeviceMeta(
            onlineDevices: 3,
            deviceLimit: 2,
          ),
          now: now,
        );
        expect(overDevices?.kind, SubscriptionAlertKind.deviceLimitExceeded);
        expect(overDevices?.onlineDevices, 3);
        expect(overDevices?.deviceLimit, 2);

        final withinFiveDays = SubscriptionInfo(
          upload: 100,
          download: 100,
          total: 10000,
          expire:
              now
                  .add(const Duration(days: 4, hours: 12))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        final fiveDayAlert = evaluateSubscriptionAlert(
          withinFiveDays,
          now: now,
        );
        expect(fiveDayAlert?.kind, SubscriptionAlertKind.expiringSoon);
        expect(fiveDayAlert?.daysLeft, 5);
        expect(fiveDayAlert?.hoursLeft, isNull);

        final underDay = SubscriptionInfo(
          upload: 100,
          download: 100,
          total: 10000,
          expire:
              now.add(const Duration(hours: 9)).millisecondsSinceEpoch ~/ 1000,
        );
        final hourAlert = evaluateSubscriptionAlert(underDay, now: now);
        expect(hourAlert?.kind, SubscriptionAlertKind.expiringSoon);
        expect(hourAlert?.daysLeft, 1);
        expect(hourAlert?.hoursLeft, 9);
      },
    );

    test(
      'shouldDispatchSubscriptionAlert dedupes cooldown and escalates promptly',
      () {
        final t0 = DateTime.utc(2026, 11, 26, 10, 0);
        const fiveDayAlert = SubscriptionAlert(
          kind: SubscriptionAlertKind.expiringSoon,
          daysLeft: 5,
        );
        expect(
          shouldDispatchSubscriptionAlert(null, 42, fiveDayAlert, now: t0),
          isTrue,
        );

        final ledger1 = recordDispatchedSubscriptionAlert(
          null,
          42,
          fiveDayAlert,
          now: t0,
        );
        expect(
          shouldDispatchSubscriptionAlert(
            ledger1,
            42,
            fiveDayAlert,
            now: t0.add(const Duration(hours: 2)),
          ),
          isFalse,
        );

        const urgentDayAlert = SubscriptionAlert(
          kind: SubscriptionAlertKind.expiringSoon,
          daysLeft: 1,
          hoursLeft: 8,
        );
        expect(
          shouldDispatchSubscriptionAlert(
            ledger1,
            42,
            urgentDayAlert,
            now: t0.add(const Duration(hours: 1)),
          ),
          isTrue,
        );

        const expiredAlert = SubscriptionAlert(
          kind: SubscriptionAlertKind.expiredOrExhausted,
        );
        expect(
          shouldDispatchSubscriptionAlert(
            ledger1,
            42,
            expiredAlert,
            now: t0.add(const Duration(minutes: 5)),
          ),
          isTrue,
        );
      },
    );
  });
}
