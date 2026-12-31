import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/wallpaper.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

LiquidGlassMode liquidGlassModeOf(BuildContext context) {
  if (!LiquidGlassScope.of(context)) return LiquidGlassMode.none;
  return switch (LiquidGlassScope.qualityOf(context)) {
    LiquidGlassQuality.standard => LiquidGlassMode.standard,
    LiquidGlassQuality.ultra => LiquidGlassMode.ultra,
  };
}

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
  final double blurSigma;
  final double backdropBlurSigma;
  final Color backdropTop;
  final Color backdropBottom;
  final Color glowPrimary;
  final Color glowSecondary;
  final Color wallpaperScrim;
  final Color cardFill;
  final Color cardBorder;
  final Color sheen;
  final Color title;
  final Color subtitle;
  final Color divider;
  final Color tileFill;
  final Color tileBorder;
  final Color pillFill;
  final Color pillForeground;
  final Color progressTrack;
  final Color progressFill;
  final Color qrStageBorder;
  final Color shadow;

  bool get isGlass => blurSigma > 0;

  const _QrPosterPalette({
    required this.blurSigma,
    required this.backdropBlurSigma,
    required this.backdropTop,
    required this.backdropBottom,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.wallpaperScrim,
    required this.cardFill,
    required this.cardBorder,
    required this.sheen,
    required this.title,
    required this.subtitle,
    required this.divider,
    required this.tileFill,
    required this.tileBorder,
    required this.pillFill,
    required this.pillForeground,
    required this.progressTrack,
    required this.progressFill,
    required this.qrStageBorder,
    required this.shadow,
  });

  factory _QrPosterPalette.fromTheme(
    ColorScheme colors,
    LiquidGlassMode glassMode,
  ) {
    final dark = colors.brightness == Brightness.dark;
    final accent = colors.primary;
    final tertiary = colors.tertiary;
    final pageColor = SurfaceLevel.page.colorOf(colors);
    final cardColor = SurfaceLevel.card.colorOf(colors);
    final blockColor = SurfaceLevel.block.colorOf(colors);

    if (glassMode == LiquidGlassMode.none) {
      return _QrPosterPalette(
        blurSigma: 0,
        backdropBlurSigma: 0,
        backdropTop: Color.alphaBlend(
          accent.withValues(alpha: dark ? 0.08 : 0.06),
          pageColor,
        ),
        backdropBottom: pageColor,
        glowPrimary: const Color(0x00000000),
        glowSecondary: const Color(0x00000000),
        wallpaperScrim: pageColor.withValues(alpha: dark ? 0.72 : 0.76),
        cardFill: cardColor,
        cardBorder: colors.outlineVariant.withValues(alpha: dark ? 0.55 : 0.75),
        sheen: accent.withValues(alpha: dark ? 0.10 : 0.06),
        title: colors.onSurface,
        subtitle: colors.onSurfaceVariant,
        divider: colors.outlineVariant.withValues(alpha: 0.45),
        tileFill: blockColor,
        tileBorder: colors.outlineVariant.withValues(alpha: 0.35),
        pillFill: colors.primaryContainer,
        pillForeground: colors.onPrimaryContainer,
        progressTrack: colors.surfaceContainerHighest,
        progressFill: accent,
        qrStageBorder: colors.outlineVariant.withValues(alpha: 0.55),
        shadow: colors.shadow.withValues(alpha: dark ? 0.36 : 0.10),
      );
    }

    final ultra = glassMode == LiquidGlassMode.ultra;
    final blurSigma = ultra ? 24.0 : 14.0;
    final backdropBlurSigma = ultra ? 18.0 : 12.0;

    if (dark) {
      return _QrPosterPalette(
        blurSigma: blurSigma,
        backdropBlurSigma: backdropBlurSigma,
        backdropTop: Color.alphaBlend(
          accent.withValues(alpha: ultra ? 0.28 : 0.16),
          pageColor,
        ),
        backdropBottom: Color.alphaBlend(
          tertiary.withValues(alpha: ultra ? 0.22 : 0.12),
          pageColor,
        ),
        glowPrimary: accent.withValues(alpha: ultra ? 0.36 : 0.20),
        glowSecondary: tertiary.withValues(alpha: ultra ? 0.26 : 0.14),
        wallpaperScrim: pageColor.withValues(alpha: ultra ? 0.36 : 0.54),
        cardFill: cardColor.withValues(alpha: ultra ? 0.48 : 0.72),
        cardBorder: Colors.white.withValues(alpha: ultra ? 0.26 : 0.16),
        sheen: Colors.white.withValues(alpha: ultra ? 0.15 : 0.08),
        title: colors.onSurface,
        subtitle: Color.lerp(colors.onSurfaceVariant, colors.onSurface, 0.22)!,
        divider: Colors.white.withValues(alpha: ultra ? 0.15 : 0.11),
        tileFill: Colors.white.withValues(alpha: ultra ? 0.10 : 0.07),
        tileBorder: Colors.white.withValues(alpha: ultra ? 0.18 : 0.12),
        pillFill: accent.withValues(alpha: ultra ? 0.34 : 0.26),
        pillForeground: colors.onPrimary,
        progressTrack: Colors.white.withValues(alpha: 0.18),
        progressFill: ultra
            ? Color.lerp(accent, const Color(0xFFFFFFFF), 0.24)!
            : accent,
        qrStageBorder: Colors.white.withValues(alpha: ultra ? 0.42 : 0.24),
        shadow: colors.shadow.withValues(alpha: ultra ? 0.46 : 0.34),
      );
    }

    return _QrPosterPalette(
      blurSigma: blurSigma,
      backdropBlurSigma: backdropBlurSigma,
      backdropTop: Color.alphaBlend(
        colors.primaryContainer.withValues(alpha: ultra ? 0.72 : 0.44),
        pageColor,
      ),
      backdropBottom: Color.alphaBlend(
        colors.tertiaryContainer.withValues(alpha: ultra ? 0.64 : 0.36),
        pageColor,
      ),
      glowPrimary: accent.withValues(alpha: ultra ? 0.24 : 0.14),
      glowSecondary: tertiary.withValues(alpha: ultra ? 0.20 : 0.12),
      wallpaperScrim: Colors.white.withValues(alpha: ultra ? 0.36 : 0.54),
      cardFill: cardColor.withValues(alpha: ultra ? 0.62 : 0.80),
      cardBorder: Colors.white.withValues(alpha: ultra ? 0.86 : 0.72),
      sheen: Colors.white.withValues(alpha: ultra ? 0.50 : 0.30),
      title: colors.onSurface,
      subtitle: colors.onSurfaceVariant,
      divider: colors.onSurface.withValues(alpha: 0.11),
      tileFill: Colors.white.withValues(alpha: ultra ? 0.58 : 0.68),
      tileBorder: Colors.white.withValues(alpha: ultra ? 0.80 : 0.62),
      pillFill: colors.primaryContainer.withValues(alpha: ultra ? 0.86 : 0.92),
      pillForeground: colors.onPrimaryContainer,
      progressTrack: colors.onSurface.withValues(alpha: 0.12),
      progressFill: accent,
      qrStageBorder: Colors.white.withValues(alpha: ultra ? 0.90 : 0.75),
      shadow: colors.shadow.withValues(alpha: ultra ? 0.14 : 0.10),
    );
  }
}

