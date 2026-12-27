import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/connection/mitm_exchange_menu.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/connection/http_capture.dart';
import 'package:fl_clash/views/connection/requests_dns.dart';
import 'package:fl_clash/views/profiles/custom/custom.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _TestProxyGroups extends ProxyGroups {
  @override
  Stream<List<ProxyGroup>> build(int profileId) => Stream.value(const []);
}

class _TestProfileRules extends ProfileRules {
  @override
  Stream<List<Rule>> build(int profileId) => Stream.value(const []);
}

class _TestProxyDialers extends ProxyDialers {
  _TestProxyDialers(this.initial);

  final Map<int, String> initial;

  @override
  Stream<Map<int, String>> build(int profileId) => Stream.value(initial);
}

class _TestCustomProxies extends CustomProxies {
  @override
  Stream<List<CustomProxy>> build() => Stream.value(const []);
}

class _TestClashProviders extends ClashProviders {
  @override
  Stream<List<ClashProvider>> build() => Stream.value(const []);
}

class _RecordingProfilesAction extends ProfilesAction {
  final deletedIds = <int>[];

  @override
  Future<void> deleteProfile(int id) async {
    deletedIds.add(id);
  }
}

void main() {
  testWidgets(
    'mitmExchangeMenuItems bails cleanly when context unmounts during load',
    (tester) async {
      final loadGate = Completer<MitmExchange?>();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      globalState.container = container;
      List<dynamic> captured = const [];
      var showHost = true;
      late StateSetter hostSetState;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: StatefulBuilder(
              builder: (context, setState) {
                hostSetState = setState;
                if (!showHost) return const SizedBox.shrink();
                return Consumer(
                  builder: (context, ref, _) {
                    captured = mitmExchangeMenuItems(
                      context,
                      ref,
                      url: 'https://example.test/api',
                      pending: false,
                      status: 200,
                      responseSize: 10,
                      modules: const [],
                      load: () => loadGate.future,
                    );
                    return const SizedBox.shrink();
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final curlItem = captured[1];
      (curlItem.onPressed as void Function())();
      hostSetState(() => showHost = false);
      await tester.pump();

      loadGate.complete(
        MitmExchange(
          id: 7,
          start: DateTime.utc(2026),
          pending: false,
          method: 'GET',
          url: 'https://example.test/api',
          status: 200,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HttpSegmentController and DnsSegmentController fire onSelectionGone when cleared',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      var httpGone = 0;
      var dnsGone = 0;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: Consumer(
              builder: (context, ref, _) {
                final http = HttpSegmentController(
                  ref: ref,
                  httpQuery: null,
                  isMounted: () => true,
                  onSelectionGone: () => httpGone++,
                );
                final dns = DnsSegmentController(
                  ref: ref,
                  isMounted: () => true,
                  isShowing: () => true,
                  updateWhenRouteSettled: (fn) => fn(),
                  onSelectionGone: () => dnsGone++,
                );
                addTearDown(http.dispose);
                addTearDown(dns.dispose);

                container
                    .read(patchClashConfigProvider.notifier)
                    .value = const PatchClashConfig(
                  mitm: Mitm(enable: true, capture: true),
                );
                http.selected.value = 42;
                container
                    .read(patchClashConfigProvider.notifier)
                    .value = const PatchClashConfig(
                  mitm: Mitm(enable: true, capture: false),
                );

                final query = DnsQuery(
                  id: 1,
                  time: DateTime.utc(2026),
                  domain: 'gone.example',
                  type: 'A',
                  rcode: 'NOERROR',
                );
                dns.selected.value = query;
                container.read(dnsQueriesProvider.notifier).value =
                    FixedList<DnsQuery>(10);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(httpGone, 1);
      expect(dnsGone, 1);
    },
  );

  testWidgets(
    'CustomProfileView keeps new profile when exitTargets is non-empty',
    (tester) async {
      final profile = Profile.normal(label: 'Custom').copyWith(
        id: 55,
        type: ProfileType.custom,
        exitTargets: const {'OUT': 'DIRECT'},
      );
      final action = _RecordingProfilesAction();
      final container = ProviderContainer(
        overrides: [
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          profilesActionProvider.overrideWith(() => action),
          proxyGroupsProvider(55).overrideWith(_TestProxyGroups.new),
          profileRulesProvider(55).overrideWith(_TestProfileRules.new),
          proxyDialersProvider(
            55,
          ).overrideWith(() => _TestProxyDialers(const {})),
          customProxiesProvider.overrideWith(_TestCustomProxies.new),
          clashProvidersProvider.overrideWith(_TestClashProviders.new),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            child: CustomProfileView(profileId: 55, isNew: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(action.deletedIds, isEmpty);
    },
  );
}
