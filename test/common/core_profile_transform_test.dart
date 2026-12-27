import 'package:fl_clash/common/core_profile_transform.dart';
import 'package:fl_clash/common/tls_evasion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CoreProfileTransform reports empty when all directives disabled', () {
    const empty = CoreProfileTransform();
    expect(empty.hasAny, isFalse);
    expect(empty.toCoreJson(), isEmpty);
  });

  test('CoreProfileTransform serializes full directive matching Concord', () {
    const transform = CoreProfileTransform(
      androidHygiene: true,
      smartGroupUpgrade: true,
      tlsEvasion: TlsEvasionSettings(
        autoDecoySni: true,
        decoyMethod: 'hello',
        decoyTtl: 4,
        tlsFragment: true,
        fragmentLength: '30-60',
        fragmentInterval: '0',
        rawTcpSplit: true,
      ),
      sniOverride: 'DL.KGVN.GARENANOW.COM.',
    );
    expect(transform.hasAny, isTrue);
    final json = transform.toCoreJson();
    expect(json['android-hygiene'], isTrue);
    expect(json['smart-group-upgrade'], isTrue);
    expect(json['sni-override'], 'dl.kgvn.garenanow.com');
    final evasion = json['tls-evasion'] as Map<String, dynamic>;
    expect(evasion['auto-decoy-sni'], isTrue);
    expect(evasion['decoy-method'], 'hello');
    expect(evasion['decoy-ttl'], 4);
    expect(evasion['tls-fragment'], isTrue);
    expect(evasion['fragment-length'], '30-60');
    expect(evasion['fragment-interval'], '0');
    expect(evasion['raw-tcp-split'], isTrue);
  });

  test('CoreProfileTransform omits invalid SNI override', () {
    const transform = CoreProfileTransform(sniOverride: '1.1.1.1');
    expect(transform.hasAny, isFalse);
    expect(transform.toCoreJson(), isEmpty);
  });

  test('CoreProfileTransform matches Concord decoy-hex sanitization', () {
    const invalidHex = CoreProfileTransform(
      tlsEvasion: TlsEvasionSettings(
        decoyMethod: 'hex',
        decoyHex: 'aabb',
        tlsFragment: true,
      ),
    );
    final invalidEvasion =
        invalidHex.toCoreJson()['tls-evasion'] as Map<String, dynamic>;
    expect(invalidEvasion['decoy-method'], 'hex');
    expect(invalidEvasion.containsKey('decoy-hex'), isFalse);
    expect(invalidEvasion['tls-fragment'], isTrue);

    const validHex = CoreProfileTransform(
      tlsEvasion: TlsEvasionSettings(
        decoyMethod: 'hex',
        decoyHex: '0x0102 0304 0506',
      ),
    );
    final validEvasion =
        validHex.toCoreJson()['tls-evasion'] as Map<String, dynamic>;
    expect(validEvasion['decoy-hex'], '010203040506');
  });

  test('CoreProfileTransform emits 4G node optimization flags cleanly', () {
    const defaults = CoreProfileTransform(androidHygiene: true);
    final defaultJson = defaults.toCoreJson();
    expect(defaultJson.containsKey('optimize-4g-nodes'), isFalse);
    expect(defaultJson.containsKey('optimize-4g-active'), isFalse);
    expect(defaultJson.containsKey('allow-ipv6'), isFalse);

    const nodesOnly = CoreProfileTransform(
      optimize4gNodes: true,
      allowIpv6: false,
    );
    expect(nodesOnly.hasAny, isTrue);
    final nodesOnlyJson = nodesOnly.toCoreJson();
    expect(nodesOnlyJson['optimize-4g-nodes'], isTrue);
    expect(nodesOnlyJson['allow-ipv6'], isFalse);
    expect(nodesOnlyJson.containsKey('optimize-4g-active'), isFalse);

    const full4g = CoreProfileTransform(
      androidHygiene: true,
      optimize4gNodes: true,
      optimize4gActive: true,
      allowIpv6: true,
    );
    final full4gJson = full4g.toCoreJson();
    expect(full4gJson['optimize-4g-nodes'], isTrue);
    expect(full4gJson['optimize-4g-active'], isTrue);
    expect(full4gJson['allow-ipv6'], isTrue);
  });
}
