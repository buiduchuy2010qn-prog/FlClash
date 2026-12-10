import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/wallpaper.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ThemeWallpaperSection extends ConsumerWidget {
  const ThemeWallpaperSection({super.key, this.onPickImage});

  final Future<Uint8List?> Function()? onPickImage;

  Future<void> _pickWallpaper(WidgetRef ref) async {
    final notifier = ref.read(wallpaperProvider.notifier);
    final pick =
        onPickImage ??
        () => globalState.safeRun<Uint8List?>(picker.pickWallpaperImage);
    final bytes = await pick();
    if (bytes == null) return;
    await notifier.setWallpaperBytes(bytes);
  }

  Widget _buildQualitySelector(
    BuildContext context,
    WidgetRef ref,
    WallpaperQuality selected,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tiers = [
      (0, WallpaperQuality.standard, l.wallpaperQualityStandard),
      (1, WallpaperQuality.uhd2k, l.wallpaperQuality2k),
      (2, WallpaperQuality.ultra8k, l.wallpaperQuality8k),
    ];
    return ConnectedButtonGroup(
      children: [
        for (final (index, tier, label) in tiers)
          Expanded(
            child: ConnectedButton(
              selected: selected == tier,
              first: index == 0,
              last: index == tiers.length - 1,
              outer: 12,
              inner: 6,
              background: colors.surfaceContainerHighest,
              semanticLabel: label,
              onTap: () => unawaited(
                ref.read(wallpaperProvider.notifier).setQuality(tier),
              ),
              builder: (foreground) => SizedBox(
                height: 36,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.footnote
                          .of(context, emphasized: true)
                          .copyWith(color: foreground),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPreview(BuildContext context, WallpaperState wallpaper) {
    final path = wallpaper.path!;
    final colorScheme = context.colorScheme;
    final scrimColor = SurfaceLevel.page
        .colorOf(colorScheme)
        .withValues(alpha: wallpaper.scrimOpacity);
    return SizedBox(
      height: 96,
      child: ClipRSuperellipse(
        borderRadius: AppRadius.md,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(path),
              key: ValueKey(
                'preview:$path:${wallpaper.revision}:'
                '${wallpaper.quality.maxPixels}',
              ),
              cacheWidth: 640,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => ColoredBox(
                color: colorScheme.surfaceContainerHighest,
                child: Center(
                  child: GlyphIcon(
                    AppGlyphs.photos,
                    size: 24,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            ColoredBox(color: scrimColor),
          ],
        ),
      ),
    );
  }

  Widget _buildScrimControls(
    BuildContext context,
    WidgetRef ref,
    WallpaperState wallpaper,
  ) {
    final l = context.appLocalizations;
    final percent = '${(wallpaper.scrimOpacity * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        _buildPreview(context, wallpaper),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12,
          children: [
            Flexible(
              child: Text(
                l.wallpaperScrimTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
            ),
            Text(
              percent,
              style: AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        Slider(
          min: 0.35,
          max: 0.90,
          divisions: 11,
          value: wallpaper.scrimOpacity,
          label: percent,
          onChanged: (value) => unawaited(
            ref.read(wallpaperProvider.notifier).setScrimOpacity(value),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final wallpaper = ref.watch(wallpaperProvider);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.listInsets.margin),
      child: generateSection(
        title: l.wallpaperSectionTitle,
        items: [
          ListItem(
            leading: const GlyphIcon(AppGlyphs.photos),
            title: Text(l.wallpaperPickImage),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(_pickWallpaper(ref)),
          ),
          if (wallpaper.hasWallpaper)
            ListItem(
              leading: GlyphIcon(AppGlyphs.delete, color: colors.error),
              title: Text(
                l.wallpaperClearImage,
                style: AppTextStyle.body
                    .of(context)
                    .copyWith(color: colors.error),
              ),
              onTap: () => unawaited(
                ref.read(wallpaperProvider.notifier).clearWallpaper(),
              ),
            ),
          GroupedSectionItem(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.wallpaperQualityTitle,
                  style: AppTextStyle.subheadline.of(context, emphasized: true),
                ),
                const SizedBox(height: 10),
                _buildQualitySelector(context, ref, wallpaper.quality),
                if (wallpaper.hasWallpaper)
                  _buildScrimControls(context, ref, wallpaper),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
