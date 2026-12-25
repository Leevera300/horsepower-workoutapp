import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../prefs.dart';
import 'home_fixture.dart';

/// Loads a macOS system font as 'Roboto' (the family Home asks for) so the
/// test reproduces device line breaks; the default test font is 1em squares.
Future<void> loadDeviceFont(String path) async {
  await (FontLoader('Roboto')..addFont(
        Future.syncValue(ByteData.sublistView(File(path).readAsBytesSync())),
      ))
      .load();
}

/// iPhone 17e: 1170x2532 px at 3x = 390x844 logical.
Future<void> pumpHome17e(
  WidgetTester tester,
  String lang, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...homeFixture, await prefsOverride()],
      child: MaterialApp(
        theme: appTheme,
        locale: Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: HomeScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String plain(RenderParagraph p) => p.text.toPlainText().replaceAll('⁠', '');

/// Visual lines of a paragraph (U+2060 stripped), split by glyph top.
List<String> lines(RenderParagraph p) {
  final s = p.text.toPlainText();
  final out = <String>[];
  double? top;
  for (var i = 0; i < s.length; i++) {
    if (s[i] == '⁠') continue;
    final b = p.getBoxesForSelection(
      TextSelection(baseOffset: i, extentOffset: i + 1),
    );
    if (b.isEmpty) continue;
    if (top == null || (b.first.top - top).abs() > 1) {
      out.add('');
      top = b.first.top;
    }
    out[out.length - 1] += s[i];
  }
  return out;
}

/// Every break falls on whitespace: a line ends or the next one starts with it.
void expectWordBreaks(RenderParagraph p) {
  final ls = lines(p);
  for (var i = 0; i < ls.length - 1; i++) {
    final ok =
        RegExp(r'\s$').hasMatch(ls[i]) || RegExp(r'^\s').hasMatch(ls[i + 1]);
    expect(ok, isTrue, reason: 'mid-word break in $ls');
  }
  expect(p.didExceedMaxLines, isFalse, reason: '$ls');
}

Iterable<RenderParagraph> paragraphs(WidgetTester tester, Finder within) =>
    tester.renderObjectList<RenderParagraph>(
      find.descendant(of: within, matching: find.byType(RichText)),
    );
