import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_doctor_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/privilege_overview_section.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_actions.dart';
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
  bool? _vpnReadyConfirmed;
  bool? _lanPermissionGranted;
  var _refreshing = false;
  var _queuedRefresh = false;
  var _refreshEpoch = 0;
  var _testtunStoppedExternally = false;
  Timer? _vpnPollTimer;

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
    _vpnPollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted &&
          _isAndroidMode &&
          !_refreshing &&
          ref.read(appVisibleProvider) &&
          ref.read(isStartProvider) &&
          ref.read(patchClashConfigProvider).allowLan &&
          (ModalRoute.of(context)?.isCurrent ?? true)) {
        unawaited(_refreshAndroidStatus());
      }
    });
  }

  @override
  void dispose() {
    _vpnPollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isAndroidMode) {
      _refreshEpoch++;
      unawaited(_refreshAndroidStatus());
    }
  }

  Future<void> _refreshAndroidStatus() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    if (_refreshing) {
      _queuedRefresh = true;
      return;
    }
    _refreshing = true;
    final myEpoch = _refreshEpoch;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final isStarted = ref.read(isStartProvider);
      final prevSdk = _tetherStatus?.sdkInt ?? 0;
      final shouldProbePermEarly = prevSdk == 0 || prevSdk >= 37;
      final (tetherOpt, bankOpt, rootOpt, vpnOpt, permEarly) = await (
        probeBridgeBounded(plugin.getShizukuTetherStatus),
        probeBridgeBounded(actions.getBankPrivacyStatus),
        probeBridgeBounded(actions.isRootHotspotActive),
        isStarted
            ? probeBridgeBounded(plugin.isVpnReadyForTether)
            : Future<bool?>.value(false),
        shouldProbePermEarly
            ? probeBridgeBounded(plugin.hasLocalNetworkPermission)
            : Future<bool?>.value(null),
      ).wait;
      final tether = tetherOpt ?? const ShizukuTetherStatus.unsupported();
      final bank = bankOpt ?? const BankPrivacyStatus.unsupported();
      final rootActive = rootOpt ?? false;
      bool? lanGranted;
      if (tether.sdkInt > 0 && tether.sdkInt < 37) {
        lanGranted = true;
      } else {
        final probed = shouldProbePermEarly
            ? permEarly
            : await probeBridgeBounded(plugin.hasLocalNetworkPermission);
        lanGranted = probed ?? (_lanPermissionGranted == false ? false : null);
      }
      if (!mounted || myEpoch != _refreshEpoch) return;
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: tether.active, rootActive: rootActive);
      setState(() {
        _tetherStatus = tether;
        _bankPrivacy = bank;
        _vpnReadyConfirmed = isStarted ? (vpnOpt ?? false) : false;
        _lanPermissionGranted = lanGranted;
        _testtunStoppedExternally = false;
      });
    } catch (_) {
    } finally {
      _refreshing = false;
      if (_queuedRefresh && mounted) {
        _queuedRefresh = false;
        unawaited(_refreshAndroidStatus());
      }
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
      if (!allowLan) return (l.tetherStatusLanOff, null);
      if (!isVpnRunning) return (l.tetherProxyNeedsVpnBadge, colors.warning);
      return (l.allowLan, colors.success);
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
      if (allowLan) {
        final lanDenied = _lanPermissionGranted == false;
        final lanVerified = isAndroidLanPermissionVerified(
          isAndroidMode: isAndroid,
          hasPlugin: ref.read(mobileAppPluginProvider) != null,
          sdkInt: status?.sdkInt ?? 0,
          lanGranted: _lanPermissionGranted,
        );
        final vpnReady =
            isVpnRunning && (_vpnReadyConfirmed ?? (status?.vpnReady ?? false));
        if (lanDenied || !lanVerified) {
          return (l.tetherBadgeNeedLocalNet, colors.warning);
        }
        if (!vpnReady) {
          return (l.tetherProxyNeedsVpnBadge, colors.warning);
        }
        return (l.quickControlHotspotProxyOn(mixedPort), colors.success);
      }
      return (l.quickControlHotspotProxyOff, null);
    }
    if (status != null) {
      final hasRoot =
          status.effectiveRootGranted || status.privilegeMode == 'root';
      final hasPriv = isPrivilegedHotspotBackendReady(status, hasRoot: hasRoot);
      if (preferredMode == TetherShareMode.rootIptables && !hasRoot) {
        return (l.quickControlHotspotNeedSetup, colors.warning);
      }
      if (preferredMode != TetherShareMode.rootIptables && !hasPriv) {
        return (
          isAdbPairedButDisconnected(status, hasRoot: hasRoot)
              ? l.adbPairedReconnectStatus
              : l.quickControlHotspotNeedSetup,
          colors.warning,
        );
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
        _refreshEpoch++;
        final sdkInt = _tetherStatus?.sdkInt ?? 0;
        if (mounted && (sdkInt == 0 || sdkInt >= 37)) {
          setState(() => _lanPermissionGranted = null);
        }
        unawaited(_refreshAndroidStatus());
      }
    });
    ref.listen<bool>(isStartProvider, (prev, next) {
      if (prev != next && isAndroid) {
        _refreshEpoch++;
        if (prev == true && !next && mounted) {
          setState(() {
            _testtunStoppedExternally = true;
            _vpnReadyConfirmed = false;
          });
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
