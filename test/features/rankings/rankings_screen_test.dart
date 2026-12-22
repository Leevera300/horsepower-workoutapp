import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/mock_rankings.dart';
import 'package:horsepower/features/rankings/rankings_screen.dart';
import 'package:horsepower/features/rankings/sample_rankings_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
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
        home: const Scaffold(body: RankingsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String filter, String option) async {
  await tester.tap(find.byTooltip(filter));
  await tester.pumpAndSettle();
  final item = find.widgetWithText(CheckedPopupMenuItem<int>, option);
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _category(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.text(name).first);
  await tester.tap(find.text(name).first);
  await tester.pumpAndSettle();
}

/// The "#rank / total" line the screen should show for my sample bench.
String _mine({Gender? gender, WeightClass? weight, AgeGroup? age}) {
  final me = ProviderContainer().read(myRankingProvider);
  final r = rank(
    RecordType.benchPress,
    me: me,
    gender: gender,
    weightClass: weight,
    ageGroup: age,
  );
  return '#${r.mine!.rank} / ${r.total}';
}

final String _start = _mine(
  gender: Gender.male,
  weight: WeightClass.from90to100,
  age: AgeGroup.from30to34,
);

void main() {
  for (final (lang, title, yours, user, last) in [
    ('en', 'Rankings', 'Your Rank', 'User', 'Weekly volume'),
    ('ko', '랭킹', '내 순위', '사용자', '주간 볼륨'),
  ]) {
    for (final (scale, width) in [(1.0, 390.0), (1.3, 390.0), (1.3, 360.0)]) {
      testWidgets('sections, no overflow $lang x$scale w$width', (
        tester,
      ) async {
        await _pump(tester, lang: lang, scale: scale, width: width);
        for (final s in [title, yours, user, last, _start]) {
          expect(find.text(s), findsOneWidget);
        }
        expect(find.byKey(const Key('medal1')), findsWidgets);
        expect(find.byType(DivisionBadge), findsOneWidget);
        expect(find.byType(PopupMenuButton<int>), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('each category formats its own values', (tester) async {
    await _pump(tester);
    expect(find.text('120 kg'), findsWidgets);
    for (final (chip, format) in [
      ('Mile', RegExp(r'^\d+:\d\d$')),
      ('5K', RegExp(r'^(\d+:)?\d+:\d\d$')),
      ('Distance', RegExp(r'^\d+\.\d km$')),
      ('Streak', RegExp(r'^\d+ days?$')),
      ('Weekly volume', RegExp(r'^\d{1,3}(,\d{3})* kg$')),
    ]) {
      await _category(tester, chip);
      expect(find.textContaining(format), findsWidgets, reason: chip);
      // I have no record there.
      expect(find.text('No record yet'), findsOneWidget, reason: chip);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('filters change rows and rank, never the division', (
    tester,
  ) async {
    await _pump(tester);
    Division division() =>
        tester.widget<DivisionBadge>(find.byType(DivisionBadge)).division;
    final start = division();
    expect(find.text(_start), findsOneWidget);

    await _pick(tester, 'Age', 'All');
    final anyAge = _mine(gender: Gender.male, weight: WeightClass.from90to100);
    expect(anyAge, isNot(_start));
    expect(find.text(anyAge), findsOneWidget);
    expect(division(), start);

    await _pick(tester, 'Weight', 'All');
    expect(find.text(_mine(gender: Gender.male)), findsOneWidget);
    await _pick(tester, 'Gender', 'All');
    expect(find.text(_mine()), findsOneWidget);
    expect(division(), start);

    await _pick(tester, 'Gender', 'Female');
    expect(find.text('Not in this filter'), findsOneWidget);
    expect(find.byKey(const Key('rankingsMyRow')), findsNothing);
    await _pick(tester, 'Gender', 'Other');
    expect(find.text('No records for these filters'), findsOneWidget);
    expect(division(), start);
  });

  testWidgets('the list is lazy and highlights my row', (tester) async {
    await _pump(tester);
    await _pick(tester, 'Gender', 'All');
    await _pick(tester, 'Weight', 'All');
    await _pick(tester, 'Age', 'All');
    // 501 rows, a screenful built.
    expect(find.byType(MergeSemantics).evaluate().length, lessThan(60));
    await tester.scrollUntilVisible(
      find.byKey(const Key('rankingsMyRow')),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 100,
    );
    expect(find.text('Horsepower'), findsOneWidget);
  });

  test('profile labels', () async {
    final l = await AppLocalizations.delegate.load(const Locale('en'));
    expect(weightClassName(l, WeightClass.under50), 'Under 50 kg');
    expect(weightClassName(l, WeightClass.from50to60), '50 – 60 kg');
    expect(weightClassName(l, WeightClass.from110to120), '110 – 120 kg');
    expect(weightClassName(l, WeightClass.from120), '120 kg+');
    expect(ageGroupName(l, AgeGroup.from60), '60+');
  });
}
