import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('never runs more than the configured number of tasks at once', () async {
    final pool = TaskPool(3);
    final gates = <Completer<void>>[];
    var running = 0;
    var peak = 0;

    final runs = List.generate(12, (_) {
      return pool.run(() async {
        running++;
        peak = running > peak ? running : peak;
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        running--;
      });
    });

    var released = 0;
    while (released < 12) {
      await Future<void>.delayed(Duration.zero);
      while (released < gates.length) {
        gates[released++].complete();
      }
    }
    await Future.wait(runs);

    expect(peak, 3);
    expect(pool.activeCount, 0);
    expect(pool.pendingCount, 0);
  });

  test('admits queued tasks in the order they arrived', () async {
    final pool = TaskPool(1);
    final order = <int>[];
    final runs = List.generate(
      5,
      (index) => pool.run(() async {
        order.add(index);
      }),
    );

    await Future.wait(runs);

    expect(order, [0, 1, 2, 3, 4]);
  });

  test('hands the slot on when a task throws', () async {
    final pool = TaskPool(1);
    await expectLater(
      pool.run(() async => throw StateError('boom')),
      throwsStateError,
    );

    expect(await pool.run(() async => 'next'), 'next');
    expect(pool.activeCount, 0);
  });

  test('supports runtime concurrency increase and shrink', () async {
    final pool = TaskPool(1);
    final gates = List.generate(4, (_) => Completer<void>());
    final started = <int>[];

    final runs = List.generate(
      4,
      (i) => pool.run(() async {
        started.add(i);
        await gates[i].future;
      }),
    );
    await Future<void>.delayed(Duration.zero);
    expect(started, [0]);

    pool.concurrency = 3;
    await Future<void>.delayed(Duration.zero);
    expect(started, [0, 1, 2]);
    expect(pool.activeCount, 3);

    pool.concurrency = 1;
    gates[0].complete();
    await Future<void>.delayed(Duration.zero);
    // 2 tasks remain active above limit 1, so task 3 stays queued.
    expect(started, [0, 1, 2]);

    gates[1].complete();
    gates[2].complete();
    await Future<void>.delayed(Duration.zero);
    expect(started, [0, 1, 2, 3]);

    gates[3].complete();
    await Future.wait(runs);
    expect(pool.activeCount, 0);
    expect(pool.pendingCount, 0);
  });
}
