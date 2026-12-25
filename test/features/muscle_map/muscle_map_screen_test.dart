import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/muscle_sets.dart';
import 'package:horsepower/features/muscle_map/body_figure.dart';
import 'package:horsepower/features/muscle_map/muscle_map_data.dart';
import 'package:horsepower/features/muscle_map/muscle_map_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/test_database.dart';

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
      overrides: overrides.isEmpty ? [_sample] : overrides,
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

Map<MuscleGroup, SetCount> _counts(Map<MuscleGroup, int> primary) => {
  for (final e in primary.entries) e.key: (primary: e.value, assisted: 0),
};

final Override _sample = muscleMapDataProvider.overrideWithValue(
  MuscleMapData(
    week: _counts(const {
      MuscleGroup.chest: 12,
      MuscleGroup.back: 8,
      MuscleGroup.shoulders: 9,
      MuscleGroup.biceps: 3,
      MuscleGroup.triceps: 6,
    }),
    month: _counts(const {
      MuscleGroup.chest: 44,
      MuscleGroup.back: 36,
      MuscleGroup.shoulders: 32,
      MuscleGroup.biceps: 14,
      MuscleGroup.triceps: 22,
      MuscleGroup.quads: 18,
      MuscleGroup.hamstrings: 12,
      MuscleGroup.glutes: 10,
      MuscleGroup.core: 8,
      MuscleGroup.cardio: 3,
    }),
  ),
);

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

  testWidgets('trained and missed lists, assisted shown as Secondary', (
    tester,
  ) async {
    await _pump(
      tester,
      overrides: [
        muscleMapDataProvider.overrideWithValue(
          const MuscleMapData(
            week: {
              MuscleGroup.chest: (primary: 4, assisted: 0),
              MuscleGroup.triceps: (primary: 0, assisted: 2),
            },
            month: {},
          ),
        ),
      ],
    );
    expect(find.text('Trained (2)'), findsOneWidget);
    expect(find.text('Missed (9)'), findsOneWidget);
    double top(Finder f) => tester.getTopLeft(f).dy;
    final missed = top(find.byKey(const Key('muscleMapMissed')));
    expect(
      top(find.byKey(const ValueKey(MuscleGroup.triceps))),
      lessThan(missed),
    );
    expect(
      top(find.byKey(const ValueKey(MuscleGroup.back))),
      greaterThan(missed),
    );
    Finder secondary(MuscleGroup m) => find.descendant(
      of: find.byKey(ValueKey(m)),
      matching: find.text('Secondary'),
    );
    expect(secondary(MuscleGroup.triceps), findsOneWidget);
    expect(secondary(MuscleGroup.chest), findsNothing);
  });

  testWidgets('main and assisted sets count together', (tester) async {
    await _pump(
      tester,
      overrides: [
        muscleMapDataProvider.overrideWithValue(
          const MuscleMapData(
            week: {MuscleGroup.core: (primary: 1, assisted: 3)},
            month: {},
          ),
        ),
      ],
    );
    expect(find.text('4 sets'), findsOneWidget);
  });

  testWidgets('trained groups are coloured on the figure like the legend', (
    tester,
  ) async {
    await _pump(
      tester,
      overrides: [
        muscleMapDataProvider.overrideWithValue(
          const MuscleMapData(
            week: {
              MuscleGroup.shoulders: (primary: 4, assisted: 1),
              MuscleGroup.triceps: (primary: 0, assisted: 2),
            },
            month: {},
          ),
        ),
      ],
    );
    Color? tint(BodySide side, MuscleGroup m) {
      final f = find.byKey(ValueKey((side, m)));
      return f.evaluate().isEmpty ? null : tester.widget<Image>(f).color;
    }

    const pink = AppColors.musclePrimary;
    expect(tint(BodySide.front, MuscleGroup.shoulders), pink);
    expect(tint(BodySide.back, MuscleGroup.shoulders), pink);
    expect(tint(BodySide.back, MuscleGroup.triceps), AppColors.muscleSecondary);
    expect(tint(BodySide.front, MuscleGroup.chest), isNull);
    await tester.tap(find.text('This Month'));
    await tester.pumpAndSettle();
    expect(tint(BodySide.front, MuscleGroup.shoulders), isNull);
  });

  test('every group but cardio is on the figure, with its own layer', () {
    expect({
      for (final s in BodySide.values) ...s.muscles,
    }, {...MuscleGroup.values}..remove(MuscleGroup.cardio));
    for (final side in BodySide.values) {
      for (final m in side.muscles) {
        expect(File(side.maskPath(m)).existsSync(), isTrue, reason: '$side $m');
      }
    }
  });

  testWidgets('a new user has trained nothing', (tester) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await _pump(tester, overrides: [databaseProvider.overrideWithValue(db)]);
    expect(find.text('0 / 11'), findsOneWidget);
    expect(find.text('Not trained yet'), findsOneWidget);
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
