import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/stat_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../prefs.dart';
import 'home_fixture.dart';

Future<GoRouter> _pump(
  WidgetTester tester, {
  required String lang,
  required double scale,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: HomeScreen()),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const Text('SETTINGS')),
      GoRoute(path: '/muscle-map', builder: (_, _) => const Text('MAP')),
      GoRoute(
        path: '/stat/:k',
        builder: (_, s) => Text('STAT ${s.pathParameters['k']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...homeFixture, await prefsOverride()],
      child: MaterialApp.router(
        theme: appTheme,
        locale: Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  for (final lang in ['en', 'ko']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'Home $lang x$scale: no overflow, scores on one line, 8 crests',
        (tester) async {
          await _pump(tester, lang: lang, scale: scale);
          expect(tester.takeException(), isNull);

          // Wrapped text never throws, so check each score is one line tall.
          for (final n in [66, 86, 61, 54, 72, 48, 39]) {
            await tester.scrollUntilVisible(
              find.text('$n').first,
              -200,
              scrollable: find.byType(Scrollable).first,
            );
            final f = find.text('$n').first;
            final size = tester.widget<Text>(f).style!.fontSize!;
            expect(
              tester.getSize(f).height,
              lessThan(size * scale * 2),
              reason: 'score $n wrapped',
            );
          }

          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -6000),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.descendant(
              of: find.byKey(const Key('divisionPanel')),
              matching: find.byType(DivisionBadge),
            ),
            findsNWidgets(8),
          );
          expect(find.text('150+'), findsOneWidget);
        },
      );
    }
  }

  testWidgets('Strength card and settings button navigate', (tester) async {
    final router = await _pump(tester, lang: 'en', scale: 1);
    await tester.tap(find.text('Strength'));
    await tester.pumpAndSettle();
    expect(find.text('STAT strength'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  testWidgets('Muscle panel is a button that opens the muscle map', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, lang: 'en', scale: 1);
    final title = find.text('Muscles this week');
    await tester.scrollUntilVisible(
      title,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getSemantics(title),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('MAP'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Home content comes from the data provider', (tester) async {
    await _pump(tester, lang: 'en', scale: 1);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final d = c.read(homeDataProvider);
    expect(
      find.text('${d.pointsLeft == 14 ? 14 : -1} points left'),
      findsOneWidget,
    );
    expect(find.text('Next: Platinum (80)'), findsOneWidget);
    expect(find.text('Trained (5)'), findsOneWidget);
    expect(find.text('Missed (6)'), findsOneWidget);
  });

  testWidgets('Info icon scrolls to the division panel without error', (
    tester,
  ) async {
    await _pump(tester, lang: 'en', scale: 1);
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('divisionPanel')), findsOneWidget);
    final r = tester.getRect(find.byKey(const Key('divisionPanel')));
    expect(r.top, lessThan(844));
    expect(r.bottom, greaterThan(0));
  });

  testWidgets('Settings button and info icon expose a tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, lang: 'en', scale: 1);
    for (final label in ['Settings', 'Division system']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label).first),
        isSemantics(hasTapAction: true),
        reason: label,
      );
    }
    handle.dispose();
  });

  testWidgets('Gear and info hit areas are 44pt and a corner tap works', (
    tester,
  ) async {
    await _pump(tester, lang: 'en', scale: 1);
    for (final label in ['Settings', 'Division system']) {
      final g = find.ancestor(
        of: find.byTooltip(label),
        matching: find.byType(GestureDetector),
      );
      final hit = find.descendant(
        of: find.byTooltip(label),
        matching: find.byType(GestureDetector),
      );
      final size = tester.getSize(hit.first);
      expect(size.width, greaterThanOrEqualTo(44), reason: label);
      expect(size.height, greaterThanOrEqualTo(44), reason: label);
      expect(g, findsNothing);
    }
    final gear = tester.getRect(
      find.descendant(
        of: find.byTooltip('Settings'),
        matching: find.byType(GestureDetector),
      ),
    );
    await tester.tapAt(gear.topLeft + const Offset(3, 3));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  for (final (lang, label, muscles, today) in [
    ('en', 'This week', 'Chest · Shoulders · Triceps', 'Today'),
    ('ko', '이번 주 운동', '가슴 · 어깨 · 삼두', '오늘'),
  ]) {
    testWidgets('Home $lang: week row and recent panel layout', (tester) async {
      await _pump(tester, lang: lang, scale: 1);
      final w = tester.getCenter(find.text(label));
      final count = tester.getCenter(find.textContaining('4/7'));
      expect((w.dy - count.dy).abs(), lessThan(4));

      final title = tester.getTopLeft(
        find
            .byType(Text)
            .evaluate()
            .map((e) => find.byWidget(e.widget))
            .firstWhere((f) {
              final t = tester.widget<Text>(f);
              return t.maxLines == 2 && t.style?.fontWeight == FontWeight.w900;
            }),
      );
      final m = tester.getTopLeft(
        find.text(
          lang == 'ko'
              ? keepAll(muscles).replaceAll(' · ', '\u00A0· ')
              : muscles.replaceAll(' · ', '\u00A0· '),
        ),
      );
      final td = tester.getTopLeft(find.text(today));
      expect(title.dy, lessThan(m.dy));
      expect(m.dy, lessThan(td.dy));
      expect((title.dx - m.dx).abs(), lessThan(2));
      expect((m.dx - td.dx).abs(), lessThan(2));
    });
  }

  testWidgets('ko: recent and muscle panels have equal height', (tester) async {
    await _pump(tester, lang: 'ko', scale: 1);
    final recent = find.ancestor(
      of: find.text('오늘'),
      matching: find.byType(PanelCard),
    );
    final muscle = find.byWidgetPredicate(
      (w) => w is PanelCard && w.icon == Icons.accessibility_new,
    );
    expect(
      (tester.getBottomLeft(recent).dy - tester.getBottomLeft(muscle).dy).abs(),
      lessThan(1),
    );
  });

  testWidgets('Stat card columns and layout: ko 3, en 2', (tester) async {
    for (final (lang, cols) in [('ko', 3), ('en', 2)]) {
      await _pump(tester, lang: lang, scale: 1);
      final cards = find.byType(StatCard);
      expect(cards, findsNWidgets(6));
      final xs = {
        for (var i = 0; i < 6; i++) tester.getTopLeft(cards.at(i)).dx.round(),
      };
      expect(xs.length, cols, reason: lang);
      final card = cards.first;
      final icon = tester.getCenter(
        find.descendant(of: card, matching: find.byIcon(Icons.fitness_center)),
      );
      final score = tester.getCenter(
        find.descendant(of: card, matching: find.text('86')),
      );
      final crest = tester.getCenter(
        find.descendant(of: card, matching: find.byType(DivisionBadge)),
      );
      expect(icon.dx, lessThan(score.dx), reason: lang);
      expect(crest.dx, greaterThan(score.dx), reason: lang);
    }
  });

  testWidgets('Division names share one font size; ko focus header', (
    tester,
  ) async {
    await _pump(tester, lang: 'en', scale: 1);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
    await tester.pumpAndSettle();
    final sizes = {
      for (final n in [
        'Rookie',
        'Bronze',
        'Silver',
        'Gold',
        'Platinum',
        'Diamond',
        'Elite',
        'Legend',
      ])
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('divisionPanel')),
                matching: find.text(n),
              ),
            )
            .style!
            .fontSize,
    };
    expect(sizes.length, 1);

    await _pump(tester, lang: 'ko', scale: 1);
    expect(find.text('추천 운동 포커스'), findsOneWidget);
  });

  test('keepAll joins words but never touches spaces', () {
    final r = keepAll('가나 다');
    expect(r, '가\u2060나 다');
  });
}
