import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/app.dart';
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

bool effectiveNativeAutoShareOnVpn({
  required bool autoShare,
  required String? preferredMode,
}) => autoShare && (preferredMode == null || preferredMode == 'autoTesttun');

Future<void> syncEffectiveNativeAutoShare(
  Ref ref, {
  required bool Function() isDisposed,
  bool? autoShareOnVpn,
  bool? includeUsb,
  String? preferredMode,
  bool hasPreferredMode = false,
}) async {
  final autoShare =
      autoShareOnVpn ??
      await ref.read(autoShareOnVpnProvider.notifier).ensureHydrated();
  if (isDisposed()) return;
  final usb =
      includeUsb ??
      await ref.read(tetherIncludeUsbProvider.notifier).ensureHydrated();
  if (isDisposed()) return;
  final mode = hasPreferredMode
      ? preferredMode
      : await ref
            .read(tetherPreferredShareModeProvider.notifier)
            .ensureHydrated();
  if (isDisposed()) return;
  await ref
      .read(mobileAppPluginProvider)
      ?.syncAutoShareOnVpn(
        autoShareOnVpn: effectiveNativeAutoShareOnVpn(
          autoShare: autoShare,
          preferredMode: mode,
        ),
        includeUsb: usb,
      );
}

class TetherPreferredShareModeNotifier extends Notifier<String?> {
  var _disposed = false;
  var _overridden = false;
  Completer<String?>? _hydratedCompleter;

  Future<String?> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  String? build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<String?>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });
    unawaited(_hydrate(completer));
    return null;
  }

  Future<void> _hydrate(Completer<String?> completer) async {
    String? result;
    try {
      final saved = await preferences.getTetherPreferredShareMode();
      if (_disposed) return;
      if (_overridden) {
        result = state;
        return;
      }
      final clean = (saved != null && saved.trim().isNotEmpty)
          ? saved.trim()
          : null;
      state = clean;
      result = clean;
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
    if (!_disposed && !_overridden && result != null) {
      unawaited(
        syncEffectiveNativeAutoShare(
          ref,
          isDisposed: () => _disposed,
          preferredMode: result,
          hasPreferredMode: true,
        ),
      );
    }
  }

  set value(String? next) {
    final pendingHydration = !(_hydratedCompleter?.isCompleted ?? true);
    _overridden = true;
    final clean = (next != null && next.trim().isNotEmpty) ? next.trim() : null;
    final changed = state != clean;
    if (changed) {
      state = clean;
    }
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(state);
    }
    if (!changed && !pendingHydration) return;
    unawaited(preferences.setTetherPreferredShareMode(clean));
    unawaited(
      syncEffectiveNativeAutoShare(
        ref,
        isDisposed: () => _disposed,
        preferredMode: clean,
        hasPreferredMode: true,
      ),
    );
  }
}

final tetherPreferredShareModeProvider =
    NotifierProvider<TetherPreferredShareModeNotifier, String?>(
      TetherPreferredShareModeNotifier.new,
    );

typedef TetherHotspotLiveState = ({bool testtunActive, bool? rootActive});

class TetherHotspotLiveStateNotifier extends Notifier<TetherHotspotLiveState> {
  @override
  TetherHotspotLiveState build() {
    ref.watch(runTimeProvider.select((v) => v != null));
    return const (testtunActive: false, rootActive: null);
  }

  void update({bool? testtunActive, bool? rootActive}) {
    if (ref.read(runTimeProvider) == null) {
      state = const (testtunActive: false, rootActive: null);
      return;
    }
    final next = (
      testtunActive: testtunActive ?? state.testtunActive,
      rootActive: rootActive ?? state.rootActive,
    );
    if (state != next) {
      state = next;
    }
  }
}

final tetherHotspotLiveStateProvider =
    NotifierProvider<TetherHotspotLiveStateNotifier, TetherHotspotLiveState>(
      TetherHotspotLiveStateNotifier.new,
    );
