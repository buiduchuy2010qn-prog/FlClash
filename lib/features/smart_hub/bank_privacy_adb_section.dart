import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef AdbCodeSubmitter =
    Future<bool> Function({required String code, String? host, int? port});

class BankPrivacyOverviewSection extends StatelessWidget {
  const BankPrivacyOverviewSection({
    super.key,
    required this.status,
    required this.loading,
    required this.busy,
    required this.onToggleStealth,
  });

  final BankPrivacyStatus status;
  final bool loading;
  final bool busy;
  final ValueChanged<bool> onToggleStealth;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isHidden = status.isHiddenForCurrentMode;
    final hasPerm = status.hasWriteSecureSettings;
    final (statusTitle, statusColor) = switch ((
      status.isBankSafe,
      status.debugOnlyHidden,
      status.hotspotSafeHidden,
    )) {
      (true, _, _) => (l.bankPrivacyStatusSafe, colors.success),
      (_, true, _) => (l.bankPrivacyHeroDebugOnlyTitle, colors.success),
      (_, _, true) => (l.bankPrivacyHeroHotspotSafeTitle, colors.primary),
      _ => (l.bankPrivacyStatusExposed(status.exposedCount), colors.warning),
    };
    final masterSubtitle = status.isBankSafe
        ? l.bankPrivacyMasterToggleDescOn
        : (status.debugOnlyHidden
              ? l.bankPrivacyMasterToggleDescDebugOnly
              : (status.hotspotSafeHidden
                    ? l.bankPrivacyMasterToggleDescKeepHotspot
                    : l.bankPrivacyMasterToggleDescOff));

    return generateSection(
      atTop: true,
      items: [
        DetailRow(
          title: l.status,
          value: loading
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
          value: loading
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
        DetailRow(
          title: l.bankPrivacyHotspotCompatLabel,
          value: loading
              ? const SkeletonText(width: 130)
              : Text(
                  status.usbDebuggingEnabled
                      ? l.bankPrivacyHotspotCompatReady
                      : l.bankPrivacyHotspotCompatPaused,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: status.usbDebuggingEnabled)
                      .copyWith(
                        color: status.usbDebuggingEnabled
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                ),
        ),
        ListItem.toggle(
          leading: busy
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  status.isBankReady
                      ? AppGlyphs.verified
                      : (isHidden ? AppGlyphs.wifi : AppGlyphs.lock),
                  color: status.isBankReady ? colors.success : colors.primary,
                ),
          title: Text(l.bankPrivacyToggleTitle),
          subtitle: Text(masterSubtitle),
          value: isHidden,
          onChanged: (busy || loading) ? null : onToggleStealth,
        ),
      ],
    );
  }
}

class BankPrivacySetupSection extends StatelessWidget {
  const BankPrivacySetupSection({
    super.key,
    required this.status,
    required this.disabled,
    required this.onRecheck,
  });

  final BankPrivacyStatus status;
  final bool disabled;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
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
              value: status.adbGrantCommand,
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
                  onPressed: () =>
                      unawaited(dialogs.copy(status.adbGrantCommand)),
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
                  onPressed: () => unawaited(dialogs.copy(status.grantCommand)),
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
            onPressed: disabled ? null : onRecheck,
            child: Text(l.bankPrivacyRecheckPermission),
          ),
        ),
      ],
    );
  }
}

class BankPrivacyAdbSection extends StatefulWidget {
  const BankPrivacyAdbSection({
    super.key,
    required this.bankStatus,
    required this.adbStatus,
    required this.busy,
    required this.onAutoGrant,
    required this.onStartPairing,
    required this.onCancelPairing,
    required this.onOpenWirelessDebugging,
    required this.onSubmitCode,
  });

  final BankPrivacyStatus bankStatus;
  final AdbPairingStatus adbStatus;
  final bool busy;
  final Future<void> Function() onAutoGrant;
  final Future<void> Function() onStartPairing;
  final Future<void> Function() onCancelPairing;
  final Future<void> Function() onOpenWirelessDebugging;
  final AdbCodeSubmitter onSubmitCode;

