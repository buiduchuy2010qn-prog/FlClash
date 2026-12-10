import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef AdbCodeSubmitter =
    Future<bool> Function({required String code, String? host, int? port});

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
      if (mounted) {
        setState(() => _submittingCode = false);
      }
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
