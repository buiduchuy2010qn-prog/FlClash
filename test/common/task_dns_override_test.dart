import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

const _profileDns = <String, dynamic>{
  'enable': true,
  'listen': '0.0.0.0:53',
  'nameserver': ['9.9.9.9'],
  'fallback-filter': {
    'geoip': false,
    'domain': ['keep.me'],
  },
};

const _dns = Dns(
  listen: ':1053',
  ipv6: true,
  nameserver: ['1.1.1.1'],
  fallbackFilter: FallbackFilter(geoip: true),
);

const _keys = {
  DnsOverrideKey.nameserver,
  DnsOverrideKey.fallbackFilterGeoip,
  DnsOverrideKey.ipv6,
};

Future<YamlMap> _dnsOf({
  required Map<String, dynamic> rawConfig,
  Dns dns = _dns,
  Set<DnsOverrideKey> keys = _keys,
  bool appendSystemDns = false,
  String? os = 'windows',
}) async {
  final result = await makeRealProfileTask(
    MakeRealProfileState(
      profilesPath: '/profiles',
      profileId: 1,
      rawConfig: rawConfig,
      realPatchConfig: const PatchClashConfig(),
      overrides: ProfileOverrides(dns: dns, dnsOverrideKeys: keys),
      appendSystemDns: appendSystemDns,
      os: os,
      proxyGroups: const [],
      rules: const [],
      addedRules: const [],
      defaultUA: 'FlClash-Test',
    ),
  );
  final config = loadYaml(result.yaml) as YamlMap;
  return config['dns'] as YamlMap;
}

