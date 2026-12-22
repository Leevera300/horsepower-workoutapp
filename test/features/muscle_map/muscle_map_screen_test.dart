import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/muscle_map/muscle_map_screen.dart';
import 'package:horsepower/features/muscle_map/sample_muscle_map_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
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
        home: const MuscleMapScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Bar value of a muscle's row.
double _bar(WidgetTester tester, MuscleGroup m) => tester
    .widget<NeonProgressBar>(
      find.descendant(
        of: find.byKey(ValueKey(m)),
        matching: find.byType(NeonProgressBar),
      ),
    )
    .value;

void main() {
  for (final lang in ['en', 'ko']) {
    for (final scale in [1.0, 1.3]) {
      for (final width in [390.0, 360.0, 320.0]) {
        testWidgets('no overflow $lang x$scale ${width}pt', (tester) async {
          await _pump(tester, lang: lang, scale: scale, width: width);
          await tester.tap(find.text(lang == 'en' ? 'This Month' : '이번 달'));
          await tester.pumpAndSettle();
          expect(find.text('10 / 11'), findsOneWidget);
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('sections and week numbers', (tester) async {
    await _pump(tester);
    for (final t in [
      'Muscle Map',
      'This Week',
      'This Month',
      'Primary',
      '(main muscle)',
      'Secondary',
      '(assisted)',
      'Not trained',
      '(no sets)',
      'Muscle Coverage',
      '5 / 11',
      '12 sets',
      '0 sessions',
      'Full bar = the highest count in this period.',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byType(AssetSlot), findsNWidgets(2));
    for (final m in MuscleGroup.values) {
      expect(find.byKey(ValueKey(m)), findsOneWidget);
    }
    expect(_bar(tester, MuscleGroup.chest), 1);
    expect(_bar(tester, MuscleGroup.triceps), 0.5);
    expect(_bar(tester, MuscleGroup.quads), 0);
  });

  testWidgets('This Month toggle changes the numbers', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    await tester.tap(find.text('This Month'));
    await tester.pumpAndSettle();
    for (final t in ['10 / 11', '44 sets', '3 sessions']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('5 / 11'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('This Month')),
      isSemantics(isSelected: true),
    );
    await tester.tap(find.text('This Week'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 11'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('empty period from the provider', (tester) async {
    await _pump(
      tester,
      overrides: [
        muscleMapDataProvider.overrideWithValue(
          const MuscleMapData(week: {}, month: {}),
        ),
      ],
    );
    expect(find.text('0 / 11'), findsOneWidget);
    expect(_bar(tester, MuscleGroup.chest), 0);
  });

  testWidgets('Korean labels', (tester) async {
    await _pump(tester, lang: 'ko');
    for (final t in ['근육 지도', '이번 주', '근육 커버리지', '12세트', '0회']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });
}
