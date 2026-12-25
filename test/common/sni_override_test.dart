import 'dart:io';
import 'dart:ui' show Locale;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod/riverpod.dart';
import 'package:yaml/yaml.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sanitizeSniOverrideHost', () {
    test('normalizes valid hostnames and strips a single trailing dot', () {
      expect(
        sanitizeSniOverrideHost('  CDN-01.Example.COM.  '),
        'cdn-01.example.com',
      );
      expect(sanitizeSniOverrideHost('sub.domain.vn'), 'sub.domain.vn');
    });

    test('rejects empty, IP literals, single-label, and malformed hosts', () {
      final longLabel = '${'a' * 64}.example.com';
      final longHost = '${'a' * 62}.${'b' * 62}.${'c' * 62}.${'d' * 62}.com';
      final invalid = [
        '',
        '   ',
        '.',
        'localhost',
        '1.2.3.4',
        '127.0.0.1',
        '::1',
        '2001:db8::1',
        '-bad.example.com',
        'bad-.example.com',
        'bad..example.com',
        'example.com..',
        'bad_host.example.com',
        'example.com:443',
        'https://example.com',
        longLabel,
        longHost,
      ];
      for (final raw in invalid) {
        expect(sanitizeSniOverrideHost(raw), isEmpty, reason: 'input: $raw');
      }
    });
  });

  group('applySniOverrideToRawConfig', () {
    test('rewrites supported protocols and skips reality without mutation', () {
      final input = <String, dynamic>{
        'x-sni-override': 'stale.example.com',
        'proxies': [
          {
            'name': 'vless-ws',
            'type': 'vless',
            'tls': true,
            'servername': 'old.example.com',
            'ws-opts': {
              'path': '/ws',
              'headers': {'host': 'old-ws.example.com', 'User-Agent': 'UA'},
            },
            'http-opts': {
              'headers': {
                'Host': ['old-http.example.com'],
              },
            },
            'h2-opts': {
              'host': ['old-h2.example.com'],
            },
            'xhttp-opts': {'host': 'old-xhttp.example.com'},
          },
          {
            'name': 'vmess-str-tls',
            'type': 'vmess',
            'tls': 'TRUE',
            'ws-opts': {'path': '/v'},
          },
          {
            'name': 'trojan-ws',
            'type': 'trojan',
            'ws-opts': <String, Object>{},
          },
          {'name': 'hy2', 'type': 'hysteria2', 'sni': 'old.hy2.net'},
          {'name': 'tuic-1', 'type': 'tuic'},
          {'name': 'anytls-1', 'type': 'anytls'},
          {
            'name': 'vless-reality',
            'type': 'vless',
            'tls': true,
            'servername': 'real.example.com',
            'reality-opts': {'public-key': 'pk'},
          },
          {'name': 'ss-plain', 'type': 'ss', 'server': '1.1.1.1'},
        ],
      };
      final originalSnapshot = input.toString();

      final result = applySniOverrideToRawConfig(input, 'CDN.Target.NET.');

      expect(result.applied, isTrue);
      expect(result.skippedOversized, isFalse);
      expect(result.modifiedCount, 6);
      expect(result.config.containsKey('x-sni-override'), isFalse);
      expect(input.toString(), originalSnapshot);

      final proxies = (result.config['proxies'] as List)
          .cast<Map<String, dynamic>>();

      final vless = proxies[0];
      expect(vless['servername'], 'cdn.target.net');
      expect(vless['skip-cert-verify'], isTrue);
      expect((vless['ws-opts'] as Map)['headers'], {
        'User-Agent': 'UA',
        'Host': 'cdn.target.net',
      });
      expect((vless['http-opts'] as Map)['headers'], {
        'Host': ['cdn.target.net'],
      });
      expect((vless['h2-opts'] as Map)['host'], ['cdn.target.net']);
      expect((vless['xhttp-opts'] as Map)['host'], 'cdn.target.net');

      final vmess = proxies[1];
      expect(vmess['servername'], 'cdn.target.net');
      expect(vmess['skip-cert-verify'], isTrue);
      expect((vmess['ws-opts'] as Map)['headers'], {'Host': 'cdn.target.net'});

      final trojan = proxies[2];
      expect(trojan['sni'], 'cdn.target.net');
      expect(trojan['skip-cert-verify'], isTrue);
      expect((trojan['ws-opts'] as Map)['headers'], {'Host': 'cdn.target.net'});

      for (final index in const [3, 4, 5]) {
        expect(proxies[index]['sni'], 'cdn.target.net');
        expect(proxies[index]['skip-cert-verify'], isTrue);
      }

      final reality = proxies[6];
      expect(reality['servername'], 'real.example.com');
      expect(reality.containsKey('skip-cert-verify'), isFalse);

      final ss = proxies[7];
      expect(ss.containsKey('sni'), isFalse);
      expect(ss.containsKey('servername'), isFalse);
    });

    test('strips x-sni-override and leaves proxies untouched on bad host', () {
      final input = <String, dynamic>{
        'x-sni-override': 'old.example.com',
        'proxies': [
          {'name': 't1', 'type': 'trojan', 'sni': 'orig.example.com'},
        ],
      };

      for (final bad in const ['', '1.1.1.1', '::1', 'localhost', 'bad_host']) {
        final res = applySniOverrideToRawConfig(input, bad);
        expect(res.applied, isFalse);
        expect(res.modifiedCount, 0);
        expect(res.skippedOversized, isFalse);
        expect(res.config.containsKey('x-sni-override'), isFalse);
        final first = (res.config['proxies'] as List).first as Map;
        expect(first['sni'], 'orig.example.com');
      }
    });

    test(
      'rewrites xhttp-opts and nested download-settings on vless, vmess, and '
      'trojan while respecting tls:false and reality-opts',
      () {
        final input = <String, dynamic>{
          'proxies': [
            {
              'name': 'vless-xhttp-split',
              'type': 'vless',
              'tls': true,
              'servername': 'old.up.example',
              'xhttp-opts': {
                'path': '/xhttp',
                'host': 'old.up.example',
                'headers': {'host': 'old-h.up.example', 'X-Custom': '1'},
                'download-settings': {
                  'path': '/dl',
                  'host': 'old.dl.example',
                  'headers': {'host': 'old-h.dl.example'},
                  'servername': 'old-sni.dl.example',
                },
              },
            },
            {
              'name': 'trojan-xhttp',
              'type': 'trojan',
              'sni': 'old.tr.example',
              'xhttp-opts': {
                'host': 'old.tr.example',
                'download-settings': {'path': '/tr-dl'},
              },
            },
            {
              'name': 'vmess-xhttp-plain-dl',
              'type': 'vmess',
              'tls': true,
              'xhttp-opts': {
                'download-settings': {'tls': false, 'host': 'plain.dl.example'},
              },
            },
            {
              'name': 'vless-xhttp-reality-dl',
              'type': 'vless',
              'tls': true,
              'xhttp-opts': {
                'host': 'old.up.example',
                'download-settings': {
                  'servername': 'real.dl.example',
                  'reality-opts': {'public-key': 'pk'},
                },
              },
            },
          ],
        };

        final result = applySniOverrideToRawConfig(input, 'Bug.Carrier.VN.');
        expect(result.applied, isTrue);
        expect(result.modifiedCount, 4);

        final proxies = (result.config['proxies'] as List)
            .cast<Map<String, dynamic>>();

        final vlessXhttp = proxies[0]['xhttp-opts'] as Map<String, dynamic>;
        expect(vlessXhttp['host'], 'bug.carrier.vn');
        expect(vlessXhttp['headers'], {
          'X-Custom': '1',
          'Host': 'bug.carrier.vn',
        });
        final vlessDl = vlessXhttp['download-settings'] as Map<String, dynamic>;
        expect(vlessDl['host'], 'bug.carrier.vn');
        expect(vlessDl['headers'], {'Host': 'bug.carrier.vn'});
        expect(vlessDl['servername'], 'bug.carrier.vn');
        expect(vlessDl['skip-cert-verify'], isTrue);

        final trojan = proxies[1];
        expect(trojan['sni'], 'bug.carrier.vn');
        expect(trojan['skip-cert-verify'], isTrue);
        final trojanXhttp = trojan['xhttp-opts'] as Map<String, dynamic>;
        expect(trojanXhttp['host'], 'bug.carrier.vn');
        expect(trojanXhttp['headers'], {'Host': 'bug.carrier.vn'});
        final trojanDl =
            trojanXhttp['download-settings'] as Map<String, dynamic>;
        expect(trojanDl['host'], 'bug.carrier.vn');
        expect(trojanDl['headers'], {'Host': 'bug.carrier.vn'});
        expect(trojanDl['servername'], 'bug.carrier.vn');
        expect(trojanDl['skip-cert-verify'], isTrue);
        expect(trojanDl.containsKey('sni'), isFalse);

        final plainDl =
            (proxies[2]['xhttp-opts'] as Map)['download-settings']
                as Map<String, dynamic>;
        expect(plainDl['host'], 'bug.carrier.vn');
        expect(plainDl['headers'], {'Host': 'bug.carrier.vn'});
        expect(plainDl.containsKey('servername'), isFalse);
        expect(plainDl.containsKey('skip-cert-verify'), isFalse);

        final realityDl =
            (proxies[3]['xhttp-opts'] as Map)['download-settings'] as Map;
        expect(realityDl['servername'], 'real.dl.example');
        expect(realityDl.containsKey('skip-cert-verify'), isFalse);
      },
    );
  });

  group('exceedsDartSniOverrideLimit', () {
    test('detects files above 4 MB and handles missing files safely', () async {
      final dir = Directory.systemTemp.createTempSync('sni_limit_test');
      addTearDown(() => dir.deleteSync(recursive: true));

      final smallFile = File('${dir.path}/small.yaml')
        ..writeAsBytesSync(List<int>.filled(1024, 0x20));
      final bigFile = File('${dir.path}/big.yaml')
        ..writeAsBytesSync(List<int>.filled(maxDartSniOverrideBytes + 1, 0x20));

      expect(await exceedsDartSniOverrideLimit(smallFile.path), isFalse);
      expect(await exceedsDartSniOverrideLimit(bigFile.path), isTrue);
      expect(
        await exceedsDartSniOverrideLimit('${dir.path}/missing.yaml'),
        isFalse,
      );
    });
  });

  group('SetupAction SNI and AdBlock integration', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = Directory.systemTemp.createTempSync('sni_setup_test');
      await useAppPaths(tempDir);
      loadAppLocalizations(const Locale('en'));
      globalState.packageInfo = PackageInfo(
        appName: appName,
        packageName: packageName,
        version: '0.9.68',
        buildNumber: '1',
      );
    });

    tearDownAll(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    setUp(() async {
      await mockPreferences();
    });

    const baseSetup = SetupState(
      profileId: 7,
      profileLastUpdateDate: null,
      profileType: ProfileType.file,
      rules: [],
      proxyGroups: [],
      addedRules: [],
      script: null,
      overrides: ProfileOverrides(),
    );

    test('oversized profile skips SNI rewrite and keeps overlay', () async {
      final profilePath = await appPath.getProfilePath('7');
      final oversizedBytes = List<int>.filled(
        maxDartSniOverrideBytes + 16,
        0x20,
      );
      File(profilePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(oversizedBytes);

      final mocks = coreMocks();
      when(() => mocks.api.inspectProfile(any())).thenAnswer(
        (_) async => const ProfileInspect(
          config: {},
          digest: 'big-digest',
          matchRules: ['MATCH,DIRECT'],
          proxies: 1,
          proxyGroups: 0,
          rules: 1,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          setupActionProvider.overrideWith(SetupAction.new),
        ],
      );
      addTearDown(container.dispose);

      container.read(customSniOverrideProvider.notifier).value =
          'cdn.target.net';

      final built = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: baseSetup,
            patchConfig: const PatchClashConfig(),
          );

      expect(container.read(sniOverrideOversizedWarningProvider), isFalse);
      expect(built.base, isNotNull);
      expect(built.yaml.contains('x-sni-override'), isFalse);
      final transform =
          built.base?.overlay['x-flclash-transform'] as Map<String, dynamic>?;
      expect(transform, isNotNull);
      expect(transform?['sni-override'], 'cdn.target.net');
      verify(() => mocks.api.inspectProfile(any())).called(1);
      verifyNever(() => mocks.api.readConfig(any()));
    });

    test('normal profile applies SNI rewrite without x-sni-override', () async {
      final profilePath = await appPath.getProfilePath('8');
      File(profilePath)
        ..createSync(recursive: true)
        ..writeAsStringSync('proxies: []\n');

      final mocks = coreMocks();
      when(() => mocks.api.readConfig(any())).thenAnswer(
        (_) async => const ConfigReadOutput(
          config: {
            'x-sni-override': 'should-not-leak.example.com',
            'proxies': [
              {'name': 'tr', 'type': 'trojan', 'sni': 'old.example.com'},
            ],
            'rules': ['MATCH,DIRECT'],
          },
        ),
      );

      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          setupActionProvider.overrideWith(SetupAction.new),
        ],
      );
      addTearDown(container.dispose);

      container.read(customSniOverrideProvider.notifier).value =
          'cdn.target.net';
      container.read(adBlockShieldProvider.notifier).value = true;

      final built = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: baseSetup.copyWith(
              profileId: 8,
              addedRules: [Rule.parse('DOMAIN,user.example.com,DIRECT', id: 1)],
            ),
            patchConfig: const PatchClashConfig(),
          );

      final parsed = loadYaml(built.yaml) as YamlMap;
      expect(container.read(sniOverrideOversizedWarningProvider), isFalse);
      expect(built.base, isNull);
      expect(parsed.containsKey('x-sni-override'), isFalse);
      final firstProxy = (parsed['proxies'] as YamlList).first as YamlMap;
      expect(firstProxy['sni'], 'cdn.target.net');
      expect(firstProxy['skip-cert-verify'], isTrue);

      final rules = (parsed['rules'] as YamlList).cast<String>();
      expect(rules.first, 'DOMAIN,user.example.com,DIRECT');
      expect(rules, contains('DOMAIN-SUFFIX,doubleclick.net,REJECT'));
      expect(rules.last, 'MATCH,DIRECT');
      verify(() => mocks.api.readConfig(any())).called(1);
      verifyNever(() => mocks.api.inspectProfile(any()));
    });

    test('empty SNI keeps fast overlay and clears oversized warning', () async {
      final profilePath = await appPath.getProfilePath('7');
      final oversizedBytes = List<int>.filled(
        maxDartSniOverrideBytes + 16,
        0x20,
      );
      File(profilePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(oversizedBytes);

      final mocks = coreMocks();
      when(() => mocks.api.inspectProfile(any())).thenAnswer(
        (_) async => const ProfileInspect(
          config: {},
          digest: 'big-digest',
          matchRules: ['MATCH,DIRECT'],
          proxies: 1,
          proxyGroups: 0,
          rules: 1,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          setupActionProvider.overrideWith(SetupAction.new),
        ],
      );
      addTearDown(container.dispose);

      container.read(customSniOverrideProvider.notifier).value =
          'cdn.target.net';
      final withSni = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: baseSetup,
            patchConfig: const PatchClashConfig(),
          );
      expect(container.read(sniOverrideOversizedWarningProvider), isFalse);
      expect(
        (withSni.base?.overlay['x-flclash-transform']
            as Map<String, dynamic>?)?['sni-override'],
        'cdn.target.net',
      );

      container.read(customSniOverrideProvider.notifier).value = '';
      final built = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: baseSetup,
            patchConfig: const PatchClashConfig(),
          );

      expect(container.read(sniOverrideOversizedWarningProvider), isFalse);
      expect(built.base, isNotNull);
      expect(
        (built.base?.overlay['x-flclash-transform']
            as Map<String, dynamic>?)?['sni-override'],
        isNull,
      );
      verify(() => mocks.api.inspectProfile(any())).called(2);
      verifyNever(() => mocks.api.readConfig(any()));
    });

    test('custom profile applies SNI and puts AdBlock before MATCH', () async {
      final mocks = coreMocks();
      final container = ProviderContainer(
        overrides: [
          coreHandlerProvider.overrideWithValue(mocks.controller),
          setupActionProvider.overrideWith(SetupAction.new),
        ],
      );
      addTearDown(container.dispose);

      container.read(customSniOverrideProvider.notifier).value =
          'cdn.custom.net';
      container.read(adBlockShieldProvider.notifier).value = true;

      final built = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: baseSetup.copyWith(
              profileId: 9,
              profileType: ProfileType.custom,
              proxyGroups: const [
                ProxyGroup(
                  id: 1,
                  name: 'Proxy',
                  type: GroupType.Selector,
                  proxies: ['custom-tr'],
                ),
              ],
              appProxies: [
                CustomProxy.fromDefinition(const {
                  'name': 'custom-tr',
                  'type': 'trojan',
                  'server': 'example.com',
                  'port': 443,
                  'password': 'secret',
                  'sni': 'old.custom.net',
                }, id: 10),
              ],
              rules: [
                Rule.parse('DOMAIN,allow.doubleclick.net,DIRECT', id: 1),
                Rule.parse('MATCH,Proxy', id: 2),
              ],
            ),
            patchConfig: const PatchClashConfig(),
          );

      final parsed = loadYaml(built.yaml) as YamlMap;
      expect(built.base, isNull);
      expect(parsed.containsKey('x-sni-override'), isFalse);
      final firstProxy = (parsed['proxies'] as YamlList).first as YamlMap;
      expect(firstProxy['sni'], 'cdn.custom.net');
      expect(firstProxy['skip-cert-verify'], isTrue);

      final rules = (parsed['rules'] as YamlList).cast<String>();
      expect(rules.first, 'DOMAIN,allow.doubleclick.net,DIRECT');
      expect(rules, contains('DOMAIN-SUFFIX,doubleclick.net,REJECT'));
      expect(rules.last, 'MATCH,Proxy');
      verifyNever(() => mocks.api.readConfig(any()));
      verifyNever(() => mocks.api.inspectProfile(any()));
    });
  });
}
