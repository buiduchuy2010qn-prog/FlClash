import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WindowsHotspotBackend {
  const WindowsHotspotBackend({
    required this.getStatus,
    required this.startHotspot,
    required this.stopHotspot,
    required this.openSettings,
  });

  static const live = WindowsHotspotBackend(
    getStatus: WindowsHotspotHelper.getStatus,
    startHotspot: WindowsHotspotHelper.startHotspot,
    stopHotspot: WindowsHotspotHelper.stopHotspot,
    openSettings: WindowsHotspotHelper.openSettings,
  );

  final Future<WindowsHotspotStatus> Function() getStatus;
  final Future<WindowsHotspotStatus> Function() startHotspot;
  final Future<WindowsHotspotStatus> Function() stopHotspot;
  final Future<bool> Function() openSettings;
}

class TetherHubAndroidSection extends ConsumerStatefulWidget {
  const TetherHubAndroidSection({super.key, this.showAndroidControls});

  final bool? showAndroidControls;

  @override
  ConsumerState<TetherHubAndroidSection> createState() =>
      _TetherHubAndroidSectionState();
}

class _TetherHubAndroidSectionState
    extends ConsumerState<TetherHubAndroidSection> {
  var _busyRoot = false;
  bool? _liveRootActive;

  bool get _visible =>
      widget.showAndroidControls ??
      (system.isAndroid || ref.read(mobileAppPluginProvider) != null);

  @override
  void initState() {
    super.initState();
    if (_visible) {
      unawaited(_syncRootState());
    }
  }

  Future<void> _syncRootState() async {
    final active = await ref
        .read(systemActionProvider.notifier)
        .isRootHotspotActive();
    if (!mounted) return;
    setState(() => _liveRootActive = active);
  }

  Future<void> _toggleRootHotspot(bool enable) async {
    if (_busyRoot) return;
    final l = context.appLocalizations;
    final actions = ref.read(systemActionProvider.notifier);
    final rootNotifier = ref.read(rootHotspotShareProvider.notifier);
    setState(() => _busyRoot = true);
    try {
      if (!enable) {
        await actions.setRootHotspotShare(false);
        rootNotifier.value = false;
        if (mounted) setState(() => _liveRootActive = false);
        return;
      }
      final ok = await actions.setRootHotspotShare(true);
      rootNotifier.value = ok;
      if (!mounted) return;
      setState(() => _liveRootActive = ok);
      dialogs.showBanner(
        ok ? l.hotspotRootEnabledTip : l.hotspotRootFailed,
        level: ok ? BannerLevel.success : BannerLevel.error,
      );
    } finally {
      if (mounted) setState(() => _busyRoot = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        widget.showAndroidControls ??
        (system.isAndroid || ref.watch(mobileAppPluginProvider) != null);
    if (!visible) return const SizedBox.shrink();

    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final savedRoot = ref.watch(rootHotspotShareProvider);
    final rootShare = _liveRootActive ?? savedRoot;
    final autoShare = ref.watch(autoShareOnVpnProvider);

    return generateSection(
      title: l.tetherHotspotSection,
      items: [
        ListItem.toggle(
          leading: _busyRoot
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.bolt,
                  color: rootShare ? colors.success : null,
                ),
          title: Text(l.hotspotRootShare),
          subtitle: Text(l.hotspotRootShareDesc),
          value: rootShare,
          onChanged: _busyRoot
              ? null
              : (value) => unawaited(_toggleRootHotspot(value)),
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.sync),
          title: Text(l.tetherAutoShareOnVpn),
          subtitle: Text(l.tetherAutoShareOnVpnDesc),
          value: autoShare,
          onChanged: (value) {
            ref.read(autoShareOnVpnProvider.notifier).value = value;
          },
        ),
      ],
    );
  }
}

class TetherHubWindowsSection extends ConsumerStatefulWidget {
  const TetherHubWindowsSection({super.key, this.backend});

  final WindowsHotspotBackend? backend;

  @override
  ConsumerState<TetherHubWindowsSection> createState() =>
      _TetherHubWindowsSectionState();
}

class _TetherHubWindowsSectionState
    extends ConsumerState<TetherHubWindowsSection> {
  WindowsHotspotStatus _status = const WindowsHotspotStatus.unsupported();
  var _loading = false;
  var _toggling = false;
  var _seq = 0;

  bool get _enabled =>
      widget.backend != null ||
      (system.isWindows && !Platform.environment.containsKey('FLUTTER_TEST'));

  WindowsHotspotBackend get _backend =>
      widget.backend ?? WindowsHotspotBackend.live;

  @override
  void initState() {
    super.initState();
    if (_enabled) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    if (_loading || _toggling) return;
    final seq = ++_seq;
    setState(() => _loading = true);
    try {
      final next = await _backend.getStatus();
      if (mounted && seq == _seq) setState(() => _status = next);
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(bool enable) async {
    if (_toggling) return;
    final l = context.appLocalizations;
    final seq = ++_seq;
    setState(() {
      _toggling = true;
      _loading = false;
    });
    try {
      if (!enable) {
        final stopped = await _backend.stopHotspot();
        if (!mounted || seq != _seq) return;
        setState(() => _status = stopped);
        if (stopped.error.isNotEmpty) {
          dialogs.showBanner(stopped.error, level: BannerLevel.warning);
        }
        return;
      }
      if (!ref.read(patchClashConfigProvider).tun.enable) {
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(enable: true));
      }
      final started = await _backend.startHotspot();
      if (!mounted || seq != _seq) return;
      setState(() => _status = started);
      if (started.active) {
        dialogs.showBanner(
          l.winHotspotStartedTip(
            started.ssid.isNotEmpty ? started.ssid : 'Windows Hotspot',
          ),
          level: BannerLevel.success,
        );
      } else {
        dialogs.showBanner(
          started.error.isNotEmpty ? started.error : l.winHotspotFailedTip,
          level: BannerLevel.error,
        );
      }
    } finally {
      if (mounted && seq == _seq) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final ssid = _status.ssid.isNotEmpty ? _status.ssid : 'Hotspot';

    return generateSection(
      title: l.winHotspotSectionTitle,
      items: [
        ListItem.toggle(
          leading: _toggling || _loading
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  _status.active ? AppGlyphs.wifi : AppGlyphs.wifiOff,
                  color: _status.active ? colors.success : null,
                ),
          title: Text(l.winHotspotToggleTitle),
          subtitle: Text(
            _status.active
                ? l.winHotspotActiveDesc(
                    ssid,
                    _status.clientCount,
                    _status.maxClients,
                  )
                : l.winHotspotToggleDesc,
          ),
          value: _status.active,
          onChanged: _toggling ? null : (value) => unawaited(_toggle(value)),
        ),
        if (_status.ssid.isNotEmpty)
          DetailRow.text(title: l.winHotspotSsidLabel, value: _status.ssid),
        DetailRow.text(
          title: l.tetherConnectedClientsTitle(_status.clientCount),
          value: '${_status.clientCount}/${_status.maxClients}',
        ),
        for (final client in _status.clients)
          DetailRow.text(
            title: client.displayName,
            value: client.mac.isNotEmpty ? client.mac : client.ip,
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.winHotspotOpenSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(_backend.openSettings()),
        ),
      ],
    );
  }
}
