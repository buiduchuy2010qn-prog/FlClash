import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

final _vpnRestartTargetProvider = Provider.autoDispose<VpnOptions?>((ref) {
  final requested = ref.watch(
    vpnOptionsProvider.select((state) => state.value?.effective),
  );
  final running = ref.watch(
    runningVpnOptionsProvider.select((state) => state?.effective),
  );
  if (requested != null && running != null && running != requested) {
    return requested;
  }
  return null;
});

class VpnManager extends ConsumerStatefulWidget {
  final Widget child;

  const VpnManager({super.key, required this.child});

  @override
  ConsumerState<VpnManager> createState() => _VpnContainerState();
}

class _VpnContainerState extends ConsumerState<VpnManager> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(_vpnRestartTargetProvider, (prev, next) {
      if (next != null && prev != next) {
        _showRestartTip();
      }
    });
    ref.listenManual(runTimeProvider, (prev, next) {
      if (prev == null && next != null) {
        unawaited(_applyAutoShareOnVpn());
      }
    });
  }

  Future<void> _applyAutoShareOnVpn() async {
    final autoShare = await ref
        .read(autoShareOnVpnProvider.notifier)
        .ensureHydrated();
    if (!autoShare || !mounted || !ref.read(isStartProvider)) return;
    final preferredMode = await ref
        .read(tetherPreferredShareModeProvider.notifier)
        .ensureHydrated();
    if (!mounted || !ref.read(isStartProvider)) return;
    final plugin = ref.read(mobileAppPluginProvider);
    final isAndroid = system.isAndroid || plugin != null;
    if (plugin != null) {
      final tetherStatus = await plugin.getShizukuTetherStatus();
      if (!mounted || !ref.read(isStartProvider)) return;
      if (tetherStatus.waitHotspotArmed ||
          tetherStatus.waitHotspotPausedByBank) {
        return;
      }
    }
    final wantsProxyLan = !isAndroid || preferredMode == 'proxyLan';
    if (wantsProxyLan && !ref.read(patchClashConfigProvider).allowLan) {
      ref
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(allowLan: true));
    }
    if (preferredMode == 'rootIptables' || preferredMode == null) {
      final rootShare = await ref
          .read(rootHotspotShareProvider.notifier)
          .ensureHydrated();
      if (rootShare && mounted && ref.read(isStartProvider)) {
        final ok = await ref
            .read(systemActionProvider.notifier)
            .setRootHotspotShare(true);
        if (mounted && ref.read(isStartProvider)) {
          ref
              .read(tetherHotspotLiveStateProvider.notifier)
              .update(rootActive: ok);
        }
      }
    }
  }

  void _showRestartTip() {
    dialogs.showBanner(
      currentAppLocalizations.vpnConfigChangeDetected,
      level: BannerLevel.warning,
      onTap: () {
        unawaited(ref.read(setupActionProvider.notifier).restartVpn());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
