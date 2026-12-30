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

  static const _fallbackDownloadUrl = 'https://github.com/$repository/releases';
  static final _fallbackDownloadUri = Uri.parse(_fallbackDownloadUrl);

  @visibleForTesting
  static Future<bool> Function(Uri uri) launchDownload = launchUrl;

  @visibleForTesting
  static Uri resolveTrustedDownloadUri(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443)) {
      return _fallbackDownloadUri;
    }
    final segments = uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    final hasUnsafeSegment = segments.any(
      (segment) =>
          segment == '.' ||
          segment == '..' ||
          segment.contains('/') ||
          segment.contains(r'\'),
    );
    if (hasUnsafeSegment) {
      return _fallbackDownloadUri;
    }
    final host = uri.host.toLowerCase();
    final repoParts = repository.toLowerCase().split('/');
    final owner = repoParts.first;
    final repo = repoParts.last;
    final isTrustedGithub =
        host == 'github.com' &&
        segments.length >= 2 &&
        segments[0].toLowerCase() == owner &&
        segments[1].toLowerCase() == repo;
    final isTrustedPages =
        host == '$owner.github.io' &&
        segments.isNotEmpty &&
        segments[0].toLowerCase() == repo;
    if (isTrustedGithub || isTrustedPages) {
      return uri;
    }
    return _fallbackDownloadUri;
  }

  Future<void> _openDownload(String rawUrl) async {
    await launchDownload(resolveTrustedDownloadUri(rawUrl));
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
        : l.updateRequiredDesc;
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
            l.updateRequiredTitle,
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
