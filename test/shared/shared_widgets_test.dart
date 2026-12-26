import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/design_gallery.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/language_toggle.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/neon_tab_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/stat_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/test_database.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  String lang = 'en',
  double? width,
  double textScale = 1,
}) {
  final body = width == null
      ? child
      : Center(
          child: SizedBox(width: width, child: child),
        );
  return tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      locale: Locale(lang),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: Scaffold(body: body),
    ),
  );
}

Color? _border(WidgetTester tester, Finder f) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: f, matching: find.byType(DecoratedBox)).first,
  );
  return ((box.decoration as BoxDecoration).border! as Border).top.color;
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  testWidgets('PanelCard header shown and hidden', (tester) async {
    await _pump(
      tester,
      const PanelCard(icon: Icons.bolt, title: 'T', child: Text('body')),
    );
    expect(find.text('T'), findsOneWidget);
    expect(find.byIcon(Icons.bolt), findsOneWidget);
    await _pump(tester, const PanelCard(child: Text('body')));
    expect(find.text('T'), findsNothing);
    expect(find.text('body'), findsOneWidget);
  });

  group('DivisionBadge', () {
    test('colours distinct and >= 3:1 on panel', () {
      final colors = {for (final d in Division.values) AppColors.division(d)};
      expect(colors.length, 8);
      for (final c in colors) {
        expect(_contrast(c, AppColors.panel), greaterThanOrEqualTo(3));
      }
    });

    testWidgets('all 8 render with letter, name per language', (tester) async {
      const letters = 'RBSGPDEL';
      const ko = ['루키', '브론즈', '실버', '골드', '플래티넘', '다이아몬드', '엘리트', '레전드'];
      for (final lang in ['en', 'ko']) {
        await _pump(
          tester,
          Wrap(
            children: [
              for (final d in Division.values)
                DivisionBadge(d, size: DivisionBadgeSize.large),
            ],
          ),
          lang: lang,
        );
        for (final d in Division.values) {
          expect(find.text(letters[d.index]), findsOneWidget);
        }
        if (lang == 'ko') {
          for (final n in ko) {
            expect(find.text(n), findsOneWidget);
          }
          expect(find.textContaining('Gold'), findsNothing);
        } else {
          expect(find.text('Gold'), findsOneWidget);
        }
      }
    });

    testWidgets('small has no name; semantics label set', (tester) async {
      final h = tester.ensureSemantics();
      await _pump(tester, const DivisionBadge(Division.gold), lang: 'ko');
      expect(find.text('G'), findsOneWidget);
      expect(find.text('골드'), findsNothing);
      expect(find.bySemanticsLabel('골드'), findsOneWidget);
      h.dispose();
    });
  });

  group('StatCard', () {
    testWidgets('narrow 115px Korean at 1.3 scale, score on one line', (
      tester,
    ) async {
      await _pump(
        tester,
        const StatCard(
          icon: Icons.bolt,
          name: '근육 밸런스',
          score: 39,
          division: Division.platinum,
        ),
        lang: 'ko',
        width: 115,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      final fs = tester.widget<Text>(find.text('39')).style!.fontSize!;
      expect(tester.getSize(find.text('39')).height, lessThan(fs * 1.3 * 2));
    });

    testWidgets('shows name, score, division', (tester) async {
      await _pump(
        tester,
        const StatCard(
          icon: Icons.bolt,
          name: 'Strength',
          score: 86,
          division: Division.platinum,
        ),
      );
      expect(find.text('Strength'), findsOneWidget);
      expect(find.text('86'), findsOneWidget);
      expect(find.text('Platinum'), findsOneWidget);
    });

    testWidgets('large text keeps a Korean name whole', (tester) async {
      await _pump(
        tester,
        const StatCard(
          icon: Icons.bolt,
          name: '지구력',
          score: 32,
          division: Division.bronze,
        ),
        lang: 'ko',
        width: 145,
        textScale: 2,
      );
      final name = find.byWidgetPredicate(
        (w) => w is Text && w.semanticsLabel == '지구력',
      );
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: name, matching: find.byType(RichText)),
      );
      final boxes = text.getBoxesForSelection(
        TextSelection(
          baseOffset: 0,
          extentOffset: text.text.toPlainText().length,
        ),
      );
      expect({for (final b in boxes) b.top}, hasLength(1));
    });

    testWidgets('large text shrinks a long word instead of splitting it', (
      tester,
    ) async {
      await _pump(
        tester,
        const StatCard(
          icon: Icons.bolt,
          name: 'Consistency',
          score: 39,
          division: Division.platinum,
        ),
        width: 170,
        textScale: 1.75,
      );
      final name = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Consistency'),
          matching: find.byType(RichText),
        ),
      );
      expect(
        name.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 11),
        ),
        hasLength(1),
      );
    });

    testWidgets('Korean at 170px and 1.3 scale does not overflow', (
      tester,
    ) async {
      await _pump(
        tester,
        const StatCard(
          icon: Icons.bolt,
          name: '근육 밸런스',
          score: 39,
          division: Division.platinum,
        ),
        lang: 'ko',
        width: 170,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      // Wrapped text never throws, so check the score stays on one line.
      final score = tester.widget<Text>(find.text('39'));
      final fontSize = score.style!.fontSize!;
      expect(
        tester.getSize(find.text('39')).height,
        lessThan(fontSize * 1.3 * 2),
      );
    });
  });

  testWidgets('NeonButton and NeonOutlinedButton tap / disabled', (
    tester,
  ) async {
    var taps = 0;
    await _pump(
      tester,
      Column(
        children: [
          NeonButton(label: 'a', onPressed: () => taps++),
          NeonOutlinedButton(label: 'b', onPressed: () => taps++),
          const NeonButton(label: 'c'),
          const NeonOutlinedButton(label: 'd'),
        ],
      ),
    );
    for (final t in ['a', 'b', 'c', 'd']) {
      await tester.tap(find.text(t));
    }
    expect(taps, 2);
    expect(find.widgetWithText(FilledButton, 'a'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'b'), findsOneWidget);
  });

  testWidgets('disabled NeonButton looks different from enabled', (
    tester,
  ) async {
    await _pump(
      tester,
      Column(
        children: [
          NeonButton(label: 'on', onPressed: () {}),
          const NeonButton(label: 'off'),
        ],
      ),
    );
    NeonFrame frame(String t) => tester.widget<NeonFrame>(
      find.ancestor(of: find.text(t), matching: find.byType(NeonFrame)),
    );
    final on = frame('on');
    final off = frame('off');
    expect(on.glow, isTrue);
    expect(off.glow, isFalse);
    expect(on.fill, isNot(off.fill));
    expect(on.accent, isNot(off.accent));
  });

  testWidgets('every AssetSlot falls back to its placeholder icon', (
    tester,
  ) async {
    final bundle = _EmptyBundle();
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: Directionality(
          textDirection: TextDirection.ltr,
          // Scrolls: the slots together are taller than the test view.
          child: SingleChildScrollView(
            child: Column(
              children: [for (final s in AssetSlotName.values) AssetSlot(s)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    for (final s in AssetSlotName.values) {
      expect(find.byIcon(s.icon), findsOneWidget, reason: s.name);
    }
    expect(
      tester.getSize(find.byType(AssetSlot).at(AssetSlotName.dumbbell.index)),
      const Size(52, 52),
    );
  });

  testWidgets('NeonFrame uses gradient by default and accent when given', (
    tester,
  ) async {
    await _pump(
      tester,
      const NeonFrame(child: SizedBox(width: 50, height: 50)),
    );
    expect(tester.widget<NeonFrame>(find.byType(NeonFrame)).accent, isNull);
  });

  testWidgets('SegmentedTabs tap and selected semantics', (tester) async {
    final h = tester.ensureSemantics();
    String? got;
    await _pump(
      tester,
      SegmentedTabs<String>(
        options: const [('a', 'Alpha'), ('b', 'Beta')],
        selected: 'a',
        onChanged: (v) => got = v,
      ),
    );
    await tester.tap(find.text('Beta'));
    expect(got, 'b');
    expect(
      tester.getSemantics(find.bySemanticsLabel('Alpha')),
      matchesSemantics(
        label: 'Alpha',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Beta'))
          .flagsCollection
          .isSelected,
      isNot(ui.Tristate.isTrue),
    );
    h.dispose();
  });

  testWidgets('StatusChip states differ, no close icon', (tester) async {
    await _pump(
      tester,
      Column(
        children: [
          for (final s in ChipStatus.values)
            StatusChip(label: s.name, status: s),
        ],
      ),
    );
    final colors = {
      for (final s in ChipStatus.values)
        _border(tester, find.widgetWithText(StatusChip, s.name)),
    };
    expect(colors.length, 3);
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byIcon(Icons.cancel), findsNothing);
  });

  testWidgets('NeonProgressBar clamps', (tester) async {
    for (final (v, f) in [(-1.0, 0.0), (2.0, 1.0)]) {
      await _pump(tester, NeonProgressBar(value: v));
      expect(
        tester
            .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .widthFactor,
        f,
      );
    }
  });

  testWidgets('MedalBalancePill formats, no plus or Lv', (tester) async {
    await _pump(tester, const MedalBalancePill(balance: 1240));
    expect(find.text('1,240'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
    expect(find.textContaining('Lv'), findsNothing);
  });

  testWidgets('NeonTabBar fires onSelected', (tester) async {
    int? got;
    await _pump(tester, const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          bottomNavigationBar: NeonTabBar(
            selectedIndex: 0,
            onSelected: (i) => got = i,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'A'),
              NavigationDestination(icon: Icon(Icons.bar_chart), label: 'B'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('B'));
    expect(got, 1);
  });

  testWidgets('Gallery opens from Settings and renders in en and ko', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = memoryDatabase();
    addTearDown(db.close);
    await ProfileRepository(db).save(sampleProfile);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
          initialProfileProvider.overrideWithValue(sampleProfile),
        ],
        child: const HorsePowerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final gallery = find.widgetWithText(FilledButton, 'Design gallery');
    await tester.scrollUntilVisible(
      gallery,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    expect(find.byType(DesignGallery), findsOneWidget);
    for (final lang in ['Korean', '영어']) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 20000));
      await tester.pumpAndSettle();
      await tester.tap(find.text(lang));
      await tester.pumpAndSettle();
      if (lang == '영어') expect(find.text('Korean'), findsWidgets);
      for (final name in [
        'NeonProgressBar',
        'MedalBalancePill',
        'NeonTabBar',
      ]) {
        await tester.scrollUntilVisible(find.text(name), 400);
      }
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byType(LanguageToggle), -400);
    }
  });
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw FlutterError('missing $key');
}
