import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

LiquidGlassMode liquidGlassModeOf(BuildContext context) {
  if (!LiquidGlassScope.of(context)) return LiquidGlassMode.none;
  return switch (LiquidGlassScope.qualityOf(context)) {
    LiquidGlassQuality.standard => LiquidGlassMode.standard,
    LiquidGlassQuality.ultra => LiquidGlassMode.ultra,
  };
}

/// Renders Prism UI's native floating alert glass ([LiquidGlassStyle.alert] +
/// [LiquidGlassRim.alert] + [menuShadows]) using the real GPU shader pane.
class AlertGlassSurface extends SingleChildRenderObjectWidget {
  final LiquidGlassStyle style;
  final LiquidGlassRim rim;
  final List<BoxShadow> shadows;
  final double radius;

  const AlertGlassSurface({
    super.key,
    required this.style,
    required this.rim,
    required this.shadows,
    this.radius = AppCorner.alert,
    super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderAlertGlassSurface(
      style: style,
      rim: rim,
      shadows: shadows,
      radius: radius,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderAlertGlassSurface)
      ..style = style
      ..rim = rim
      ..shadows = shadows
      ..radius = radius;
  }
}

class _RenderAlertGlassSurface extends RenderProxyBox {
  _RenderAlertGlassSurface({
    required LiquidGlassStyle style,
    required LiquidGlassRim rim,
    required List<BoxShadow> shadows,
    required double radius,
  }) : _style = style,
       _rim = rim,
       _shadows = shadows,
       _radius = radius;

  late final _pane = LiquidGlassPane(markNeedsPaint);

  LiquidGlassStyle _style;
  set style(LiquidGlassStyle value) {
    if (value == _style) return;
    _style = value;
    markNeedsPaint();
  }

  LiquidGlassRim _rim;
  set rim(LiquidGlassRim value) {
    if (value == _rim) return;
    _rim = value;
    markNeedsPaint();
  }

  List<BoxShadow> _shadows;
  set shadows(List<BoxShadow> value) {
    if (listEquals(value, _shadows)) return;
    _shadows = value;
    markNeedsPaint();
  }

  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void dispose() {
    _pane.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      _pane.clear();
    } else {
      final rect = offset & size;
      _pane.paint(
        context,
        rect,
        shape: LiquidGlassCorners.circular(_radius),
        style: _style,
        shadows: _shadows,
        rim: _rim,
      );
      _rim.paintLine(context.canvas, rect, _radius);
    }
    super.paint(context, offset);
  }
}
