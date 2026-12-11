import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/smart_hub.dart';
import 'package:fl_clash/features/smart_hub/smart_hub_diagnostics_section.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/profile_raw_dns.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

OutboundIp _outboundIp(
  String body, {
  String url = 'https://1.1.1.1/cdn-cgi/trace',
}) => OutboundIp(
  url: url,
  body: body,
  delay: 35,
  chains: const ['SG-01'],
  stamp: const RouteStampDto(epoch: 1, version: 1, running: true),
  hits: const [],
  nodeHits: const [],
);

Group _selectorGroup() => const Group(
  name: 'Proxy',
  type: GroupType.Selector,
  testUrl: defaultTestUrl,
  now: 'Node-1',
  all: [
    Proxy(name: 'Node-1', type: 'Trojan'),
    Proxy(name: 'Node-2', type: 'Trojan'),
    Proxy(name: 'Node-3', type: 'Trojan'),
  ],
);

Future<({ProviderContainer container, CoreMocks mocks})>
_pumpMultiNodeSpeedtest(
  WidgetTester tester, {
  required SpeedtestRunner runner,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final mocks = coreMocks();
  stubSilentFeeds(mocks.api);
  when(
    () => mocks.api.selectProxy(any(), any()),
  ).thenAnswer((_) async => (changed: true, seq: 1));
  when(mocks.api.closeConnections).thenAnswer((_) async {});
  when(mocks.api.resetNetwork).thenAnswer((_) async {});

  const profile = Profile(
    id: 42,
    type: ProfileType.url,
    label: 'Speedtest Plan',
    url: 'https://panel.example.com/sub',
    selectedMap: {'Proxy': 'Node-1'},
    autoUpdateDuration: Duration.zero,
  );
  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWith(() => TestProfiles([profile])),
      packageIconSourceProvider.overrideWithValue(null),
      coreHandlerProvider.overrideWithValue(mocks.controller),
    ],
  );
  container.listen(configProvider, (_, _) {});
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = const Size(390, 844);
  container.read(currentProfileIdProvider.notifier).value = profile.id;
  container.read(runTimeProvider.notifier).value = 1000;
  container.read(groupsProvider.notifier).value = [_selectorGroup()];
  final delays = container.read(delayDataSourceProvider.notifier);
  delays.setDelay(const Delay(name: 'Node-1', url: defaultTestUrl, value: 45));
  delays.setDelay(const Delay(name: 'Node-2', url: defaultTestUrl, value: 55));
  delays.setDelay(const Delay(name: 'Node-3', url: defaultTestUrl, value: 65));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: const Locale('en'),
        child: SheetProvider(
          type: SheetType.bottomSheet,
          child: SpeedtestSheet(speedtestRunner: runner),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container: container, mocks: mocks);
}

