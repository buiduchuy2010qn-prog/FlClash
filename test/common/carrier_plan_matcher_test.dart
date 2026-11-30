import 'package:fl_clash/common/carrier_plan_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sampleYaml = '''
proxies:
  - name: "Dung lượng: 500GB"
    type: vless
    server: 127.0.0.1
    port: 443
  - name: "VN-LQ-01"
    type: vless
    server: 103.1.2.3
    port: 443
    tls: true
    servername: dl.ops.kgvn.garenanow.com
  - name: "VN-TT-01"
    type: vmess
    server: 103.4.5.6
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: m.tiktok.com
  - name: "VN-TT-02"
    type: vless
    server: 103.4.5.7
    port: 443
    tls: true
    servername: v16-webapp.tiktok.com
  - name: "VN-YT-01"
    type: trojan
    server: 103.7.8.9
    port: 443
    sni: googlevideo.com
  - name: "VN-FB-01"
    type: vless
    server: 103.1.1.1
    port: 443
    tls: true
    servername: m.facebook.com
  - name: "VN-Zalo-01"
    type: vless
    server: 103.1.1.2
    port: 443
    tls: true
    servername: zalo.me
  - name: "VN-TV360-01"
    type: vless
    server: 103.1.1.3
    port: 443
    tls: true
    servername: tv360.vn
  - name: "VN-MyTV-01"
    type: vless
    server: 103.1.1.4
    port: 443
    tls: true
    servername: mytv.com.vn
  - name: "VN-VieON-01"
    type: vless
    server: 103.1.1.5
    port: 443
    tls: true
    servername: vieon.vn
  - name: "VN-0d-WS"
    type: vmess
    server: 103.9.9.9
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: speedtest.net
  - name: "SG-Standard"
    type: vless
    server: sg.example.net
    port: 443
    tls: true
    servername: sg.example.net
''';

  test(
    'classifyProfileCarrierNodes categorizes all carrier zero-rating nodes and skips info banners',
    () {
      final summary = classifyProfileCarrierNodes(sampleYaml);

      expect(
        summary.nodes.any((n) => n.proxyName.contains('Dung lượng')),
        isFalse,
      );
      expect(
        summary.byCategory[CarrierPlanCategory.lienquan]?.single.proxyName,
        'VN-LQ-01',
      );
      expect(summary.byCategory[CarrierPlanCategory.tiktok]?.length, 2);
      expect(
        summary.byCategory[CarrierPlanCategory.youtube]?.single.proxyName,
        'VN-YT-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.facebook]?.single.proxyName,
        'VN-FB-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.zalo]?.single.proxyName,
        'VN-Zalo-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.tv360]?.single.proxyName,
        'VN-TV360-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.mytv]?.single.proxyName,
        'VN-MyTV-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.vieon]?.single.proxyName,
        'VN-VieON-01',
      );
      expect(
        summary
            .byCategory[CarrierPlanCategory.genericZeroDong]
            ?.single
            .proxyName,
        'VN-0d-WS',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.standard]?.single.proxyName,
        'SG-Standard',
      );
    },
  );

  test(
    'pickBestMatchingCarrierNode picks lowest-latency matching node and falls back to generic zero-rated',
    () {
      final summary = classifyProfileCarrierNodes(sampleYaml);
      final available = summary.nodes.map((n) => n.proxyName).toSet();

      final bestTikTok = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        delaysByProxyName: const {'VN-TT-01': 180, 'VN-TT-02': 75},
      );
      expect(bestTikTok?.proxyName, 'VN-TT-02');

      final fallback = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const [],
        availableGroupProxyNames: const {'VN-0d-WS', 'SG-Standard'},
      );
      expect(fallback?.proxyName, 'VN-0d-WS');

      final candidates = listCandidateCarrierNodes(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
      );
      expect(candidates.primary.map((n) => n.proxyName).toList(), [
        'VN-TT-01',
        'VN-TT-02',
      ]);
      expect(candidates.fallback.map((n) => n.proxyName).toList(), [
        'VN-0d-WS',
      ]);

      final aliveFallback = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        delaysByProxyName: const {
          'VN-TT-01': -1,
          'VN-TT-02': -1,
          'VN-0d-WS': 80,
        },
      );
      expect(aliveFallback?.proxyName, 'VN-0d-WS');
    },
  );
}
