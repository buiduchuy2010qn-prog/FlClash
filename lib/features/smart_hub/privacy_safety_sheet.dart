import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showPrivacySafetySheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const PrivacySafetySheet(),
  );
}

class PrivacySafetySheet extends ConsumerStatefulWidget {
  const PrivacySafetySheet({super.key});

  @override
  ConsumerState<PrivacySafetySheet> createState() => _PrivacySafetySheetState();
}

class _PrivacySafetySheetState extends ConsumerState<PrivacySafetySheet> {
  late final ScrollController _controller;
  var _busyGuard = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleSingleDeviceGuard(bool enable) async {
    if (_busyGuard) return;
    final l = context.appLocalizations;
    final notifier = ref.read(singleDeviceGuardProvider.notifier);
    var mutated = false;
    Future<void> rollback() async {
      if (!mutated) return;
      try {
        if (enable) {
          await notifier.disableGuard();
        } else {
          await notifier.enableGuard();
        }
      } catch (_) {}
    }

    setState(() => _busyGuard = true);
    try {
      if (enable) {
        await notifier.enableGuard();
      } else {
        await notifier.disableGuard();
      }
      mutated = true;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        await rollback();
        if (mounted) {
          dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        }
        return;
      }
      mutated = false;
      if (enable && ref.read(coreStatusProvider) == CoreStatus.connected) {
        try {
          await ref.read(coreActionProvider.notifier).closeConnections();
        } catch (_) {}
      }
      if (mounted) {
        dialogs.showBanner(
          enable
              ? l.smartModeSingleDeviceApplied
              : l.singleDeviceGuardDisabledTip,
          level: enable ? BannerLevel.success : BannerLevel.info,
        );
      }
    } catch (e) {
      await rollback();
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busyGuard = false);
    }
  }

  Widget _buildAndroidSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.systemKillSwitch,
      last: true,
      items: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.verified),
          title: Text(l.systemKillSwitch),
          subtitle: Text(l.systemKillSwitchDesc),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(
            ref.read(systemActionProvider.notifier).openVpnSettings(),
          ),
        ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.bolt,
            color: ref.watch(oomGuardRootProvider) ? colors.success : null,
          ),
          title: Text(l.oomGuardRootTitle),
          subtitle: Text(l.oomGuardRootDesc),
          value: ref.watch(oomGuardRootProvider),
          onChanged: (v) => ref.read(oomGuardRootProvider.notifier).value = v,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final hideIp = ref.watch(appSettingProvider.select((s) => s.hideIp));
    final screenShield = ref.watch(privacyScreenShieldProvider);
    final singleDevice = ref.watch(singleDeviceGuardProvider);
    final supportsScreenShield = system.isAndroid || system.isWindows;

    return Scaffold(
      title: l.privacySafetyTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    title: l.privacySafetyTitle,
                    atTop: true,
                    last: !system.isAndroid,
                    items: [
                      ListItem.toggle(
                        leading: const GlyphIcon(AppGlyphs.eyeOff),
                        title: Text(l.hideIp),
                        subtitle: Text(l.privacySafetyDesc),
                        value: hideIp,
                        onChanged: (value) => ref
                            .read(appSettingProvider.notifier)
                            .update((s) => s.copyWith(hideIp: value)),
                      ),
                      if (supportsScreenShield)
                        ListItem.toggle(
                          leading: GlyphIcon(
                            AppGlyphs.lock,
                            color: screenShield ? colors.success : null,
                          ),
                          title: Text(l.privacyScreenShield),
                          subtitle: Text(l.privacyScreenShieldDesc),
                          value: screenShield,
                          onChanged: (value) =>
                              ref
                                      .read(
                                        privacyScreenShieldProvider.notifier,
                                      )
                                      .value =
                                  value,
                        ),
                      ListItem.toggle(
                        leading: GlyphIcon(
                          AppGlyphs.verified,
                          color: singleDevice ? colors.success : null,
                        ),
                        title: Text(l.smartModeSingleDevice),
                        subtitle: Text(
                          singleDevice
                              ? l.singleDeviceGuardLockedTip
                              : l.smartModeSingleDeviceDesc,
                        ),
                        value: singleDevice,
                        onChanged: _busyGuard
                            ? null
                            : (v) => unawaited(_toggleSingleDeviceGuard(v)),
                      ),
                    ],
                  ),
                  if (system.isAndroid) ...[
                    const SizedBox(height: infoSectionSpacing),
                    _buildAndroidSection(context),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
