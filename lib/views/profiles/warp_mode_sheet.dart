import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showWarpModeSheet(BuildContext context, WidgetRef ref) {
  return showNestedSheet<void>(
    context,
    builder: (sheetContext) => _WarpModeSheet(
      onSelected: (mode) {
        Navigator.of(sheetContext).pop();
        unawaited(
          ref
              .read(profilesActionProvider.notifier)
              .addCloudflareWarpProfile(mode: mode),
        );
      },
    ),
  );
}

class _WarpModeSheet extends StatelessWidget {
  const _WarpModeSheet({required this.onSelected});

  final ValueChanged<WarpTransportMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Scaffold(
      title: l.warpModeSheetTitle,
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: sheetScrollController(context),
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    title: l.warpModeSheetSubtitle,
                    atTop: true,
                    last: true,
                    items: [
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.vpn,
                          color: colors.primary,
                        ),
                        title: Text(l.warpModeWireguardTitle),
                        subtitle: Text(l.warpModeWireguardDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => onSelected(WarpTransportMode.wireguard),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.verified,
                          color: colors.success,
                        ),
                        title: Text(l.warpModeAmneziaTitle),
                        subtitle: Text(l.warpModeAmneziaDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => onSelected(WarpTransportMode.amneziaWg),
                      ),
                      ListItem(
                        leading: GlyphIcon(
                          AppGlyphs.bolt,
                          color: colors.warning,
                        ),
                        title: Text(l.warpModeMasqueTitle),
                        subtitle: Text(l.warpModeMasqueDesc),
                        trailing: const GlyphIcon(AppGlyphs.chevronForward),
                        onTap: () => onSelected(WarpTransportMode.masque),
                      ),
                    ],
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
