import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Profile title & device metadata parsing', () {
    test('parseProfileTitleHeader decodes base64: prefix and plain titles', () {
      final encoded = base64.encode(utf8.encode('Vina 0đ VIP'));
      expect(parseProfileTitleHeader('base64:$encoded'), 'Vina 0đ VIP');
      expect(parseProfileTitleHeader('My Sub'), 'My Sub');
      expect(parseProfileTitleHeader('   '), isNull);
    });

    test(
      'parseDeviceMetaFromNodeNames extracts ratio and standalone counts',
      () {
        final ratioMeta = parseDeviceMetaFromNodeNames(const [
          'SG-01',
          'Thiết bị online: 2/5',
        ]);
        expect(ratioMeta, isNotNull);
        expect(ratioMeta!.onlineDevices, 2);
        expect(ratioMeta.deviceLimit, 5);
        expect(ratioMeta.isOverLimit, isFalse);

        final splitMeta = parseDeviceMetaFromNodeNames(const [
          'Online devices: 4',
          'Max devices limit: 3',
        ]);
        expect(splitMeta, isNotNull);
        expect(splitMeta!.onlineDevices, 4);
        expect(splitMeta.deviceLimit, 3);
        expect(splitMeta.isOverLimit, isTrue);
      },
    );

    test(
      'parseSubscriptionDeviceMeta merges headers, userinfo, and payload',
      () {
        final fromHeaders = parseSubscriptionDeviceMeta(
          headers: const {
            'X-Online-Devices': ['2'],
            'X-Device-Limit': ['5'],
            'profile-web-page-url': ['https://panel.example.com/user'],
          },
        );
        expect(fromHeaders, isNotNull);
        expect(fromHeaders!.onlineDevices, 2);
        expect(fromHeaders.deviceLimit, 5);
        expect(fromHeaders.portalUrl, 'https://panel.example.com/user');
        expect(fromHeaders.source, DeviceMetaSource.header);

        const yamlPayload =
            'proxies:\n  - name: "Thiết bị: 3/4"\n    type: ss\n';
        final fromPayload = parseSubscriptionDeviceMeta(
          payloadBytes: utf8.encode(yamlPayload),
        );
        expect(fromPayload, isNotNull);
        expect(fromPayload!.onlineDevices, 3);
        expect(fromPayload.deviceLimit, 4);
        expect(fromPayload.source, DeviceMetaSource.payload);
      },
    );
  });

  group('Session footprint & connection health scoring', () {
    final now = DateTime(2026, 12, 11, 12, 0, 30);

    TrackerInfo conn({
      required int id,
      required String leaf,
      String process = '',
      String host = 'example.com',
      int up = 100,
      int down = 500,
      int ageSeconds = 5,
    }) => TrackerInfo(
      id: id,
      upload: up,
      download: down,
      start: now.subtract(Duration(seconds: ageSeconds)),
      metadata: Metadata(process: process, host: host),
      chains: [leaf, 'Proxy'],
      rule: 'MATCH',
      rulePayload: '',
    );

    test('analyzeSessionFootprint tracks active nodes, stalls, top 3 apps', () {
      final fp = analyzeSessionFootprint([
        conn(id: 1, leaf: 'DIRECT', process: 'local', up: 100, down: 9000),
        conn(id: 2, leaf: 'SG-01', process: 'chrome', up: 100, down: 4000),
        conn(id: 3, leaf: 'SG-01', process: 'chrome', up: 100, down: 1000),
        conn(
          id: 4,
          leaf: 'JP-02',
          process: 'tiktok',
          up: 1024,
          down: 0,
          ageSeconds: 20,
        ),
        conn(id: 5, leaf: 'SG-01', host: 'api.zalo.me', up: 50, down: 200),
        conn(id: 6, leaf: 'SG-01', host: 'tiny.host', up: 10, down: 10),
      ], now: now);

      expect(fp.totalConnections, 6);
      expect(fp.proxiedConnections, 5);
      expect(fp.activeProxyNodes, ['JP-02', 'SG-01']);
      expect(fp.activeNodeCount, 2);
      expect(fp.isSingleNodeSafe, isFalse);
      expect(fp.stalledConnections, 1);
      expect(fp.topConsumers, hasLength(3));
      expect(fp.topConsumers.first.label, 'local');
      expect(fp.topConsumers[1].label, 'chrome');
      expect(fp.topConsumers[1].activeStreams, 2);
    });

    test(
      'evaluateConnectionHealth grades stopped, excellent, and degraded',
      () {
        final stopped = evaluateConnectionHealth(
          isRunning: false,
          suspended: false,
          activeDelayMs: null,
          dns: baselineDns,
          ipv6Enabled: false,
          isMobile: true,
          footprint: null,
        );
        expect(stopped.score, 0);
        expect(stopped.grade, HealthGrade.stopped);
        expect(stopped.encryptedDns, isTrue);

        final excellent = evaluateConnectionHealth(
          isRunning: true,
          suspended: false,
          activeDelayMs: 65,
          dns: baselineDns,
          ipv6Enabled: false,
          isMobile: true,
          footprint: const SessionFootprint(activeProxyNodes: ['SG-01']),
        );
        expect(excellent.score, 100);
        expect(excellent.grade, HealthGrade.excellent);
        expect(excellent.singleNodeSafe, isTrue);
        expect(excellent.ipv6Safe, isTrue);

        final attention = evaluateConnectionHealth(
          isRunning: true,
          suspended: true,
          activeDelayMs: -1,
          dns: const Dns(enable: false),
          ipv6Enabled: true,
          isMobile: true,
          footprint: const SessionFootprint(
            activeProxyNodes: ['SG-01', 'US-02'],
          ),
        );
        expect(attention.score, lessThan(60));
        expect(attention.grade, HealthGrade.attention);
        expect(attention.encryptedDns, isFalse);
        expect(attention.singleNodeSafe, isFalse);
        expect(attention.ipv6Safe, isFalse);
      },
    );
  });
}
