import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Hangul wraps between syllables; joiners inside each word keep words whole.
String keepAll(String s) => s.splitMapJoin(
  RegExp(r'\s+'),
  onMatch: (m) => m[0]!,
  onNonMatch: (w) => w.characters.join('\u2060'),
);

/// Shrinks a wrapping text rather than break its longest word in two. A word
/// that would need less than [minScale] breaks after all: typed text can hold
/// words of any length. Works inside IntrinsicHeight.
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords(Text child, {this.minScale = 0.2, super.key})
    : super(child: child);

  final double minScale;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeWords(minScale);

  @override
  void updateRenderObject(
    BuildContext context,
    // Private, like the class.
    // ignore: library_private_types_in_public_api
    _RenderWholeWords renderObject,
  ) => renderObject.minScale = minScale;
}

class _RenderWholeWords extends RenderProxyBox {
  _RenderWholeWords(this._minScale);

  double _minScale;
  double get minScale => _minScale;
  set minScale(double value) {
    if (value == _minScale) return;
    _minScale = value;
    markNeedsLayout();
  }

  double _scale = 1;

  /// How much the text shrinks to fit [width].
  double _scaleFor(double width) {
    final word = child!.getMinIntrinsicWidth(double.infinity).ceilToDouble();
    return word <= width || width / word < _minScale ? 1 : width / word;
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

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final scale = _scaleFor(constraints.maxWidth);
    final distance = child!.getDryBaseline(
      _room(constraints.maxWidth, scale),
      baseline,
    );
    return distance == null ? null : distance * scale;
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
