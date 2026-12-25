import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExpertModeNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => false;

  @override
  Future<bool> readValue() => preferences.getExpertMode();

  @override
  Future<void> writeValue(bool value) => preferences.setExpertMode(value);
}

final expertModeProvider = NotifierProvider<ExpertModeNotifier, bool>(
  ExpertModeNotifier.new,
);

class SingleDeviceGuardNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => false;

  @override
  Future<bool> readValue() => preferences.getSingleDeviceGuard();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setSingleDeviceGuard(value);

  Future<void> enableGuard() async {
    await ensureHydrated();
    if (isDisposed) return;
    final autoFailover = await ref
        .read(autoFailoverProvider.notifier)
        .ensureHydrated();
    if (isDisposed) return;
    if (await preferences.getSingleDeviceGuardSnapshot() == null) {
      await preferences.setSingleDeviceGuardSnapshot(
        _encodeSnapshot(autoFailover),
      );
    }
    if (isDisposed) return;
    value = true;
    reapplyLockdown();
  }

  void reapplyLockdown() {
    if (isDisposed) return;
    ref.read(autoFailoverProvider.notifier).setEnabled(false);
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(closeConnections: true));
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              ipv6: false,
              dnsHijacking: true,
              allowBypass: false,
            ),
          );
    }
    ref.read(patchClashConfigProvider.notifier).update((state) {
      return state.copyWith(
        ipv6: false,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        tunOverride: system.isDesktop
            ? state.tunOverride.copyWith(strictRoute: true)
            : state.tunOverride,
        tunOverrideKeys: system.isDesktop
            ? {...state.tunOverrideKeys, TunOverrideKey.strictRoute}
            : state.tunOverrideKeys,
      );
    });
    if (system.isDesktop) {
      ref
          .read(networkSettingProvider.notifier)
          .update((state) => state.copyWith(appendSystemDns: false));
    }
  }

  Future<void> disableGuard() async {
    await ensureHydrated();
    if (isDisposed) return;
    final raw = await preferences.getSingleDeviceGuardSnapshot();
    await preferences.setSingleDeviceGuardSnapshot(null);
    if (isDisposed) return;
    value = false;
    final snap = _decodeSnapshot(raw);
    if (snap == null) {
      ref.read(autoFailoverProvider.notifier).setEnabled(true);
    } else {
      _restoreSnapshot(snap);
    }
    if (ref.read(optimize4gPresetProvider)) {
      ref.read(optimize4gPresetProvider.notifier).applyMobilePreset();
    } else if (ref.read(speedBoostPresetProvider)) {
      ref.read(speedBoostPresetProvider.notifier).applySpeedPreset();
    }
  }

  String _encodeSnapshot(bool autoFailover) {
    final clash = ref.read(patchClashConfigProvider);
    final vpn = ref.read(vpnSettingProvider);
    final network = ref.read(networkSettingProvider);
    final appSetting = ref.read(appSettingProvider);
    return json.encode({
      'autoFailover': autoFailover,
      'closeConnections': appSetting.closeConnections,
      'ipv6': clash.ipv6,
      'ipv6Overridden': clash.generalOverrideKeys.contains(
        GeneralOverrideKey.ipv6,
      ),
      'vpnIpv6': vpn.ipv6,
      'dnsHijacking': vpn.dnsHijacking,
      'allowBypass': vpn.allowBypass,
      'strictRoute': clash.tunOverride.strictRoute,
      'strictRouteOverridden': clash.tunOverrideKeys.contains(
        TunOverrideKey.strictRoute,
      ),
      'appendSystemDns': network.appendSystemDns,
    });
  }

  Map<String, dynamic>? _decodeSnapshot(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = json.decode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  void _restoreSnapshot(Map<String, dynamic> snap) {
    if (snap['autoFailover'] case final bool prevFailover) {
      ref.read(autoFailoverProvider.notifier).setEnabled(prevFailover);
    }
    if (snap['closeConnections'] case final bool prevClose) {
      ref
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(closeConnections: prevClose));
    }
    if (system.isAndroid) {
      ref.read(vpnSettingProvider.notifier).update((state) {
        return state.copyWith(
          ipv6: snap['vpnIpv6'] is bool ? snap['vpnIpv6'] as bool : state.ipv6,
          dnsHijacking: snap['dnsHijacking'] is bool
              ? snap['dnsHijacking'] as bool
              : state.dnsHijacking,
          allowBypass: snap['allowBypass'] is bool
              ? snap['allowBypass'] as bool
              : state.allowBypass,
        );
      });
    }
    ref.read(patchClashConfigProvider.notifier).update((state) {
      final nextGeneralKeys = {...state.generalOverrideKeys};
      if (snap['ipv6Overridden'] == true) {
        nextGeneralKeys.add(GeneralOverrideKey.ipv6);
      } else {
        nextGeneralKeys.remove(GeneralOverrideKey.ipv6);
      }
      final nextTunKeys = {...state.tunOverrideKeys};
      if (system.isDesktop) {
        if (snap['strictRouteOverridden'] == true) {
          nextTunKeys.add(TunOverrideKey.strictRoute);
        } else {
          nextTunKeys.remove(TunOverrideKey.strictRoute);
        }
      }
      return state.copyWith(
        ipv6: snap['ipv6'] is bool ? snap['ipv6'] as bool : state.ipv6,
        generalOverrideKeys: nextGeneralKeys,
        tunOverride: system.isDesktop && snap['strictRoute'] is bool
            ? state.tunOverride.copyWith(
                strictRoute: snap['strictRoute'] as bool,
              )
            : state.tunOverride,
        tunOverrideKeys: nextTunKeys,
      );
    });
    if (system.isDesktop && snap['appendSystemDns'] is bool) {
      ref
          .read(networkSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              appendSystemDns: snap['appendSystemDns'] as bool,
            ),
          );
    }
  }
}

final singleDeviceGuardProvider =
    NotifierProvider<SingleDeviceGuardNotifier, bool>(
      SingleDeviceGuardNotifier.new,
    );

class TetherPreferredShareModeNotifier extends Notifier<String?> {
  var _disposed = false;
  var _overridden = false;

  @override
  String? build() {
    _disposed = false;
    _overridden = false;
    ref.onDispose(() => _disposed = true);
    unawaited(_hydrate());
    return null;
  }

  Future<void> _hydrate() async {
    try {
      final saved = await preferences.getTetherPreferredShareMode();
      if (_disposed || _overridden) return;
      state = (saved != null && saved.trim().isNotEmpty) ? saved.trim() : null;
    } catch (_) {}
  }

  set value(String? next) {
    _overridden = true;
    final clean = (next != null && next.trim().isNotEmpty) ? next.trim() : null;
    if (state == clean) return;
    state = clean;
    unawaited(preferences.setTetherPreferredShareMode(clean));
  }
}

final tetherPreferredShareModeProvider =
    NotifierProvider<TetherPreferredShareModeNotifier, String?>(
      TetherPreferredShareModeNotifier.new,
    );
