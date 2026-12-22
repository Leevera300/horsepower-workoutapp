import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/rankings/rankings_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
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

void main() {
  for (final (lang, title, yours, user, name, last) in [
    ('en', 'Rankings', 'Your Rank', 'User', 'HorseKing', 'Weekly volume'),
    ('ko', '랭킹', '내 순위', '사용자', '마력왕', '주간 볼륨'),
  ]) {
    for (final (scale, width) in [(1.0, 390.0), (1.3, 390.0), (1.3, 360.0)]) {
      testWidgets('sections, no overflow $lang x$scale w$width', (
        tester,
      ) async {
        await _pump(tester, lang: lang, scale: scale, width: width);
        for (final s in [title, yours, user, name, last, '#24 / 1,042']) {
          expect(find.text(s), findsOneWidget);
        }
        for (var i = 1; i <= 3; i++) {
          expect(find.byKey(Key('medal$i')), findsOneWidget);
        }
        expect(find.byType(PopupMenuButton<int>), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('category chip selects and hides values of other categories', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    expect(find.text('120 kg'), findsOneWidget);
    expect(find.text('180 kg'), findsOneWidget);
    await tester.ensureVisible(find.text('Mile'));
    await tester.tap(find.text('Mile'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Mile').first),
      isSemantics(isSelected: true),
    );
    // Chip, rank card and table header.
    expect(find.text('Mile'), findsNWidgets(3));
    expect(find.textContaining(RegExp(r'^\d+ kg$')), findsNothing);
    expect(find.text('–'), findsNWidgets(6));
    expect(find.text('IronK'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('filters change their selection, including All', (tester) async {
    await _pump(tester);
    Future<void> pick(String filter, String option) async {
      await tester.tap(find.byTooltip(filter));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<int>, option));
      await tester.pumpAndSettle();
    }

    await pick('Gender', 'Female');
    expect(find.textContaining('Female'), findsOneWidget);
    await pick('Weight', 'All');
    expect(find.textContaining('All'), findsOneWidget);
    await pick('Age', 'Under 18');
    expect(find.textContaining('Under 18'), findsOneWidget);
    expect(find.text('180 kg'), findsOneWidget);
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
