import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Shrinks a wrapping text, to a fifth at most, rather than break its longest
/// word in two. Works inside IntrinsicHeight.
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords(Text child, {super.key}) : super(child: child);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  double _scale = 1;

  /// How much the text shrinks to fit [width].
  double _scaleFor(double width) {
    final word = child!.getMinIntrinsicWidth(double.infinity).ceilToDouble();
    return word <= width || width <= 0 ? 1 : math.max(0.2, width / word);
  }

  BoxConstraints _room(double width, double scale) =>
      // Rounded up, or the word that decided the scale may miss by a hair.
      BoxConstraints(
        maxWidth: scale == 1 ? width : (width / scale).ceilToDouble(),
      );

  @override
  double computeMinIntrinsicHeight(double width) {
    final scale = _scaleFor(width);
    return child!.getMinIntrinsicHeight(width / scale) * scale;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final scale = _scaleFor(width);
    return child!.getMaxIntrinsicHeight(width / scale) * scale;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final scale = _scaleFor(constraints.maxWidth);
    return constraints.constrain(
      child!.getDryLayout(_room(constraints.maxWidth, scale)) * scale,
    );
  }

  @override
  void performLayout() {
    _scale = _scaleFor(constraints.maxWidth);
    child!.layout(_room(constraints.maxWidth, _scale), parentUsesSize: true);
    size = constraints.constrain(child!.size * _scale);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final distance = child!.getDistanceToActualBaseline(baseline);
    return distance == null ? null : distance * _scale;
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      context.paintChild(child!, offset);
      layer = null;
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _transform,
        (context, offset) => context.paintChild(child!, offset),
        oldLayer: layer as TransformLayer?,
      );
    }
  }
}