void main() {
  test('overrides only the selected DNS keys of an enabled profile', () async {
    final dns = await _dnsOf(rawConfig: {'dns': _profileDns});

    expect(dns['nameserver'], ['1.1.1.1']);
    expect(dns['ipv6'], true);
    expect(dns['listen'], '0.0.0.0:53');
    expect(dns['fallback-filter'], {
      'geoip': true,
      'domain': ['keep.me'],
    });
  });

  test('leaves an enabled profile alone without picked keys', () async {
    final dns = await _dnsOf(rawConfig: {'dns': _profileDns}, keys: {});

    expect(dns['nameserver'], ['9.9.9.9']);
    expect(dns.containsKey('ipv6'), isFalse);
    expect(dns['fallback-filter'], {
      'geoip': false,
      'domain': ['keep.me'],
    });
  });

  test(
    'fills the minimal defaults plus overrides for a profile without DNS',
    () async {
      final dns = await _dnsOf(rawConfig: {});

      expect(dns, {
        'enable': true,
        'enhanced-mode': 'fake-ip',
        'nameserver': ['1.1.1.1'],
        'ipv6': true,
        'fallback-filter': {'geoip': true},
      });
    },
  );

  test('an app entry emptied over a subscription clears its value', () async {
    final dns = await _dnsOf(
      rawConfig: {'dns': _profileDns},
      dns: const Dns(
        nameserver: [],
        listen: '',
        fallbackFilter: FallbackFilter(domain: []),
      ),
      keys: {
        DnsOverrideKey.nameserver,
        DnsOverrideKey.listen,
        DnsOverrideKey.fallbackFilterDomain,
      },
    );

    expect(dns['nameserver'], isEmpty);
    expect(dns['listen'], '');
    expect(dns['fallback-filter'], {'geoip': false, 'domain': []});
  });

  test('injects androidFakeIpBypass for DNS-less and dns.enable:false Android '
      'fake-ip profiles without duplicating entries', () async {
    final shareLinkDns = await _dnsOf(
      rawConfig: const {},
      keys: const {},
      os: 'android',
    );
    expect(shareLinkDns['enable'], isTrue);
    expect(shareLinkDns['enhanced-mode'], 'fake-ip');
    final shareFilters = (shareLinkDns['fake-ip-filter'] as YamlList)
        .cast<String>();
    expect(shareFilters, containsAll(androidFakeIpBypass));

    final disabledProfileDns = await _dnsOf(
      rawConfig: {
        'dns': {
          'enable': false,
          'fake-ip-filter': ['+.corp.internal', androidFakeIpBypass.first],
        },
      },
      keys: const {},
      os: 'android',
    );
    final mergedFilters = (disabledProfileDns['fake-ip-filter'] as YamlList)
        .cast<String>();
    expect(mergedFilters.first, '+.corp.internal');
    expect(mergedFilters, containsAll(androidFakeIpBypass));
    expect(
      mergedFilters.where((e) => e == androidFakeIpBypass.first),
      hasLength(1),
    );
  });

  test(
    'skips androidFakeIpBypass on whitelist/rule filter modes or redir-host',
    () async {
      final whitelistDns = await _dnsOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'enhanced-mode': 'fake-ip',
            'fake-ip-filter-mode': 'whitelist',
            'fake-ip-filter': ['+.only.example'],
          },
        },
        keys: const {},
        os: 'android',
      );
      expect(whitelistDns['fake-ip-filter'], ['+.only.example']);

      final ruleModeDns = await _dnsOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'enhanced-mode': 'fake-ip',
            'fake-ip-filter-mode': 'rule',
            'fake-ip-filter': ['RULE-SET,private,real-ip'],
          },
        },
        keys: const {},
        os: 'android',
      );
      expect(ruleModeDns['fake-ip-filter'], ['RULE-SET,private,real-ip']);

      final redirHostDns = await _dnsOf(
        rawConfig: const {},
        dns: const Dns(enhancedMode: DnsMode.normal),
        keys: const {DnsOverrideKey.enhancedMode},
        os: 'android',
      );
      expect(redirHostDns.containsKey('fake-ip-filter'), isFalse);

      final overriddenRuleDns = await _dnsOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'enhanced-mode': 'fake-ip',
            'fake-ip-filter-mode': 'rule',
            'fake-ip-filter': ['RULE-SET,private,real-ip'],
          },
        },
        dns: const Dns(fakeIpFilter: ['DOMAIN,custom.test,real-ip']),
        keys: const {DnsOverrideKey.fakeIpFilter},
        os: 'android',
      );
      expect(overriddenRuleDns['fake-ip-filter'], [
        'DOMAIN,custom.test,real-ip',
      ]);
    },
  );

  test(
    'ensureAndroidFakeIpBypass preserves single-string fake-ip-filter entries',
    () async {
      final dns = await _dnsOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'enhanced-mode': 'fake-ip',
            'fake-ip-filter': '+.corp.internal',
          },
        },
        keys: const {},
        os: 'android',
      );
      final filters = (dns['fake-ip-filter'] as YamlList).cast<String>();
      expect(filters.first, '+.corp.internal');
      expect(filters, containsAll(androidFakeIpBypass));
    },
  );

  test(
    'appendSystemDns preserves baseline nameservers when omitted and respects explicit empty override',
    () async {
      final omitted = await _dnsOf(
        rawConfig: {
          'dns': {'enable': true},
        },
        keys: const {},
        appendSystemDns: true,
      );
      final omittedList = (omitted['nameserver'] as YamlList).cast<String>();
      expect(omittedList.last, 'system://');
      expect(omittedList.length, greaterThan(1));

      final explicitEmpty = await _dnsOf(
        rawConfig: {'dns': _profileDns},
        dns: const Dns(nameserver: []),
        keys: const {DnsOverrideKey.nameserver},
        appendSystemDns: true,
      );
      expect(explicitEmpty['nameserver'], isEmpty);

      final alreadyHasSystem = await _dnsOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'nameserver': ['1.1.1.1', 'system://'],
          },
        },
        keys: const {},
        appendSystemDns: true,
      );
      expect(alreadyHasSystem['nameserver'], ['1.1.1.1', 'system://']);
    },
  );
}
