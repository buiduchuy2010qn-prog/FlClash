import 'dart:convert';

import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/mitm.dart';
import 'package:riverpod/riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';

final _start = DateTime.utc(2026, 10, 29);

MitmExchangeList _list({required bool closed, required bool pending}) =>
    MitmExchangeList(
      capturing: true,
      closed: closed,
      exchanges: [
        MitmExchangeSummary(
          id: 1,
          start: _start,
          pending: pending,
          method: 'GET',
          url: 'https://a.test/',
        ),
      ],
    );

void main() {
  testWidgets('requests are fetched again until the connection settles', (
    tester,
  ) async {
    final answers = [
      _list(closed: false, pending: false),
      _list(closed: true, pending: true),
      _list(closed: true, pending: false),
    ];
    var calls = 0;
    final mocks = coreMocks();
    when(() => mocks.api.mitmExchanges(1)).thenAnswer(
      (_) async => jsonDecode(
        jsonEncode(answers[(calls++).clamp(0, answers.length - 1)]),
      ),
    );
    final container = ProviderContainer(
      overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
    );
    addTearDown(container.dispose);
    container.read(patchClashConfigProvider.notifier).value =
        const PatchClashConfig(mitm: Mitm(enable: true, capture: true));
    container.listen(mitmExchangesProvider(1), (_, _) {});

    for (var second = 0; second < 12; second++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(calls, answers.length);
    expect(container.read(mitmExchangesProvider(1)).value, answers.last);
  });

  testWidgets(
    'stops 2s polling while capture is off and resumes when capture turns on',
    (tester) async {
      var calls = 0;
      final mocks = coreMocks();
      when(() => mocks.api.mitmExchanges(1)).thenAnswer((_) async {
        calls++;
        return jsonDecode(jsonEncode(_list(closed: false, pending: true)));
      });
      final container = ProviderContainer(
        overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
      );
      addTearDown(container.dispose);
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(mitm: Mitm(enable: true, capture: false));
      container.listen(mitmExchangesProvider(1), (_, _) {});

      await tester.pump();
      expect(calls, 1);

      for (var second = 0; second < 6; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(calls, 1);

      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(mitm: Mitm(enable: false, capture: true));
      await tester.pump();
      final callsWhileDisabled = calls;
      for (var second = 0; second < 6; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(calls, callsWhileDisabled);

      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(mitm: Mitm(enable: true, capture: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(calls, greaterThanOrEqualTo(callsWhileDisabled + 2));
    },
  );
}
