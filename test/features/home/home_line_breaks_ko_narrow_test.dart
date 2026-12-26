import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:material_ui/material_ui.dart';

import 'line_break_util.dart';

const _font = '/System/Library/Fonts/AppleSDGothicNeo.ttc';

// shortcut: needs a macOS system font, so it skips on CI (ubuntu); local check.
void main() {
  final has = File(_font).existsSync();
  if (has) setUpAll(() => loadDeviceFont(_font));

  for (final size in const [Size(375, 667), Size(390, 844), Size(430, 932)]) {
    testWidgets('ko ${size.width.toInt()}w: recent muscles all visible', (
      tester,
    ) async {
      await pumpHome17e(tester, 'ko', size: size);
      final recent = find.ancestor(
        of: find.text('오늘'),
        matching: find.byType(PanelCard),
      );
      final ps = paragraphs(tester, recent).toList();
      final title = ps.firstWhere((p) => plain(p) == '푸시 데이');
      final muscles = ps.firstWhere((p) => plain(p).contains('가슴'));
      final thumb = tester.getRect(
        find.descendant(of: recent, matching: find.byType(AssetSlot)),
      );
      final t = title.localToGlobal(Offset.zero) & title.size;
      if (size.width < 380) {
        expect(t.top, greaterThanOrEqualTo(thumb.bottom), reason: 'stacked');
      } else {
        expect(t.left, greaterThanOrEqualTo(thumb.right), reason: 'beside');
      }
      expectWordBreaks(title);
      expectWordBreaks(muscles);
      final ls = lines(muscles);
      for (final m in ['가슴', '어깨', '삼두']) {
        expect(ls.any((l) => l.contains(m)), isTrue, reason: '$m missing $ls');
      }
      for (final l in ls) {
        expect(l.trim().startsWith('·'), isFalse, reason: '$ls');
      }
      expect(ls.last.trim().endsWith('·'), isFalse, reason: '$ls');
    }, skip: !has);
  }

  test('keepAll keeps emoji whole', () {
    final out = keepAll('레그🔥데이');
    expect(out.replaceAll('⁠', ''), '레그🔥데이');
    // A lone surrogate surfaces as a rune in the surrogate range.
    expect(out.runes.any((r) => r >= 0xD800 && r <= 0xDFFF), isFalse);
    expect(out.contains('\u{1F525}'), isTrue);
    expect(out.contains('⁠\u{1F525}⁠'), isTrue);
  });
}
