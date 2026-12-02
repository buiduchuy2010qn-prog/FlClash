import 'iterable.dart';

class _RingBuffer<T> {
  final int maxLength;
  final List<T?> _slots;
  int _head = 0;
  int _length = 0;

  _RingBuffer(this.maxLength, [Iterable<T>? initial])
    : _slots = List<T?>.filled(maxLength, null) {
    if (initial != null) {
      for (final item in initial) {
        add(item);
      }
    }
  }

  int get length => _length;

  void add(T item) {
    if (_length < maxLength) {
      _slots[(_head + _length) % maxLength] = item;
      _length++;
    } else {
      _slots[_head] = item;
      _head = (_head + 1) % maxLength;
    }
  }

  void clear() {
    _slots.fillRange(0, maxLength, null);
    _head = 0;
    _length = 0;
  }

  T operator [](int index) {
    RangeError.checkValidIndex(index, this, 'index', _length);
    return _slots[(_head + index) % maxLength] as T;
  }

  void setAt(int index, T item) {
    RangeError.checkValidIndex(index, this, 'index', _length);
    _slots[(_head + index) % maxLength] = item;
  }

  List<T> toUnmodifiableList() {
    if (_length == 0) {
      return const [];
    }
    return List<T>.unmodifiable([
      for (var i = 0; i < _length; i++) _slots[(_head + i) % maxLength] as T,
    ]);
  }

  _RingBuffer<T> copy() => _RingBuffer<T>(maxLength, toUnmodifiableList());
}

class FixedList<T> {
  final int maxLength;
  final _RingBuffer<T> _ring;

  final int _revision;
  List<T>? _snapshot;

  FixedList(this.maxLength, {List<T>? list})
    : assert(maxLength > 0, 'FixedList without a cap grows without bound'),
      _ring = _RingBuffer<T>(maxLength, list),
      _revision = 0;

  FixedList._(this.maxLength, this._ring, this._revision);

  int get revision => _revision;

  void add(T item) {
    _ring.add(item);
    _snapshot = null;
  }

  void clear() {
    _ring.clear();
    _snapshot = null;
  }

  FixedList<T> append(T item) {
    add(item);
    return FixedList._(maxLength, _ring, _revision + 1);
  }

  FixedList<T> appendAll(Iterable<T> items) {
    items.forEach(_ring.add);
    _snapshot = null;
    return FixedList._(maxLength, _ring, _revision + 1);
  }

  FixedList<T> replace(Map<int, T> items) {
    items.forEach((index, item) => _ring.setAt(index, item));
    _snapshot = null;
    return FixedList._(maxLength, _ring, _revision + 1);
  }

  List<T> get list => _snapshot ??= _ring.toUnmodifiableList();

  int get length => _ring.length;

  T operator [](int index) => _ring[index];

  FixedList<T> copyWith() {
    return FixedList._(maxLength, _ring.copy(), 0);
  }

  @override
  bool operator ==(Object other) =>
      other is FixedList<T> &&
      identical(other._ring, _ring) &&
      other._revision == _revision;

  @override
  int get hashCode => Object.hash(identityHashCode(_ring), _revision);
}

/// Restores the head that [latest] trimmed off [current] so a paused view
/// stays anchored; the result is capped at [limit] from the tail.
List<T> retainTrimmedHead<T>(
  List<T> current,
  List<T> latest,
  int limit, {
  Object Function(T item)? keyOf,
}) {
  if (current.isEmpty || latest.isEmpty) {
    return latest;
  }
  final first = latest.first;
  final index = keyOf == null
      ? current.indexWhere((item) => identical(item, first))
      : current.indexWhere((item) => keyOf(item) == keyOf(first));
  if (index == 0) {
    return latest;
  }
  final head = index > 0 ? current.sublist(0, index) : current;
  return List.unmodifiable([...head, ...latest].take(limit));
}
