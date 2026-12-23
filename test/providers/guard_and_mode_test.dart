import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer createContainer() {
    final container = ProviderContainer();
    container.listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    await mockPreferences();
  });

  test('expertModeProvider defaults to false and persists changes', () async {
    final container = createContainer();
    expect(container.read(expertModeProvider), isFalse);
    expect(
      await container.read(expertModeProvider.notifier).ensureHydrated(),
      isFalse,
    );

    container.read(expertModeProvider.notifier).value = true;
    await pumpEventQueue();
    expect(await preferences.getExpertMode(), isTrue);

    final reloaded = createContainer();
    expect(
      await reloaded.read(expertModeProvider.notifier).ensureHydrated(),
      isTrue,
    );
  });

  test(
    'SingleDeviceGuardNotifier captures snapshot, locks autoFailover, and restores symmetrically',
    () async {
      final container = createContainer();
      container.read(autoFailoverProvider.notifier).setEnabled(true);
      container
          .read(appSettingProvider.notifier)
          .update((s) => s.copyWith(closeConnections: false));
      container
          .read(patchClashConfigProvider.notifier)
          .update(
            (s) => s.copyWith(
              ipv6: true,
              generalOverrideKeys: {
                for (final k in s.generalOverrideKeys)
                  if (k != GeneralOverrideKey.ipv6) k,
              },
            ),
          );
      if (system.isAndroid) {
        container
            .read(vpnSettingProvider.notifier)
            .update(
              (s) => s.copyWith(
                ipv6: true,
                dnsHijacking: false,
                allowBypass: true,
              ),
            );
      } else {
        container
            .read(networkSettingProvider.notifier)
            .update((s) => s.copyWith(appendSystemDns: true));
      }

      await container.read(singleDeviceGuardProvider.notifier).enableGuard();
      expect(container.read(singleDeviceGuardProvider), isTrue);
      expect(container.read(autoFailoverProvider), isFalse);
      expect(container.read(appSettingProvider).closeConnections, isTrue);
      expect(container.read(patchClashConfigProvider).ipv6, isFalse);
      expect(
        container.read(patchClashConfigProvider).generalOverrideKeys,
        contains(GeneralOverrideKey.ipv6),
      );
      if (system.isDesktop) {
        expect(container.read(networkSettingProvider).appendSystemDns, isFalse);
        expect(
          container.read(patchClashConfigProvider).tunOverride.strictRoute,
          isTrue,
        );
      }

      await container.read(singleDeviceGuardProvider.notifier).disableGuard();
      expect(container.read(singleDeviceGuardProvider), isFalse);
      expect(container.read(autoFailoverProvider), isTrue);
      expect(container.read(appSettingProvider).closeConnections, isFalse);
      expect(container.read(patchClashConfigProvider).ipv6, isTrue);
      expect(
        container.read(patchClashConfigProvider).generalOverrideKeys,
        isNot(contains(GeneralOverrideKey.ipv6)),
      );
      expect(await preferences.getSingleDeviceGuardSnapshot(), isNull);
      if (system.isDesktop) {
        expect(container.read(networkSettingProvider).appendSystemDns, isTrue);
      }
    },
  );

  test('resolveNetworkModeChoice favors optimize4g then speedBoost', () {
    expect(
      resolveNetworkModeChoice(optimize4g: true, speedBoost: true),
      NetworkModeChoice.optimize4g,
    );
    expect(
      resolveNetworkModeChoice(optimize4g: true, speedBoost: false),
      NetworkModeChoice.optimize4g,
    );
    expect(
      resolveNetworkModeChoice(optimize4g: false, speedBoost: true),
      NetworkModeChoice.speedBoost,
    );
    expect(
      resolveNetworkModeChoice(optimize4g: false, speedBoost: false),
      NetworkModeChoice.standard,
    );
  });
}
