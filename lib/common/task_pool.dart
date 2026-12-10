import 'dart:async';
import 'dart:collection';

class TaskPool {
  TaskPool(int concurrency) : _concurrency = concurrency {
    assert(concurrency > 0);
  }

  int _concurrency;

  final Queue<Completer<void>> _waiting = Queue();
  int _active = 0;

  int get concurrency => _concurrency;

  set concurrency(int value) {
    assert(value > 0);
    if (value <= 0 || value == _concurrency) {
      return;
    }
    _concurrency = value;
    while (_active < _concurrency && _waiting.isNotEmpty) {
      _active++;
      _waiting.removeFirst().complete();
    }
  }

  int get activeCount => _active;

  int get pendingCount => _waiting.length;

  int get idleSlots =>
      _waiting.isEmpty && _active < _concurrency ? _concurrency - _active : 0;

  Future<T> run<T>(Future<T> Function() task) async {
    if (_active >= _concurrency || _waiting.isNotEmpty) {
      final waiter = Completer<void>();
      _waiting.add(waiter);
      await waiter.future;
    } else {
      _active++;
    }
    try {
      return await task();
    } finally {
      if (_active <= _concurrency && _waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      } else {
        _active--;
      }
    }
  }
}
