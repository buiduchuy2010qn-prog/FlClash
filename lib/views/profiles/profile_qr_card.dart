import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

enum ProfileQrCardTheme { light, dark, accent }

final _forbiddenFileChars = RegExp(r'[\\/:*?"<>|\x00-\x1F]+');
final _multiUnderscore = RegExp(r'_+');
final _whitespaceRun = RegExp(r'\s+');

String profileQrExportFileName(String label) {
  final cleaned = label
      .trim()
      .replaceAll(_forbiddenFileChars, '_')
      .replaceAll(_whitespaceRun, '_')
      .replaceAll(_multiUnderscore, '_')
      .replaceAll(RegExp(r'^[_.]+|[_.]+$'), '');
  final stem = cleaned.isEmpty
      ? 'Subscription'
      : (cleaned.length > 48 ? cleaned.substring(0, 48) : cleaned);
  return 'FlClash_QR_$stem.png';
}

String profileQrSafeHost(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return '';
  return uri.host.toLowerCase();
}

String profileQrClashUri({required String url, required String label}) {
  final trimmedUrl = url.trim();
  final trimmedLabel = label.trim();
  return Uri(
    scheme: 'clash',
    host: 'install-config',
    queryParameters: {
      'url': trimmedUrl,
      if (trimmedLabel.isNotEmpty) 'name': trimmedLabel,
    },
  ).toString();
}

String profileQrPayload({
  required String url,
  required String label,
  required bool embedName,
}) {
  final trimmedUrl = url.trim();
  if (!embedName) return trimmedUrl;
  final clashUri = profileQrClashUri(url: trimmedUrl, label: label);
  return QrCodeView.fits(clashUri) ? clashUri : trimmedUrl;
}

String formatProfileQrDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d/$m/${date.year}';
}

