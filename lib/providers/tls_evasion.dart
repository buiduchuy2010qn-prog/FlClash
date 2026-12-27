import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AutoDecoySniNotifier extends PersistedBoolNotifier {
  @override
  bool get defaultValue => ref.read(androidSmartDefaultsProvider);

  @override
  Future<bool> readValue() => preferences.getAutoDecoySni(
    fallback: ref.read(androidSmartDefaultsProvider),
  );

  @override
  Future<void> writeValue(bool value) => preferences.setAutoDecoySni(value);
}

final autoDecoySniProvider = NotifierProvider<AutoDecoySniNotifier, bool>(
  AutoDecoySniNotifier.new,
);

class CustomDecoySniNotifier extends Notifier<String> {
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
        await preferences.getCustomDecoySni() ?? '',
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
    unawaited(preferences.setCustomDecoySni(clean.isEmpty ? null : clean));
  }
}

final customDecoySniProvider = NotifierProvider<CustomDecoySniNotifier, String>(
  CustomDecoySniNotifier.new,
);

class DecoyTtlNotifier extends Notifier<int> {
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
        completer.complete(0);
      }
    });
    unawaited(_hydrate(completer));
    return 0;
  }

  Future<void> _hydrate(Completer<int> completer) async {
    var result = 0;
    try {
      final saved = sanitizeDecoyTtl(await preferences.getDecoyTtl());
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

  set value(int next) {
    final pendingHydration = !(_hydratedCompleter?.isCompleted ?? true);
    _overridden = true;
    final clean = sanitizeDecoyTtl(next);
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
    unawaited(preferences.setDecoyTtl(clean));
  }
}

final decoyTtlProvider = NotifierProvider<DecoyTtlNotifier, int>(
  DecoyTtlNotifier.new,
);

class DecoyMethodNotifier extends Notifier<String> {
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
        completer.complete(defaultDecoyMethod);
      }
    });
    unawaited(_hydrate(completer));
    return defaultDecoyMethod;
  }

  Future<void> _hydrate(Completer<String> completer) async {
    var result = defaultDecoyMethod;
    try {
      final saved = sanitizeDecoyMethod(await preferences.getDecoyMethod());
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
    final clean = sanitizeDecoyMethod(next);
    if (clean == 'hex') {
      final hex = sanitizeDecoyHex(
        ref.read(dpiAdvancedConfigProvider).decoyHex,
      );
      if (hex.length < 12) {
        return;
      }
    }
    _overridden = true;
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
    unawaited(preferences.setDecoyMethod(clean));
  }
}

final decoyMethodProvider = NotifierProvider<DecoyMethodNotifier, String>(
  DecoyMethodNotifier.new,
);

class TlsFragmentNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getTlsFragment();

  @override
  Future<void> writeValue(bool value) => preferences.setTlsFragment(value);
}

final tlsFragmentProvider = NotifierProvider<TlsFragmentNotifier, bool>(
  TlsFragmentNotifier.new,
);

class DpiAdvancedConfigNotifier extends Notifier<DpiAdvancedConfig> {
  var _disposed = false;
  var _overridden = false;
  Completer<DpiAdvancedConfig>? _hydratedCompleter;

  Future<DpiAdvancedConfig> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  DpiAdvancedConfig build() {
    _disposed = false;
    _overridden = false;
    final completer = Completer<DpiAdvancedConfig>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(const DpiAdvancedConfig());
      }
    });
    unawaited(_hydrate(completer));
    return const DpiAdvancedConfig();
  }

  Future<void> _hydrate(Completer<DpiAdvancedConfig> completer) async {
    var result = const DpiAdvancedConfig();
    try {
      final saved = await preferences.getDpiAdvancedConfig();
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

  DpiAdvancedConfig get value => state;

  set value(DpiAdvancedConfig next) {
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
    unawaited(preferences.setDpiAdvancedConfig(next));
  }
}

final dpiAdvancedConfigProvider =
    NotifierProvider<DpiAdvancedConfigNotifier, DpiAdvancedConfig>(
      DpiAdvancedConfigNotifier.new,
    );

class SmartGroupUpgradeNotifier extends PersistedBoolNotifier {
  @override
  Future<bool> readValue() => preferences.getSmartGroupUpgrade();

  @override
  Future<void> writeValue(bool value) =>
      preferences.setSmartGroupUpgrade(value);
}

final smartGroupUpgradeProvider =
    NotifierProvider<SmartGroupUpgradeNotifier, bool>(
      SmartGroupUpgradeNotifier.new,
    );
