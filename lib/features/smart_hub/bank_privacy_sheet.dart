import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  var _loading = true;
  var _busy = false;

  App? get _plugin => ref.read(mobileAppPluginProvider);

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
    final plugin = _plugin;
    if (plugin == null) {
      if (mounted) {
        setState(() {
          _status = const BankPrivacyStatus.unsupported();
          _loading = false;
        });
      }
      return;
    }
    final next = await plugin.getBankPrivacyStatus();
    if (!mounted) return;
    setState(() {
      _status = next;
      _loading = false;
    });
  }

  Future<void> _toggleBankPrivacy(bool enable) async {
    final plugin = _plugin;
    if (plugin == null || _busy) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _busy = true);
    try {
      final result = enable
          ? await plugin.enableBankPrivacy(mode: _status.stealthMode)
          : await plugin.disableBankPrivacy();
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
            final plugin = _plugin;
            if (plugin != null) {
              unawaited(plugin.openDeveloperOptions());
            }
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
                  if (!_loading && !_status.hasWriteSecureSettings)
                    _buildPermissionSetupSection(context),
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
