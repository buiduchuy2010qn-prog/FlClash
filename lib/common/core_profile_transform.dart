import 'package:fl_clash/common/sni_override.dart';
import 'package:fl_clash/common/tls_evasion.dart';
import 'package:flutter/foundation.dart' show immutable;

const coreProfileTransformKey = 'x-flclash-transform';

/// Compact profile transform directive serialized into the `SetupBase.overlay`
/// so Concord's native Rust config merger can apply Android hygiene, smart
/// group upgrades, Anti-DPI evasion, and SNI overrides on oversized (`> 4 MiB`)
/// profiles without loading the huge YAML file into Dart memory.
@immutable
class CoreProfileTransform {
  const CoreProfileTransform({
    this.androidHygiene = false,
    this.optimize4gNodes = false,
    this.optimize4gActive = false,
    this.allowIpv6 = false,
    this.smartGroupUpgrade = false,
    this.tlsEvasion,
    this.sniOverride = '',
  });

  final bool androidHygiene;
  final bool optimize4gNodes;
  final bool optimize4gActive;
  final bool allowIpv6;
  final bool smartGroupUpgrade;
  final TlsEvasionSettings? tlsEvasion;
  final String sniOverride;

  String get _cleanSni => sanitizeSniOverrideHost(sniOverride);

  bool get _hasEvasion => tlsEvasion != null && tlsEvasion!.hasAny;

  bool get hasAny =>
      androidHygiene ||
      optimize4gNodes ||
      optimize4gActive ||
      smartGroupUpgrade ||
      _hasEvasion ||
      _cleanSni.isNotEmpty;

  Map<String, dynamic> toCoreJson() {
    final map = <String, dynamic>{};
    if (androidHygiene) {
      map['android-hygiene'] = true;
    }
    if (optimize4gNodes) {
      map['optimize-4g-nodes'] = true;
      map['allow-ipv6'] = allowIpv6;
    }
    if (optimize4gActive) {
      map['optimize-4g-active'] = true;
    }
    if (smartGroupUpgrade) {
      map['smart-group-upgrade'] = true;
    }
    if (_hasEvasion) {
      final evasion = tlsEvasion!;
      final customDecoy = sanitizeSniOverrideHost(evasion.customDecoySni);
      final method = sanitizeDecoyMethod(evasion.decoyMethod);
      final ttl = sanitizeDecoyTtl(evasion.decoyTtl);
      final drop = sanitizeDecoyDropMode(evasion.decoyDropMode);
      final hex = method == 'hex' ? sanitizeDecoyHex(evasion.decoyHex) : '';
      final maxSplit = sanitizeFragmentMaxSplit(evasion.fragmentMaxSplit);
      map['tls-evasion'] = <String, dynamic>{
        'auto-decoy-sni': evasion.autoDecoySni,
        if (customDecoy.isNotEmpty) 'custom-decoy-sni': customDecoy,
        'decoy-method': method,
        if (ttl > 0) 'decoy-ttl': ttl,
        if (drop != defaultDecoyDropMode) 'decoy-drop-mode': drop,
        if (hex.isNotEmpty) 'decoy-hex': hex,
        'tls-fragment': evasion.tlsFragment,
        'fragment-length': sanitizeFragmentRange(
          evasion.fragmentLength,
          defaultFragmentLength,
        ),
        'fragment-interval': sanitizeFragmentRange(
          evasion.fragmentInterval,
          defaultFragmentInterval,
        ),
        if (maxSplit > 0) 'fragment-max-split': maxSplit,
        'raw-tcp-split': evasion.rawTcpSplit,
      };
    }
    if (_cleanSni.isNotEmpty) {
      map['sni-override'] = _cleanSni;
    }
    return map;
  }
}
