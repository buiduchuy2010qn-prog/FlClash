import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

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

bool profileQrShouldShowHost({
  required String displayName,
  required String host,
  required bool showHost,
}) {
  if (!showHost) return false;
  final cleanHost = host.trim().toLowerCase();
  if (cleanHost.isEmpty) return false;
  final cleanName = displayName.trim().toLowerCase();
  return cleanName != cleanHost;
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
class _QrCardPalette {
  final Color canvas;
  final Color cardTint;
  final Color tileFill;
  final Color primary;
  final Color hairline;
  final Color title;
  final Color subtitle;
  final Color divider;
  final Color badgeFill;
  final Color badgeForeground;
  final Color progressTrack;
  final Color progressFill;
  final double orbAlpha;
  final double rimShine;
  final bool dark;
  final bool glass;

  const _QrCardPalette({
    required this.canvas,
    required this.cardTint,
    required this.tileFill,
    required this.primary,
    required this.hairline,
    required this.title,
    required this.subtitle,
    required this.divider,
    required this.badgeFill,
    required this.badgeForeground,
    required this.progressTrack,
    required this.progressFill,
    required this.orbAlpha,
    required this.rimShine,
    required this.dark,
    required this.glass,
  });

  factory _QrCardPalette.of(BuildContext context, LiquidGlassMode glassMode) {
    final colors = context.colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final glass = glassMode != LiquidGlassMode.none;
    final alertStyle = LiquidGlassStyle.alert(colors);
    final alertRim = LiquidGlassRim.alert(colors);
    final page = SurfaceLevel.page.colorOf(colors);
    final canvas = glass
        ? (dark
              ? Color.lerp(page, Colors.black, 0.55)!
              : Color.lerp(page, colors.surfaceContainerLow, 0.35)!)
        : page;
    final cardTint = glass
        ? alertStyle.tint.withValues(alpha: dark ? 0.64 : 0.68)
        : SurfaceLevel.floatingOf(colors).colorOf(colors);
    final orbAlpha = switch (glassMode) {
      LiquidGlassMode.none => 0.0,
      LiquidGlassMode.standard => dark ? 0.40 : 0.22,
      LiquidGlassMode.ultra => dark ? 0.56 : 0.32,
    };
    return _QrCardPalette(
      canvas: canvas,
      cardTint: cardTint,
      tileFill: glass
          ? glassFillOf(colors)
          : SurfaceLevel.block.colorOf(colors),
      primary: colors.primary,
      hairline: colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.32),
      title: colors.onSurface,
      subtitle: colors.onSurfaceVariant,
      divider: (dark ? Colors.white : Colors.black).withValues(
        alpha: glass ? 0.10 : (dark ? 0.09 : 0.12),
      ),
      badgeFill: colors.primaryContainer,
      badgeForeground: colors.onPrimaryContainer,
      progressTrack: glass
          ? (dark ? Colors.white : Colors.black).withValues(alpha: 0.12)
          : colors.surfaceContainerHighest,
      progressFill: colors.primary,
      orbAlpha: orbAlpha,
      rimShine: glass
          ? (glassMode == LiquidGlassMode.ultra
                ? alertRim.shine * 1.35
                : alertRim.shine)
          : 0.0,
      dark: dark,
      glass: glass,
    );
  }
}

/// Paints the frosted bokeh orbs behind and through the exported Alert Glass
/// card using [MaskFilter.blur], ensuring deterministic 3x PNG capture.
class _AlertPosterBackdropPainter extends CustomPainter {
  final Color primary;
  final double orbAlpha;
  final bool dark;

  const _AlertPosterBackdropPainter({
    required this.primary,
    required this.orbAlpha,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (orbAlpha <= 0 || size.isEmpty) return;
    final topOrb = Paint()
      ..color = primary.withValues(alpha: orbAlpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54);
    final bottomOrb = Paint()
      ..color = primary.withValues(alpha: orbAlpha * (dark ? 0.88 : 0.72))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.16),
      size.width * 0.30,
      topOrb,
    );
    canvas.drawCircle(
      Offset(size.width * 0.26, size.height * 0.84),
      size.width * 0.28,
      bottomOrb,
    );
  }

  @override
  bool shouldRepaint(_AlertPosterBackdropPainter old) =>
      old.primary != primary || old.orbAlpha != orbAlpha || old.dark != dark;
}

/// Paints Prism UI's alert hairline and luminous corner specular highlights on
/// the exported PNG card so it matches live [_AlertGlass] dialogs.
class _AlertPosterRimPainter extends CustomPainter {
  final ColorScheme colors;
  final double radius;
  final double shine;

