import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/speedtest_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'buildAdBlockRules produces unique REJECT DOMAIN-SUFFIX rules without touching critical apps',
    () {
      final rules = buildAdBlockRules();
      expect(rules.length, greaterThanOrEqualTo(50));
      expect(
        adBlockDomainSuffixes.toSet().length,
        adBlockDomainSuffixes.length,
      );
      for (final rule in rules) {
        expect(rule.ruleAction, RuleAction.DOMAIN_SUFFIX);
        expect(rule.ruleTarget, RuleTarget.REJECT.value);
        expect(rule.content, isNotNull);
      }

      expect(isBlockedByAdBlock('doubleclick.net'), isTrue);
      expect(isBlockedByAdBlock('pagead2.googlesyndication.com'), isTrue);
      expect(isBlockedByAdBlock('ads.tiktok.com'), isTrue);
      expect(isBlockedByAdBlock('admicro.vn'), isTrue);

      expect(isBlockedByAdBlock('zalo.me'), isFalse);
      expect(isBlockedByAdBlock('youtube.com'), isFalse);
      expect(isBlockedByAdBlock('vietcombank.com.vn'), isFalse);
      expect(isBlockedByAdBlock('techcombank.com.vn'), isFalse);
      expect(isBlockedByAdBlock('momo.vn'), isFalse);
      expect(isBlockedByAdBlock('tiktok.com'), isFalse);
      expect(isBlockedByAdBlock('onesignal.com'), isFalse);
    },
  );

  test(
    'ProxySpeedtestResult parses JSON and ranks clean higher Mbps nodes first',
    () {
      final fast = ProxySpeedtestResult.fromJson({
        'name': 'HK-1',
        'delayMs': 45,
        'bytes': 1048576,
        'durationMs': 250,
        'speedBps': 4194304,
        'quarantined': false,
      });
      final quarantinedFast = ProxySpeedtestResult.fromJson({
        'name': 'SG-Q',
        'delayMs': 20,
        'bytes': 1048576,
        'durationMs': 100,
        'speedBps': 10485760,
        'quarantined': true,
      });
      final slower = ProxySpeedtestResult.fromJson({
        'name': 'JP-2',
        'delayMs': 80,
        'bytes': 1048576,
        'durationMs': 1000,
        'speedBps': 1048576,
        'quarantined': false,
      });
      final failed = ProxySpeedtestResult.fromJson({
        'name': 'US-Dead',
        'error': 'timeout',
      });

      expect(fast.ok, isTrue);
      expect(fast.mbps, closeTo(33.55, 0.1));
      expect(failed.ok, isFalse);

      final sorted = [failed, quarantinedFast, slower, fast]
        ..sort(ProxySpeedtestResult.compareByQuality);
      expect(sorted.map((e) => e.name).toList(), [
        'HK-1',
        'JP-2',
        'SG-Q',
        'US-Dead',
      ]);
    },
  );

  test(
    'SmartHubBackupCodec round-trips preferences and optional hotspot JSON',
    () async {
      SharedPreferences.setMockInitialValues({});
      await preferences.rebind();
      await preferences.setAdBlockShield(true);
      await preferences.setAutoVpnTrustedWifiOnly(true);
      await preferences.setAutoVpnOnUntrustedWifi(true);
      await preferences.setSpeedBoostPreset(true);
      await preferences.setAutoFailover(true);
      await preferences.setCoreMemoryMode('low');
      await preferences.setMobileDelayTestConcurrency(10);
      await preferences.setPrivacyScreenShield(true);
      await preferences.setOptimize4gSnapshot('{"clash":{"mode":"rule"}}');
      await preferences.setSpeedBoostSnapshot(
        '{"clash":{"tun":{"enable":false}}}',
      );
      await preferences.setCustomSniOverride('m.tiktok.com');

      final exported = await SmartHubBackupCodec.exportExtras(
        exportHotspotState: () async =>
            '{"rules":{"aa:bb:cc:dd:ee:01":{"nickname":"Guest"}}}',
        exportBankPrivacyState: () async =>
            '{"v":1,"stealthMode":"debug_only","autoRestoreMinutes":10,"customSafeApps":["com.example.bank"]}',
      );
      expect(exported['v'], SmartHubBackupCodec.schemaVersion);
      expect(exported['adBlockShield'], isTrue);
      expect(exported['autoVpnTrustedWifiOnly'], isTrue);
      expect(exported['autoVpnOnUntrustedWifi'], isTrue);
      expect(exported['speedBoostPreset'], isTrue);
      expect(exported['autoFailover'], isTrue);
      expect(exported['coreMemoryMode'], 'low');
      expect(exported['mobileDelayTestConcurrency'], 10);
      expect(exported['privacyScreenShield'], isTrue);
      expect(exported['optimize4gSnapshot'], '{"clash":{"mode":"rule"}}');
      expect(
        exported['speedBoostSnapshot'],
        '{"clash":{"tun":{"enable":false}}}',
      );
      expect(exported['customSniOverride'], 'm.tiktok.com');
      expect(exported['hotspotStateJson'], contains('Guest'));
      expect(exported['bankPrivacyStateJson'], contains('com.example.bank'));

      SharedPreferences.setMockInitialValues({});
      await preferences.rebind();
      String? importedHotspot;
      String? importedBankPrivacy;
      await SmartHubBackupCodec.restoreExtras(
        exported,
        importHotspotState: (raw) async {
          importedHotspot = raw;
        },
        importBankPrivacyState: (raw) async {
          importedBankPrivacy = raw;
        },
      );
      expect(await preferences.getAdBlockShield(), isTrue);
      expect(await preferences.getAutoVpnTrustedWifiOnly(), isTrue);
      expect(await preferences.getAutoVpnOnUntrustedWifi(), isTrue);
      expect(await preferences.getSpeedBoostPreset(), isTrue);
      expect(await preferences.getAutoFailover(), isTrue);
      expect(await preferences.getCoreMemoryMode(), 'low');
      expect(await preferences.getMobileDelayTestConcurrency(), 10);
      expect(await preferences.getPrivacyScreenShield(), isTrue);
      expect(
        await preferences.getOptimize4gSnapshot(),
        '{"clash":{"mode":"rule"}}',
      );
      expect(
        await preferences.getSpeedBoostSnapshot(),
        '{"clash":{"tun":{"enable":false}}}',
      );
      expect(await preferences.getCustomSniOverride(), 'm.tiktok.com');
      expect(importedHotspot, contains('Guest'));
      expect(importedBankPrivacy, contains('com.example.bank'));

      // Invalid values are ignored and absent snapshots in v2 clear stale ones.
      await SmartHubBackupCodec.restoreExtras({
        'v': 2,
        'coreMemoryMode': 'invalid_mode',
        'mobileDelayTestConcurrency': 999,
      });
      expect(await preferences.getCoreMemoryMode(), 'low');
      expect(await preferences.getMobileDelayTestConcurrency(), 10);
      expect(await preferences.getOptimize4gSnapshot(), isNull);
      expect(await preferences.getSpeedBoostSnapshot(), isNull);
    },
  );

  test('ShizukuTetherStatus parses automationConfig from native map', () {
    final status = ShizukuTetherStatus.fromMap({
      'state': 'active',
      'active': true,
      'wifiHotspotActive': true,
      'autoShareOnVpn': false,
      'includeUsb': false,
      'lastError': '',
      'automationConfig': {
        'notifyNewClient': false,
        'guestTimeLimitMinutes': 60,
        'guestDataLimitMb': 500,
        'warnAt80Percent': true,
        'batteryGuardPercent': 20,
        'sleepTimerEndMs': 0,
        'idleAutoStopMinutes': 15,
      },
    });
    expect(status.automationConfig.notifyNewClient, isFalse);
    expect(status.automationConfig.guestTimeLimitMinutes, 60);
    expect(status.automationConfig.guestDataLimitMb, 500);
    expect(status.automationConfig.batteryGuardPercent, 20);
    expect(status.automationConfig.idleAutoStopMinutes, 15);
  });

  test(
    'selectSpeedtestCandidates picks lowest-latency alive nodes and puts active node first when unmeasured',
    () {
      const testUrl = 'https://www.gstatic.com/generate_204';
      final nodes = [
        for (var i = 0; i < 8; i++) Proxy(name: 'Node-$i', type: 'ss'),
      ];
      final group = Group(
        type: GroupType.Selector,
        name: 'Proxy',
        all: nodes,
        testUrl: testUrl,
      );

      final unmeasured = selectSpeedtestCandidates(
        group: group,
        groups: [group],
        selectedMap: const {'Proxy': 'Node-6'},
        delayMap: const {},
        testUrl: testUrl,
        currentProxyName: 'Node-6',
        limit: 5,
      );
      expect(unmeasured.map((p) => p.name).toList(), [
        'Node-6',
        'Node-0',
        'Node-1',
        'Node-2',
        'Node-3',
      ]);

      final measured = selectSpeedtestCandidates(
        group: group,
        groups: [group],
        selectedMap: const {'Proxy': 'Node-0'},
        delayMap: const {
          testUrl: {
            'Node-0': -1,
            'Node-1': 380,
            'Node-2': 95,
            'Node-4': 160,
            'Node-5': 45,
            'Node-7': 210,
          },
        },
        testUrl: testUrl,
        currentProxyName: 'Node-0',
        limit: 5,
      );
      expect(measured.map((p) => p.name).toList(), [
        'Node-5',
        'Node-2',
        'Node-4',
        'Node-7',
        'Node-1',
      ]);
    },
  );
}