  @override
  State<BankPrivacyAdbSection> createState() => _BankPrivacyAdbSectionState();
}

class _BankPrivacyAdbSectionState extends State<BankPrivacyAdbSection> {
  final _codeController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController();
  var _showManualCode = false;
  var _submittingCode = false;
  String? _feedback;

  @override
  void didUpdateWidget(covariant BankPrivacyAdbSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.adbStatus;
    if (next.hasDiscoveredPort && _portController.text.isEmpty) {
      if (next.discoveredHost.isNotEmpty) {
        _hostController.text = next.discoveredHost;
      }
      _portController.text = '${next.discoveredPort}';
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    if (_submittingCode || widget.busy) return;
    final l = context.appLocalizations;
    final code = _codeController.text.trim();
    if (code.length != 6 || int.tryParse(code) == null) {
      setState(() => _feedback = l.adbPairInvalidCode);
      return;
    }
    setState(() {
      _submittingCode = true;
      _feedback = null;
    });
    try {
      final host = _hostController.text.trim();
      final port = int.tryParse(_portController.text.trim());
      final ok = await widget.onSubmitCode(
        code: code,
        host: host.isEmpty ? null : host,
        port: port,
      );
      if (ok && mounted) {
        _codeController.clear();
        setState(() => _showManualCode = false);
      }
    } finally {
      if (mounted) setState(() => _submittingCode = false);
    }
  }

  List<Widget> _buildManualCodeItems(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return [
      FormRow(
        title: l.adbPairCodeLabel,
        trailing: FormRowTextField(
          controller: _codeController,
          hintText: '123456',
          keyboardType: TextInputType.number,
          autocorrect: false,
          inputFormatters: [LengthLimitingTextInputFormatter(6)],
        ),
      ),
      FormRow(
        title: l.adbPairHostLabel,
        trailing: FormRowTextField(
          controller: _hostController,
          hintText: '127.0.0.1',
          autocorrect: false,
        ),
      ),
      FormRow(
        title: l.adbPairPortLabel,
        trailing: FormRowTextField(
          controller: _portController,
          hintText: '37123',
          keyboardType: TextInputType.number,
          autocorrect: false,
        ),
      ),
      if (_feedback case final message?)
        ListItem(
          leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
          title: Text(message),
        ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: (_submittingCode || widget.busy)
                ? null
                : () => unawaited(_submitCode()),
            child: Text(l.adbPairSubmit),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final adb = widget.adbStatus;
    final ready = adb.paired || widget.bankStatus.canAutoGrant;
    if (!adb.supported && !widget.bankStatus.canAutoGrant) {
      return const SizedBox.shrink();
    }
    final host = adb.discoveredHost.isNotEmpty
        ? adb.discoveredHost
        : '127.0.0.1';
    final statusLabel = adb.paired
        ? l.adbPairedStatus
        : (adb.hasDiscoveredPort
              ? l.adbPairNotificationDetected(host, adb.discoveredPort)
              : l.adbNotPairedStatus);

    return generateSection(
      title: l.adbPairTitle,
      items: [
        DetailRow(
          title: l.status,
          value: Text(
            statusLabel,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: ready ? colors.success : colors.warning),
          ),
        ),
        ListItem(
          leading: widget.busy
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  AppGlyphs.bolt,
                  color: ready ? colors.success : colors.primary,
                ),
          title: Text(l.bankPrivacyGrantAutoTitle),
          subtitle: Text(
            ready
                ? l.bankPrivacyGrantAutoDescReady
                : l.bankPrivacyGrantAutoDescPairFirst,
          ),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: widget.busy ? null : () => unawaited(widget.onAutoGrant()),
        ),
        if (!ready) ...[
          ListItem(
            leading: GlyphIcon(
              adb.pairingServiceRunning ? AppGlyphs.close : AppGlyphs.radar,
              color: colors.primary,
            ),
            title: Text(
              adb.pairingServiceRunning
                  ? l.adbPairNotificationShown
                  : l.adbPairShowNotification,
            ),
            subtitle: Text(l.adbPairSubtitle),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: widget.busy
                ? null
                : () => unawaited(
                    adb.pairingServiceRunning
                        ? widget.onCancelPairing()
                        : widget.onStartPairing(),
                  ),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.settings),
            title: Text(l.adbPairOpenSettings),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: () => unawaited(widget.onOpenWirelessDebugging()),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(l.adbPairManualToggle),
            trailing: GlyphIcon(
              _showManualCode ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
            ),
            onTap: () => setState(() => _showManualCode = !_showManualCode),
          ),
          if (_showManualCode) ..._buildManualCodeItems(context),
        ],
      ],
    );
  }
}

