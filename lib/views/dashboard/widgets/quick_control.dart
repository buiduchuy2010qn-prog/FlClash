import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_doctor_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

class QuickControlCard extends ConsumerStatefulWidget {
  const QuickControlCard({super.key});

  @override
  ConsumerState<QuickControlCard> createState() => _QuickControlCardState();
}

class _QuickControlCardState extends ConsumerState<QuickControlCard>
    with WidgetsBindingObserver {
  ShizukuTetherStatus? _tetherStatus;
  BankPrivacyStatus? _bankPrivacy;
  var _refreshing = false;
  var _testtunStoppedExternally = false;

  bool get _isAndroidMode =>
      system.isAndroid || ref.read(mobileAppPluginProvider) != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isAndroidMode) {
        unawaited(_refreshAndroidStatus());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isAndroidMode) {
      unawaited(_refreshAndroidStatus());
    }
  }

  Future<void> _refreshAndroidStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _refreshing) return;
    _refreshing = true;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final (tether, bank) = await (
        plugin.getShizukuTetherStatus(),
        actions.getBankPrivacyStatus(),
      ).wait;
      var rootActive = false;
      try {
        rootActive = await actions.isRootHotspotActive();
      } catch (_) {}
      if (!mounted) return;
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: tether.active, rootActive: rootActive);
      setState(() {
        _tetherStatus = tether;
        _bankPrivacy = bank;
        _testtunStoppedExternally = false;
      });
    } catch (_) {
    } finally {
      _refreshing = false;
    }
  }

  String _modeShort(BuildContext context, NetworkModeChoice mode) {
    final l = context.appLocalizations;
    return switch (mode) {
      NetworkModeChoice.optimize4g => l.networkMode4gTitle,
      NetworkModeChoice.speedBoost => l.networkModeSpeedTitle,
      NetworkModeChoice.standard => l.networkModeStandardTitle,
    };
  }

  Widget _tile(
    BuildContext context, {
    required Glyph glyph,
    required String title,
    required String subtitle,
    required Color? accent,
    required VoidCallback onTap,
    required bool dense,
  }) {
    final colors = context.colorScheme;
    final density = DashboardDensityScope.of(context);
    final pad = dense
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
        : EdgeInsets.all(density.isCompact ? 8 : 10);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIcon =
              !constraints.hasBoundedWidth || constraints.maxWidth >= 96;
          return Container(
            padding: pad,
            decoration: ShapeDecoration(
              color: DashboardColors.of(context).tone,
              shape: AppShape.all(dense ? 12 : 14),
            ),
            child: Row(
              spacing: showIcon ? (dense ? 6 : 8) : 0,
              children: [
                if (showIcon)
                  GlyphIcon(
                    glyph,
                    size: dense ? 16 : 18,
                    color: accent ?? colors.onSurfaceVariant,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.footnote.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.caption2
                            .of(context)
                            .copyWith(color: accent ?? colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  (String, Color?) _hotspotTileState(
    BuildContext context, {
    required bool isAndroid,
    required bool isVpnRunning,
    required bool allowLan,
    required int mixedPort,
    required bool testtunLiveActive,
    required bool rootHotspot,
    required TetherShareMode? preferredMode,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (!isAndroid) {
      return (
        allowLan ? l.allowLan : l.tetherStatusLanOff,
        allowLan ? colors.success : null,
      );
    }
    final status = _tetherStatus;
    if (testtunLiveActive ||
        (status != null && status.active && !_testtunStoppedExternally)) {
      return (
        status != null && status.connectedClients.isNotEmpty
            ? '${l.running} · ${status.connectedClients.length}'
            : l.running,
        colors.success,
      );
    }
    if (rootHotspot && isVpnRunning) {
      return (l.running, colors.success);
    }
    if (status != null && status.waitHotspotPausedByBank) {
      return (l.tetherBadgePausedBank, colors.primary);
    }
    if (status != null && status.waitHotspotArmed) {
      if (status.waitHotspotState == 'waiting_permission') {
        return (l.quickControlHotspotNeedSetup, colors.warning);
      }
      final modeLabel = status.waitHotspotMode == 'root_iptables'
          ? 'Root'
          : 'ADB';
      return (l.quickControlHotspotWaiting(modeLabel), colors.primary);
    }
    if (preferredMode == TetherShareMode.proxyLan || allowLan) {
      if (allowLan && isVpnRunning) {
        return (l.quickControlHotspotProxyOn(mixedPort), colors.success);
      }
      if (allowLan && !isVpnRunning) {
        return (l.tetherProxyNeedsVpnBadge, colors.warning);
      }
      return (l.quickControlHotspotProxyOff, null);
    }
    if (status != null) {
      final hasRoot =
          status.effectiveRootGranted || status.privilegeMode == 'root';
      final hasPriv =
          hasRoot ||
          status.adbDaemonAlive ||
          status.adbTcpActivePort > 0 ||
          status.privilegeMode == 'adb' ||
          status.privilegeMode == 'shizuku' ||
          status.state == ShizukuState.ready ||
          status.state == ShizukuState.active;
      if (preferredMode == TetherShareMode.rootIptables && !hasRoot) {
        return (l.quickControlHotspotNeedSetup, colors.warning);
      }
      if (preferredMode != TetherShareMode.rootIptables && !hasPriv) {
        return (l.quickControlHotspotNeedSetup, colors.warning);
      }
    }
    return (l.tetherHotspotToggle, null);
  }

  (String, Color?) _bankTileState(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return switch (_bankPrivacy) {
      final bank? when bank.isBankSafe => (
        l.bankPrivacyStatusSafe,
        colors.success,
      ),
      final bank? when bank.debugOnlyHidden => (
        l.bankPrivacyHeroDebugOnlyTitle,
        colors.success,
      ),
      final bank? when bank.hotspotSafeHidden => (
        l.bankPrivacyHeroHotspotSafeTitle,
        colors.primary,
      ),
      final bank? when bank.exposedCount > 0 => (
        l.bankPrivacyStatusExposed(bank.exposedCount),
        colors.warning,
      ),
      _ => (l.bankPrivacyTitle, null),
    };
  }

  void _openAndRefresh(Future<void> Function() open) {
    unawaited(() async {
      await open();
      if (mounted && _isAndroidMode) {
        unawaited(_refreshAndroidStatus());
      }
    }());
  }

  Widget _buildQuickGrid(
    BuildContext context, {
    required bool isAndroid,
    required bool dense,
    required NetworkModeChoice mode,
    required String dpiSub,
    required String? dpiBadge,
    required String hotspotSub,
    required Color? hotspotAccent,
    required String bankSub,
    required Color? bankAccent,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final dpiTile = _tile(
      context,
      glyph: AppGlyphs.bolt,
      title: l.quickControlDpiTitle,
      subtitle: dpiSub,
      accent: mode != NetworkModeChoice.standard || dpiBadge != null
          ? colors.primary
          : null,
      dense: dense,
      onTap: () => unawaited(showNetworkOptimizeSheet(context)),
    );
    final hotspotTile = _tile(
      context,
      glyph: AppGlyphs.wifi,
      title: isAndroid
          ? l.quickControlHotspotTitle
          : l.quickControlHotspotLanTitle,
      subtitle: hotspotSub,
      accent: hotspotAccent,
      dense: dense,
      onTap: () => _openAndRefresh(() => showTetherHubSheet(context)),
    );
    final topRow = Row(
      spacing: dense ? 6 : 8,
      children: [
        Expanded(child: dpiTile),
        Expanded(child: hotspotTile),
      ],
    );
    final bottomRow = Row(
      spacing: dense ? 6 : 8,
      children: [
        Expanded(
          child: _tile(
            context,
            glyph: AppGlyphs.lock,
            title: l.quickControlBankTitle,
            subtitle: bankSub,
            accent: bankAccent,
            dense: dense,
            onTap: () => _openAndRefresh(() => showBankPrivacySheet(context)),
          ),
        ),
        Expanded(
          child: _tile(
            context,
            glyph: AppGlyphs.radar,
            title: l.quickControlDoctorTitle,
            subtitle: l.smartSelfHealRun,
            accent: null,
            dense: dense,
            onTap: () => unawaited(showNetworkDoctorSheet(context)),
          ),
        ),
      ],
    );

    return DashboardCard(
      semanticLabel: l.quickControlTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: dense ? 4 : 8,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.sliders,
            title: l.quickControlTitle,
          ),
          if (dense) ...[
            Expanded(child: topRow),
            Expanded(child: bottomRow),
          ] else ...[
            topRow,
            if (isAndroid) bottomRow,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(currentNetworkModeProvider);
    final autoDecoy = ref.watch(autoDecoySniProvider);
    final customDecoy = ref.watch(customDecoySniProvider);
    final tlsFragment = ref.watch(tlsFragmentProvider);
    final liveTether = ref.watch(tetherHotspotLiveStateProvider);
    final testtunLiveActive = liveTether.testtunActive;
    final rootHotspot = liveTether.rootActive == true;
    final isVpnRunning = ref.watch(isStartProvider);
    final preferredMode = parseTetherShareMode(
      ref.watch(tetherPreferredShareModeProvider),
    );
    final allowLan = ref.watch(
      patchClashConfigProvider.select((s) => s.allowLan),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((s) => s.mixedPort),
    );
    final isAndroid =
        system.isAndroid || ref.watch(mobileAppPluginProvider) != null;
    ref.listen<bool>(appVisibleProvider, (prev, next) {
      if (prev != true && next && isAndroid) {
        unawaited(_refreshAndroidStatus());
      }
    });
    ref.listen<bool>(isStartProvider, (prev, next) {
      if (prev != next && isAndroid) {
        if (prev == true && !next && mounted) {
          setState(() => _testtunStoppedExternally = true);
        }
        unawaited(_refreshAndroidStatus());
      }
    });
    ref.listen<TetherHotspotLiveState>(tetherHotspotLiveStateProvider, (
      prev,
      next,
    ) {
      if (!isAndroid || prev == next) return;
      if (prev?.testtunActive == true && !next.testtunActive && mounted) {
        setState(() => _testtunStoppedExternally = true);
      }
      unawaited(_refreshAndroidStatus());
    });
    final density = DashboardDensityScope.of(context);
    final dense = isAndroid && density.isDesktop;
    final dpiBadge = (autoDecoy || customDecoy.trim().isNotEmpty)
        ? 'Decoy'
        : (tlsFragment ? 'Fragment' : null);
    final dpiSub = dpiBadge != null
        ? '${_modeShort(context, mode)} · $dpiBadge'
        : _modeShort(context, mode);
    final (hotspotSub, hotspotAccent) = _hotspotTileState(
      context,
      isAndroid: isAndroid,
      isVpnRunning: isVpnRunning,
      allowLan: allowLan,
      mixedPort: mixedPort,
      testtunLiveActive: testtunLiveActive,
      rootHotspot: rootHotspot,
      preferredMode: preferredMode,
    );
    final (bankSub, bankAccent) = _bankTileState(context);

    return _buildQuickGrid(
      context,
      isAndroid: isAndroid,
      dense: dense,
      mode: mode,
      dpiSub: dpiSub,
      dpiBadge: dpiBadge,
      hotspotSub: hotspotSub,
      hotspotAccent: hotspotAccent,
      bankSub: bankSub,
      bankAccent: bankAccent,
    );
  }
}
