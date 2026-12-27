import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'liveUsageForceFindProcessProvider forces core patch without persisting findProcessMode',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(appSettingProvider.notifier).value = const AppSettingProps(
        trafficStatistics: false,
      );
      container.read(patchClashConfigProvider.notifier).value =
          const PatchClashConfig(findProcessMode: FindProcessMode.strict);

      expect(container.read(liveUsageForceFindProcessProvider), isFalse);
      expect(
        container.read(updateParamsProvider).findProcessMode,
        FindProcessMode.strict.name,
      );

      final count = container.read(
        liveUsageForceFindProcessCountProvider.notifier,
      );
      count.acquire();
      expect(container.read(liveUsageForceFindProcessProvider), isTrue);
      expect(
        container.read(patchClashConfigProvider).findProcessMode,
        FindProcessMode.strict,
      );
      expect(
        container.read(updateParamsProvider).findProcessMode,
        FindProcessMode.always.name,
      );

      // Core echoing back the forced mode must not clobber the saved setting.
      container
          .read(setupActionProvider.notifier)
          .adoptCoreGeneral(const GeneralChange(findProcessMode: 'always'));
      expect(
        container.read(patchClashConfigProvider).findProcessMode,
        FindProcessMode.strict,
      );

      // Overlapping acquires stay active until the final panel releases.
      count.acquire();
      count.release();
      expect(container.read(liveUsageForceFindProcessProvider), isTrue);

      count.release();
      expect(container.read(liveUsageForceFindProcessProvider), isFalse);
      expect(
        container.read(updateParamsProvider).findProcessMode,
        FindProcessMode.strict.name,
      );
      expect(
        container.read(patchClashConfigProvider).findProcessMode,
        FindProcessMode.strict,
      );
    },
  );
}