class BankCustomSafeAppsPickerSheet extends ConsumerStatefulWidget {
  const BankCustomSafeAppsPickerSheet({
    super.key,
    required this.packages,
    required this.initialSelected,
    required this.onStatusUpdated,
  });

  final List<Package> packages;
  final Set<String> initialSelected;
  final ValueChanged<BankPrivacyStatus> onStatusUpdated;

  @override
  ConsumerState<BankCustomSafeAppsPickerSheet> createState() =>
      _BankCustomSafeAppsPickerSheetState();
}

class _BankCustomSafeAppsPickerSheetState
    extends ConsumerState<BankCustomSafeAppsPickerSheet> {
  late final ScrollController _controller;
  final _searchController = TextEditingController();
  late Set<String> _selected = Set<String>.from(widget.initialSelected);
  String? _updatingPkg;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _togglePackage(Package pkg, bool added) async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _updatingPkg != null) return;
    setState(() => _updatingPkg = pkg.packageName);
    try {
      final res = await plugin.setBankCustomSafeApp(
        packageName: pkg.packageName,
        added: added,
      );
      if (!mounted) return;
      final nextStatus = res.status;
      if (nextStatus != null) {
        _selected = nextStatus.customSafeApps.toSet();
        widget.onStatusUpdated(nextStatus);
      } else if (res.ok) {
        if (added) {
          _selected.add(pkg.packageName);
        } else {
          _selected.remove(pkg.packageName);
        }
      }
      setState(() {});
    } finally {
      if (mounted) setState(() => _updatingPkg = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final query = _searchController.text.trim().toLowerCase();
    final filtered =
        [
          for (final pkg in widget.packages)
            if (!pkg.system &&
                !isEssentialBypassPackage(pkg.packageName) &&
                (query.isEmpty ||
                    pkg.label.toLowerCase().contains(query) ||
                    pkg.packageName.toLowerCase().contains(query)))
              pkg,
        ]..sort((a, b) {
          final aSel = _selected.contains(a.packageName);
          final bSel = _selected.contains(b.packageName);
          if (aSel != bSel) return aSel ? -1 : 1;
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });

    return Scaffold(
      title: l.bankPrivacyManageCustomAppsTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: generateSection(
                      atTop: true,
                      items: [
                        FormRow(
                          title: l.search,
                          trailing: FormRowTextField(
                            controller: _searchController,
                            hintText: l.bankPrivacyManageCustomAppsSearchHint,
                            autocorrect: false,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: infoSectionSpacing),
                  ),
                  if (filtered.isEmpty)
                    SliverToBoxAdapter(
                      child: generateSection(
                        items: [
                          ListItem(
                            leading: GlyphIcon(
                              AppGlyphs.info,
                              color: colors.onSurfaceVariant,
                            ),
                            title: Text(l.bankPrivacyManageCustomAppsEmpty),
                          ),
                        ],
                      ),
                    )
                  else
                    generateSliverSection<Package>(
                      items: filtered,
                      itemBuilder: (pkg) => ListItem.toggle(
                        leading: _updatingPkg == pkg.packageName
                            ? const ActivityIndicator(size: 18)
                            : GlyphIcon(
                                AppGlyphs.appsList,
                                color: _selected.contains(pkg.packageName)
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                        title: Text(
                          pkg.label.isNotEmpty ? pkg.label : pkg.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          pkg.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: _selected.contains(pkg.packageName),
                        onChanged: _updatingPkg != null
                            ? null
                            : (next) => unawaited(_togglePackage(pkg, next)),
                      ),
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
