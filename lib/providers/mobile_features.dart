import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:fl_clash/plugins/app.dart'
    show
        AdbDiagnosticReport,
        AdbDiagnosticResult,
        AdbPairNotificationResult,
        AdbPairResultData,
        BankPrivacyResult,
        BankPrivacyStatus,
        CellularIpResetResult,
        HotspotAutomationConfig,
        HotspotDailyHistory,
        ShizukuState,
        ShizukuTetherActionResult,
        ShizukuTetherStatus,
        SoftApConfigData,
        SoftApConfigInfo,
        TetherConnectedClient,
        TetherDailyHistoryDay;

export 'guard_and_mode.dart';
export 'network_presets.dart';
export 'subscription_insights.dart';
export 'tls_evasion.dart';

final mobileAppPluginProvider = Provider<App?>((_) => app);

final androidSmartDefaultsProvider = Provider<bool>((_) => system.isAndroid);

final windowsPrivacyShieldProvider = Provider<bool Function(bool)>(
  (_) => setWindowsPrivacyScreenShield,
);

abstract class PersistedBoolNotifier extends Notifier<bool> {
  var _disposed = false;
  var _overridden = false;
  Completer<bool>? _hydratedCompleter;

  @protected
  bool get isDisposed => _disposed;

  bool get defaultValue => false;

  bool get syncAndroidAutoVpn => false;

  Future<bool> readValue();

  Future<void> writeValue(bool value);

  void onHydrated(bool saved) {}

  @protected
  Future<void> onOverriddenDuringHydrate() async {}

  Future<bool> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  bool build() {
    _disposed = false;
    _overridden = false;
    final initial = defaultValue;
    final completer = Completer<bool>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(initial);
      }
    });
    unawaited(_hydrate(completer, initial));
    return initial;
  }

  Future<void> _hydrate(Completer<bool> completer, bool initial) async {
    var result = initial;
    try {
      final saved = await readValue();
      if (_disposed) return;
      if (_overridden) {
        result = state;
        await onOverriddenDuringHydrate();
        return;
      }
      state = saved;
      result = saved;
      onHydrated(saved);
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  bool get value => state;

  set value(bool next) {
    final pendingHydration = !(_hydratedCompleter?.isCompleted ?? true);
    _overridden = true;
    final changed = state != next;
    if (changed) {
      state = next;
    }
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(state);
    }
    if (!changed && !pendingHydration) {
      return;
    }
    unawaited(writeValue(next));
    if (syncAndroidAutoVpn) {
      unawaited(pushAutoVpnSettings());
    }
  }

  Future<void> pushAutoVpnSettings() async {
    final cellular = this is AutoVpnOnCellularNotifier
        ? this
        : ref.read(autoVpnOnCellularProvider.notifier);
    final offWifi = this is AutoVpnOffWifiNotifier
        ? this
        : ref.read(autoVpnOffWifiProvider.notifier);
    final boot = this is AutoStartOnBootNotifier
        ? this
        : ref.read(autoStartOnBootProvider.notifier);
    final trusted = this is AutoVpnTrustedWifiOnlyNotifier
        ? this
        : ref.read(autoVpnTrustedWifiOnlyProvider.notifier);
    final untrusted = this is AutoVpnOnUntrustedWifiNotifier
        ? this
        : ref.read(autoVpnOnUntrustedWifiProvider.notifier);
    final standby = this is AutoVpnStandbyOnWifiNotifier
        ? this
        : ref.read(autoVpnStandbyOnWifiProvider.notifier);
    final onCellular = await cellular.ensureHydrated();
    final offWifiValue = await offWifi.ensureHydrated();
    final startOnBoot = await boot.ensureHydrated();
    final trustedWifiOnly = await trusted.ensureHydrated();
    final onUntrustedWifi = await untrusted.ensureHydrated();
    final standbyOnWifi = await standby.ensureHydrated();
    if (isDisposed) return;
    final plugin = ref.read(mobileAppPluginProvider);
    await plugin?.syncAutoVpnSettings(
      onCellular: onCellular,
      offWifi: offWifiValue,
      startOnBoot: startOnBoot,
      trustedWifiOnly: trustedWifiOnly,
      onUntrustedWifi: onUntrustedWifi,
      trustedSsids: ref.read(excludeSSIDsProvider),
      standbyOnWifi: standbyOnWifi,
    );
  }
}

class AutoVpnOnCellularNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOnCellular();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnOnCellular(value);
}

