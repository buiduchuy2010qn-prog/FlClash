import 'dart:convert';

import 'package:fl_clash/common/cert_pinning.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'normalizeSha256Pin parses plain, colon-separated, and prefixed pins',
    () {
      const rawHex =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      expect(CertPinning.normalizeSha256Pin(rawHex), rawHex);
      expect(
        CertPinning.normalizeSha256Pin('SHA256:${rawHex.toUpperCase()}'),
        rawHex,
      );

      final colonFormatted = [
        for (var i = 0; i < rawHex.length; i += 2) rawHex.substring(i, i + 2),
      ].join(':');
      expect(CertPinning.normalizeSha256Pin(colonFormatted), rawHex);

      expect(CertPinning.normalizeSha256Pin('not-a-pin'), isEmpty);
      expect(CertPinning.normalizeSha256Pin('abcd'), isEmpty);
      expect(CertPinning.isValidSha256PinOrEmpty(''), isTrue);
      expect(CertPinning.isValidSha256PinOrEmpty('   '), isTrue);
      expect(CertPinning.isValidSha256PinOrEmpty(colonFormatted), isTrue);
      expect(CertPinning.isValidSha256PinOrEmpty('zzzz'), isFalse);
    },
  );

  test(
    'matchesPin verifies exact DER SHA-256 digest and rejects mismatches',
    () {
      final der = utf8.encode('mock-x509-der-certificate-bytes');
      final digest = CertPinning.derSha256Hex(der);
      expect(
        CertPinning.matchesPin(derBytes: der, expectedPin: 'sha256:$digest'),
        isTrue,
      );
      expect(
        CertPinning.matchesPin(
          derBytes: utf8.encode('different-cert'),
          expectedPin: digest,
        ),
        isFalse,
      );
      expect(
        CertPinning.matchesPin(derBytes: der, expectedPin: 'invalid'),
        isFalse,
      );
    },
  );

  test('hostOfUrl extracts lowercase hostname safely', () {
    expect(
      CertPinning.hostOfUrl('https://Panel.Example.COM:8443/sub?token=1'),
      'panel.example.com',
    );
    expect(CertPinning.hostOfUrl('not a url'), isNull);
  });
}