Future<Uint8List?> captureRepaintBoundaryPng(
  GlobalKey boundaryKey, {
  double pixelRatio = 3.0,
}) async {
  final renderObject = boundaryKey.currentContext?.findRenderObject();
  if (renderObject is! RenderRepaintBoundary) return null;
  final image = await renderObject.toImage(pixelRatio: pixelRatio);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

@immutable
class _QrPosterPalette {
  final Color backdropTop;
  final Color backdropBottom;
  final Color cardFill;
  final Color cardBorder;
  final Color sheen;
  final Color title;
  final Color subtitle;
  final Color divider;
  final Color tileFill;
  final Color pillFill;
  final Color pillForeground;
  final Color progressTrack;
  final Color progressFill;
  final Color qrStageBorder;
  final Color shadow;

  const _QrPosterPalette({
    required this.backdropTop,
    required this.backdropBottom,
    required this.cardFill,
    required this.cardBorder,
    required this.sheen,
    required this.title,
    required this.subtitle,
    required this.divider,
    required this.tileFill,
    required this.pillFill,
    required this.pillForeground,
    required this.progressTrack,
    required this.progressFill,
    required this.qrStageBorder,
    required this.shadow,
  });

  factory _QrPosterPalette.resolve(ProfileQrCardTheme theme, Color accent) {
    final readableLightAccent = Color.lerp(
      accent,
      const Color(0xFF10131C),
      0.18,
    )!;
    return switch (theme) {
      ProfileQrCardTheme.light => _QrPosterPalette(
        backdropTop: const Color(0xFFF3F5FA),
        backdropBottom: const Color(0xFFE7ECF5),
        cardFill: const Color(0xFFFFFFFF),
        cardBorder: const Color(0xFFDDE3EF),
        sheen: accent.withValues(alpha: 0.08),
        title: const Color(0xFF10131C),
        subtitle: const Color(0xFF5A6377),
        divider: const Color(0xFFE7ECF4),
        tileFill: const Color(0xFFF4F6FB),
        pillFill: accent.withValues(alpha: 0.12),
        pillForeground: readableLightAccent,
        progressTrack: const Color(0xFFE4E9F2),
        progressFill: accent,
        qrStageBorder: const Color(0xFFE2E7F0),
        shadow: const Color(0x1610131C),
      ),
      ProfileQrCardTheme.dark => _QrPosterPalette(
        backdropTop: const Color(0xFF0A0D14),
        backdropBottom: const Color(0xFF141A27),
        cardFill: const Color(0xFF171C28),
        cardBorder: const Color(0x1FFFFFFF),
        sheen: accent.withValues(alpha: 0.18),
        title: const Color(0xFFF8FAFC),
        subtitle: const Color(0xFF9EA8BC),
        divider: const Color(0x18FFFFFF),
        tileFill: const Color(0xFF202636),
        pillFill: accent.withValues(alpha: 0.24),
        pillForeground: const Color(0xFFFFFFFF),
        progressTrack: const Color(0xFF2C3448),
        progressFill: accent,
        qrStageBorder: const Color(0x28FFFFFF),
        shadow: const Color(0x55000000),
      ),
      ProfileQrCardTheme.accent => _QrPosterPalette(
        backdropTop: Color.lerp(accent, const Color(0xFF0A0E18), 0.50)!,
        backdropBottom: Color.lerp(accent, const Color(0xFF070A12), 0.78)!,
        cardFill: Color.lerp(accent, const Color(0xFF111624), 0.62)!,
        cardBorder: const Color(0x2EFFFFFF),
        sheen: const Color(0x24FFFFFF),
        title: const Color(0xFFFFFFFF),
        subtitle: const Color(0xFFD6DEEE),
        divider: const Color(0x24FFFFFF),
        tileFill: const Color(0x22000000),
        pillFill: const Color(0x29FFFFFF),
        pillForeground: const Color(0xFFFFFFFF),
        progressTrack: const Color(0x33FFFFFF),
        progressFill: const Color(0xFFFFFFFF),
        qrStageBorder: const Color(0x3DFFFFFF),
        shadow: const Color(0x50000000),
      ),
    };
  }
}

class ProfileQrPosterCard extends StatelessWidget {
  final String displayName;
  final String qrData;
  final String host;
  final ProfileQrCardTheme theme;
  final bool showHost;
  final bool showPlanInfo;
  final bool embedName;
  final SubscriptionInfo? subscriptionInfo;
  final String? versionLabel;
  final DateTime? createdAt;

  const ProfileQrPosterCard({
    super.key,
    required this.displayName,
    required this.qrData,
    required this.host,
    required this.theme,
    required this.showHost,
    required this.showPlanInfo,
    required this.embedName,
    this.subscriptionInfo,
    this.versionLabel,
    this.createdAt,
  });

  static const cardWidth = 360.0;

  Widget _buildHeader(BuildContext context, _QrPosterPalette p) {
    final l = context.appLocalizations;
    return Row(
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: p.tileFill,
            shape: AppShape.all(
              AppCorner.fit(34),
            ).copyWith(side: BorderSide(color: p.cardBorder)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Image.asset('assets/images/icon.png', width: 24, height: 24),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.headline
                .of(context, emphasized: true)
                .copyWith(color: p.title, letterSpacing: -0.2),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: p.pillFill,
              shape: AppShape.full,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                l.subQrBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.caption2
                    .of(context, emphasized: true)
                    .copyWith(color: p.pillForeground, letterSpacing: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanStrip(
    BuildContext context,
    _QrPosterPalette p,
    SubscriptionInfo info,
  ) {
    final l = context.appLocalizations;
    final used = info.upload + info.download;
    final hasTotal = info.total > 0;
    final usage = info.usage;
    final expire = info.expireDate;
    const tabular = [FontFeature.tabularFigures()];
    return Row(
      spacing: 8,
      children: [
        if (hasTotal)
          Expanded(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: p.tileFill,
                shape: AppShape.md,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      l.subQrTrafficLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption2
                          .of(context)
                          .copyWith(color: p.subtitle),
                    ),
                    Text(
                      '${used.traffic.show} / ${info.total.traffic.show}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption1
                          .of(context, emphasized: true)
                          .copyWith(color: p.title, fontFeatures: tabular),
                    ),
                    if (usage != null)
                      ClipPath.shape(
                        shape: AppShape.full,
                        child: SizedBox(
                          height: 4,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: p.progressTrack,
                              shape: AppShape.full,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: FractionallySizedBox(
                                widthFactor: usage.clamp(0.03, 1.0),
                                heightFactor: 1,
                                child: DecoratedBox(
                                  decoration: ShapeDecoration(
                                    color: p.progressFill,
                                    shape: AppShape.full,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: DecoratedBox(
            decoration: ShapeDecoration(color: p.tileFill, shape: AppShape.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    l.subQrExpireLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: p.subtitle),
                  ),
                  Text(
                    expire != null
                        ? formatProfileQrDate(expire)
                        : l.subQrUnlimited,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: p.title, fontFeatures: tabular),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQrStage(BuildContext context, _QrPosterPalette p) {
    final l = context.appLocalizations;
    final fits = QrCodeView.fits(qrData);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: AppShape.all(
          AppCorner.lg,
        ).copyWith(side: BorderSide(color: p.qrStageBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: fits
            ? QrCodeView(data: qrData, size: 224)
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l.qrcodeTooLongTip,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: const Color(0xFF333947)),
                ),
              ),
      ),
    );
  }

  Widget _buildHostPill(BuildContext context, _QrPosterPalette p) {
    return Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(color: p.tileFill, shape: AppShape.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              ExcludeSemantics(
                child: GlyphIcon(AppGlyphs.link, size: 12, color: p.subtitle),
              ),
              Flexible(
                child: Text(
                  host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: p.subtitle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    _QrPosterPalette p, {
    required String ver,
    required String dateText,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$appName $ver',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption2
                .of(context, emphasized: true)
                .copyWith(color: p.subtitle),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          dateText,
          maxLines: 1,
          style: AppTextStyle.caption2
              .of(context)
              .copyWith(
                color: p.subtitle,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final p = _QrPosterPalette.resolve(theme, context.colorScheme.primary);
    final info = subscriptionInfo;
    final hasPlan = info != null && (info.total > 0 || info.expire > 0);
    final dateText = formatProfileQrDate(createdAt ?? DateTime.now());
    final ver =
        versionLabel ?? installedVersionLabel(globalState.packageInfo.version);
    final cardShape = AppShape.all(AppCorner.xl);

    return SizedBox(
      width: cardWidth,
      child: ClipPath.shape(
        shape: cardShape,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.backdropTop, p.backdropBottom],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: p.cardFill,
                shape: cardShape.copyWith(
                  side: BorderSide(color: p.cardBorder),
                ),
                shadows: [
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipPath.shape(
                shape: cardShape,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [p.sheen, p.sheen.withValues(alpha: 0)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(context, p),
                        const SizedBox(height: 14),
                        Text(
                          displayName.trim().isEmpty
                              ? appName
                              : displayName.trim(),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.title3
                              .of(context, emphasized: true)
                              .copyWith(color: p.title, height: 1.2),
                        ),
                        if (showHost && host.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildHostPill(context, p),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 1,
                          child: ColoredBox(color: p.divider),
                        ),
                        const SizedBox(height: 16),
                        Center(child: _buildQrStage(context, p)),
                        const SizedBox(height: 10),
                        Text(
                          embedName ? l.subQrScanHintNamed : l.subQrScanHint,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.caption2
                              .of(context)
                              .copyWith(color: p.subtitle),
                        ),
                        if (showPlanInfo && hasPlan) ...[
                          const SizedBox(height: 12),
                          _buildPlanStrip(context, p, info),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 1,
                          child: ColoredBox(color: p.divider),
                        ),
                        const SizedBox(height: 10),
                        _buildFooter(context, p, ver: ver, dateText: dateText),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
