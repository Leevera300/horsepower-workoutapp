import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/shared/stat_card.dart';

import 'line_break_util.dart';

const _font = '/System/Library/Fonts/SFNS.ttf';

// shortcut: needs a macOS system font, so it skips on CI (ubuntu); local check.
void main() {
  final has = File(_font).existsSync();
  if (has) setUpAll(() => loadDeviceFont(_font));

  testWidgets('en 390w: no stat label breaks inside a word', (tester) async {
    await pumpHome17e(tester, 'en');
    final l = AppLocalizationsEn();
    final labels = {
      l.strength, l.muscleBalance, // plus the rest, matched by text below
    };
    final cards = paragraphs(tester, find.byType(StatCard)).toList();
    var seen = 0;
    for (final p in cards) {
      final s = plain(p);
      if (s.isEmpty || RegExp(r'^[\d.\s/]+$').hasMatch(s)) continue;
      seen++;
      expectWordBreaks(p);
    }
    expect(seen, greaterThanOrEqualTo(labels.length));
    expect(
      cards.any((p) => plain(p) == l.consistency && lines(p).length == 1),
      isTrue,
    );
  }, skip: !has);
}