final autoVpnOnCellularProvider =
    NotifierProvider<AutoVpnOnCellularNotifier, bool>(
      AutoVpnOnCellularNotifier.new,
    );

class AutoVpnOffWifiNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOffWifi();

  @override
  Future<void> writeValue(bool value) => preferences.setAutoVpnOffWifi(value);
}

final autoVpnOffWifiProvider = NotifierProvider<AutoVpnOffWifiNotifier, bool>(
  AutoVpnOffWifiNotifier.new,
);

class AutoStartOnBootNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoStartOnBoot();

  @override
  Future<void> writeValue(bool value) => preferences.setAutoStartOnBoot(value);
}

final autoStartOnBootProvider = NotifierProvider<AutoStartOnBootNotifier, bool>(
  AutoStartOnBootNotifier.new,
);

class AutoVpnTrustedWifiOnlyNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnTrustedWifiOnly();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnTrustedWifiOnly(value);
}

final autoVpnTrustedWifiOnlyProvider =
    NotifierProvider<AutoVpnTrustedWifiOnlyNotifier, bool>(
      AutoVpnTrustedWifiOnlyNotifier.new,
    );

class AutoVpnOnUntrustedWifiNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnOnUntrustedWifi();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnOnUntrustedWifi(value);
}

final autoVpnOnUntrustedWifiProvider =
    NotifierProvider<AutoVpnOnUntrustedWifiNotifier, bool>(
      AutoVpnOnUntrustedWifiNotifier.new,
    );

class AutoVpnStandbyOnWifiNotifier extends PersistedBoolNotifier {
  @override
  bool get syncAndroidAutoVpn => true;

  @override
  Future<bool> readValue() => preferences.getAutoVpnStandbyOnWifi();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoVpnStandbyOnWifi(value);
}

final autoVpnStandbyOnWifiProvider =
    NotifierProvider<AutoVpnStandbyOnWifiNotifier, bool>(
      AutoVpnStandbyOnWifiNotifier.new,
    );

class OomGuardRootNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getOomGuardRoot();

  @override
  Future<void> writeValue(bool value) => preferences.setOomGuardRoot(value);
}

final oomGuardRootProvider = NotifierProvider<OomGuardRootNotifier, bool>(
  OomGuardRootNotifier.new,
);

class CertPinsNotifier extends Notifier<Map<String, String>> {
  var _disposed = false;
  Completer<Map<String, String>>? _hydratedCompleter;

  Future<Map<String, String>> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  Map<String, String> build() {
    _disposed = false;
    final completer = Completer<Map<String, String>>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(const <String, String>{});
      }
    });
    unawaited(_hydrate(completer));
    return const <String, String>{};
  }

  Future<void> _hydrate(Completer<Map<String, String>> completer) async {
    try {
      final saved = await preferences.getCertPins();
      if (_disposed) return;
      if (saved.isNotEmpty) {
        state = Map<String, String>.unmodifiable({...saved, ...state});
      }
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(state);
      }
    }
  }

  Future<void> setPinForHost(String host, String rawPin) async {
    final normalizedHost = host.trim().toLowerCase();
    if (normalizedHost.isEmpty) return;
    final pin = CertPinning.normalizeSha256Pin(rawPin);
    final existing = state[normalizedHost] ?? '';
    if (pin == existing) return;
    final next = Map<String, String>.from(state);
    if (pin.isEmpty) {
      next.remove(normalizedHost);
    } else {
      next[normalizedHost] = pin;
    }
    state = Map<String, String>.unmodifiable(next);
    try {
      await preferences.setCertPins(next);
    } catch (_) {}
  }
}

final certPinsProvider =
    NotifierProvider<CertPinsNotifier, Map<String, String>>(
      CertPinsNotifier.new,
    );

class AdBlockShieldNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAdBlockShield();

  @override
  Future<void> writeValue(bool value) => preferences.setAdBlockShield(value);
}

final adBlockShieldProvider = NotifierProvider<AdBlockShieldNotifier, bool>(
  AdBlockShieldNotifier.new,
);

class AutoFailoverNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => ref.read(androidSmartDefaultsProvider);

  @override
  Future<bool> readValue() async {
    if (await preferences.getSingleDeviceGuard()) return false;
    return preferences.getAutoFailover(
      fallback: ref.read(androidSmartDefaultsProvider),
    );
  }

  @override
  Future<void> writeValue(bool value) => preferences.setAutoFailover(value);

  void _syncNativeAutoFailover(bool enabled) {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin != null) {
      unawaited(plugin.setAutoFailover(enabled));
    }
  }

  @override
  void onHydrated(bool saved) {
    _syncNativeAutoFailover(saved);
  }

  @override
  set value(bool next) {
    super.value = next;
    _syncNativeAutoFailover(next);
  }

  void toggle() => value = !state;

  void setEnabled(bool next) => value = next;
}

