import 'dart:convert';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Essential VN banking/gov bypass helpers', () {
    test('recognizes exact packages and VN prefixes', () {
      expect(isEssentialBypassPackage('com.VCB'), isTrue);
      expect(isEssentialBypassPackage('com.mbmobile'), isTrue);
      expect(isEssentialBypassPackage('vn.com.techcombank.bb.app'), isTrue);
      expect(isEssentialBypassPackage('com.vnid'), isTrue);
      expect(isEssentialBypassPackage('com.mservice.momotransfer'), isTrue);
      expect(isEssentialBypassPackage('vn.gov.custom.portal'), isTrue);
      expect(isEssentialBypassPackage('gov.vn.tax.service'), isTrue);
      expect(isEssentialBypassPackage('com.vnpay.newbank'), isTrue);
      expect(isEssentialBypassPackage('com.google.android.youtube'), isFalse);
    });

    test('applies, counts, and removes bypass in reject & accept modes', () {
      const installed = [
        'com.VCB',
        'com.mbmobile',
        'com.vnpay.bidv',
        'com.example.browser',
      ];
      const base = AccessControlProps(enable: false);

      final applied = applyEssentialAppsBypass(base, installed);
      expect(applied.matchedCount, 3);
      expect(applied.props.enable, isTrue);
      expect(applied.props.mode, AccessControlMode.rejectSelected);
      expect(
        applied.props.rejectList,
        containsAll(['com.VCB', 'com.mbmobile', 'com.vnpay.bidv']),
      );
      expect(countBypassedEssentialApps(applied.props, installed), 3);

      final removed = removeEssentialAppsBypass(applied.props, installed);
      expect(removed.removedCount, 3);
      expect(removed.props.enable, isFalse);
      expect(removed.props.rejectList, isEmpty);

      const acceptMode = AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
        acceptList: ['com.VCB', 'com.example.browser'],
      );
      final acceptApplied = applyEssentialAppsBypass(acceptMode, installed);
      expect(acceptApplied.props.acceptList, ['com.example.browser']);
      expect(countBypassedEssentialApps(acceptApplied.props, installed), 3);

      final acceptRemoved = removeEssentialAppsBypass(
        acceptApplied.props,
        installed,
      );
      expect(acceptRemoved.removedCount, 3);
      expect(
        acceptRemoved.props.acceptList,
        containsAll(['com.VCB', 'com.mbmobile', 'com.vnpay.bidv']),
      );
    });
  });

  group('Subscription alert evaluation and cooldown ledger', () {
    final now = DateTime(2026, 12, 11, 12);

    test(
      'prioritizes expired/exhausted, device limit, low quota, expiring',
      () {
        final expired = SubscriptionInfo(
          total: 1000,
          download: 100,
          expire:
              now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch ~/
              1000,
        );
        expect(
          evaluateSubscriptionAlert(expired, now: now)?.kind,
          SubscriptionAlertKind.expiredOrExhausted,
        );

        const exhausted = SubscriptionInfo(
          total: 1000,
          upload: 400,
          download: 600,
        );
        expect(
          evaluateSubscriptionAlert(exhausted, now: now)?.kind,
          SubscriptionAlertKind.expiredOrExhausted,
        );

        final overLimitMeta = SubscriptionDeviceMeta(
          onlineDevices: 4,
          deviceLimit: 2,
          updatedAt: now,
        );
        final overLimit = evaluateSubscriptionAlert(
          const SubscriptionInfo(total: 1000, download: 100),
          deviceMeta: overLimitMeta,
          now: now,
        );
        expect(overLimit?.kind, SubscriptionAlertKind.deviceLimitExceeded);
        expect(overLimit?.onlineDevices, 4);
        expect(overLimit?.deviceLimit, 2);

        const lowQuota = SubscriptionInfo(total: 1000, download: 930);
        final lowAlert = evaluateSubscriptionAlert(lowQuota, now: now);
        expect(lowAlert?.kind, SubscriptionAlertKind.lowQuota);
        expect(lowAlert?.remainingPercent, 7);

        final expiringSoon = SubscriptionInfo(
          total: 1000,
          download: 100,
          expire:
              now.add(const Duration(hours: 18)).millisecondsSinceEpoch ~/ 1000,
        );
        final expiringAlert = evaluateSubscriptionAlert(expiringSoon, now: now);
        expect(expiringAlert?.kind, SubscriptionAlertKind.expiringSoon);
        expect(expiringAlert?.daysLeft, 1);
        expect(expiringAlert?.hoursLeft, 18);
      },
    );

    test('enforces 24h cooldown but allows priority escalation', () {
      const low = SubscriptionAlert(
        kind: SubscriptionAlertKind.lowQuota,
        remainingPercent: 8,
      );
      const expired = SubscriptionAlert(
        kind: SubscriptionAlertKind.expiredOrExhausted,
      );

      expect(shouldDispatchSubscriptionAlert(null, 1, low, now: now), isTrue);
      final ledger = recordDispatchedSubscriptionAlert(null, 1, low, now: now);

      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          1,
          low,
          now: now.add(const Duration(hours: 2)),
        ),
        isFalse,
      );
      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          1,
          expired,
          now: now.add(const Duration(minutes: 10)),
        ),
        isTrue,
      );
      expect(
        shouldDispatchSubscriptionAlert(
          ledger,
          1,
          low,
          now: now.add(const Duration(hours: 25)),
        ),
        isTrue,
      );
    });
  });

  group(
    'Compat normalizer (v2rayn, wireguard, socks4, Xray JSON, wg.conf)',
    () {
      test('parses wireguard:// and socks4:// share links', () {
        const wgLink =
            'wireguard://priv/Key+123=@1.2.3.4:51820'
            '?publickey=pub%20Key456&address=10.0.0.2/32,fd00::2/128'
            '&mtu=1280&reserved=1,2,3#VN-WG';
        expect(isCompatShareLink(wgLink), isTrue);
        final wgRes = decodeCompatShareLine(wgLink);
        expect(wgRes.proxies, hasLength(1));
        expect(wgRes.proxies.first['type'], 'wireguard');
        expect(wgRes.proxies.first['name'], 'VN-WG');
        expect(wgRes.proxies.first['private-key'], 'priv/Key+123=');
        expect(wgRes.proxies.first['public-key'], 'pub+Key456');
        expect(wgRes.proxies.first['ip'], '10.0.0.2/32');
        expect(wgRes.proxies.first['ipv6'], 'fd00::2/128');
        expect(wgRes.proxies.first['mtu'], 1280);
        expect(wgRes.proxies.first['reserved'], [1, 2, 3]);

        const socksLink = 'socks4a://alice:secret@proxy.example.com:1081#S4';
        expect(isCompatShareLink(socksLink), isTrue);
        final socksRes = decodeCompatShareLine(socksLink);
        expect(socksRes.proxies, hasLength(1));
        expect(socksRes.proxies.first['type'], 'socks5');
        expect(socksRes.proxies.first['udp'], isFalse);
        expect(socksRes.proxies.first['username'], 'alice');
        expect(socksRes.proxies.first['password'], 'secret');
      });

      test('parses WireGuard .conf and Xray JSON outbounds', () {
        const wgConf = '''
[Interface]
PrivateKey = PRIVKEY=
Address = 172.16.0.2/32, 2606:4700::2/128
MTU = 1280
Reserved = 10, 20, 30

[Peer]
PublicKey = PUBKEY=
Endpoint = engage.cloudflareclient.com:2408
PersistentKeepalive = 25
''';
        final wgBytes = normalizeCompatProfileBytes(
          Uint8List.fromList(utf8.encode(wgConf)),
        );
        expect(wgBytes, isNotNull);
        final wgYaml = utf8.decode(wgBytes!);
        expect(wgYaml, contains('type: "wireguard"'));
        expect(wgYaml, contains('engage.cloudflareclient.com'));
        expect(wgYaml, contains('persistent-keepalive: 25'));

        final xrayJson = json.encode({
          'outbounds': [
            {'protocol': 'freedom', 'tag': 'direct'},
            {
              'protocol': 'vless',
              'tag': 'SG-Reality',
              'settings': {
                'vnext': [
                  {
                    'address': '1.2.3.4',
                    'port': 443,
                    'users': [
                      {'id': '11111111-1111-1111-1111-111111111111'},
                    ],
                  },
                ],
              },
              'streamSettings': {
                'network': 'ws',
                'security': 'reality',
                'realitySettings': {
                  'serverName': 'm.tiktok.com',
                  'publicKey': 'PUB123',
                  'shortId': 'ab12',
                },
                'wsSettings': {'path': '/ws', 'host': 'm.tiktok.com'},
              },
            },
          ],
        });
        final xrayProxies = parseXrayJsonOutbounds(xrayJson);
        expect(xrayProxies, hasLength(1));
        expect(xrayProxies.first['name'], 'SG-Reality');
        expect(xrayProxies.first['type'], 'vless');
        expect(xrayProxies.first['servername'], 'm.tiktok.com');
        expect(
          (xrayProxies.first['reality-opts'] as Map)['public-key'],
          'PUB123',
        );
        expect((xrayProxies.first['ws-opts'] as Map)['path'], '/ws');

        final v2rayn = 'v2rayn://${base64Url.encode(utf8.encode(xrayJson))}';
        final wrapped = decodeCompatShareLine(v2rayn);
        expect(wrapped.proxies, hasLength(1));
        expect(wrapped.proxies.first['name'], 'SG-Reality');

        final malformedFragJson = json.encode({
          'outbounds': [
            {
              'protocol': 'shadowsocks',
              'settings': {
                'servers': [
                  {
                    'address': '1.2.3.4',
                    'port': 8388,
                    'method': 'aes-128-gcm',
                    'password': 'pw',
                  },
                ],
              },
            },
          ],
        });
        final malformedWrapped = decodeCompatShareLine(
          'v2rayn://${base64Url.encode(utf8.encode(malformedFragJson))}#100%_VN%2',
        );
        expect(malformedWrapped.proxies, hasLength(1));
        expect(malformedWrapped.proxies.first['name'], 'shadowsocks-1');

        final wgNoName = base64Url.encode(
          utf8.encode(
            '[Interface]\nPrivateKey = privkey\nAddress = 10.0.0.2/32\n'
            '[Peer]\nPublicKey = pubkey\nEndpoint = 1.2.3.4:51820\n',
          ),
        );
        final wgMalformedFrag = decodeCompatShareLine(
          'v2rayn://$wgNoName#100%_VN%2',
        );
        expect(wgMalformedFrag.proxies, hasLength(1));
        expect(wgMalformedFrag.proxies.first['name'], isNotEmpty);

        final innerVless = base64.encode(
          utf8.encode('vless://uuid@example.com:443#Node1'),
        );
        final innerWrap = decodeCompatShareLine('v2rayn://$innerVless');
        expect(innerWrap.proxies, isEmpty);
        expect(innerWrap.innerLinks, ['vless://uuid@example.com:443#Node1']);

        const clashYaml = 'proxies:\n  - name: A\n    type: ss\n';
        expect(
          normalizeCompatProfileBytes(
            Uint8List.fromList(utf8.encode(clashYaml)),
          ),
          isNull,
        );
      });

      test('maskIfHidden and parseCloudflareTrace work as expected', () {
        expect(maskIfHidden('1.2.3.4', hideIp: true), maskedSensitiveValue);
        expect(maskIfHidden('1.2.3.4', hideIp: false), '1.2.3.4');
        final trace = parseCloudflareTrace('ip=1.2.3.4\nloc=VN\ncolo=SGN\n');
        expect(trace['ip'], '1.2.3.4');
        expect(trace['loc'], 'VN');
        expect(trace['colo'], 'SGN');
      });
    },
  );
}
