import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Shrinks a wrapping text rather than break its longest word in two.
class WholeWords extends StatelessWidget {
  const WholeWords(this.text, {super.key});

  final Text text;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: _WordWidth(width: room.maxWidth, child: text),
    ),
  );
}

/// Lays its child out in [width], or wider when a single word needs more.
class _WordWidth extends SingleChildRenderObjectWidget {
  const _WordWidth({required this.width, required Widget super.child});

  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWordWidth(width);

  @override
  void updateRenderObject(BuildContext context, _RenderWordWidth renderObject) {
    renderObject.width = width;
  }
}

class _RenderWordWidth extends RenderProxyBox {
  _RenderWordWidth(this._width);

  double _width;
  double get width => _width;
  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  BoxConstraints get _room => BoxConstraints(
    maxWidth: math.max(
      width,
      child!.getMinIntrinsicWidth(double.infinity).ceilToDouble(),
    ),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child!.getDryLayout(_room);

  @override
  void performLayout() {
    child!.layout(_room, parentUsesSize: true);
    size = child!.size;
  }
}
