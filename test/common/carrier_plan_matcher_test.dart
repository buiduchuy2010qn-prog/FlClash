import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';

const _sampleYaml = '''
proxies:
  - name: "Traffic: 120 GB"
    type: ss
    server: 1.2.3.4
    port: 443
  - name: "Local Loopback"
    type: ss
    server: 127.0.0.1
    port: 443
  - name: "SG Standard"
    type: vless
    server: sg.example.net
    port: 443
    tls: true
    servername: sg.example.net
  - name: "VN Viettel TikTok Fast"
    type: vmess
    server: edge1.example.net
    port: 443
    tls: true
    servername: m.tiktok.com
  - name: "VN Vina TikTok Backup"
    type: vmess
    server: edge2.example.net
    port: 443
    tls: true
    servername: m.tiktok.com
  - name: "VN LQ Gaming"
    type: trojan
    server: lq.example.net
    port: 443
    sni: kgvn.garenanow.com
  - name: "WS Plain Tunnel"
    type: vmess
    server: ws.example.net
    port: 80
    tls: false
    network: ws
    ws-opts:
      headers:
        Host: cdn.custom.example
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    loadAppLocalizations(const Locale('en'));
  });

  setUp(() async {
    await mockPreferences();
  });

  group('CarrierPlanMatcher', () {
    test('normalizes Vietnamese carriers and MVNO families', () {
      expect(normalizeCarrierFamily('Viettel 5G'), 'viettel');
      expect(normalizeCarrierFamily('VTL'), 'viettel');
      expect(normalizeCarrierFamily('Wintel'), 'vinaphone');
      expect(normalizeCarrierFamily('iTel Telecom'), 'vinaphone');
      expect(normalizeCarrierFamily('Saymee'), 'mobifone');
      expect(normalizeCarrierFamily('MyLocal'), 'mobifone');
      expect(normalizeCarrierFamily('Vietnamobile'), 'vietnamobile');
      expect(normalizeCarrierFamily('Gmobile'), 'gmobile');
      expect(normalizeCarrierFamily('Unknown ISP'), '');
    });

    test('classifies nodes, filters banners/loopback, and picks best', () {
      final summary = classifyProfileCarrierNodes(_sampleYaml);
      expect(summary.nodes.map((n) => n.proxyName), [
        'SG Standard',
        'VN Viettel TikTok Fast',
        'VN Vina TikTok Backup',
        'VN LQ Gaming',
        'WS Plain Tunnel',
      ]);
      expect(summary.carrierPlanCount, 4);
      expect(summary.byCategory[CarrierPlanCategory.tiktok]?.length, 2);
      expect(
        summary.byCategory[CarrierPlanCategory.lienquan]?.single.proxyName,
        'VN LQ Gaming',
      );
      expect(
        summary
            .byCategory[CarrierPlanCategory.genericCarrier]
            ?.single
            .isPlainWsHttp,
        isTrue,
      );

      final available = summary.nodes.map((n) => n.proxyName).toSet();
      final candidates = listCandidateCarrierNodes(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        activeCarrier: 'Viettel',
      );
      expect(candidates.primary.map((n) => n.proxyName), [
        'VN Viettel TikTok Fast',
      ]);
      expect(
        candidates.fallback.map((n) => n.proxyName),
        contains('VN Vina TikTok Backup'),
      );

      final best = pickBestMatchingCarrierNode(
        summary: summary,
        activePlanIds: const ['tiktok'],
        availableGroupProxyNames: available,
        activeCarrier: 'Viettel',
        delaysByProxyName: const {
          'VN Viettel TikTok Fast': 48,
          'VN Vina TikTok Backup': 15,
        },
      );
      expect(best?.proxyName, 'VN Viettel TikTok Fast');
    });

    test(
      'prioritizes decoy TLS when http80Open is false and plain WS when true',
      () {
        const mixedYaml = '''
proxies:
  - name: "VN Plain 80"
    type: vless
    server: node80.example.net
    port: 80
    tls: false
    network: ws
    ws-opts:
      headers:
        Host: zero.example.net
  - name: "VN Decoy TLS"
    type: vless
    server: free.example.net
    port: 443
    tls: true
    servername: node.example.net
    decoy-opts:
      sni: tv360.vn
      method: hello
