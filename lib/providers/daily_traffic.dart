import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DailyTrafficEnabledNotifier extends Notifier<bool> {
  var _disposed = false;
  var _overridden = false;
  Completer<bool>? _hydratedCompleter;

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
    final completer = Completer<bool>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete(true);
      }
    });
    unawaited(_hydrate(completer));
    return true;
  }

  Future<void> _hydrate(Completer<bool> completer) async {
    var result = true;
    try {
      final saved = await preferences.getDailyTrafficEnabled();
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
    if (!changed && !pendingHydration) return;
    unawaited(preferences.setDailyTrafficEnabled(next));
  }
}

final dailyTrafficEnabledProvider =
    NotifierProvider<DailyTrafficEnabledNotifier, bool>(
      DailyTrafficEnabledNotifier.new,
    );

class DailyTrafficNotifier extends Notifier<DailyTrafficLedger> {
  var _disposed = false;
  var _hydrated = false;
  var _dirty = false;
  var _suppressWrites = false;
  var _generation = 0;
  int? _lastTotalUp;
  int? _lastTotalDown;
  int _pendingUpDelta = 0;
  int _pendingDownDelta = 0;
  Timer? _saveTimer;
  Completer<DailyTrafficLedger>? _hydratedCompleter;

  Future<DailyTrafficLedger> ensureHydrated() async {
    final completer = _hydratedCompleter;
    if (completer != null && !completer.isCompleted) {
      await completer.future;
    }
    return state;
  }

  @override
  DailyTrafficLedger build() {
    _disposed = false;
    _hydrated = false;
    _dirty = false;
    _suppressWrites = false;
    _generation = 0;
    final completer = Completer<DailyTrafficLedger>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      _saveTimer?.cancel();
      _saveTimer = null;
      if (!completer.isCompleted) {
        completer.complete(const DailyTrafficLedger());
      }
      if (_dirty && !_suppressWrites) {
        unawaited(preferences.setDailyTrafficHistory(state.encode()));
      }
    });
    ref.listen<bool>(dailyTrafficEnabledProvider, (prev, next) {
      if (prev == true && !next) {
        clearSessionBaseline();
      }
    });
    unawaited(_hydrate(_generation, completer));
    return const DailyTrafficLedger();
  }

  Future<void> _hydrate(
    int expectedGeneration,
    Completer<DailyTrafficLedger> completer,
  ) async {
    var result = const DailyTrafficLedger();
    try {
      final raw = await preferences.getDailyTrafficHistory();
      if (_disposed || _generation != expectedGeneration) {
        result = state;
        return;
      }
      var ledger = DailyTrafficLedger.decode(raw);
      if (_pendingUpDelta > 0 || _pendingDownDelta > 0) {
        ledger = ledger.recordDelta(
          upDelta: _pendingUpDelta,
          downDelta: _pendingDownDelta,
        );
        _pendingUpDelta = 0;
        _pendingDownDelta = 0;
        _dirty = true;
      }
      _hydrated = true;
      state = ledger;
      result = ledger;
      if (_dirty && !_suppressWrites) {
        _scheduleSave();
      }
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }
  }

  void discardPendingSave() {
    _suppressWrites = true;
    _dirty = false;
    _pendingUpDelta = 0;
    _pendingDownDelta = 0;
    _saveTimer?.cancel();
    _saveTimer = null;
  }

  Future<void> flush() async {
    await ensureHydrated();
    if (_disposed || _suppressWrites) return;
    _saveTimer?.cancel();
    _saveTimer = null;
    if (!_dirty) return;
    _dirty = false;
    await preferences.setDailyTrafficHistory(state.encode());
  }

  void recordTotalSample({required int up, required int down, DateTime? now}) {
    if (_suppressWrites) return;
    if (up < 0 || down < 0) return;
    if (!ref.read(dailyTrafficEnabledProvider)) {
      _lastTotalUp = up;
      _lastTotalDown = down;
      return;
    }

    final prevUp = _lastTotalUp;
    final prevDown = _lastTotalDown;
    _lastTotalUp = up;
    _lastTotalDown = down;

    if (prevUp == null || prevDown == null) {
      return;
    }

    final upDelta = up >= prevUp ? up - prevUp : up;
    final downDelta = down >= prevDown ? down - prevDown : down;
    if (upDelta <= 0 && downDelta <= 0) return;

    if (!_hydrated) {
      _pendingUpDelta += upDelta;
      _pendingDownDelta += downDelta;
      return;
    }

    final next = state.recordDelta(
      upDelta: upDelta,
      downDelta: downDelta,
      now: now,
    );
    if (!identical(next, state)) {
      state = next;
      _dirty = true;
      _scheduleSave();
    }
  }

  void resetSessionBaseline() {
    _lastTotalUp = 0;
    _lastTotalDown = 0;
  }

  /// Drops the cached session counter anchor so the next sample re-anchors
  /// without emitting a spurious delta (e.g. filter mode change or pause).
  void clearSessionBaseline() {
    _lastTotalUp = null;
    _lastTotalDown = null;
  }

  void clearHistory() {
    _generation++;
    _hydrated = true;
    _pendingUpDelta = 0;
    _pendingDownDelta = 0;
    state = const DailyTrafficLedger();
    if (_hydratedCompleter case final completer? when !completer.isCompleted) {
      completer.complete(state);
    }
    _dirty = false;
    _saveTimer?.cancel();
    _saveTimer = null;
    unawaited(preferences.setDailyTrafficHistory(null));
  }

  void _scheduleSave() {
    _saveTimer ??= Timer(const Duration(seconds: 5), () {
      _saveTimer = null;
      if (_disposed || !_dirty) return;
      _dirty = false;
      unawaited(preferences.setDailyTrafficHistory(state.encode()));
    });
  }
}

final dailyTrafficProvider =
    NotifierProvider<DailyTrafficNotifier, DailyTrafficLedger>(
      DailyTrafficNotifier.new,
    );

final currentQuotaForecastProvider = Provider<QuotaForecast?>((ref) {
  final info = ref.watch(
    currentProfileProvider.select((profile) => profile?.subscriptionInfo),
  );
  final ledger = ref.watch(dailyTrafficProvider);
  return forecastSubscriptionQuota(info, ledger);
});
