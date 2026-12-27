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
  var _autoShareSeq = 0;
  var _autoShareInFlight = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(_vpnRestartTargetProvider, (prev, next) {
      if (next != null && prev != next) {
        _showRestartTip();
      }
    });
    ref.listenManual(isStartProvider, (prev, next) {
      if (prev == true && !next) {
        _autoShareSeq++;
      }
    });
    ref.listenManual(runningVpnOptionsProvider, (prev, next) {
      if (prev?.enable != true && next?.enable == true) {
        unawaited(_applyAutoShareOnVpn());
      }
    });
    ref.listenManual(runTimeProvider, (prev, next) {
      if (prev == null && next != null) {
        unawaited(_applyAutoShareOnVpn());
      }
    });
  }

  Future<void> _applyAutoShareOnVpn() async {
    if (_autoShareInFlight) return;
    final seq = ++_autoShareSeq;
    _autoShareInFlight = true;
    try {
      await _runAutoShareOnVpn(seq);
    } finally {
      _autoShareInFlight = false;
    }
  }

  Future<void> _runAutoShareOnVpn(int seq) async {
    final autoShare = await ref
        .read(autoShareOnVpnProvider.notifier)
        .ensureHydrated();
    if (!autoShare || !mounted || !ref.read(isStartProvider)) return;
    final preferredMode = await ref
        .read(tetherPreferredShareModeProvider.notifier)
        .ensureHydrated();
    bool stillWanted() =>
        seq == _autoShareSeq &&
        mounted &&
        ref.read(isStartProvider) &&
        ref.read(autoShareOnVpnProvider) &&
        ref.read(tetherPreferredShareModeProvider) == preferredMode;
    if (!stillWanted()) return;
    final plugin = ref.read(mobileAppPluginProvider);
    final isAndroid = system.isAndroid || plugin != null;
    if (plugin != null) {
      if (preferredMode == 'autoTesttun') return;
      final ShizukuTetherStatus tetherStatus;
      try {
        tetherStatus = await plugin.getShizukuTetherStatus();
      } catch (_) {
        return;
      }
      if (!stillWanted() || tetherStatus.sdkInt == 0) return;
      if (tetherStatus.waitHotspotArmed ||
          tetherStatus.waitHotspotPausedByBank) {
        return;
      }
      if (preferredMode == 'proxyLan') {
        try {
          if (!await plugin.isVpnReadyForTether() || !stillWanted()) return;
          if (tetherStatus.sdkInt >= 37 &&
              !await plugin.hasLocalNetworkPermission()) {
            return;
          }
          if (!stillWanted()) return;
        } catch (_) {
          return;
        }
      } else if (preferredMode == 'rootIptables') {
        if (!tetherStatus.effectiveRootGranted) return;
        try {
          if (!await plugin.isVpnReadyForTether() || !stillWanted()) return;
        } catch (_) {
          return;
        }
      } else {
        return;
      }
    }
    final wantsProxyLan = !isAndroid || preferredMode == 'proxyLan';
    if (wantsProxyLan && !ref.read(patchClashConfigProvider).allowLan) {
      ref
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(allowLan: true));
    }
    if (preferredMode == 'rootIptables') {
      final rootShare = await ref
          .read(rootHotspotShareProvider.notifier)
          .ensureHydrated();
      if (rootShare && stillWanted()) {
        final ok = await ref
            .read(systemActionProvider.notifier)
            .setRootHotspotShare(true);
        if (stillWanted()) {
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
