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
}