void main() {
  setUp(() async {
    await mockPreferences();
    loadAppLocalizations(const Locale('en'));
  });

  testWidgets(
    'SpeedtestSheet restores originalSelected in Core and Profile when '
    'dismissed mid-test on candidate #2',
    (tester) async {
      final selectedCalls = <(String, String)>[];
      final node2Completer = Completer<ActiveSpeedtestResult>();
      var runnerCalls = 0;

      final (:container, :mocks) = await _pumpMultiNodeSpeedtest(
        tester,
        runner: ({required int mixedPort}) {
          runnerCalls++;
          if (runnerCalls == 1) {
            return Future.value(
              const ActiveSpeedtestResult(
                endpoint: 'https://speed.cloudflare.com/__down',
                bytesDownloaded: 1024 * 1024,
                ttfbMs: 40,
                duration: Duration(milliseconds: 200),
                mbps: 42.0,
              ),
            );
          }
          return node2Completer.future;
        },
      );
      when(() => mocks.api.selectProxy(any(), any())).thenAnswer((inv) async {
        selectedCalls.add((
          inv.positionalArguments[0] as String,
          inv.positionalArguments[1] as String,
        ));
        return (changed: true, seq: selectedCalls.length);
      });

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.speedtestRun));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(runnerCalls, 2);
      expect(selectedCalls, [('Proxy', 'Node-2')]);
      expect(
        container.read(currentProfileProvider)?.selectedMap['Proxy'],
        'Node-2',
      );

      // Dismiss/unmount the modal sheet while Node-2 is mid-test.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      node2Completer.complete(
        const ActiveSpeedtestResult(
          endpoint: 'https://speed.cloudflare.com/__down',
          bytesDownloaded: 1024 * 1024,
          ttfbMs: 90,
          duration: Duration(milliseconds: 500),
          mbps: 12.0,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(runnerCalls, 2);
      expect(selectedCalls.last, ('Proxy', 'Node-1'));
      expect(
        container.read(currentProfileProvider)?.selectedMap['Proxy'],
        'Node-1',
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SpeedtestSheet Cancel button stops multi-node loop cleanly and restores '
    'originalSelected node',
    (tester) async {
      final selectedCalls = <(String, String)>[];
      final node2Completer = Completer<ActiveSpeedtestResult>();
      var runnerCalls = 0;

      final (:container, :mocks) = await _pumpMultiNodeSpeedtest(
        tester,
        runner: ({required int mixedPort}) {
          runnerCalls++;
          if (runnerCalls == 1) {
            return Future.value(
              const ActiveSpeedtestResult(
                endpoint: 'https://speed.cloudflare.com/__down',
                bytesDownloaded: 1024 * 1024,
                ttfbMs: 35,
                duration: Duration(milliseconds: 200),
                mbps: 50.0,
              ),
            );
          }
          return node2Completer.future;
        },
      );
      when(() => mocks.api.selectProxy(any(), any())).thenAnswer((inv) async {
        selectedCalls.add((
          inv.positionalArguments[0] as String,
          inv.positionalArguments[1] as String,
        ));
        return (changed: true, seq: selectedCalls.length);
      });

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.speedtestRun));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(runnerCalls, 2);
      expect(find.text(l10n.cancel), findsOneWidget);
      expect(find.byTooltip(l10n.stop), findsOneWidget);

      await tester.tap(find.text(l10n.cancel));
      await tester.pump();

      node2Completer.complete(
        const ActiveSpeedtestResult(
          endpoint: 'https://speed.cloudflare.com/__down',
          bytesDownloaded: 1024 * 1024,
          ttfbMs: 80,
          duration: Duration(milliseconds: 500),
          mbps: 15.0,
        ),
      );
      await tester.pumpAndSettle();

      // Node-3 was skipped, Node-1 result is kept, and Node-1 is restored.
      expect(runnerCalls, 2);
      expect(selectedCalls, [('Proxy', 'Node-2'), ('Proxy', 'Node-1')]);
      expect(
        container.read(currentProfileProvider)?.selectedMap['Proxy'],
        'Node-1',
      );
      expect(find.text('Node-1'), findsOneWidget);
      expect(find.text('Node-3'), findsNothing);
      expect(find.text(l10n.speedtestRun), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LeakCheckSheet flags dual-stack IPv6 exposure without IPv6 TUN capture '
    'and avoids green Safe when offline, while SmartHubHealthValue uses '
    'effective DNS',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(top: 24, bottom: 16);
      addTearDown(tester.view.reset);

      var offline = false;
      final mocks = coreMocks();
      when(
        () => mocks.api.outboundIp(
          any(),
          any(),
          timeout: any(named: 'timeout'),
          guard: any(named: 'guard'),
        ),
      ).thenAnswer((inv) async {
        if (offline) return _outboundIp('');
        final proxy = inv.positionalArguments[0] as String;
        final urls = inv.positionalArguments[1] as List<String>;
        final isV6 =
            urls.first.contains('2606:') || urls.first.contains('api6');
        if (isV6) {
          // Proxy node is IPv4-only, but ISP has live direct IPv6.
          return proxy == directOutbound
              ? _outboundIp('ip=2001:db8::42\nloc=VN\n')
              : _outboundIp('');
        }
        return proxy == directOutbound
            ? _outboundIp('ip=198.51.100.10\nloc=VN\n')
            : _outboundIp('ip=203.0.113.99\nloc=SG\n');
      });

      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(TestProfiles.new),
          packageIconSourceProvider.overrideWithValue(null),
          coreHandlerProvider.overrideWithValue(mocks.controller),
        ],
      );
      container.listen(configProvider, (_, _) {});
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(runTimeProvider.notifier).value = 1000;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: SheetProvider(
              type: SheetType.bottomSheet,
              child: Column(
                children: [
                  SmartHubHealthValue(footprint: SessionFootprint()),
                  Expanded(child: LeakCheckSheet()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      // Default Desktop effective DNS (baselineDns DoH) gives 90/100 health score
      // (30 running + 15 unmeasured delay + 20 single-node + 15 DoH + 10 IPv6).
      expect(
        find.text('90/100 · ${l10n.smartHealthExcellent}'),
        findsOneWidget,
      );
      // TUN is off by default on Desktop while direct ISP IPv6 is reachable:
      expect(find.text(l10n.leakCheckIpv6Warn), findsOneWidget);
      expect(find.text(l10n.leakCheckIpv6Safe), findsNothing);
      expect(find.text(l10n.leakCheckExposed), findsOneWidget);

      // Overriding DNS with Fake-IP + plaintext UDP drops health score by 15.
      container
          .read(patchClashConfigProvider.notifier)
          .update(
            (s) => s.copyWith(
              dns: s.dns.copyWith(
                enable: true,
                enhancedMode: DnsMode.fakeIp,
                nameserver: const ['udp://1.1.1.1:53'],
              ),
              dnsOverrideKeys: const {
                DnsOverrideKey.enable,
                DnsOverrideKey.enhancedMode,
                DnsOverrideKey.nameserver,
              },
            ),
          );
      await tester.pumpAndSettle();
      expect(find.text('75/100 · ${l10n.smartHealthStable}'), findsOneWidget);

      // Offline probes show neutral/warning Unknown instead of green IPv6 Safe.
      offline = true;
      await tester.tap(find.byTooltip(l10n.update));
      await tester.pumpAndSettle();
      expect(find.text(l10n.leakCheckIpv6Safe), findsNothing);
      expect(find.text(l10n.unknown), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SpeedtestSheet records switch failure without measuring stale node and skips '
    'rollback if user changed node after dismiss',
    (tester) async {
      var runnerCalls = 0;
      final node2Completer = Completer<ActiveSpeedtestResult>();
      var failNode2 = true;
      final selectedCalls = <(String, String)>[];

      final (:container, :mocks) = await _pumpMultiNodeSpeedtest(
        tester,
        runner: ({required int mixedPort}) {
          runnerCalls++;
          if (runnerCalls == 1) {
            return Future.value(
              const ActiveSpeedtestResult(
                endpoint: 'https://speed.cloudflare.com/__down',
                bytesDownloaded: 1024 * 1024,
                ttfbMs: 30,
                duration: Duration(milliseconds: 200),
                mbps: 40.0,
              ),
            );
          }
          return node2Completer.future;
        },
      );
      when(() => mocks.api.selectProxy(any(), any())).thenAnswer((inv) async {
        final group = inv.positionalArguments[0] as String;
        final proxy = inv.positionalArguments[1] as String;
        selectedCalls.add((group, proxy));
        if (failNode2 && proxy == 'Node-2') {
          throw Exception('core rejected switch');
        }
        return (changed: true, seq: selectedCalls.length);
      });

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.speedtestRun));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Node-2 switch failed -> runner should only be called for Node-1 and Node-3.
      expect(runnerCalls, 2);
      expect(selectedCalls, [('Proxy', 'Node-2'), ('Proxy', 'Node-3')]);
      expect(
        find.text('${l10n.speedtestFailedLabel}: ${l10n.changeProxyFailedTip}'),
        findsOneWidget,
      );

      // Simulate user manually switching to Node-3 elsewhere after dismissing sheet.
      failNode2 = false;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      // Active node is still Node-3; if user now changes externally before resolve,
      // simulate user picking Node-2 outside sheet:
      container
          .read(profilesActionProvider.notifier)
          .updateCurrentSelectedMap('Proxy', 'Node-2');

      node2Completer.complete(
        const ActiveSpeedtestResult(
          endpoint: 'https://speed.cloudflare.com/__down',
          bytesDownloaded: 1024 * 1024,
          ttfbMs: 40,
          duration: Duration(milliseconds: 200),
          mbps: 30.0,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Should NOT have rolled back to Node-1 because user already picked Node-2.
      expect(
        container.read(currentProfileProvider)?.selectedMap['Proxy'],
        'Node-2',
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'loadProfileRawDnsMap extracts plain YAML and decrypts age-encrypted profile DNS',
    () async {
      final home = Directory.systemTemp.createTempSync('flclash-raw-dns-');
      addTearDown(() {
        if (home.existsSync()) home.deleteSync(recursive: true);
      });
      await useAppPaths(home);

      final mocks = coreMocks();
      const plainProfile = Profile(
        id: 701,
        type: ProfileType.url,
        label: 'Plain',
        url: 'https://panel.example.com/plain',
        autoUpdateDuration: Duration.zero,
      );
      File(await appPath.getProfilePath('701'))
        ..createSync(recursive: true)
        ..writeAsStringSync('''
dns:
  enable: true
  enhanced-mode: fake-ip
  nameserver:
    - https://1.1.1.1/dns-query
''');
      final plainDns = await loadProfileRawDnsMap(
        profile: plainProfile,
        core: mocks.controller,
      );
      expect(plainDns, isNotNull);
      expect(plainDns!['enable'], isTrue);
      expect(plainDns['nameserver'], ['https://1.1.1.1/dns-query']);

      const encryptedProfile = Profile(
        id: 702,
        type: ProfileType.url,
        label: 'AgeEncrypted',
        url: 'https://panel.example.com/age',
        ageSecretKey: 'AGE-SECRET-KEY-TEST',
        autoUpdateDuration: Duration.zero,
      );
      final encPath = await appPath.getProfilePath('702');
      File(encPath)
        ..createSync(recursive: true)
        ..writeAsStringSync('age-encryption.org/v1\n-> X25519 abc\n');
      when(() => mocks.api.readConfig(encPath)).thenAnswer(
        (_) async => const ConfigReadOutput(
          config: <String, dynamic>{
            'dns': {
              'enable': true,
              'nameserver': ['udp://8.8.8.8:53'],
            },
          },
        ),
      );
      final decryptedDns = await loadProfileRawDnsMap(
        profile: encryptedProfile,
        core: mocks.controller,
      );
      expect(decryptedDns, isNotNull);
      expect(decryptedDns!['nameserver'], ['udp://8.8.8.8:53']);
      expect(
        isEncryptedDnsConfig(
          resolveEffectiveDns(
            overrides: const ProfileOverrides(),
            profileDns: decryptedDns,
          ),
        ),
        isFalse,
      );
    },
  );
}
