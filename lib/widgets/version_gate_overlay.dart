import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/version_gate.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class VersionGateOverlay extends ConsumerWidget {
  const VersionGateOverlay({super.key, required this.child});

  final Widget child;

  static const _fallbackDownloadUrl =
      'https://github.com/$repository/releases/latest';
  static const _defaultTitle = 'Update Required';
  static const _defaultDescription =
      'This version is no longer supported. Please update FlClash to continue.';

  Future<void> _openDownload(String rawUrl) async {
    final trimmed = rawUrl.trim();
    final target = trimmed.isNotEmpty ? trimmed : _fallbackDownloadUrl;
    final uri = Uri.tryParse(target);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      await launchUrl(uri);
    }
  }

  Widget _buildCard(
    BuildContext context,
    WidgetRef ref,
    VersionGateState gate,
  ) {
    final policy = gate.policy;
    final l = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final customMessage = policy?.message ?? '';
    final description = customMessage.isNotEmpty
        ? customMessage
        : _defaultDescription;
    final downloadUrl = policy?.downloadUrl ?? '';
    final cardBorder = BorderSide(color: colorScheme.outlineVariant);
    final subStyle = AppTextStyle.subheadline.of(context);
    final footStyle = AppTextStyle.footnote.of(context, emphasized: true);

    void handleRetry() {
      unawaited(ref.read(versionGateProvider.notifier).checkNow());
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: ShapeDecoration(
        color: colorScheme.surface,
        shape: AppShape.all(24).copyWith(side: cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Align(
            alignment: Alignment.center,
            child: GlyphIcon(
              AppGlyphs.warning,
              size: 42,
              color: colorScheme.error,
            ),
          ),
          Text(
            _defaultTitle,
            textAlign: TextAlign.center,
            style: AppTextStyle.title2.of(context),
          ),
          Text(
            description,
            textAlign: TextAlign.center,
            style: subStyle.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          if (policy != null && policy.latestVersion.isNotEmpty)
            Text(
              'v${policy.latestVersion}',
              textAlign: TextAlign.center,
              style: footStyle.copyWith(color: colorScheme.primary),
            ),
          FilledButton(
            onPressed: () => unawaited(_openDownload(downloadUrl)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                const GlyphIcon(AppGlyphs.cloudDownload, fill: 1),
                Flexible(
                  child: Text(
                    l.goDownload,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: gate.checking ? null : handleRetry,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                if (gate.checking) const ActivityIndicator(size: 16),
                Flexible(
                  child: Text(
                    l.ipQualityRetry,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(versionGateProvider);
    if (!gate.blocked) {
      return child;
    }
    return Stack(
      children: [
        ExcludeFocus(
          child: ExcludeSemantics(child: AbsorbPointer(child: child)),
        ),
        const ModalBarrier(dismissible: false),
        Positioned.fill(
          child: FocusScope(
            autofocus: true,
            child: ColoredBox(
              color: context.colorScheme.surface,
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: _buildCard(context, ref, gate),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
