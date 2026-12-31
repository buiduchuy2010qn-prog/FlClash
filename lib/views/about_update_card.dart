import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class AboutPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color foregroundColor;
  final Glyph? glyph;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  const AboutPill({
    super.key,
    required this.label,
    required this.color,
    required this.foregroundColor,
    this.glyph,
    this.onTap,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.caption1
          .of(context, emphasized: true)
          .copyWith(color: foregroundColor),
    );
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      child: switch (glyph) {
        final icon? => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            ExcludeSemantics(
              child: GlyphIcon(icon, size: 12, color: foregroundColor),
            ),
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: text),
            ),
          ],
        ),
        null => FittedBox(fit: BoxFit.scaleDown, child: text),
      },
    );
    if (onTap == null) {
      return DecoratedBox(
        decoration: ShapeDecoration(color: color, shape: AppShape.full),
        child: content,
      );
    }
    return Semantics(
      button: true,
      label: semanticsLabel ?? label,
      child: PressSurface(
        fill: color,
        shape: AppShape.full,
        minimum: const BoxConstraints(),
        tapTarget: Size.zero,
        onPressed: onTap,
        child: content,
      ),
    );
  }
}

class AboutUpdateProgressCard extends StatelessWidget {
  final UpdateDownload updateState;
  final VoidCallback onCancel;
  final VoidCallback onInstall;
  final VoidCallback onDiscard;
  final String? currentVersion;
  final LiquidGlassMode glassMode;

  const AboutUpdateProgressCard({
    super.key,
    required this.updateState,
    required this.onCancel,
    required this.onInstall,
    required this.onDiscard,
    this.currentVersion,
    this.glassMode = LiquidGlassMode.none,
  });

  Widget _buildBadge(Color trackColor, Color iconColor, Color accent) {
    final spinner = ActivityIndicator(size: 18, color: accent);
    return SizedBox.square(
      dimension: 36,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: trackColor, shape: AppShape.circle),
        child: Center(
          child: switch (updateState) {
            UpdateDownloading() => GlyphIcon(
              AppGlyphs.cloudDownload,
              size: 18,
              color: iconColor,
            ),
            UpdateVerifying() || UpdateInstalling() => spinner,
            UpdateReady() => GlyphIcon(
              AppGlyphs.checkCircle,
              size: 18,
              fill: 1,
              color: accent,
            ),
          },
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, Color accent) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    const tabular = [FontFeature.tabularFigures()];
    return switch (updateState) {
      UpdateDownloading(
        :final received,
        :final total,
        :final speedBytesPerSec,
      ) =>
        Row(
          children: [
            Expanded(
              child: Text(
                [
                  total > 0
                      ? '${received.traffic.show} / ${total.traffic.show}'
                      : received.traffic.show,
                  if (speedBytesPerSec > 0)
                    '${speedBytesPerSec.traffic.show}/s',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontFeatures: tabular,
                    ),
              ),
            ),
            if (total > 0)
              Text(
                '${(received * 100 ~/ total).clamp(0, 100)}%',
                style: AppTextStyle.footnote
                    .of(context, emphasized: true)
                    .copyWith(color: accent, fontFeatures: tabular),
              ),
          ],
        ),
      UpdateVerifying() => Text(
        appLocalizations.updateVerifyingDesc,
        style: AppTextStyle.footnote
            .of(context)
            .copyWith(color: colorScheme.onSurfaceVariant),
      ),
      UpdateInstalling() => Text(
        appLocalizations.updateInstallingDesc,
        style: AppTextStyle.footnote
            .of(context)
            .copyWith(color: colorScheme.onSurfaceVariant),
      ),
      UpdateReady() => Text(
        appLocalizations.updateReadyAutoCleanDesc,
        style: AppTextStyle.footnote
            .of(context)
            .copyWith(color: colorScheme.onSurfaceVariant),
      ),
    };
  }

