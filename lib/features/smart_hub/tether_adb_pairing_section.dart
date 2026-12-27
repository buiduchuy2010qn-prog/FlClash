import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'hotspot_qr_sheet.dart';

class TetherAdbPairingSection extends StatelessWidget {
  const TetherAdbPairingSection({
    super.key,
    required this.status,
    required this.pairingStatus,
    required this.pairing,
    required this.showManualPair,
    required this.pairFeedback,
    required this.codeController,
    required this.hostController,
    required this.portController,
    required this.onTogglePairingNotification,
    required this.onOpenWirelessDebugging,
    required this.onToggleTcpMode,
    required this.onOpenDeveloperOptions,
    required this.onToggleManualPair,
    required this.onSubmitManualPair,
  });

  final ShizukuTetherStatus status;
  final AdbPairingStatus pairingStatus;
  final bool pairing;
  final bool showManualPair;
  final String? pairFeedback;
  final TextEditingController codeController;
  final TextEditingController hostController;
  final TextEditingController portController;
  final VoidCallback onTogglePairingNotification;
  final VoidCallback onOpenWirelessDebugging;
  final ValueChanged<bool> onToggleTcpMode;
  final VoidCallback onOpenDeveloperOptions;
  final ValueChanged<bool> onToggleManualPair;
  final VoidCallback onSubmitManualPair;

  List<Widget> _buildManualForm(BuildContext context) {
    final l = context.appLocalizations;
    return [
      FormRow(
        title: l.adbPairCodeLabel,
        trailing: FormRowTextField(
          controller: codeController,
          hintText: '123456',
          keyboardType: TextInputType.number,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
        ),
      ),
      FormRow(
        title: l.adbPairHostLabel,
        trailing: FormRowTextField(
          controller: hostController,
          hintText: '192.168.1.x',
          autocorrect: false,
          textInputAction: TextInputAction.next,
        ),
      ),
      FormRow(
        title: l.adbPairPortLabel,
        trailing: FormRowTextField(
          controller: portController,
          hintText: '37123',
          keyboardType: TextInputType.number,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          onFieldSubmitted: (_) => onSubmitManualPair(),
        ),
      ),
      if (pairFeedback != null)
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(pairFeedback!, style: AppTextStyle.caption1.of(context)),
        ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: pairing ? null : onSubmitManualPair,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (pairing)
                  const ActivityIndicator(size: 16)
                else
                  const GlyphIcon(AppGlyphs.checkCircle, fill: 1),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l.adbPairSubmit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (status.sdkInt > 0 && status.sdkInt < 30) {
      return generateSection(
        title: l.tetherLegacyAndroidTitle,
        items: [
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.tetherLegacyAndroidTitle),
            subtitle: Text(l.tetherLegacyAndroidDesc),
          ),
        ],
      );
    }

    final (adbLabel, adbColor) =
        status.privilegeMode == 'root' ||
            (status.effectiveRootGranted &&
                !status.adbPaired &&
                !status.effectiveAdbConnected)
        ? (l.tetherBackendRoot, colors.success)
        : status.adbDaemonAlive
        ? (l.adbDaemonReadyBadge, colors.success)
        : status.adbTcpActivePort > 0
        ? (l.adbTcpActiveBadge(status.adbTcpActivePort), colors.success)
        : status.effectiveAdbConnected
        ? (l.adbDaemonReadyBadge, colors.success)
        : (status.adbPaired || pairingStatus.paired)
        ? (l.adbPairedReconnectStatus, colors.warning)
        : (l.adbNotPairedStatus, colors.warning);
    final runningNotif = pairingStatus.pairingServiceRunning;

    return generateSection(
      title: l.adbPairTitle,
      items: [
        DetailRow(
          title: l.status,
          value: Text(
            adbLabel,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: adbColor),
          ),
        ),
        if (status.lastError.isNotEmpty)
          DetailRow(
            title: l.error,
            value: Text(
              status.lastError,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.error),
            ),
          ),
        ListItem(
          leading: GlyphIcon(
            runningNotif ? AppGlyphs.close : AppGlyphs.bolt,
            color: runningNotif ? colors.warning : null,
          ),
          title: Text(
            runningNotif
                ? l.adbPairNotificationShown
                : l.adbPairShowNotification,
          ),
          subtitle: Text(l.adbPairSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: onTogglePairingNotification,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.adbPairOpenSettings),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenWirelessDebugging,
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.radar),
          title: Text(l.adbDiagTitle),
          subtitle: Text(l.adbDiagDesc),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(showAdbDiagnosticSheet(context)),
        ),
        ListItem.toggle(
          title: Text(l.adbTcpModeTitle),
          subtitle: Text(l.adbTcpModeDesc),
          value: status.adbTcpMode,
          onChanged: onToggleTcpMode,
        ),
        if (!status.effectiveRootGranted &&
            status.adbTcpMode &&
            !status.usbDebuggingEnabled)
          ListItem(
            leading: GlyphIcon(AppGlyphs.info, color: colors.primary),
            title: Text(l.adbUsbDebugOfflineWarnTitle),
            subtitle: Text(l.adbUsbDebugOfflineWarnDesc),
            trailing: const GlyphIcon(AppGlyphs.openExternal),
            onTap: onOpenDeveloperOptions,
          ),
        ListItem.toggle(
          title: Text(l.adbPairManualToggle),
          value: showManualPair,
          onChanged: onToggleManualPair,
        ),
        if (showManualPair) ..._buildManualForm(context),
      ],
    );
  }
}
