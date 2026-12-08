import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'SpeedBoostPresetNotifier restores tun.enable on desktop after disabling',
    () async {
      SharedPreferences.setMockInitialValues({});
      await preferences.rebind();

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Start with TUN explicitly disabled and verify SpeedBoost toggles it
      // on desktop, then restores tun.enable = false on disable.
      container
          .read(patchClashConfigProvider.notifier)
          .update(
            (state) => state.copyWith(tun: state.tun.copyWith(enable: false)),
          );
      expect(container.read(patchClashConfigProvider).tun.enable, isFalse);

      final notifier = container.read(speedBoostPresetProvider.notifier);
      await notifier.enablePreset();
      expect(container.read(speedBoostPresetProvider), isTrue);
      if (system.isDesktop) {
        expect(container.read(patchClashConfigProvider).tun.enable, isTrue);
      }

      await notifier.disablePresetAndRestore();
      expect(container.read(speedBoostPresetProvider), isFalse);
      expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
      expect(await preferences.getSpeedBoostSnapshot(), isNull);
    },
  );

  test(
    'toggling Optimize4g and SpeedBoost in FIFO order restores original user baseline',
    () async {
      SharedPreferences.setMockInitialValues({'betltone_0d_sync_v0936': true});
      await preferences.rebind();

      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(patchClashConfigProvider.notifier)
          .update(
            (state) => state.copyWith(
              ipv6: true,
              tun: state.tun.copyWith(enable: false),
            ),
          );

      final opt4g = container.read(optimize4gPresetProvider.notifier);
      final speed = container.read(speedBoostPresetProvider.notifier);

      await opt4g.enablePreset();
      await speed.enablePreset();
      expect(container.read(patchClashConfigProvider).ipv6, isFalse);

      // Disabling in FIFO order must still recover the original clean baseline.
      await opt4g.disablePresetAndRestore();
      expect(container.read(optimize4gPresetProvider), isFalse);
      expect(container.read(speedBoostPresetProvider), isTrue);

      await speed.disablePresetAndRestore();
      expect(container.read(speedBoostPresetProvider), isFalse);
      expect(container.read(patchClashConfigProvider).ipv6, isTrue);
      expect(container.read(patchClashConfigProvider).tun.enable, isFalse);
    },
  );
}