class ProfileQrPosterCard extends StatelessWidget {
  final String displayName;
  final String qrData;
  final String host;
  final LiquidGlassMode glassMode;
  final bool showHost;
  final bool showPlanInfo;
  final bool embedName;
  final SubscriptionInfo? subscriptionInfo;
  final String? versionLabel;
  final DateTime? createdAt;
  final double width;
  final WallpaperState? wallpaper;

  const ProfileQrPosterCard({
    super.key,
    required this.displayName,
    required this.qrData,
    required this.host,
    required this.glassMode,
    required this.showHost,
    required this.showPlanInfo,
    required this.embedName,
    this.subscriptionInfo,
    this.versionLabel,
    this.createdAt,
    this.width = cardWidth,
    this.wallpaper,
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
              AppCorner.fit(32),
            ).copyWith(side: BorderSide(color: p.tileBorder)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Image.asset('assets/images/icon.png', width: 22, height: 22),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          appName,
          maxLines: 1,
          softWrap: false,
          style: AppTextStyle.headline
              .of(context, emphasized: true)
              .copyWith(color: p.title, letterSpacing: -0.2),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: p.pillFill,
                shape: AppShape.full.copyWith(
                  side: p.isGlass
                      ? BorderSide(color: p.tileBorder)
                      : BorderSide.none,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l.subQrBadge,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyle.caption2
                        .of(context, emphasized: true)
                        .copyWith(color: p.pillForeground, letterSpacing: 0.4),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanTile(
    BuildContext context,
    _QrPosterPalette p, {
    required String label,
    required String value,
    double? usage,
  }) {
    const tabular = [FontFeature.tabularFigures()];
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: p.tileFill,
        shape: AppShape.md.copyWith(side: BorderSide(color: p.tileBorder)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyle.caption2
                    .of(context)
                    .copyWith(color: p.subtitle),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyle.caption1
                    .of(context, emphasized: true)
                    .copyWith(color: p.title, fontFeatures: tabular),
              ),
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
    final expire = info.expireDate;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (hasTotal)
            Expanded(
              flex: 13,
              child: _buildPlanTile(
                context,
                p,
                label: l.subQrTrafficLabel,
                value: '${used.traffic.show} / ${info.total.traffic.show}',
                usage: info.usage,
              ),
            ),
          Expanded(
            flex: 10,
            child: _buildPlanTile(
              context,
              p,
              label: l.subQrExpireLabel,
              value: expire != null
                  ? formatProfileQrDate(expire)
                  : l.subQrUnlimited,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrStage(BuildContext context, _QrPosterPalette p) {
    final l = context.appLocalizations;
    final fits = QrCodeView.fits(qrData);
    final qrSize = math.min(220.0, math.max(168.0, width - 92.0));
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
            ? QrCodeView(data: qrData, size: qrSize)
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
        decoration: ShapeDecoration(
          color: p.tileFill,
          shape: AppShape.full.copyWith(side: BorderSide(color: p.tileBorder)),
        ),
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
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '$appName $ver',
              maxLines: 1,
              softWrap: false,
              style: AppTextStyle.caption2
                  .of(context, emphasized: true)
                  .copyWith(color: p.subtitle),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          dateText,
          maxLines: 1,
          softWrap: false,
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

  Widget _buildBackdrop(_QrPosterPalette p) {
    final gradient = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.backdropTop, p.backdropBottom],
        ),
      ),
    );
    final wp = wallpaper;
    final wpPath = wp?.path;
    final hasWallpaper = wp != null && wpPath != null && wpPath.isNotEmpty;
    final baseLayer = p.isGlass
        ? Stack(
            fit: StackFit.expand,
            children: [
              gradient,
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.85, -0.85),
                    radius: 1.05,
                    colors: [p.glowPrimary, p.glowPrimary.withValues(alpha: 0)],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.9, 0.9),
                    radius: 1.0,
                    colors: [
                      p.glowSecondary,
                      p.glowSecondary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ],
          )
        : gradient;
    if (!hasWallpaper) return baseLayer;
    final image = Image.file(
      File(wpPath),
      key: ValueKey('qr_wp:$wpPath:${wp.revision}'),
      cacheWidth: 720,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => baseLayer,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (p.backdropBlurSigma > 0)
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: p.backdropBlurSigma,
              sigmaY: p.backdropBlurSigma,
            ),
            child: image,
          )
        else
          image,
        ColoredBox(color: p.wallpaperScrim),
      ],
    );
  }

  Widget _buildInnerSurface(
    _QrPosterPalette p,
    RoundedSuperellipseBorder shape,
    Widget content,
  ) {
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.sheen, p.sheen.withValues(alpha: 0)],
          stops: const [0.0, 0.52],
        ),
      ),
      child: content,
    );
    final clipped = ClipPath.shape(
      shape: shape,
      child: p.isGlass
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: p.blurSigma,
                sigmaY: p.blurSigma,
              ),
              child: surface,
            )
          : surface,
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: p.cardFill,
        shape: shape.copyWith(side: BorderSide(color: p.cardBorder)),
        shadows: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: clipped,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final p = _QrPosterPalette.fromTheme(context.colorScheme, glassMode);
    final info = subscriptionInfo;
    final hasPlan = info != null && (info.total > 0 || info.expire > 0);
    final dateText = formatProfileQrDate(createdAt ?? DateTime.now());
    final ver =
        versionLabel ?? installedVersionLabel(globalState.packageInfo.version);
    final cardShape = AppShape.all(AppCorner.xl);
    final innerPadding = width < 330 ? 14.0 : 16.0;

    final body = Padding(
      padding: EdgeInsets.fromLTRB(innerPadding, 15, innerPadding, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, p),
          const SizedBox(height: 12),
          Text(
            displayName.trim().isEmpty ? appName : displayName.trim(),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.title3
                .of(context, emphasized: true)
                .copyWith(color: p.title, height: 1.22),
          ),
          if (showHost && host.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildHostPill(context, p),
          ],
          const SizedBox(height: 12),
          SizedBox(height: 1, child: ColoredBox(color: p.divider)),
          const SizedBox(height: 14),
          Center(child: _buildQrStage(context, p)),
          const SizedBox(height: 10),
          Text(
            embedName ? l.subQrScanHintNamed : l.subQrScanHint,
            textAlign: TextAlign.center,
            maxLines: 3,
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
          SizedBox(height: 1, child: ColoredBox(color: p.divider)),
          const SizedBox(height: 10),
          _buildFooter(context, p, ver: ver, dateText: dateText),
        ],
      ),
    );

    return SizedBox(
      width: width,
      child: ClipPath.shape(
        shape: cardShape,
        child: Stack(
          children: [
            Positioned.fill(child: _buildBackdrop(p)),
            Padding(
              padding: EdgeInsets.all(width < 330 ? 12 : 14),
              child: _buildInnerSurface(p, cardShape, body),
            ),
          ],
        ),
      ),
    );
  }
}
