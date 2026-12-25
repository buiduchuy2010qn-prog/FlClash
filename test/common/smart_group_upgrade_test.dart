import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('upgradeProxyGroupsToSmart', () {
    Map<String, dynamic> sampleConfig() => {
      'proxies': [
        {
          'name': 'Hạn sử dụng: 2027-01-01',
          'type': 'vless',
          'server': '1.2.3.4',
        },
        {'name': 'Node A', 'type': 'vless', 'server': '10.1.0.1'},
        {'name': 'Node B', 'type': 'vless', 'server': '10.2.0.1'},
        {'name': 'Dummy Local', 'type': 'vless', 'server': '127.0.0.1'},
      ],
      'proxy-groups': [
        {
          'name': 'Manual',
          'type': 'select',
          'proxies': ['Auto', 'Node A', 'Node B'],
        },
        {
          'name': 'Auto',
          'type': 'url-test',
          'url': 'https://www.gstatic.com/generate_204',
          'interval': 300,
          'proxies': [
            'Hạn sử dụng: 2027-01-01',
            'Dummy Local',
            'Node A',
            'Node B',
          ],
        },
        {
          'name': 'Failover',
          'type': 'fallback',
          'proxies': ['Node A', 'Node B'],
        },
        {
          'name': 'Single',
          'type': 'url-test',
          'proxies': ['Node A'],
        },
      ],
    };

    test('upgrades url-test and fallback to smart and strips dummy nodes', () {
      final res = upgradeProxyGroupsToSmart(
        sampleConfig(),
        enabled: true,
        singleDeviceGuard: false,
      );
      expect(res.changed, isTrue);
      expect(res.upgradedCount, 2);
      expect(res.strippedDummyCount, 2);

      final groups = (res.config['proxy-groups'] as List).cast<Map>();
      expect(groups[0]['type'], 'select');
      expect(groups[1]['type'], 'smart');
      expect(groups[1]['proxies'], ['Node A', 'Node B']);
      expect(groups[2]['type'], 'smart');
      expect(groups[3]['type'], 'url-test');
    });

    test('is strictly bypassed when singleDeviceGuard is true', () {
      final cfg = sampleConfig();
      final res = upgradeProxyGroupsToSmart(
        cfg,
        enabled: true,
        singleDeviceGuard: true,
      );
      expect(res.changed, isFalse);
      expect(identical(res.config, cfg), isTrue);
    });

    test('is bypassed when disabled', () {
      final cfg = sampleConfig();
      final res = upgradeProxyGroupsToSmart(
        cfg,
        enabled: false,
        singleDeviceGuard: false,
      );
      expect(res.changed, isFalse);
    });

    test(
      'skips 100% dummy groups and does not count stripped dummies for non-upgraded groups',
      () {
        final cfg = <String, dynamic>{
          'proxies': [
            {
              'name': 'Hạn sử dụng: 2027-01-01',
              'type': 'vless',
              'server': '1.2.3.4',
            },
            {'name': 'Dummy Local', 'type': 'vless', 'server': '127.0.0.1'},
            {'name': 'Node A', 'type': 'vless', 'server': '10.1.0.1'},
          ],
          'proxy-groups': [
            {
              'name': 'OnlyDummies',
              'type': 'url-test',
              'proxies': ['Hạn sử dụng: 2027-01-01', 'Dummy Local'],
            },
            {
              'name': 'OneRealOneDummy',
              'type': 'fallback',
              'proxies': ['Hạn sử dụng: 2027-01-01', 'Node A'],
            },
          ],
        };
        final res = upgradeProxyGroupsToSmart(
          cfg,
          enabled: true,
          singleDeviceGuard: false,
        );
        expect(res.changed, isFalse);
        expect(res.upgradedCount, 0);
        expect(res.strippedDummyCount, 0);
        final groups = (res.config['proxy-groups'] as List).cast<Map>();
        expect(groups[0]['type'], 'url-test');
        expect(groups[1]['type'], 'fallback');
      },
    );

    test(
      'upgrades provider-backed group whose static proxies are all dummy nodes and strips proxies',
      () {
        final cfg = <String, dynamic>{
          'proxies': [
            {
              'name': 'Hạn sử dụng: 2027-01-01',
              'type': 'vless',
              'server': '1.2.3.4',
            },
          ],
          'proxy-groups': [
            {
              'name': 'ProviderOnlyAfterStrip',
              'type': 'url-test',
              'proxies': ['Hạn sử dụng: 2027-01-01'],
              'use': ['main-provider'],
            },
          ],
        };
        final res = upgradeProxyGroupsToSmart(
          cfg,
          enabled: true,
          singleDeviceGuard: false,
        );
        expect(res.changed, isTrue);
        expect(res.upgradedCount, 1);
        expect(res.strippedDummyCount, 1);
        final group = (res.config['proxy-groups'] as List).single as Map;
        expect(group['type'], 'smart');
        expect(group.containsKey('proxies'), isFalse);
        expect(group['use'], ['main-provider']);
      },
    );

    test(
      'strips example.com and port<=1 dummy nodes matching Rust flclash_transform',
      () {
        final raw = <String, dynamic>{
          'proxies': [
            {
              'name': 'Info-Example',
              'type': 'vless',
              'server': 'example.com',
              'port': 443,
            },
            {
              'name': 'Info-Port1',
              'type': 'vless',
              'server': 'info.vendor.net',
              'port': 1,
            },
            {'name': 'VN-1', 'type': 'vless', 'server': '1.1.1.1', 'port': 443},
            {'name': 'SG-1', 'type': 'vless', 'server': '2.2.2.2', 'port': 443},
          ],
          'proxy-groups': [
            {
              'name': 'Auto',
              'type': 'url-test',
              'proxies': ['Info-Example', 'Info-Port1', 'VN-1', 'SG-1'],
            },
          ],
        };
        final res = upgradeProxyGroupsToSmart(
          raw,
          enabled: true,
          singleDeviceGuard: false,
        );
        expect(res.changed, isTrue);
        expect(res.upgradedCount, 1);
        expect(res.strippedDummyCount, 2);
        final group = (res.config['proxy-groups'] as List).single as Map;
        expect(group['type'], 'smart');
        expect(group['proxies'], ['VN-1', 'SG-1']);
      },
    );
  });
}
