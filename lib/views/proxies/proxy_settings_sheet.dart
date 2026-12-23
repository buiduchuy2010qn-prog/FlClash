import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showProxySettingsSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const ProxySettingsSheet(),
  );
}

class ProxySettingsSheet extends ConsumerWidget {
  const ProxySettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final autoFailover = ref.watch(autoFailoverProvider);
    final singleDevice = ref.watch(singleDeviceGuardProvider);
    final autoTestAfterSub = ref.watch(autoTestAfterSubUpdateProvider);
    final autoSort = ref.watch(autoSortAfterDelayTestProvider);
    final hideTimeout = ref.watch(
      proxiesStyleSettingProvider.select((s) => s.hideTimeoutProxies),
    );
    final concurrency = ref.watch(mobileDelayTestConcurrencyProvider);

    return Scaffold(
      title: l.proxySettingsTitle,
      body: Builder(
        builder: (context) => ListView(
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            generateSection(
              title: l.proxySettingsTitle,
              atTop: true,
              last: true,
              items: [
                ListItem.toggle(
                  leading: GlyphIcon(
                    AppGlyphs.swap,
                    color: singleDevice
                        ? colors.warning
                        : (autoFailover ? colors.success : null),
                  ),
                  title: Text(l.smartFailoverTitle),
                  subtitle: Text(
                    singleDevice
                        ? l.singleDeviceGuardLockedTip
                        : l.smartFailoverDesc,
                  ),
                  value: singleDevice ? false : autoFailover,
                  onChanged: singleDevice
                      ? null
                      : (v) => ref
                            .read(autoFailoverProvider.notifier)
                            .setEnabled(v),
                ),
                ListItem.toggle(
                  leading: const GlyphIcon(AppGlyphs.sync),
                  title: Text(l.autoTestAfterSubUpdate),
                  subtitle: Text(l.autoTestAfterSubUpdateDesc),
                  value: autoTestAfterSub,
                  onChanged: (v) =>
                      ref.read(autoTestAfterSubUpdateProvider.notifier).value =
                          v,
                ),
                ListItem.toggle(
                  leading: const GlyphIcon(AppGlyphs.sort),
                  title: Text(l.autoSortAfterDelayTest),
                  subtitle: Text(l.autoSortAfterDelayTestDesc),
                  value: autoSort,
                  onChanged: (v) =>
                      ref.read(autoSortAfterDelayTestProvider.notifier).value =
                          v,
                ),
                ListItem.toggle(
                  leading: const GlyphIcon(AppGlyphs.eyeOff),
                  title: Text(l.hideTimeoutProxies),
                  subtitle: Text(l.hideTimeoutProxiesDesc),
                  value: hideTimeout,
                  onChanged: (v) => ref
                      .read(proxiesStyleSettingProvider.notifier)
                      .update((s) => s.copyWith(hideTimeoutProxies: v)),
                ),
                ConfigOptionsItem<int>(
                  leading: const GlyphIcon(AppGlyphs.clock),
                  title: (l) => l.delayTestTimeout,
                  options: delayTestTimeoutOptions,
                  textBuilder: (value) => '$value ms',
                  selector: appSettingProvider.select(
                    (state) => state.delayTestTimeout,
                  ),
                  onChanged: (ref, value) => ref
                      .read(appSettingProvider.notifier)
                      .update(
                        (state) => state.copyWith(delayTestTimeout: value),
                      ),
                ),
                if (system.isAndroid)
                  ListItem<int>.options(
                    leading: const GlyphIcon(AppGlyphs.bolt),
                    title: Text(l.delayTestConcurrency),
                    options: mobileDelayTestConcurrencyOptions,
                    value: concurrency,
                    textBuilder: (v) => '$v',
                    onChanged: (v) {
                      ref
                          .read(mobileDelayTestConcurrencyProvider.notifier)
                          .setConcurrency(v);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