final autoFailoverProvider = NotifierProvider<AutoFailoverNotifier, bool>(
  AutoFailoverNotifier.new,
);

class PrivacyScreenShieldNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getPrivacyScreenShield();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setPrivacyScreenShield(value);

  void _applyPlatformShield(bool enabled) {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin != null) {
      unawaited(plugin.setPrivacyScreenShield(enabled));
    }
    ref.read(windowsPrivacyShieldProvider)(enabled);
  }

  @override
  void onHydrated(bool saved) {
    _applyPlatformShield(saved);
  }

  @override
  set value(bool next) {
    super.value = next;
    _applyPlatformShield(next);
  }
}

final privacyScreenShieldProvider =
    NotifierProvider<PrivacyScreenShieldNotifier, bool>(
      PrivacyScreenShieldNotifier.new,
    );

class ExpiryAlertsEnabledNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => true;

  @override
  Future<bool> readValue() => preferences.getExpiryAlertsEnabled();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setExpiryAlertsEnabled(value);
}

final expiryAlertsEnabledProvider =
    NotifierProvider<ExpiryAlertsEnabledNotifier, bool>(
      ExpiryAlertsEnabledNotifier.new,
    );

class CustomSniOverrideNotifier extends Notifier<String> {
  var _disposed = false;
  var _overridden = false;
  Completer<String>? _hydratedCompleter;

  Future<String> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  String build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<String>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete('');
      }
    });
    unawaited(_hydrate(completer));
    return '';
  }

  Future<void> _hydrate(Completer<String> completer) async {
    var result = '';
    try {
      final saved = sanitizeSniOverrideHost(
        await preferences.getCustomSniOverride() ?? '',
      );
      if (_disposed) return;
      if (_overridden) {
        result = state;
        return;
      }
      state = saved;
      result = saved;
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  String get value => state;

  set value(String next) {
    final pendingHydration = !(_hydratedCompleter?.isCompleted ?? true);
    _overridden = true;
    final clean = sanitizeSniOverrideHost(next);
    final changed = state != clean;
    if (changed) {
      state = clean;
    }
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(state);
    }
    if (!changed && !pendingHydration) {
      return;
    }
    unawaited(preferences.setCustomSniOverride(clean.isEmpty ? null : clean));
  }
}

final customSniOverrideProvider =
    NotifierProvider<CustomSniOverrideNotifier, String>(
      CustomSniOverrideNotifier.new,
    );

class SniOverrideOversizedWarningNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  bool get value => state;

  set value(bool next) {
    if (state != next) {
      state = next;
    }
  }
}

final sniOverrideOversizedWarningProvider =
    NotifierProvider<SniOverrideOversizedWarningNotifier, bool>(
      SniOverrideOversizedWarningNotifier.new,
    );

class MobileDelayTestConcurrencyNotifier extends Notifier<int> {
  var _disposed = false;
  var _overridden = false;
  Completer<int>? _hydratedCompleter;

  Future<int> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  int build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<int>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(maxConcurrentMobileDelayTests);
      }
    });
    unawaited(_hydrate(completer));
    return maxConcurrentMobileDelayTests;
  }

  Future<void> _hydrate(Completer<int> completer) async {
    var result = maxConcurrentMobileDelayTests;
    try {
      final saved = await preferences.getMobileDelayTestConcurrency();
      if (_disposed) return;
      if (_overridden) {
        result = state;
        return;
      }
      state = saved;
      result = saved;
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  int get value => state;

  set value(int next) => setConcurrency(next);

  void setConcurrency(int next) {
    final clamped = next.clamp(1, maxConcurrentDelayTests);
    final pendingHydration = !(_hydratedCompleter?.isCompleted ?? true);
    _overridden = true;
    final changed = state != clamped;
    if (changed) {
      state = clamped;
    }
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(state);
    }
    if (!changed && !pendingHydration) {
      return;
    }
    unawaited(preferences.setMobileDelayTestConcurrency(clamped));
  }
}

final mobileDelayTestConcurrencyProvider =
    NotifierProvider<MobileDelayTestConcurrencyNotifier, int>(
      MobileDelayTestConcurrencyNotifier.new,
    );

final delayTestConcurrencyProvider = Provider<int>((ref) {
  if (system.isAndroid) {
    return ref.watch(mobileDelayTestConcurrencyProvider);
  }
  return maxConcurrentDelayTests;
});

class AutoTestAfterSubUpdateNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => ref.read(androidSmartDefaultsProvider);

  @override
  Future<bool> readValue() => preferences.getAutoTestAfterSubUpdate(
    fallback: ref.read(androidSmartDefaultsProvider),
  );

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoTestAfterSubUpdate(value);
}

final autoTestAfterSubUpdateProvider =
    NotifierProvider<AutoTestAfterSubUpdateNotifier, bool>(
      AutoTestAfterSubUpdateNotifier.new,
    );

class AutoSortAfterDelayTestNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => ref.read(androidSmartDefaultsProvider);

  @override
  Future<bool> readValue() => preferences.getAutoSortAfterDelayTest(
    fallback: ref.read(androidSmartDefaultsProvider),
  );

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoSortAfterDelayTest(value);
}

final autoSortAfterDelayTestProvider =
    NotifierProvider<AutoSortAfterDelayTestNotifier, bool>(
      AutoSortAfterDelayTestNotifier.new,
    );

final autoPingOnStartProvider = Provider<bool>(
  (ref) => system.isAndroid || ref.watch(autoFailoverProvider),
);

class AutoShareOnVpnNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getAutoShareOnVpn();

  @override
  Future<void> writeValue(bool value) => preferences.setAutoShareOnVpn(value);

  Future<void> _syncNativeAutoShare(bool autoShare) async {
    final includeUsb = await ref
        .read(tetherIncludeUsbProvider.notifier)
        .ensureHydrated();
    if (isDisposed) return;
    await ref
        .read(mobileAppPluginProvider)
        ?.syncAutoShareOnVpn(autoShareOnVpn: autoShare, includeUsb: includeUsb);
  }

  @override
  void onHydrated(bool saved) {
    unawaited(_syncNativeAutoShare(saved));
  }

  @override
  set value(bool next) {
    super.value = next;
    unawaited(_syncNativeAutoShare(next));
  }
}

final autoShareOnVpnProvider = NotifierProvider<AutoShareOnVpnNotifier, bool>(
  AutoShareOnVpnNotifier.new,
);

class TetherIncludeUsbNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getTetherIncludeUsb();

  @override
  Future<void> writeValue(bool value) => preferences.setTetherIncludeUsb(value);

  Future<void> _syncNativeIncludeUsb(bool includeUsb) async {
    final autoShare = await ref
        .read(autoShareOnVpnProvider.notifier)
        .ensureHydrated();
    if (isDisposed) return;
    await ref
        .read(mobileAppPluginProvider)
        ?.syncAutoShareOnVpn(autoShareOnVpn: autoShare, includeUsb: includeUsb);
  }

  @override
  void onHydrated(bool saved) {
    unawaited(_syncNativeIncludeUsb(saved));
  }

  @override
  set value(bool next) {
    super.value = next;
    unawaited(_syncNativeIncludeUsb(next));
  }
}

final tetherIncludeUsbProvider =
    NotifierProvider<TetherIncludeUsbNotifier, bool>(
      TetherIncludeUsbNotifier.new,
    );

class AutoSwitchNodeByNetworkNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => ref.read(androidSmartDefaultsProvider);

  @override
  Future<bool> readValue() => preferences.getAutoSwitchNodeByNetwork(
    fallback: ref.read(androidSmartDefaultsProvider),
  );

  @override
  Future<void> writeValue(bool value) =>
      preferences.setAutoSwitchNodeByNetwork(value);
}

final autoSwitchNodeByNetworkProvider =
    NotifierProvider<AutoSwitchNodeByNetworkNotifier, bool>(
      AutoSwitchNodeByNetworkNotifier.new,
    );

class RootHotspotShareNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getRootHotspotShare();

  @override
  Future<void> writeValue(bool value) => preferences.setRootHotspotShare(value);
}

final rootHotspotShareProvider =
    NotifierProvider<RootHotspotShareNotifier, bool>(
      RootHotspotShareNotifier.new,
    );

class PendingSubUpdateAutoTestNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void schedule(int profileId) => state = profileId;

  int? takeIfMatches(int? profileId) {
    if (profileId == null || state != profileId) return null;
    final matched = state;
    state = null;
    return matched;
  }

  void clear() => state = null;
}

final pendingSubUpdateAutoTestProvider =
    NotifierProvider<PendingSubUpdateAutoTestNotifier, int?>(
      PendingSubUpdateAutoTestNotifier.new,
    );
