import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/app_extras_models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_privacy_adb_section.dart';
import 'bank_privacy_launcher_section.dart';

Future<void> showBankPrivacySheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const BankPrivacySheet(),
  );
}

class BankPrivacySheet extends ConsumerStatefulWidget {
  const BankPrivacySheet({super.key});

  @override
  ConsumerState<BankPrivacySheet> createState() => _BankPrivacySheetState();
}

class _BankPrivacySheetState extends ConsumerState<BankPrivacySheet>
    with WidgetsBindingObserver {
  late final ScrollController _controller;
  BankPrivacyStatus _status = const BankPrivacyStatus.unsupported();
  AdbPairingStatus _adbStatus = const AdbPairingStatus.unsupported();
  DeveloperPrivacyStatus? _devStatus;
  String? _busyFlag;
  var _loading = true;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    final actions = ref.read(systemActionProvider.notifier);
    final (next, adb, dev) = await (
      actions.getBankPrivacyStatus(),
      actions.getAdbPairingStatus(),
      actions.getDeveloperPrivacyStatus(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _status = next;
      _adbStatus = adb;
      _devStatus = dev;
      _loading = false;
    });
  }

  Future<void> _runAutoGrantCore() async {
    final actions = ref.read(systemActionProvider.notifier);
    final result = await actions.autoGrantBankPermissionViaAdb();
    if (!mounted) return;
    if (result.status case final updated?) {
      setState(() => _status = updated);
    }
    if (result.needsPairing) {
      final started = await actions.startAdbPairing();
      if (mounted) setState(() => _adbStatus = started);
    } else {
      await _refresh();
    }
    if (!mounted) return;
    final bannerText = result.ok
        ? result.message
        : (result.error.isNotEmpty ? result.error : result.message);
    if (bannerText.isNotEmpty) {
      dialogs.showBanner(
        bannerText,
        level: result.ok ? BannerLevel.success : BannerLevel.warning,
      );
    }
  }

  Future<void> _syncDevStatus() async {
    final dev = await ref
        .read(systemActionProvider.notifier)
        .getDeveloperPrivacyStatus();
    if (!mounted) return;
    setState(() => _devStatus = dev);
  }

  Future<void> _selectStealthMode(String mode) async {
    if (_busy) return;
    final actions = ref.read(systemActionProvider.notifier);
    final currentlyHidden = _status.isHiddenForCurrentMode;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      if (!currentlyHidden) {
        final res = await actions.setBankStealthModePreference(mode);
        if (!mounted) return;
        if (res.status case final next?) setState(() => _devStatus = next);
        await _refresh();
      } else {
        final res = await actions.enableBankPrivacy(mode: mode);
        if (!mounted) return;
        if (res.status case final next?) setState(() => _status = next);
        await _syncDevStatus();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setAutoRestoreMinutes(int minutes) async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .setBankAutoRestoreMinutes(minutes);
      if (!mounted) return;
      if (res.status case final next?) setState(() => _devStatus = next);
      if (res.ok) {
        final label = minutes > 0
            ? l.bankPrivacyAutoRestoreMinutes(minutes)
            : l.bankPrivacyAutoRestoreOff;
        dialogs.showBanner(
          l.bankPrivacyAutoRestoreSetTip(label),
          level: BannerLevel.success,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSingleFlag(
    String flag,
    bool enabled,
    String title,
  ) async {
    if (_busy || _busyFlag != null) return;
    final l = context.appLocalizations;
    setState(() => _busyFlag = flag);
    try {
      final res = await ref
          .read(systemActionProvider.notifier)
          .setDeveloperPrivacyFlag(flag: flag, enabled: enabled);
      if (!mounted) return;
      if (res.status case final next?) setState(() => _devStatus = next);
      await _refresh();
      if (!mounted) return;
      if (res.ok) {
        dialogs.showBanner(
          enabled
              ? l.bankPrivacyFlagToggledOnTip(title)
              : l.bankPrivacyFlagToggledOffTip(title),
          level: BannerLevel.success,
        );
      } else if (res.error.isNotEmpty) {
        dialogs.showBanner(res.error, level: BannerLevel.warning);
      }
    } finally {
      if (mounted) setState(() => _busyFlag = null);
    }
  }

  Future<void> _autoGrantViaAdb() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _runAutoGrantCore();
      await _syncDevStatus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startAdbPairing() async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(systemActionProvider.notifier)
          .startAdbPairing();
      if (!mounted) return;
      setState(() => _adbStatus = next);
      if (next.hasDiscoveredPort) {
        dialogs.showBanner(
          l.adbPairNotificationDetected(
            next.discoveredHost.isNotEmpty ? next.discoveredHost : '127.0.0.1',
            next.discoveredPort,
          ),
          level: BannerLevel.success,
        );
      } else if (next.shown) {
        dialogs.showBanner(l.adbPairNotificationShown);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelAdbPairing() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(systemActionProvider.notifier).cancelAdbPairing();
      if (mounted) await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _submitAdbCode({
    required String code,
    String? host,
    int? port,
  }) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final result = await actions.submitAdbPairingCode(
        code: code,
        host: host,
        port: port,
      );
      if (!mounted) return false;
      if (result.status case final updated?) {
        setState(() => _adbStatus = updated);
      }
      if (result.message.isNotEmpty) {
        dialogs.showBanner(
          result.message,
          level: result.ok ? BannerLevel.success : BannerLevel.error,
        );
      }
      if (result.ok) {
        if (result.permissionGranted) {
          await _refresh();
          await _syncDevStatus();
        } else {
          await _runAutoGrantCore();
          await _syncDevStatus();
        }
      }
      return result.ok;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBankPrivacy(bool enable) async {
    if (_busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final mode = _devStatus?.stealthMode ?? _status.stealthMode;
      final result = enable
          ? await actions.enableBankPrivacy(mode: mode)
          : await actions.disableBankPrivacy();
      if (!mounted) return;
      if (result.status case final updated?) {
        setState(() => _status = updated);
      } else {
        await _refresh();
      }
      await _syncDevStatus();
      if (!mounted) return;
      final bannerText = result.ok
          ? result.message
          : (result.error.isNotEmpty ? result.error : result.message);
      if (bannerText.isNotEmpty) {
        dialogs.showBanner(
          bannerText,
          level: result.ok ? BannerLevel.success : BannerLevel.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _buildOverviewSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final dev = _devStatus;
    final activeMode = dev?.stealthMode ?? _status.stealthMode;
    final isHidden = dev != null
        ? dev.isHiddenForCurrentMode
        : _status.isHiddenForCurrentMode;
    final hasPerm = _status.hasWriteSecureSettings;
    final statusTitle = isHidden
        ? l.bankPrivacyStatusSafe
        : l.bankPrivacyStatusExposed(_status.exposedCount);
    final statusColor = isHidden ? colors.success : colors.warning;
    final autoRestoreMin = dev?.autoRestoreMinutes ?? 0;

    return generateSection(
      atTop: true,
      items: [
        DetailRow(
          title: l.status,
          value: _loading
              ? const SkeletonText(width: 140)
              : Text(
                  statusTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: statusColor),
                ),
        ),
        DetailRow(
          title: l.bankPrivacyPermissionLabel,
          value: _loading
              ? const SkeletonText(width: 120)
              : Text(
                  hasPerm
                      ? l.bankPrivacyPermissionGranted
                      : l.bankPrivacyPermissionMissing,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(
                        color: hasPerm ? colors.success : colors.warning,
                      ),
                ),
        ),
        ListItem.toggle(
          leading: _busy
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  isHidden ? AppGlyphs.verified : AppGlyphs.lock,
                  color: isHidden ? colors.success : colors.primary,
                ),
          title: Text(l.bankPrivacyToggleTitle),
          subtitle: Text(
            isHidden ? l.bankPrivacyToggleDescOn : l.bankPrivacyToggleDescOff,
          ),
          value: isHidden,
          onChanged: (_busy || _loading)
              ? null
              : (value) => unawaited(_toggleBankPrivacy(value)),
        ),
        if (dev != null) ...[
          GroupedSectionItem(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: ConnectedButtonBar<String>(
              segments: [
                ('debug_only', l.bankPrivacyModeDebugOnlyTitle),
                ('keep_hotspot', l.bankPrivacyModeKeepHotspotTitle),
                ('full', l.bankPrivacyModeFullTitle),
              ],
              value: activeMode,
              onChanged: (mode) => unawaited(_selectStealthMode(mode)),
            ),
          ),
          ListItem<int>.options(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(l.bankPrivacyAutoRestoreTitle),
            subtitle: Text(l.bankPrivacyAutoRestoreDesc),
            options: const [0, 5, 10, 15],
            value: autoRestoreMin,
            textBuilder: (min) => min <= 0
                ? l.bankPrivacyAutoRestoreOff
                : l.bankPrivacyAutoRestoreMinutes(min),
            onChanged: (min) => unawaited(_setAutoRestoreMinutes(min)),
          ),
        ],
      ],
    );
  }

  Widget _buildPermissionSetupSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.bankPrivacySetupSection,
          items: [
            ListItem(
              leading: GlyphIcon(AppGlyphs.key, color: colors.warning),
              title: Text(l.bankPrivacyPermissionMissing),
              subtitle: Text(l.bankPrivacySetupDesc),
            ),
            DetailRow.stacked(
              leading: const GlyphIcon(AppGlyphs.code),
              title: l.bankPrivacyCopyAdbCommand,
              value: _status.adbGrantCommand,
              copyable: true,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: () {
                    unawaited(dialogs.copy(_status.adbGrantCommand));
                  },
                  child: Text(
                    l.bankPrivacyCopyAdbCommand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Expanded(
                child: OutlinedButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: () {
                    unawaited(dialogs.copy(_status.grantCommand));
                  },
                  child: Text(
                    l.bankPrivacyCopyShellCommand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: (_busy || _loading)
                ? null
                : () => unawaited(() async {
                    await _refresh();
                    await _syncDevStatus();
                  }()),
            child: Text(l.bankPrivacyRecheckPermission),
          ),
        ),
      ],
    );
  }

  Widget _buildFlagRow(
    BuildContext context, {
    required String flagKey,
    required String title,
    required bool enabled,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (_devStatus != null && _status.hasWriteSecureSettings) {
      return ListItem.toggle(
        leading: _busyFlag == flagKey
            ? const ActivityIndicator(size: 18)
            : GlyphIcon(
                enabled ? AppGlyphs.warning : AppGlyphs.checkCircle,
                color: enabled ? colors.warning : colors.success,
              ),
        title: Text(title),
        value: enabled,
        onChanged: (_busy || _busyFlag != null)
            ? null
            : (next) => unawaited(_toggleSingleFlag(flagKey, next, title)),
      );
    }
    return DetailRow(
      title: title,
      value: Text(
        enabled ? l.bankPrivacyFlagOn : l.bankPrivacyFlagHidden,
        style: AppTextStyle.subheadline
            .of(context, emphasized: true)
            .copyWith(color: enabled ? colors.warning : colors.success),
      ),
    );
  }

  Widget _buildFlagsSection(BuildContext context) {
    final l = context.appLocalizations;
    final showWireless = _status.sdkInt == 0 || _status.sdkInt >= 30;
    return generateSection(
      title: l.bankPrivacyFlagsSection,
      last: _devStatus == null,
      items: [
        _buildFlagRow(
          context,
          flagKey: 'usb',
          title: l.bankPrivacyFlagUsb,
          enabled:
              _devStatus?.usbDebuggingEnabled ?? _status.usbDebuggingEnabled,
        ),
        if (showWireless)
          _buildFlagRow(
            context,
            flagKey: 'wifi',
            title: l.bankPrivacyFlagWifi,
            enabled:
                _devStatus?.wirelessDebuggingEnabled ??
                _status.wirelessDebuggingEnabled,
          ),
        _buildFlagRow(
          context,
          flagKey: 'dev',
          title: l.bankPrivacyFlagDev,
          enabled:
              _devStatus?.developerOptionsEnabled ??
              _status.developerOptionsEnabled,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.bankPrivacyOpenDevSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () {
            unawaited(
              ref.read(systemActionProvider.notifier).openDeveloperOptions(),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;

    return Scaffold(
      title: l.bankPrivacyTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.bankPrivacyRecheckPermission,
          isLoading: _loading || _busy,
          onPressed: (_loading || _busy)
              ? null
              : () => unawaited(() async {
                  await _refresh();
                  await _syncDevStatus();
                }()),
        ),
      ],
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
                  _buildOverviewSection(context),
                  if (!_loading && !_status.hasWriteSecureSettings) ...[
                    BankPrivacyAdbSection(
                      bankStatus: _status,
                      adbStatus: _adbStatus,
                      busy: _busy,
                      onAutoGrant: _autoGrantViaAdb,
                      onStartPairing: _startAdbPairing,
                      onCancelPairing: _cancelAdbPairing,
                      onOpenWirelessDebugging: () => ref
                          .read(systemActionProvider.notifier)
                          .openWirelessDebuggingSettings(),
                      onSubmitCode: _submitAdbCode,
                    ),
                    _buildPermissionSetupSection(context),
                  ],
                  _buildFlagsSection(context),
                  if (_devStatus case final dev?)
                    BankPrivacyLauncherSection(
                      status: dev,
                      busy: _busy,
                      onStatusUpdated: (next) {
                        if (mounted) setState(() => _devStatus = next);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
