import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Wraps a custom widget inside `generateSection(items: [...])` so it inherits
/// grouped corner rounding, surface color, and bottom hairline dividers.
class GroupedSectionItem extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const GroupedSectionItem({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final position = ItemPositionProvider.of(context)?.position;
    final isEnd =
        position == null ||
        position == ItemPosition.end ||
        position == ItemPosition.startAndEnd;
    final content = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: isEnd
          ? const BoxDecoration()
          : BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Divider.colorOf(context),
                  width: 0.75,
                ),
              ),
            ),
      child: Card(
        shape: AppShape.of(listItemRadiusOf(position)),
        padding: EdgeInsets.zero,
        inert: true,
        child: content,
      ),
    );
  }
}