''';
        final summary = classifyProfileCarrierNodes(mixedYaml);
        final available = summary.nodes.map((n) => n.proxyName).toSet();

        final viettelMode = listCandidateCarrierNodes(
          summary: summary,
          activePlanIds: const [],
          availableGroupProxyNames: available,
          activeCarrier: 'Viettel',
          http80Open: false,
        );
        expect(viettelMode.primary.first.proxyName, 'VN Decoy TLS');
        expect(viettelMode.primary.first.hasDecoy, isTrue);

        final vinaHttp80Mode = listCandidateCarrierNodes(
          summary: summary,
          activePlanIds: const [],
          availableGroupProxyNames: available,
          activeCarrier: 'VinaPhone',
          http80Open: true,
        );
        expect(vinaHttp80Mode.primary.first.proxyName, 'VN Plain 80');
      },
    );
  });

  group('parseWindowsHotspotJson', () {
    test('parses active hotspot payload with clients and noise lines', () {
      const raw = '''
WARNING: harmless banner
{"supported":true,"active":true,"state":"On","ssid":"FlClash-PC","clientCount":2,"maxClients":8,"clients":[{"ip":"192.168.137.10","mac":"aa:bb:cc:dd:ee:01","hostname":"Phone"},{"ip":"192.168.137.11","mac":"AA:BB:CC:DD:EE:02","hostname":""}],"error":""}
''';
      final status = parseWindowsHotspotJson(raw);
      expect(status.supported, isTrue);
      expect(status.active, isTrue);
      expect(status.ssid, 'FlClash-PC');
      expect(status.clientCount, 2);
      expect(status.maxClients, 8);
      expect(status.clients, hasLength(2));
      expect(status.clients.first.displayName, 'Phone');
      expect(status.clients.last.displayName, '192.168.137.11');
      expect(status.clients.last.mac, 'aa:bb:cc:dd:ee:02');
    });

    test('returns unsupported on invalid or empty output', () {
      final invalid = parseWindowsHotspotJson('not json');
      expect(invalid.supported, isFalse);
      expect(invalid.active, isFalse);
      expect(invalid.error, 'not json');
    });
  });

  group('SmartProxyController', () {
    test('switches to carrier node on 4G and restores Wi-Fi node', () async {
      final switches = <(String, String)>[];
      var selected = 'SG Standard';
      const profile = Profile(
        id: 7,
        label: 'Carrier Test',
        autoUpdateDuration: Duration.zero,
      );

      late ProviderContainer container;
      container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          smartProxyControllerProvider.overrideWith(
            () => SmartProxyController(
              isAndroidOverride: true,
              yamlLoader: (_) async => _sampleYaml,
              carrierProber: () async => const CarrierPlanProbeResult(
                ok: true,
                state: 'plan_hosts_reachable',
                carrier: 'Viettel',
                hasGeneralData: false,
                cellularValidated: false,
                detectedPlans: [
                  DetectedCarrierPlan(
                    id: 'tiktok',
                    host: 'm.tiktok.com',
                    reachable: true,
                    latencyMs: 32,
                    protocol: 'TLS',
                  ),
                ],
              ),
              delayTester: (proxies, url) async {
                final resolvedUrl = container.read(realTestUrlProvider(url));
                final delays = container.read(delayDataSourceProvider.notifier);
                for (final proxy in proxies) {
                  delays.setDelay(
                    Delay(
                      name: proxy.name,
                      url: resolvedUrl,
                      value: proxy.name == 'VN Viettel TikTok Fast' ? 35 : -1,
                    ),
                  );
                }
              },
              proxySwitcher: (group, proxy) async {
                switches.add((group, proxy));
                selected = proxy;
                container.read(groupsProvider.notifier).value = [
                  Group(
                    type: GroupType.Selector,
                    name: 'Proxy',
                    now: selected,
                    all: const [
                      Proxy(name: 'SG Standard', type: 'vless'),
                      Proxy(name: 'VN Viettel TikTok Fast', type: 'vmess'),
                      Proxy(name: 'VN Vina TikTok Backup', type: 'vmess'),
                    ],
                  ),
                ];
              },
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(runTimeProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(groupsProvider.notifier).value = [
        Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: selected,
          all: const [
            Proxy(name: 'SG Standard', type: 'vless'),
            Proxy(name: 'VN Viettel TikTok Fast', type: 'vmess'),
            Proxy(name: 'VN Vina TikTok Backup', type: 'vmess'),
          ],
        ),
      ];

      final controller = container.read(smartProxyControllerProvider.notifier);
      // Disabled by default -> no-op.
      expect(await controller.handleNetworkTransition(isWifi: false), isNull);

      container.read(autoSwitchNodeByNetworkProvider.notifier).value = true;
      final cellularPick = await controller.handleNetworkTransition(
        isWifi: false,
      );
      expect(cellularPick, 'VN Viettel TikTok Fast');
      expect(switches, [('Proxy', 'VN Viettel TikTok Fast')]);

      final wifiPick = await controller.handleNetworkTransition(isWifi: true);
      expect(wifiPick, 'SG Standard');
      expect(switches.last, ('Proxy', 'SG Standard'));
      expect(container.read(smartProxyControllerProvider).switchCount, 2);
    });

    test('aborts switch when all carrier candidates are dead', () async {
      final switches = <(String, String)>[];
      const profile = Profile(
        id: 8,
        label: 'Dead Nodes',
        autoUpdateDuration: Duration.zero,
      );
      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          smartProxyControllerProvider.overrideWith(
            () => SmartProxyController(
              isAndroidOverride: true,
              yamlLoader: (_) async => _sampleYaml,
              carrierProber: () async => const CarrierPlanProbeResult(
                ok: true,
                state: 'plan_hosts_reachable',
                carrier: 'Viettel',
                hasGeneralData: false,
                cellularValidated: false,
                detectedPlans: [
                  DetectedCarrierPlan(
                    id: 'tiktok',
                    host: 'm.tiktok.com',
                    reachable: true,
                    latencyMs: 30,
                    protocol: 'TLS',
                  ),
                ],
              ),
              delayTester: (_, _) async {},
              proxySwitcher: (g, p) async => switches.add((g, p)),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      const testUrl = 'https://www.gstatic.com/generate_204';
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(testUrl: testUrl);
      container.read(runTimeProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(autoSwitchNodeByNetworkProvider.notifier).value = true;
      container.read(groupsProvider.notifier).value = const [
        Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: 'SG Standard',
          all: [
            Proxy(name: 'SG Standard', type: 'vless'),
            Proxy(name: 'VN Viettel TikTok Fast', type: 'vmess'),
            Proxy(name: 'VN Vina TikTok Backup', type: 'vmess'),
          ],
        ),
      ];
      container
          .read(delayDataSourceProvider.notifier)
          .setDelay(
            const Delay(
              name: 'VN Viettel TikTok Fast',
              url: testUrl,
              value: delayTimedOutValue,
            ),
          );
      container
          .read(delayDataSourceProvider.notifier)
          .setDelay(
            const Delay(
              name: 'VN Vina TikTok Backup',
              url: testUrl,
              value: delayTimedOutValue,
            ),
          );

      final pick = await container
          .read(smartProxyControllerProvider.notifier)
          .handleNetworkTransition(isWifi: false);
      expect(pick, isNull);
      expect(switches, isEmpty);
      expect(container.read(smartProxyControllerProvider).switchCount, 0);
    });

    test('tests fallback batch when all tested primary nodes fail instead of '
        'picking untested primary #11+ or untested fallback', () async {
      final primaryNames = [
        for (var i = 1; i <= 11; i++) 'VN Viettel TikTok $i',
      ];
      const fallbackName = 'VN Vina TikTok Fallback';
      final yamlBuffer = StringBuffer('proxies:\n')
        ..writeln(
          '  - {name: "SG Standard", type: vless, server: sg.example.net, port: 443, tls: true, servername: sg.example.net}',
        );
      for (final name in primaryNames) {
        yamlBuffer.writeln(
          '  - {name: "$name", type: vmess, server: edge.example.net, port: 443, tls: true, servername: m.tiktok.com}',
        );
      }
      yamlBuffer.writeln(
        '  - {name: "$fallbackName", type: vmess, server: fb.example.net, port: 443, tls: true, servername: m.tiktok.com}',
      );
      final testedBatches = <List<String>>[];
      final switches = <(String, String)>[];
      const profile = Profile(
        id: 9,
        label: 'Fallback Test',
        autoUpdateDuration: Duration.zero,
      );
      final allProxies = [
        const Proxy(name: 'SG Standard', type: 'vless'),
        for (final name in primaryNames) Proxy(name: name, type: 'vmess'),
        const Proxy(name: fallbackName, type: 'vmess'),
      ];
      late ProviderContainer container;
      container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          smartProxyControllerProvider.overrideWith(
            () => SmartProxyController(
              isAndroidOverride: true,
              yamlLoader: (_) async => yamlBuffer.toString(),
              carrierProber: () async => const CarrierPlanProbeResult(
                ok: true,
                state: 'plan_hosts_reachable',
                carrier: 'Viettel',
                hasGeneralData: false,
                cellularValidated: false,
                detectedPlans: [
                  DetectedCarrierPlan(
                    id: 'tiktok',
                    host: 'm.tiktok.com',
                    reachable: true,
                    latencyMs: 30,
                    protocol: 'TLS',
                  ),
                ],
              ),
              delayTester: (proxies, url) async {
                testedBatches.add([for (final p in proxies) p.name]);
                final resolvedUrl = container.read(realTestUrlProvider(url));
                final delays = container.read(delayDataSourceProvider.notifier);
                for (final proxy in proxies) {
                  delays.setDelay(
                    Delay(
                      name: proxy.name,
                      url: resolvedUrl,
                      value: proxy.name == fallbackName
                          ? 42
                          : delayTimedOutValue,
                    ),
                  );
                }
              },
              proxySwitcher: (g, p) async {
                switches.add((g, p));
                container.read(groupsProvider.notifier).value = [
                  Group(
                    type: GroupType.Selector,
                    name: 'Proxy',
                    now: p,
                    all: allProxies,
                  ),
                ];
              },
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(runTimeProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(autoSwitchNodeByNetworkProvider.notifier).value = true;
      container.read(groupsProvider.notifier).value = [
        Group(
          type: GroupType.Selector,
          name: 'Proxy',
          now: 'SG Standard',
          all: allProxies,
        ),
      ];

      final picked = await container
          .read(smartProxyControllerProvider.notifier)
          .handleNetworkTransition(isWifi: false);
      expect(testedBatches, hasLength(2));
      expect(testedBatches.first, hasLength(10));
      expect(testedBatches.first, isNot(contains('VN Viettel TikTok 11')));
      expect(testedBatches.last, [fallbackName]);
      expect(picked, fallbackName);
      expect(switches, [('Proxy', fallbackName)]);
    });

    test(
      'resets isSwitching on superseded transition, honors custom debounce, '
      'updates Wi-Fi fastest state, and reads provider-backed group nodes',
      () async {
        const providerYaml = '''
