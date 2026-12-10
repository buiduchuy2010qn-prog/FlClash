import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_privacy_adb_section.dart';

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
    final (next, adb) = await (
      actions.getBankPrivacyStatus(),
      actions.getAdbPairingStatus(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _status = next;
      _adbStatus = adb;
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

  Future<void> _autoGrantViaAdb() async {
    if (_busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      await _runAutoGrantCore();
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
        } else {
          await _runAutoGrantCore();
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
      final result = enable
          ? await actions.enableBankPrivacy(mode: _status.stealthMode)
          : await actions.disableBankPrivacy();
      if (!mounted) return;
      if (result.status case final updated?) {
        setState(() => _status = updated);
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
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _buildOverviewSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isHidden = _status.isHiddenForCurrentMode;
    final hasPerm = _status.hasWriteSecureSettings;
    final statusTitle = isHidden
        ? l.bankPrivacyStatusSafe
        : l.bankPrivacyStatusExposed(_status.exposedCount);
    final statusColor = isHidden ? colors.success : colors.warning;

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
            onPressed: (_busy || _loading) ? null : () => unawaited(_refresh()),
            child: Text(l.bankPrivacyRecheckPermission),
          ),
        ),
      ],
    );
  }

  Widget _buildFlagRow(
    BuildContext context, {
    required String title,
    required bool enabled,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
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
      last: true,
      items: [
        _buildFlagRow(
          context,
          title: l.bankPrivacyFlagUsb,
          enabled: _status.usbDebuggingEnabled,
        ),
        if (showWireless)
          _buildFlagRow(
            context,
            title: l.bankPrivacyFlagWifi,
            enabled: _status.wirelessDebuggingEnabled,
          ),
        _buildFlagRow(
          context,
          title: l.bankPrivacyFlagDev,
          enabled: _status.developerOptionsEnabled,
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
          onPressed: (_loading || _busy) ? null : () => unawaited(_refresh()),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