  const _AlertPosterRimPainter({
    required this.colors,
    required this.radius,
    required this.shine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rim = LiquidGlassRim.alert(colors);
    rim.paintLine(canvas, rect, radius);
    if (shine <= 0) return;

    final shape = AppRadius.all(radius).toRSuperellipse(rect);
    final bright = Colors.white.withValues(alpha: math.min(0.62, shine * 1.9));
    final soft = Colors.white.withValues(alpha: math.min(0.24, shine * 0.7));
    final clear = Colors.white.withValues(alpha: 0.03);
    final sweep = SweepGradient(
      colors: [
        clear,
        bright,
        soft,
        clear,
        soft,
        bright,
        clear,
        bright,
        soft,
        clear,
        soft,
        bright,
        clear,
      ],
      stops: const [
        0.00,
        0.08,
        0.16,
        0.25,
        0.34,
        0.42,
        0.50,
        0.58,
        0.66,
        0.75,
        0.84,
        0.92,
        1.00,
      ],
    ).createShader(rect);
    canvas.drawRSuperellipse(
      shape.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = sweep,
    );
    canvas.drawRSuperellipse(
      shape.deflate(2.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8)
        ..shader = sweep,
    );
  }

  @override
  bool shouldRepaint(_AlertPosterRimPainter old) =>
      old.colors != colors || old.radius != radius || old.shine != shine;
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
  final EdgeInsets outerPadding;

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
    this.outerPadding = const EdgeInsets.all(16),
  });

  static const cardWidth = 376.0;

  Widget _buildHeader(BuildContext context, _QrCardPalette p) {
    final l = context.appLocalizations;
    return Row(
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: p.tileFill,
            shape: AppShape.all(AppCorner.fit(34)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Image.asset(
              'assets/images/icon.png',
              width: 22,
              height: 22,
              gaplessPlayback: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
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
                color: p.badgeFill,
                shape: AppShape.full,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l.subQrBadge,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyle.caption2
                        .of(context, emphasized: true)
                        .copyWith(color: p.badgeForeground, letterSpacing: 0.4),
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
    _QrCardPalette p, {
    required String label,
    required String value,
    double? usage,
  }) {
    const tabular = [FontFeature.tabularFigures()];
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: p.tileFill,
        shape: AppShape.all(DashboardCorner.block),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
    _QrCardPalette p,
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

  Widget _buildQrStage(BuildContext context, double cardW) {
    final l = context.appLocalizations;
    final fits = QrCodeView.fits(qrData);
    final qrSize = math.min(220.0, math.max(176.0, cardW - 68.0));
    return DecoratedBox(
      decoration: ShapeDecoration(color: Colors.white, shape: AppShape.all(20)),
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

  Widget _buildHostPill(BuildContext context, _QrCardPalette p) {
    return Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(color: p.tileFill, shape: AppShape.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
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
    _QrCardPalette p, {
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

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final p = _QrCardPalette.of(context, glassMode);
    final info = subscriptionInfo;
    final hasPlan = info != null && (info.total > 0 || info.expire > 0);
    final showDistinctHost = profileQrShouldShowHost(
      displayName: displayName,
      host: host,
      showHost: showHost,
    );
    final dateText = formatProfileQrDate(createdAt ?? DateTime.now());
    final ver =
        versionLabel ?? installedVersionLabel(globalState.packageInfo.version);
    final cardShape = AppShape.all(AppCorner.alert);
    final cardW = math.max(260.0, width - outerPadding.horizontal);

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, p),
          const SizedBox(height: 14),
          Text(
            displayName.trim().isEmpty ? appName : displayName.trim(),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.title3
                .of(context, emphasized: true)
                .copyWith(color: p.title, height: 1.22),
          ),
          if (showDistinctHost) ...[
            const SizedBox(height: 8),
            _buildHostPill(context, p),
          ],
          const SizedBox(height: 14),
          SizedBox(height: 1, child: ColoredBox(color: p.divider)),
          const SizedBox(height: 16),
          Center(child: _buildQrStage(context, cardW)),
          const SizedBox(height: 12),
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
            const SizedBox(height: 14),
            _buildPlanStrip(context, p, info),
          ],
          const SizedBox(height: 14),
          SizedBox(height: 1, child: ColoredBox(color: p.divider)),
          const SizedBox(height: 10),
          _buildFooter(context, p, ver: ver, dateText: dateText),
        ],
      ),
    );

    final card = DecoratedBox(
      decoration: ShapeDecoration(
        color: p.glass ? Colors.transparent : p.cardTint,
        shape: p.glass
            ? cardShape
            : cardShape.copyWith(side: BorderSide(color: p.hairline)),
        shadows: menuShadows(colors),
      ),
      child: p.glass
          ? CustomPaint(
              foregroundPainter: _AlertPosterRimPainter(
                colors: colors,
                radius: AppCorner.alert,
                shine: p.rimShine,
              ),
              child: ClipPath.shape(
                shape: cardShape,
                child: ColoredBox(color: p.cardTint, child: body),
              ),
            )
          : ClipPath.shape(shape: cardShape, child: body),
    );

    return SizedBox(
      width: width,
      child: ColoredBox(
        color: p.canvas,
        child: CustomPaint(
          painter: p.glass
              ? _AlertPosterBackdropPainter(
                  primary: p.primary,
                  orbAlpha: p.orbAlpha,
                  dark: p.dark,
                )
              : null,
          child: Padding(padding: outerPadding, child: card),
        ),
      ),
    );
  }
}
