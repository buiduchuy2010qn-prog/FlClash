import 'package:crypto/crypto.dart';

/// Optional per-host SHA-256 TLS certificate fingerprint pinning for
/// self-hosted subscription panels (inspired by Exclave).
///
/// Only accepts an untrusted certificate inside `badCertificateCallback` when
/// its exact DER SHA-256 digest matches the user's configured pin; never
/// disables TLS verification globally.
class CertPinning {
  const CertPinning._();

  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');

  /// Normalizes a SHA-256 certificate fingerprint string (allowing optional
  /// `sha256:` / `sha256/` prefixes, colons, hyphens, spaces, and uppercase).
  /// Returns an empty string when invalid.
  static String normalizeSha256Pin(String raw) {
    var cleaned = raw.trim().toLowerCase();
    if (cleaned.startsWith('sha256:') || cleaned.startsWith('sha256/')) {
      cleaned = cleaned.substring(7);
    } else if (cleaned.startsWith('sha-256:')) {
      cleaned = cleaned.substring(8);
    }
    cleaned = cleaned.replaceAll(RegExp(r'[\s:\-]+'), '');
    return _hex64.hasMatch(cleaned) ? cleaned : '';
  }

  static bool isValidSha256PinOrEmpty(String raw) {
    if (raw.trim().isEmpty) {
      return true;
    }
    return normalizeSha256Pin(raw).isNotEmpty;
  }

  static String? hostOfUrl(String url) {
    final host = Uri.tryParse(url.trim())?.host.trim().toLowerCase() ?? '';
    return host.isEmpty ? null : host;
  }

  static String derSha256Hex(List<int> derBytes) =>
      sha256.convert(derBytes).toString().toLowerCase();

  static bool matchesPin({
    required List<int> derBytes,
    required String expectedPin,
  }) {
    final normalized = normalizeSha256Pin(expectedPin);
    if (normalized.isEmpty || derBytes.isEmpty) {
      return false;
    }
    return derSha256Hex(derBytes) == normalized;
  }
}
