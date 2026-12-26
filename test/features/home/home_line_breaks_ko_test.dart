import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:material_ui/material_ui.dart';

import 'line_break_util.dart';

const _font = '/System/Library/Fonts/AppleSDGothicNeo.ttc';

// shortcut: needs a macOS system font, so it skips on CI (ubuntu); local check.
void main() {
  final has = File(_font).existsSync();
  if (has) setUpAll(() => loadDeviceFont(_font));

  testWidgets('ko 390w: recent panel breaks only between words', (
    tester,
  ) async {
    await pumpHome17e(tester, 'ko');
    final recent = find.ancestor(
      of: find.text('오늘'),
      matching: find.byType(PanelCard),
    );
    final muscle = find.byWidgetPredicate(
      (w) => w is PanelCard && w.icon == Icons.accessibility_new,
    );
    final ps = paragraphs(tester, recent).toList();
    final title = ps.firstWhere((p) => plain(p) == '푸시 데이');
    final muscles = ps.firstWhere((p) => plain(p).contains('가슴'));
    expectWordBreaks(title);
    expectWordBreaks(muscles);
    for (final ln in lines(muscles)) {
      expect(ln.trim().startsWith('·'), isFalse, reason: '${lines(muscles)}');
    }
    expect(
      (tester.getBottomLeft(recent).dy - tester.getBottomLeft(muscle).dy).abs(),
      lessThan(1),
    );
    final r = tester.renderObject<RenderBox>(recent);
    final m = tester.renderObject<RenderBox>(muscle);
    expect(
      r.getMinIntrinsicHeight(r.size.width),
      lessThanOrEqualTo(m.getMinIntrinsicHeight(m.size.width)),
    );
  }, skip: !has);
}