  Widget? _buildActions(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    return switch (updateState) {
      UpdateDownloading() => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TonalButton(
            size: TonalButtonSize.compact,
            glyph: AppGlyphs.close,
            label: appLocalizations.cancel,
            onPressed: onCancel,
          ),
        ],
      ),
      UpdateReady() => Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton(
              style: ButtonStyle.from(
                backgroundColor: colorScheme.successFill,
                foregroundColor: colorScheme.onSuccessFill,
                minimumSize: const Size.fromHeight(40),
                tapTargetSize: TapTargetSize.shrinkWrap,
                shape: AppShape.full,
              ),
              onPressed: onInstall,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  appLocalizations.updateInstallNow,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
          TonalButton(
            size: TonalButtonSize.compact,
            glyph: AppGlyphs.delete,
            label: appLocalizations.updateDeleteFile,
            onPressed: onDiscard,
          ),
        ],
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final dark = colorScheme.brightness == Brightness.dark;
    final appLocalizations = context.appLocalizations;
    final currentVer =
        currentVersion ?? installedVersionName(globalState.packageInfo.version);
    final targetVer = updateState.tag.replaceFirst(RegExp('^v'), '');
    final isSuccessTone =
        updateState is UpdateReady || updateState is UpdateInstalling;
    final accent = isSuccessTone ? colorScheme.success : colorScheme.primary;
    final trackColor = isSuccessTone
        ? colorScheme.successContainer
        : colorScheme.primaryContainer;
    final iconColor = isSuccessTone
        ? colorScheme.onSuccessContainer
        : colorScheme.onPrimaryContainer;
    final hasGlass = glassMode != LiquidGlassMode.none;
    final ultra = glassMode == LiquidGlassMode.ultra;
    final borderColor = isSuccessTone
        ? colorScheme.success.withValues(alpha: 0.42)
        : (hasGlass
              ? Colors.white.withValues(
                  alpha: dark ? (ultra ? 0.18 : 0.12) : (ultra ? 0.80 : 0.65),
                )
              : colorScheme.outlineVariant);
    final cardFill = hasGlass
        ? (dark
              ? Colors.white.withValues(alpha: ultra ? 0.09 : 0.06)
              : Colors.white.withValues(alpha: ultra ? 0.62 : 0.74))
        : context.raisedSurfaceLevel.colorOf(colorScheme);
    final title = switch (updateState) {
      UpdateDownloading() => appLocalizations.downloadingUpdate,
      UpdateVerifying() => appLocalizations.updateVerifying,
      UpdateInstalling() => appLocalizations.updateInstalling,
      UpdateReady() => appLocalizations.updateReady,
    };
    final double? progress = switch (updateState) {
      UpdateDownloading(:final received, :final total) when total > 0 =>
        received / total,
      UpdateReady() => 1.0,
      _ => null,
    };
    final actions = _buildActions(context);
    final cardShape = AppShape.all(AppCorner.alert);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: cardFill,
          shape: cardShape.copyWith(side: BorderSide(color: borderColor)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                spacing: 10,
                children: [
                  _buildBadge(trackColor, iconColor, accent),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.headline.of(context),
                    ),
                  ),
                  Flexible(
                    flex: 0,
                    child: AboutPill(
                      label: '$currentVer → $targetVer',
                      color: trackColor,
                      foregroundColor: iconColor,
                    ),
                  ),
                ],
              ),
              _UpdateProgressBar(
                value: progress,
                trackColor: trackColor,
                fillColor: accent,
              ),
              _buildDetailRow(context, accent),
              ?actions,
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateProgressBar extends StatelessWidget {
  final double? value;
  final Color trackColor;
  final Color fillColor;

  const _UpdateProgressBar({
    required this.value,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath.shape(
      shape: AppShape.full,
      child: SizedBox(
        height: 8,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: trackColor, shape: AppShape.full),
          child: switch (value) {
            final v? => TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 220),
              tween: Tween<double>(begin: 0, end: v.clamp(0.0, 1.0)),
              builder: (context, progress, _) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: progress,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: fillColor,
                      shape: AppShape.full,
                    ),
                  ),
                ),
              ),
            ),
            null => _IndeterminateProgressBar(color: fillColor),
          },
        ),
      ),
    );
  }
}

class _IndeterminateProgressBar extends StatefulWidget {
  final Color color;

  const _IndeterminateProgressBar({required this.color});

  @override
  State<_IndeterminateProgressBar> createState() =>
      _IndeterminateProgressBarState();
}

class _IndeterminateProgressBarState extends State<_IndeterminateProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FractionalTranslation(
          translation: Offset(-0.4 + _controller.value * 1.8, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.38,
              heightFactor: 1,
              child: child,
            ),
          ),
        );
      },
      child: DecoratedBox(
        decoration: ShapeDecoration(color: widget.color, shape: AppShape.full),
      ),
    );
  }
}
