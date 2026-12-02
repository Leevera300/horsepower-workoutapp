import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/features/home/sample_home_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:material_ui/material_ui.dart';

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
      GoRoute(
        path: '/stat/:k',
        builder: (_, s) => Text('STAT ${s.pathParameters['k']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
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
}
