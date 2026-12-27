import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await mockPreferences({'version': 1});
  });

  group('SmartHubBackupCodec RestoreStrategy.merge', () {
    test(
      'merges map/ledger fields without overwriting local entries',
      () async {
        final localPin = 'a' * 64;
        final backupPinConflict = 'b' * 64;
        final backupPinOnly = 'c' * 64;
        await preferences.setCertPins({'local.test': localPin});

        final today = DateTime.now();
        final todayKey = dailyTrafficDayKey(today);
        final yesterdayKey = dailyTrafficDayKey(
          today.subtract(const Duration(days: 1)),
        );
        final localDay = DailyTrafficLedger(
          days: {
            todayKey: DailyTrafficDay(dayKey: todayKey, up: 200, down: 300),
          },
        );
        final backupDay = DailyTrafficLedger(
          days: {
            todayKey: DailyTrafficDay(dayKey: todayKey, up: 1, down: 2),
            yesterdayKey: DailyTrafficDay(
              dayKey: yesterdayKey,
              up: 400,
              down: 500,
            ),
          },
        );
        await preferences.setDailyTrafficHistory(localDay.encode());

        await preferences.setTrustedSecurityProfiles(
          json.encode({
            'v': 1,
            'entries': {
              '1': ['localCode'],
            },
            'hardened': ['1'],
          }),
        );

        await preferences.setSubscriptionInsights(
          const SubscriptionInsightsLedger()
              .withEntry(
                1,
                const SubscriptionDeviceMeta(
                  onlineDevices: 2,
                  deviceLimit: 5,
                  planName: 'Local Plan',
                ),
              )
              .encode(),
        );

        await preferences.setPortalAccounts(
          const PortalAccountsLedger()
              .withEntry(
                1,
                const PortalAccountBinding(
                  origin: 'https://local.example.com',
                  email: 'local@example.com',
                  authToken: 'keep-local-token',
                ),
              )
              .encode(),
        );

        await SmartHubBackupCodec.restoreExtras({
          'v': SmartHubBackupCodec.schemaVersion,
          'dailyTrafficHistory': backupDay.encode(),
          'trustedSecurityProfiles': json.encode({
            'v': 1,
            'entries': {
              '1': ['backupOverwrite'],
              '2': ['backupOnly'],
            },
            'hardened': ['2'],
          }),
          'subscriptionInsights': const SubscriptionInsightsLedger()
              .withEntry(
                1,
                const SubscriptionDeviceMeta(
                  onlineDevices: 9,
                  deviceLimit: 9,
                  planName: 'Backup Conflict',
                ),
              )
              .withEntry(
                2,
                const SubscriptionDeviceMeta(
                  onlineDevices: 1,
                  deviceLimit: 3,
                  planName: 'Backup Only',
                ),
              )
              .encode(),
          'portalAccounts': const PortalAccountsLedger()
              .withEntry(
                1,
                const PortalAccountBinding(
                  origin: 'https://backup.example.com',
                  email: 'conflict@example.com',
                  authToken: 'bad',
                ),
              )
              .withEntry(
                2,
                const PortalAccountBinding(
                  origin: 'https://two.example.com',
                  email: 'two@example.com',
                  authToken: 'secret',
                ),
              )
              .encode(),
          'certPins': {
            'local.test': backupPinConflict,
            'backup.test': backupPinOnly,
          },
        }, isOverride: false);

        final mergedTraffic = DailyTrafficLedger.decode(
          await preferences.getDailyTrafficHistory(),
        );
        expect(mergedTraffic.days[todayKey]?.total, 500);
        expect(mergedTraffic.days[yesterdayKey]?.total, 900);

        final mergedTrusted =
            json.decode((await preferences.getTrustedSecurityProfiles())!)
                as Map;
        final trustedEntries = mergedTrusted['entries'] as Map;
        expect(trustedEntries['1'], ['localCode']);
        expect(trustedEntries['2'], ['backupOnly']);
        expect(mergedTrusted['hardened'], ['1', '2']);

        final mergedInsights = SubscriptionInsightsLedger.decode(
          await preferences.getSubscriptionInsights(),
        );
        expect(mergedInsights[1]?.planName, 'Local Plan');
        expect(mergedInsights[2]?.planName, 'Backup Only');

        final mergedPortal = PortalAccountsLedger.decode(
          await preferences.getPortalAccounts(),
        );
        expect(mergedPortal[1]?.email, 'local@example.com');
        expect(mergedPortal[1]?.authToken, 'keep-local-token');
        expect(mergedPortal[2]?.email, 'two@example.com');
        expect(mergedPortal[2]?.authExpired, isTrue);

        expect(await preferences.getCertPins(), {
          'local.test': localPin,
          'backup.test': backupPinOnly,
        });
      },
    );

    test(
      'preserves set singleton blobs on merge and applies them only when unset',
      () async {
        const localDpi = DpiAdvancedConfig(
          decoyDropMode: 'md5',
          rawTcpSplit: true,
        );
        const backupDpi = DpiAdvancedConfig(
          decoyDropMode: 'ipopt',
          fragmentLength: '10-20',
        );
        await preferences.setDpiAdvancedConfig(localDpi);
        await preferences.setTetherPreferredShareMode('rootIptables');

        String? importedHotspot;
        String? importedBank;
        await SmartHubBackupCodec.restoreExtras(
          {
            'v': SmartHubBackupCodec.schemaVersion,
            'dpiAdvancedConfig': backupDpi.toJson(),
            'tetherPreferredShareMode': 'proxyLan',
            'hotspotStateJson': '{"clientLimit":5}',
            'bankPrivacyStateJson': '{"enabled":true}',
          },
          isOverride: false,
          exportHotspotState: () async => '{"clientLimit":9}',
          importHotspotState: (raw) async => importedHotspot = raw,
          exportBankPrivacyState: () async => '{"enabled":false}',
          importBankPrivacyState: (raw) async => importedBank = raw,
        );

        expect(await preferences.getDpiAdvancedConfig(), localDpi);
        expect(await preferences.getTetherPreferredShareMode(), 'rootIptables');
        expect(importedHotspot, isNull);
        expect(importedBank, isNull);

        await preferences.clearPreferences();
        await SmartHubBackupCodec.restoreExtras(
          {
            'v': SmartHubBackupCodec.schemaVersion,
            'dpiAdvancedConfig': backupDpi.toJson(),
            'tetherPreferredShareMode': 'proxyLan',
            'hotspotStateJson': '{"clientLimit":5}',
            'bankPrivacyStateJson': '{"enabled":true}',
          },
          isOverride: false,
          exportHotspotState: () async => '{}',
          importHotspotState: (raw) async => importedHotspot = raw,
          exportBankPrivacyState: () async => '',
          importBankPrivacyState: (raw) async => importedBank = raw,
        );

        expect(await preferences.getDpiAdvancedConfig(), backupDpi);
        expect(await preferences.getTetherPreferredShareMode(), 'proxyLan');
        expect(importedHotspot, '{"clientLimit":5}');
        expect(importedBank, '{"enabled":true}');
      },
    );

    test(
      'preserves legacy flat dailyTrafficHistory map when merging v1 ledger',
      () async {
        final today = DateTime.now();
        final todayKey = dailyTrafficDayKey(today);
        final legacyKey = dailyTrafficDayKey(
          today.subtract(const Duration(days: 2)),
        );
        await preferences.setDailyTrafficHistory(json.encode({legacyKey: 123}));

        final incoming = DailyTrafficLedger(
          days: {
            todayKey: DailyTrafficDay(dayKey: todayKey, up: 100, down: 200),
          },
        ).encode();

        await SmartHubBackupCodec.restoreExtras({
          'v': SmartHubBackupCodec.schemaVersion,
          'dailyTrafficHistory': incoming,
        }, isOverride: false);

        final merged = DailyTrafficLedger.decode(
          await preferences.getDailyTrafficHistory(),
        );
        expect(merged.days[legacyKey]?.total, 123);
        expect(merged.days[todayKey]?.total, 300);
      },
    );

    test('override replaces existing local entries cleanly', () async {
      final localPin = 'a' * 64;
      final backupPin = 'd' * 64;
      await preferences.setCertPins({'local.test': localPin});
      await preferences.setTetherPreferredShareMode('rootIptables');
      String? importedHotspot;

      await SmartHubBackupCodec.restoreExtras(
        {
          'v': SmartHubBackupCodec.schemaVersion,
          'certPins': {'backup.test': backupPin},
          'tetherPreferredShareMode': 'proxyLan',
          'hotspotStateJson': '{"clientLimit":3}',
        },
        isOverride: true,
        exportHotspotState: () async => '{"clientLimit":9}',
        importHotspotState: (raw) async => importedHotspot = raw,
      );

      expect(await preferences.getCertPins(), {'backup.test': backupPin});
      expect(await preferences.getTetherPreferredShareMode(), 'proxyLan');
      expect(importedHotspot, '{"clientLimit":3}');
    });
  });
}
