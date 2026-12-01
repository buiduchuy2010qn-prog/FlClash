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

  test(
    'normalizeCarrierFamily and carrier-aware matching support all VN SIMs and MVNOs',
    () {
      expect(normalizeCarrierFamily('Viettel'), 'viettel');
      expect(normalizeCarrierFamily('VinaPhone'), 'vinaphone');
      expect(normalizeCarrierFamily('iTel'), 'vinaphone');
      expect(normalizeCarrierFamily('Wintel'), 'vinaphone');
      expect(normalizeCarrierFamily('MobiFone'), 'mobifone');
      expect(normalizeCarrierFamily('Local'), 'mobifone');
      expect(normalizeCarrierFamily('Saymee'), 'mobifone');
      expect(normalizeCarrierFamily('VNSKY'), 'mobifone');
      expect(normalizeCarrierFamily('FPT'), 'mobifone');
      expect(normalizeCarrierFamily('Vietnamobile'), 'vietnamobile');
      expect(normalizeCarrierFamily('Gmobile'), 'gmobile');

      const multiSimYaml = '''
proxies:
  - name: "VNPT•ULTRA KLVTLT 01⚡"
    type: vmess
    server: 13.33.183.82
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: example.com
  - name: "Viettel TikTok"
    type: vless
    server: 103.2.2.2
    port: 443
    tls: true
    servername: m.tiktok.com
  - name: "Mobi Saymee Local 0đ"
    type: vmess
    server: 103.3.3.3
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: edge.mobi.vn
  - name: "iTel Wintel KLL"
    type: vless
    server: 103.4.4.4
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: ws.example.net
  - name: "Vietnamobile 0đ"
    type: vmess
    server: 103.5.5.5
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: vnm.example.net
''';

      final summary = classifyProfileCarrierNodes(multiSimYaml);
      final available = summary.nodes.map((n) => n.proxyName).toSet();

      expect(
        summary.byCategory[CarrierPlanCategory.genericZeroDong]?.length,
        4,
      );
      expect(
        summary.byCategory[CarrierPlanCategory.tiktok]?.single.carrierFamily,
        'viettel',
      );
      expect(
        summary.nodes
            .firstWhere((n) => n.proxyName == 'Vietnamobile 0đ')
            .carrierFamily,
        'vietnamobile',
      );

      final vnmPick = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const [],
        availableGroupProxyNames: available,
        activeCarrier: 'Vietnamobile',
        delaysByProxyName: const {
          'VNPT•ULTRA KLVTLT 01⚡': 40,
          'Mobi Saymee Local 0đ': 45,
          'Vietnamobile 0đ': 75,
        },
      );
      expect(vnmPick?.proxyName, 'Vietnamobile 0đ');

      final itelKlvtlt = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const [],
        availableGroupProxyNames: available,
        activeCarrier: 'iTel',
        delaysByProxyName: const {
          'VNPT•ULTRA KLVTLT 01⚡': 90,
          'Mobi Saymee Local 0đ': 60,
          'iTel Wintel KLL': 70,
        },
      );
      expect(itelKlvtlt?.proxyName, 'iTel Wintel KLL');

      final vinaHttp80AvoidCrossTikTok = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        activeCarrier: 'VinaPhone',
        delaysByProxyName: const {
          'VNPT•ULTRA KLVTLT 01⚡': 73,
          'Viettel TikTok': 50,
        },
      );
      expect(vinaHttp80AvoidCrossTikTok?.proxyName, 'VNPT•ULTRA KLVTLT 01⚡');

      final saymeePick = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const [],
        availableGroupProxyNames: available,
        activeCarrier: 'Saymee',
        delaysByProxyName: const {
          'VNPT•ULTRA KLVTLT 01⚡': 50,
          'Mobi Saymee Local 0đ': 80,
        },
      );
      expect(saymeePick?.proxyName, 'Mobi Saymee Local 0đ');

      final viettelTikTok = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        activeCarrier: 'Viettel',
        delaysByProxyName: const {
          'VNPT•ULTRA KLVTLT 01⚡': 40,
          'Viettel TikTok': 65,
        },
      );
      expect(viettelTikTok?.proxyName, 'Viettel TikTok');
    },
  );

  test(
    'classifies fptplay/spotify/netflix and http80Open picks plain WS/HTTP plan-named nodes',
    () {
      const yaml = '''
proxies:
  - name: "Vina-LQ-WS80"
    type: vmess
    server: 13.33.183.82
    port: 80
    network: ws
    ws-opts:
      headers:
        Host: example.com
  - name: "FPTPlay-01"
    type: vless
    server: 103.1.1.1
    port: 443
    tls: true
    servername: fptplay.vn
  - name: "Spotify-01"
    type: vless
    server: 103.1.1.2
    port: 443
    tls: true
    servername: open.spotify.com
  - name: "Netflix-01"
    type: vless
    server: 103.1.1.3
    port: 443
    tls: true
    servername: www.netflix.com
''';
      final summary = classifyProfileCarrierNodes(yaml);
      expect(
        summary.byCategory[CarrierPlanCategory.fptplay]?.single.proxyName,
        'FPTPlay-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.spotify]?.single.proxyName,
        'Spotify-01',
      );
      expect(
        summary.byCategory[CarrierPlanCategory.netflix]?.single.proxyName,
        'Netflix-01',
      );
      final wsNode = summary.nodes.firstWhere(
        (n) => n.proxyName == 'Vina-LQ-WS80',
      );
      expect(wsNode.category, CarrierPlanCategory.lienquan);
      expect(wsNode.isPlainWsHttp, isTrue);

      final picked = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const [],
        availableGroupProxyNames: summary.nodes.map((n) => n.proxyName).toSet(),
        activeCarrier: 'VinaPhone',
        http80Open: true,
        delaysByProxyName: const {'Vina-LQ-WS80': 42},
      );
      expect(picked?.proxyName, 'Vina-LQ-WS80');
    },
  );
}
