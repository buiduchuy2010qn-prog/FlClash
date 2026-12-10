part of '../general.dart';

class DelayTestConcurrencyItem extends ConsumerWidget {
  const DelayTestConcurrencyItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final current = ref.watch(mobileDelayTestConcurrencyProvider);
    final options = mobileDelayTestConcurrencyOptions.contains(current)
        ? mobileDelayTestConcurrencyOptions
        : [...mobileDelayTestConcurrencyOptions, current];
    return ListItem<int>.options(
      title: Text(l.delayTestConcurrency),
      options: options,
      value: current,
      textBuilder: (value) => l.delayTestConcurrencySlots(value),
      onChanged: (value) {
        ref
            .read(mobileDelayTestConcurrencyProvider.notifier)
            .setConcurrency(value);
      },
    );
  }
}

class _AutoShareOnVpnItem extends ConsumerWidget {
  const _AutoShareOnVpnItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(autoShareOnVpnProvider);
    final l = context.appLocalizations;
    return ListItem.toggle(
      title: Text(l.tetherAutoShareOnVpn),
      subtitle: Text(l.tetherAutoShareOnVpnDesc),
      value: enabled,
      onChanged: (value) {
        ref.read(autoShareOnVpnProvider.notifier).value = value;
      },
    );
  }
}

class _AutoTestAfterSubUpdateItem extends ConsumerWidget {
  const _AutoTestAfterSubUpdateItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(autoTestAfterSubUpdateProvider);
    final l = context.appLocalizations;
    return ListItem.toggle(
      title: Text(l.autoTestAfterSubUpdate),
      subtitle: Text(l.autoTestAfterSubUpdateDesc),
      value: enabled,
      onChanged: (value) {
        ref.read(autoTestAfterSubUpdateProvider.notifier).value = value;
      },
    );
  }
}

class _AutoSortAfterDelayTestItem extends ConsumerWidget {
  const _AutoSortAfterDelayTestItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(autoSortAfterDelayTestProvider);
    final l = context.appLocalizations;
    return ListItem.toggle(
      title: Text(l.autoSortAfterDelayTest),
      subtitle: Text(l.autoSortAfterDelayTestDesc),
      value: enabled,
      onChanged: (value) {
        ref.read(autoSortAfterDelayTestProvider.notifier).value = value;
      },
    );
  }
}

class _HideTimeoutProxiesItem extends ConsumerWidget {
  const _HideTimeoutProxiesItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideTimeout = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.hideTimeoutProxies),
    );
    final l = context.appLocalizations;
    return ListItem.toggle(
      title: Text(l.hideTimeoutProxies),
      subtitle: Text(l.hideTimeoutProxiesDesc),
      value: hideTimeout,
      onChanged: (value) {
        ref
            .read(proxiesStyleSettingProvider.notifier)
            .update((state) => state.copyWith(hideTimeoutProxies: value));
      },
    );
  }
}

class _DailyTrafficEnabledItem extends ConsumerWidget {
  const _DailyTrafficEnabledItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(dailyTrafficEnabledProvider);
    final l = context.appLocalizations;
    return ListItem.toggle(
      title: Text(l.dailyTrafficRecord),
      subtitle: Text(l.dailyTrafficRecordDesc),
      value: enabled,
      onChanged: (value) {
        ref.read(dailyTrafficEnabledProvider.notifier).value = value;
      },
    );
  }
}

List<Widget> _automationItems() {
  return [
    if (system.isAndroid) const _AutoShareOnVpnItem(),
    const _AutoTestAfterSubUpdateItem(),
    const _AutoSortAfterDelayTestItem(),
    const _HideTimeoutProxiesItem(),
  ];
}