proxy-providers:
  sub:
    type: http
    url: https://example.com/sub
proxies: []
''';
        const profile = Profile(
          id: 10,
          label: 'Provider Sub',
          autoUpdateDuration: Duration.zero,
        );
        const allProxies = [
          Proxy(name: 'SG Standard', type: 'vless'),
          Proxy(name: 'VN Viettel TikTok', type: 'vmess'),
        ];
        var yamlCalls = 0;
        final firstLoadStarted = Completer<void>();
        final releaseFirstLoad = Completer<void>();
        late ProviderContainer container;
        container = ProviderContainer(
          overrides: [
            profilesProvider.overrideWith(() => TestProfiles([profile])),
            currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
            smartProxyControllerProvider.overrideWith(
              () => SmartProxyController(
                isAndroidOverride: true,
                debounceDelay: const Duration(milliseconds: 20),
                yamlLoader: (_) async {
                  yamlCalls++;
                  if (yamlCalls == 1) {
                    firstLoadStarted.complete();
                    await releaseFirstLoad.future;
                  }
                  return providerYaml;
                },
                carrierProber: () async => const CarrierPlanProbeResult(
                  ok: true,
                  state: 'plan_hosts_reachable',
                  carrier: 'Viettel',
                  hasGeneralData: false,
                  cellularValidated: false,
                  detectedPlans: [
                    DetectedCarrierPlan(
                      id: 'tiktok',
                      host: 'm.tiktok.com',
                      reachable: true,
                      latencyMs: 30,
                      protocol: 'TLS',
                    ),
                  ],
                ),
                delayTester: (proxies, url) async {
                  final resolvedUrl = container.read(realTestUrlProvider(url));
                  final delays = container.read(
                    delayDataSourceProvider.notifier,
                  );
                  for (final p in proxies) {
                    delays.setDelay(
                      Delay(name: p.name, url: resolvedUrl, value: 40),
                    );
                  }
                },
                proxySwitcher: (g, p) async {
                  container.read(groupsProvider.notifier).value = [
                    Group(
                      type: GroupType.Selector,
                      name: 'Proxy',
                      now: p,
                      all: allProxies,
                    ),
                  ];
                },
                fastestSelector: (g, {automatic = true}) async {
                  container.read(groupsProvider.notifier).value = const [
                    Group(
                      type: GroupType.Selector,
                      name: 'Proxy',
                      now: 'SG Standard',
                      all: allProxies,
                    ),
                  ];
                },
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(runTimeProvider.notifier).value = 1;
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.connected;
        container.read(autoSwitchNodeByNetworkProvider.notifier).value = true;
        container.read(groupsProvider.notifier).value = const [
          Group(
            type: GroupType.Selector,
            name: 'Proxy',
            now: 'SG Standard',
            all: allProxies,
          ),
        ];

        final controller = container.read(
          smartProxyControllerProvider.notifier,
        );
        // Superseded transition returns early -> isSwitching MUST NOT stick true.
        final first = controller.handleNetworkTransition(
          isWifi: false,
          skipDebounce: true,
        );
        await firstLoadStarted.future.timeout(const Duration(seconds: 2));
        expect(
          container.read(smartProxyControllerProvider).isSwitching,
          isTrue,
        );
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.disconnected;
        final second = await controller.handleNetworkTransition(
          isWifi: true,
          skipDebounce: true,
        );
        releaseFirstLoad.complete();
        expect(second, isNull);
        expect(await first, isNull);
        expect(
          container.read(smartProxyControllerProvider).isSwitching,
          isFalse,
        );

        // Reconnect and verify scheduleNetworkTransition uses 20ms _debounceDelay.
        container.read(coreStatusProvider.notifier).value =
            CoreStatus.connected;
        controller.scheduleNetworkTransition(isWifi: false);
        final deadline = DateTime.now().add(const Duration(seconds: 2));
        while (container.read(smartProxyControllerProvider).switchCount == 0 &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(
          container.read(smartProxyControllerProvider).lastSwitchedProxy,
          'VN Viettel TikTok',
        );
        expect(container.read(smartProxyControllerProvider).switchCount, 1);

        // Reset saved map via direct Wi-Fi switch using _selectFastest fallback.
        container.invalidate(smartProxyControllerProvider);
        container.read(autoSwitchNodeByNetworkProvider.notifier).value = true;
        container.read(groupsProvider.notifier).value = const [
          Group(
            type: GroupType.Selector,
            name: 'Proxy',
            now: 'VN Viettel TikTok',
            all: allProxies,
          ),
        ];
        final wifiPick = await container
            .read(smartProxyControllerProvider.notifier)
            .handleNetworkTransition(isWifi: true, skipDebounce: true);
        expect(wifiPick, 'SG Standard');
        final wifiState = container.read(smartProxyControllerProvider);
        expect(wifiState.lastNetworkWifi, isTrue);
        expect(wifiState.lastSwitchedProxy, 'SG Standard');
        expect(wifiState.switchCount, 1);
      },
    );
  });
}
