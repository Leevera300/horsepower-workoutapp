// The checks of docs/qa.md, in its order and with its numbers. Each one starts
// the whole app on an empty phone and uses it by its buttons and fields only.
//
// One section: flutter test test/qa --name "Workout log"
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/test_database.dart';
import '../features/screen_harness.dart' show textWith;

late WidgetTester t;
late File _file;
AppDatabase? _db;

/// The phone's clock; Tuesday 22 December 2026 unless a check moves it.
late DateTime _now;

/// Opens the app the way main() does; again, for a restart.
Future<void> open() async {
  await close();
  final db = _db = memoryDatabase(NativeDatabase(_file));
  final profile = await ProfileRepository(db).load();
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        databaseProvider.overrideWithValue(db),
        initialProfileProvider.overrideWithValue(profile),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const HorsePowerApp(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> close() async {
  await t.pumpWidget(const SizedBox());
  await _db?.close();
  _db = null;
}

Future<void> reopenOn(DateTime now) {
  _now = now;
  return open();
}

Finder key(String k) =>
    find.byWidgetPredicate((w) => w.key is ValueKey && _id(w.key!) == k);
String _id(Key k) => '${(k as ValueKey<Object?>).value}';

Future<void> tap(Finder f) async {
  if (f.evaluate().isEmpty) await _scrollTo(f);
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

/// Lists build their lower rows only once in view.
Future<void> _scrollTo(Finder f) async {
  final list = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .hitTestable()
      .first;
  await t.drag(list, const Offset(0, 9000));
  await t.pumpAndSettle();
  for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
    await t.drag(list, const Offset(0, -200));
    await t.pumpAndSettle();
  }
}

Future<void> see(String text) async {
  if (textWith(text).evaluate().isEmpty) await _scrollTo(textWith(text));
  expect(textWith(text), findsWidgets, reason: text);
}

Future<void> type(String k, String text) async {
  await t.ensureVisible(key(k));
  await t.enterText(key(k), text);
  await t.pumpAndSettle();
}

Future<void> tab(String label) => tap(
  find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
);

String textOf(String k) => t.widget<Text>(key(k)).data!;
String fieldOf(String k) => t.widget<TextField>(key(k)).controller!.text;

Future<int> medals() async {
  await tab('Home');
  return t
      .widget<MedalBalancePill>(find.byType(MedalBalancePill).first)
      .balance;
}

/// Welcome to Home, by hand.
Future<void> signUp({String weight = '92'}) async {
  await open();
  await tap(find.text('Get started'));
  await tap(find.text('Next'));
  await type('profileName', 'Michael');
  await tap(find.text('Male'));
  await type('profileAge', '30');
  await type('profileHeight', '178');
  await type('profileWeight', weight);
  await tap(find.text('Build muscle'));
  await tap(find.text('Intermediate'));
  await tap(find.text('Full gym'));
  await tap(find.text('Save profile'));
  expect(key('home'), findsOneWidget);
}

Future<void> add(
  String id,
  String search, [
  List<(String, String)> sets = const [],
]) async {
  var e = 0;
  while (key('exerciseMenu_$e').evaluate().isNotEmpty) {
    e++;
  }
  await tap(find.text('Add exercise'));
  await type('exerciseSearch', search);
  await tap(key('pick_$id'));
  for (final (i, (kg, reps)) in sets.indexed) {
    if (i > 0) await tap(find.text('Add Set').at(e));
    await type('weight_${e}_$i', kg);
    await type('reps_${e}_$i', reps);
  }
}

Future<void> save() => tap(find.text('Save Workout'));
Future<void> done() => tap(find.text('Done'));

/// Three exercises, 10 reps each, saved and closed: chest and arms.
Future<void> pushDay([String bench = '80']) async {
  await tab('Log');
  await add('bench_press', 'bench', [(bench, '10')]);
  await add('incline_db_press', 'incline', [('30', '10')]);
  await add('triceps_pushdown', 'pushdown', [('25', '10')]);
  await save();
  await done();
}

Future<void> oneLift(String kg) async {
  await tab('Log');
  await add('bench_press', 'bench', [(kg, '10')]);
  await save();
  await done();
}

void check(String name, Future<void> Function() body) =>
    testWidgets(name, (tester) async {
      t = tester;
      _now = DateTime(2026, 12, 22, 12);
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final dir = Directory.systemTemp.createTempSync('qa');
      addTearDown(() => dir.deleteSync(recursive: true));
      _file = File('${dir.path}/db.sqlite');
      await body();
      expect(t.takeException(), isNull);
      await close();
    });

void main() {
  group('Sign up', () {
    check('SU-1 a new phone starts at Welcome, without tabs', () async {
      await open();
      expect(key('welcome'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await open();
      expect(key('welcome'), findsOneWidget);
    });

    check('SU-2 an empty form says what is missing', () async {
      await open();
      await tap(find.text('Get started'));
      await tap(find.text('Next'));
      await tap(find.text('Save profile'));
      expect(find.text('Enter your name'), findsOneWidget);
      expect(find.text('Choose one'), findsNWidgets(3));
      expect(key('home'), findsNothing);
      await open();
      expect(key('welcome'), findsOneWidget);
    });

    check('SU-3 impossible age, height and weight are refused', () async {
      await open();
      await tap(find.text('Get started'));
      await tap(find.text('Next'));
      await type('profileAge', '12');
      await type('profileHeight', '99');
      await type('profileWeight', '301');
      await tap(find.text('Save profile'));
      const errors = [
        'Enter a whole number from 13 to 100',
        'Enter a number from 100 to 250',
        'Enter a number from 30 to 300',
      ];
      for (final e in errors) {
        expect(find.text(e), findsOneWidget, reason: e);
      }
      await type('profileAge', '13');
      await type('profileHeight', '100');
      await type('profileWeight', '300');
      for (final e in errors) {
        expect(find.text(e), findsNothing, reason: e);
      }
    });

    check('SU-4 a full form opens Home with the name', () async {
      await signUp();
      await tab('Character');
      expect(find.text('Michael'), findsOneWidget);
    });

    check('SU-5 the whole sign up works in Korean', () async {
      await open();
      await tap(find.text('Get started'));
      await tap(find.text('한국어'));
      await tap(find.text('다음'));
      await type('profileName', '마이클');
      await tap(find.text('남성'));
      await type('profileAge', '30');
      await type('profileHeight', '178');
      await type('profileWeight', '92');
      for (final choice in ['근육 키우기', '초급', '바벨', '프로필 저장']) {
        await tap(find.text(choice));
      }
      expect(find.text('이번 주 운동'), findsOneWidget);
    });

    check('SU-6 pounds and inches can be chosen before the form', () async {
      await open();
      await tap(find.text('Get started'));
      await tap(find.text('lb'));
      await tap(find.text('in'));
      await tap(find.text('Next'));
      await see('Weight (lb)');
      await type('profileName', 'Michael');
      await tap(find.text('Male'));
      await type('profileAge', '30');
      await type('profileHeight', '70');
      await type('profileWeight', '200');
      for (final c in ['Build muscle', 'Intermediate', 'Save profile']) {
        await tap(find.text(c));
      }
      await tap(find.byTooltip('Settings'));
      await tap(find.text('kg'));
      await tap(find.text('cm'));
      await tap(find.text('Edit profile'));
      expect(find.text('177.8'), findsOneWidget);
      expect(find.text('90.7'), findsOneWidget);
    });
  });

  group('Coming back', () {
    check('CB-1 the app reopens at Home with everything kept', () async {
      await signUp();
      await pushDay();
      final before = await medals();
      await open();
      expect(key('home'), findsOneWidget);
      expect(await medals(), before);
      await see('Push Day');
      await tab('Character');
      expect(find.text('Michael'), findsOneWidget);
    });
  });

  group('Workout log', () {
    check('WL-1 three exercises are saved as typed', () async {
      await signUp();
      await tab('Log');
      await add('bench_press', 'bench', [('80', '10'), ('82,5', '8')]);
      await add('incline_db_press', 'incline', [('30', '10')]);
      await add('triceps_pushdown', 'pushdown', [('25', '12')]);
      // 800 + 660 + 300 + 300
      expect(textOf('logVolume'), '2,060 kg');
      await save();
      await done();
      await tab('Log');
      expect(key('weight_0_0'), findsNothing);
      await tap(find.byTooltip('Calendar'));
      expect(find.text('2,060 kg'), findsOneWidget);
      await tap(find.text('Push Day'));
      await see('80 kg × 10');
      await see('82.5 kg × 8');
      await see('25 kg × 12');
    });

    check('WL-2 an empty or wrong form is not saved', () async {
      await signUp();
      await tab('Log');
      await save();
      await see('Nothing to save yet');
      await add('bench_press', 'bench');
      await save();
      await see('Fill in a set or remove this exercise');
      await type('weight_0_0', '601');
      await type('reps_0_0', '2.5');
      await see('Enter a weight from 0 to 600 kg');
      await type('weight_0_0', '80');
      await see('Enter whole reps from 1 to 1000');
      await save();
      expect(key('summary'), findsNothing);
      await tap(find.byTooltip('Calendar'));
      expect(find.text('No workouts yet'), findsOneWidget);
    });

    check(
      'WL-3 a set that is not ticked is asked about, then left out',
      () async {
        await signUp();
        await tab('Log');
        await add('bench_press', 'bench', [('80', '10'), ('100', '10')]);
        await tap(key('done_0_1'));
        expect(textOf('logVolume'), '800 kg');
        await save();
        expect(key('summary'), findsNothing);
        await tap(key('logConfirm'));
        await see('800 kg');
      },
    );

    check('WL-4 an unfinished workout survives closing the app', () async {
      await signUp();
      await tab('Log');
      await add('bench_press', 'bench', [('80', '10')]);
      await type('logNotes', 'felt good');
      await open();
      await tab('Log');
      expect(fieldOf('weight_0_0'), '80');
      expect(fieldOf('logNotes'), 'felt good');
      await tap(key('logClear'));
      await tap(key('logConfirm'));
      expect(key('weight_0_0'), findsNothing);
    });

    check('WL-5 an own exercise can be made and logged', () async {
      await signUp();
      await tab('Log');
      await tap(find.text('Add exercise'));
      await type('exerciseSearch', 'Sled Push');
      await tap(key('createExercise'));
      await tap(key('newMuscle_quads'));
      await tap(key('newExerciseSave'));
      await type('weight_0_0', '60');
      await type('reps_0_0', '10');
      await save();
      await done();
      await open();
      await tab('Log');
      await tap(find.text('Add exercise'));
      await type('exerciseSearch', 'sled');
      expect(find.text('Sled Push'), findsOneWidget);
    });

    check('WL-6 a past date can be picked, a future one cannot', () async {
      await signUp();
      await tab('Log');
      await tap(key('logDate'));
      await t.tap(find.text('23'));
      await t.pumpAndSettle();
      await tap(find.text('21'));
      await tap(find.text('OK'));
      expect(find.text('2026-12-21 (Mon)'), findsOneWidget);
      await add('bench_press', 'bench', [('80', '10')]);
      await save();
      await done();
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      expect(find.text('2026-12-21 (Mon)'), findsOneWidget);
    });

    check(
      'WL-7 a tapped box is empty; leaving it brings the number back',
      () async {
        await signUp();
        await tab('Log');
        await add('bench_press', 'bench', [('80', '10')]);
        await tap(key('weight_0_0'));
        expect(fieldOf('weight_0_0'), isEmpty);
        expect(textOf('logVolume'), '800 kg');
        await tap(key('reps_0_0'));
        expect(fieldOf('weight_0_0'), '80');
        t.testTextInput.enterText('12');
        await t.pumpAndSettle();
        expect(textOf('logVolume'), '960 kg');
        await tap(key('weight_0_0'));
        await save(); // with a box still open
        await see('960 kg');
      },
    );

    check('WL-8 each exercise names its target muscles', () async {
      await signUp();
      const muscles = 'Target: Chest · Also: Triceps, Shoulders';
      await tab('Log');
      await tap(find.text('Add exercise'));
      await type('exerciseSearch', 'bench press');
      expect(textWith(muscles), findsWidgets);
      await tap(key('pick_bench_press'));
      expect(textWith(muscles), findsOneWidget);
      await type('weight_0_0', '80');
      await type('reps_0_0', '10');
      await save();
      await done();
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await see(muscles);
    });
  });

  group('Running', () {
    check('RU-1 5 km in 30 minutes is 6:00 per km and a record', () async {
      await signUp();
      await tab('Log');
      await tap(find.text('Running'));
      await type('runDistance', '5');
      await type('runM', '30');
      expect(textOf('logPace'), '6:00 /km');
      await save();
      await see('6:00 /km');
      await see('Longest Run');
      await see('5 km');
      await see('Fastest 5K');
      await see('30:00');
    });

    check('RU-2 a run without time, or impossibly fast, is refused', () async {
      await signUp();
      await tab('Log');
      await tap(find.text('Running'));
      await type('runDistance', '5');
      await save();
      await see('Enter a time above 0');
      await type('runM', '5');
      await save();
      await see("Pace can't be faster than");
      expect(key('summary'), findsNothing);
    });
  });

  group('Workout summary', () {
    check('SM-1 a first workout earns 20 + 10 + 20 medals', () async {
      await signUp();
      await tab('Log');
      await add('bench_press', 'bench', [('80', '10')]);
      await add('incline_db_press', 'incline', [('30', '10')]);
      await add('triceps_pushdown', 'pushdown', [('25', '10')]);
      await save();
      for (final m in ['Chest', 'Triceps', 'Shoulders']) {
        await see(m);
      }
      await see('Log a workout');
      await see('3+ exercises bonus');
      await see('Personal record bonus');
      expect(textOf('summaryMedalTotal'), '+50');
      await see('— → 80 kg');
      await see('New division:');
      await done();
      expect(await medals(), 50);
    });

    check('SM-2 a second workout that day pays no second time', () async {
      await signUp();
      await oneLift('80');
      expect(await medals(), 40);
      await tab('Log');
      await add('bench_press', 'bench', [('60', '10')]);
      await save();
      await see('No new medals');
      await see('No new records');
      await done();
      expect(await medals(), 40);
    });
  });

  group('Workout history', () {
    check('HI-1 editing recalculates the workout and its record', () async {
      await signUp();
      await oneLift('80');
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await tap(find.text('Edit'));
      await type('weight_0_0', '90');
      await save();
      await done();
      await see('90 kg × 10');
      await open();
      await tab('Stats');
      await tap(find.text('PRs'));
      await see('90 kg');
      expect(textWith('80 kg'), findsNothing);
    });

    check('HI-2 deleting asks, then takes back medals and records', () async {
      await signUp();
      await oneLift('80');
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await tap(find.text('Delete'));
      expect(textWith('You also lose the 40 medals'), findsOneWidget);
      await tap(find.text('Cancel'));
      expect(find.text('Push Day'), findsOneWidget);
      await tap(find.text('Delete'));
      await tap(key('confirmDelete'));
      expect(find.text('No workouts yet'), findsOneWidget);
      await open();
      expect(await medals(), 0);
      await see('Welcome! Start here');
    });

    check('HI-3 repeating fills in the form without ticking it', () async {
      await signUp();
      await oneLift('80');
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await tap(find.text('Repeat this workout'));
      expect(fieldOf('weight_0_0'), '80');
      await save();
      await see('No set is ticked');
      await tap(key('done_0_0'));
      await save();
      expect(key('summary'), findsOneWidget);
    });
  });

  group('Home', () {
    check('HO-1 a new user sees zeros and where to start', () async {
      await signUp();
      expect(await medals(), 0);
      await see('Welcome! Start here');
      await tap(key('homeWelcome'));
      await tab('Home');
      await see('Trained (0)');
      await see('Not trained yet');
    });

    check('HO-2 a saved workout shows at once', () async {
      await signUp();
      await pushDay();
      expect(await medals(), 50);
      await see('Push Day');
      await see('Trained (3)');
      expect(key('homeWelcome'), findsNothing);
    });

    check('HO-3 the suggestion opens a filled-in form', () async {
      await signUp();
      await pushDay();
      await tap(key('homeStartSuggested'));
      expect(key('log'), findsOneWidget);
      expect(fieldOf('logName'), isNotEmpty);
      expect(fieldOf('reps_0_0'), isNotEmpty);
    });
  });

  group('Stats and records', () {
    check('ST-1 a workout moves the stats, and records list it', () async {
      await signUp();
      await tab('Stats');
      expect(
        find.descendant(of: key('statsStat_strength'), matching: textWith('0')),
        findsWidgets,
      );
      await tab('Home');
      await oneLift('80');
      await tab('Stats');
      // 80 * (1 + 10 / 30) * 0.28 / 1.2 = 24.9
      expect(
        find.descendant(
          of: key('statsStat_strength'),
          matching: textWith('25'),
        ),
        findsWidgets,
      );
      await tap(key('statsStat_strength'));
      expect(key('progressChart'), findsOneWidget);
      await see('Bench Press');
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(find.text('View All'));
      await see('80 kg');
      await see('106.7 kg'); // the estimated one-rep maximum
      await see('No record yet');
    });

    check('ST-2 progress of one exercise compares two days', () async {
      await signUp();
      await oneLift('80');
      await reopenOn(DateTime(2026, 12, 23, 12));
      await oneLift('85');
      await tab('Stats');
      await tap(find.text('Progress'));
      await tap(key('exerciseRow_bench_press'));
      expect(key('exerciseChart'), findsOneWidget);
      expect(textOf('progressLatest'), contains('85'));
      expect(textOf('progressChange'), '+5 kg since the first workout');
      await tap(key('progressPrevious'));
      expect(
        find.descendant(of: key('progressPicked'), matching: textWith('80 kg')),
        findsWidgets,
      );
    });

    check('ST-3 a logged body weight shows the change', () async {
      await signUp();
      await reopenOn(DateTime(2026, 12, 29, 12));
      await tab('Stats');
      await tap(find.text('Progress'));
      await tap(key('bodyWeightLog'));
      await type('bodyWeightField', '89.5');
      await tap(key('bodyWeightSave'));
      expect(textOf('progressLatest'), contains('89.5'));
      expect(textOf('progressChange'), '−2.5 kg since your first entry');
      await tab('Rankings');
      expect(textWith('80 – 90 kg'), findsWidgets);
    });

    check(
      'ST-4 a weight can be logged for a past day, deleted, undone',
      () async {
        Future<void> log(String kg) async {
          await tap(key('bodyWeightLog'));
          await type('bodyWeightField', kg);
        }

        await signUp();
        await tab('Stats');
        await tap(find.text('Progress'));
        expect(key('bodyWeightDelete'), findsNothing); // one always stays
        await log('301');
        await tap(key('bodyWeightSave'));
        expect(find.text('Enter a number from 30 to 300'), findsOneWidget);
        await type('bodyWeightField', '95');
        await tap(key('bodyWeightDate'));
        await tap(find.text('1'));
        await tap(find.text('OK'));
        await tap(key('bodyWeightSave'));
        // The past entry comes first; today's weight is still the latest.
        expect(textOf('progressLatest'), '92 kg');
        expect(textOf('progressChange'), '−3 kg since your first entry');
        await tap(key('bodyWeightDelete'));
        expect(textOf('progressLatest'), '95 kg');
        await t.tap(find.text('Undo'));
        await t.pumpAndSettle();
        expect(textOf('progressLatest'), '92 kg');
        await open();
        await tab('Stats');
        await tap(find.text('Progress'));
        expect(textOf('progressChange'), '−3 kg since your first entry');
      },
    );
  });

  group('Muscle map', () {
    check('MM-1 what was trained moves from missed to trained', () async {
      await signUp();
      await oneLift('80');
      await tap(find.text('Muscles this week'));
      double y(Finder f) => t.getTopLeft(f).dy;
      for (final period in ['This Week', 'This Month']) {
        await tap(find.text(period));
        await see('3 / 11');
        // Above the "Missed" heading is trained, below it is not.
        expect(y(find.text('Chest')), lessThan(y(key('muscleMapMissed'))));
        expect(y(find.text('Quads')), greaterThan(y(key('muscleMapMissed'))));
      }
    });
  });

  group('Rankings', () {
    check('RA-1 my record gets a rank; filters start at my groups', () async {
      await signUp();
      await tab('Rankings');
      await see('Sample athletes, not real users.');
      expect(textWith('90 – 100 kg'), findsWidgets);
      expect(find.text('–'), findsWidgets);
      await tab('Home');
      await oneLift('80');
      await tab('Rankings');
      await see('Missing: Squat, Deadlift');
      await tap(find.text('Bench Press'));
      expect(textWith('#'), findsWidgets);
      await see('106.7 kg'); // 80 kg for 10 reps
      await _scrollTo(key('rankingsMyRow')); // the lightest of the group
      expect(key('rankingsMyRow'), findsOneWidget);
    });

    check('RA-2 a filter changes the rank, never the division', () async {
      await signUp();
      await oneLift('80');
      await tab('Rankings');
      await tap(find.text('Bench Press'));
      String rank() => t
          .widget<RichText>(
            find
                .byWidgetPredicate(
                  (w) =>
                      w is RichText &&
                      RegExp(r'^#\d+ / \d+$').hasMatch(w.text.toPlainText()),
                )
                .first,
          )
          .text
          .toPlainText();
      final before = rank();
      final division = textWith('Division').evaluate().length;
      for (final filter in ['Weight', 'Age']) {
        await tap(find.byTooltip(filter));
        await tap(find.widgetWithText(CheckedPopupMenuItem<int>, 'All'));
      }
      expect(rank(), isNot(before));
      expect(textWith('Division').evaluate().length, division);
      for (final c in ['Squat', 'Deadlift', 'Mile', '5K', 'Streak']) {
        await tap(find.text(c));
        expect(t.takeException(), isNull, reason: c);
      }
    });

    check('RA-3 a person shows their character and every rank', () async {
      await signUp();
      await tab('Rankings');
      await tap(key('medal1'));
      final person = key('rankingsPerson');
      expect(
        find.descendant(of: person, matching: find.byType(CharacterStage)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: person, matching: textWith('#')),
        findsNWidgets(10),
      );
      await tap(find.byType(CloseButton));
      expect(person, findsNothing);
      await tap(key('rankingsMine'));
      expect(
        find.descendant(of: person, matching: textWith('Michael')),
        findsOneWidget,
      );
    });

    check('RA-4 all three lifts give a total, by one-rep max', () async {
      await signUp();
      await tab('Log');
      await add('bench_press', 'bench', [('80', '10')]);
      await add('squat', 'squat', [('100', '5')]);
      await add('deadlift', 'deadlift', [('120', '5')]);
      await save();
      await done();
      await tab('Rankings');
      // 106.7 + 116.7 + 140
      await see('363.3 kg');
      expect(textWith('Missing'), findsNothing);
      await _scrollTo(key('rankingsMyRow'));
      await tap(key('rankingsMyRow'));
      final person = key('rankingsPerson');
      for (final value in ['Michael', '363.3 kg', '116.7 kg', '140 kg']) {
        expect(
          find.descendant(of: person, matching: textWith(value)),
          findsOneWidget,
          reason: value,
        );
      }
    });
  });

  group('Character and shop', () {
    check('CH-1 an item is bought with earned medals and worn', () async {
      await signUp();
      await pushDay();
      await reopenOn(DateTime(2026, 12, 23, 12));
      await pushDay('82.5');
      await reopenOn(DateTime(2026, 12, 24, 12));
      await pushDay('85');
      // 3 x 50, and 75 for three workouts in a week
      expect(await medals(), 225);
      await tab('Character');
      await tap(find.text('Shop'));
      await tap(
        find.descendant(
          of: key('characterShop_gloves_power'),
          matching: find.text('Buy'),
        ),
      );
      await tap(key('characterBuyConfirm'));
      await tap(key('characterWearNow'));
      expect(await medals(), 125);
      await open();
      expect(await medals(), 125);
      await tab('Character');
      expect(key('characterWorn_gloves_power'), findsWidgets);
    });

    check('CH-2 without enough medals the shop says how many', () async {
      await signUp();
      await oneLift('80');
      await tab('Character');
      await tap(find.text('Shop'));
      await see('Need 60 more'); // the gloves, for 100
      expect(key('characterBuyConfirm'), findsNothing);
    });

    check('CH-3 medal history adds up to the balance', () async {
      await signUp();
      await pushDay();
      await tab('Character');
      await tap(find.text('Buy medals & history'));
      for (final line in [
        'Log a workout',
        '3+ exercises bonus',
        'Personal record bonus',
        '+10',
      ]) {
        await see(line);
      }
      expect(textWith('+20'), findsNWidgets(2));
      expect(textWith('50'), findsWidgets);
    });

    check('CH-4 too few medals: buy some, free ones go first', () async {
      await signUp();
      await oneLift('80'); // 40 free medals
      await tab('Character');
      await tap(find.text('Shop'));
      final buyGloves = find.descendant(
        of: key('characterShop_gloves_power'),
        matching: find.text('Buy'),
      );
      await tap(buyGloves);
      expect(textOf('medalItemShort'), contains('60 more'));
      await tap(key('medalPack_small'));
      await tap(find.text('Cancel'));
      expect(textOf('medalsPaid'), '0');
      await tap(key('medalPack_small'));
      await tap(key('medalBuyConfirm'));
      // 100 bought and 10 free. Straight on to the item.
      await tap(key('characterBuyConfirm'));
      await tap(key('characterWearNow'));
      expect(await medals(), 50);
      await open();
      await tab('Character');
      await tap(find.text('Buy medals & history'));
      expect(textOf('medalsFree'), '0');
      expect(textOf('medalsPaid'), '50');
      await see('50 free, 50 bought');
    });

    check('CH-5 the medal count opens the medal page', () async {
      await signUp();
      for (final screen in ['Home', 'Character']) {
        await tab(screen);
        await tap(find.byType(MedalBalancePill));
        expect(find.text('Buy medals & history'), findsOneWidget);
        expect(key('medalsFree'), findsOneWidget);
        await tap(find.byType(BackButton));
      }
    });

    check('CH-6 every pack adds what it says, and changes no stats', () async {
      await signUp();
      await oneLift('80');
      await tap(find.byType(MedalBalancePill));
      var free = 40;
      var paid = 0;
      for (final (pack, bought, bonus, price) in [
        ('small', 100, 10, '₩1,100'),
        ('medium', 300, 45, '₩3,300'),
        ('large', 500, 100, '₩5,500'),
        ('huge', 1000, 300, '₩11,000'),
      ]) {
        await tap(key('medalPack_$pack'));
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: textWith(price),
          ),
          findsOneWidget,
        );
        await tap(key('medalBuyConfirm'));
        free += bonus;
        paid += bought;
        await _scrollTo(key('medalsFree'));
        String shown(String k) => textOf(k).replaceAll(',', '');
        expect(shown('medalsFree'), '$free');
        expect(shown('medalsPaid'), '$paid');
      }
      await tap(find.byType(BackButton));
      expect(await medals(), 2395);
      await tab('Stats');
      expect(
        find.descendant(
          of: key('statsStat_strength'),
          matching: textWith('25'),
        ),
        findsWidgets,
      );
    });

    check('CH-7 deleting a workout never takes bought medals', () async {
      await signUp();
      await oneLift('80'); // 40 free
      await tap(find.byType(MedalBalancePill));
      await tap(key('medalPack_small')); // 50 free, 100 bought
      await tap(key('medalBuyConfirm'));
      await tap(find.byType(BackButton));
      await tab('Character');
      await tap(find.text('Shop'));
      await tap(
        find.descendant(
          of: key('characterShop_gloves_power'),
          matching: find.text('Buy'),
        ),
      );
      await tap(key('characterBuyConfirm'));
      await tap(find.text('Later'));
      expect(await medals(), 50);
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await tap(find.text('Delete'));
      await tap(key('confirmDelete'));
      await open();
      expect(await medals(), 50);
      await tap(find.byType(MedalBalancePill));
      expect(textOf('medalsPaid'), '50');
      await see('The next 40 medals you earn make up for it.');
      // A pack bought now still arrives in full.
      await tap(key('medalPack_small'));
      await tap(key('medalBuyConfirm'));
      await _scrollTo(key('medalsFree'));
      expect(textOf('medalsFree'), '10');
      expect(textOf('medalsPaid'), '150');
    });

    check('CH-8 without any gear both bodies wear swimwear', () async {
      await signUp();
      await tab('Character');
      expect(key('characterUnder_shirt'), findsOneWidget);
      for (final slot in ['shirt', 'shorts']) {
        await tap(key('CharacterSlot.$slot'));
        await tap(find.text('Unequip'));
      }
      for (final figure in ['Female', 'Male']) {
        await tap(find.text(figure));
        for (final part in ['shirt', 'shorts', 'shoes']) {
          expect(key('characterUnder_$part'), findsNothing, reason: part);
        }
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName ==
                    'assets/images/character/${figure.toLowerCase()}/base.png',
          ),
          findsWidgets,
        );
      }
      expect(find.text('Plain'), findsNothing);
      expect(find.text('None'), findsNWidgets(8));
      await open();
      await tab('Character');
      expect(key('characterUnder_shirt'), findsNothing);
    });
  });

  group('Coach', () {
    Future<void> unlock() async {
      await signUp();
      await tap(find.text('Suggested workout focus'));
      expect(find.text('Coach Preview'), findsOneWidget);
      await see('Unlock your plan');
      expect(key('coachMake'), findsNothing);
      await tap(key('coachLog'));
      await add('bench_press', 'bench', [('80', '10')]);
      await add('deadlift', 'deadlift', [('100', '5')]);
      await save();
      await done();
    }

    Future<void> coach() async {
      await tab('Home');
      await tap(find.text('Suggested workout focus'));
    }

    Future<void> makePlan() async {
      await coach();
      await tap(key('coachDays3'));
      await tap(key('coachNoInjury'));
      await tap(key('coachConsent'));
      await tap(key('coachMake'));
      expect(key('coachDay0'), findsOneWidget);
    }

    check('CO-1 one full workout unlocks a plan that fills the log', () async {
      await unlock();
      await makePlan();
      await open();
      await coach();
      await _scrollTo(key('coachDay2'));
      expect(key('coachDay2'), findsOneWidget);
      await open();
      await tap(find.byTooltip('Settings'));
      await tap(textWith('lb'));
      await open();
      await coach();
      final weight = RegExp(r'· ([\d.]+) lb$');
      final weights = [
        for (final text in t.widgetList<Text>(find.byType(Text)))
          ?weight.firstMatch(text.data ?? '')?[1],
      ];
      expect(weights, isNotEmpty);
      expect(weights, everyElement(isNot(contains('.'))));
      await tap(key('coachStartDay0'));
      expect(key('log'), findsOneWidget);
      expect(key('exerciseMenu_0'), findsOneWidget);
    });

    check('CO-2 a free user waits 7 days for a new plan', () async {
      await unlock();
      await makePlan();
      await tap(key('coachChange'));
      await see('A new plan works from 2026-12-29');
      await reopenOn(DateTime(2026, 12, 29, 12));
      await coach();
      await tap(key('coachChange'));
      expect(textWith('A new plan works from'), findsNothing);
    });
  });

  group('Pro', () {
    Future<void> pro() async {
      await tap(find.byTooltip('Settings'));
      await tap(key('settingsPro'));
    }

    check('PR-1 buying Pro removes the ads and survives a restart', () async {
      await signUp();
      expect(key('adBanner'), findsOneWidget);
      await pro();
      await see('Test purchase: no money is charged.');
      await tap(key('proPlan-yearly'));
      await tap(key('proStart'));
      await see('You are Pro');
      await open();
      expect(key('adBanner'), findsNothing);
      await tab('Character');
      await tap(find.text('Shop'));
      await see('Get +5');
      await tap(
        find.descendant(
          of: key('dailyBonus'),
          matching: find.byType(NeonButton),
        ),
      );
      expect(find.text('Sample ad'), findsNothing);
      expect(await medals(), 5);
    });

    check('PR-2 after cancelling, Pro lasts to the paid day', () async {
      await signUp();
      await pro();
      await tap(key('proPlan-monthly'));
      await tap(key('proStart'));
      await tap(key('proCancel'));
      await tap(key('proCancelConfirm'));
      await see('Pro ends on 2027-01-22');
      await reopenOn(DateTime(2027, 1, 21, 12));
      expect(key('adBanner'), findsNothing);
      await reopenOn(DateTime(2027, 1, 22, 12));
      expect(key('adBanner'), findsOneWidget);
    });
  });

  group('Ads and bonuses', () {
    Finder bonus() => find.descendant(
      of: key('dailyBonus'),
      matching: find.byType(NeonButton),
    );
    Future<void> shop() async {
      await tab('Character');
      await tap(find.text('Shop'));
    }

    Future<void> watch(Finder button) async {
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pump();
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      await tap(key('sampleAdClose'));
    }

    check('AD-1 the banner is not on Log, and can be closed', () async {
      await signUp();
      expect(key('adBanner'), findsOneWidget);
      await tab('Log');
      expect(key('adBanner'), findsNothing);
      await tab('Stats');
      await tap(key('adBannerClose'));
      expect(key('adBanner'), findsNothing);
      await reopenOn(DateTime(2026, 12, 23, 12));
      expect(key('adBanner'), findsOneWidget);
    });

    check('AD-2 three bonuses of 5 a day, again the next day', () async {
      await signUp();
      await shop();
      for (var i = 0; i < 3; i++) {
        await watch(bonus());
        await t.pump(const Duration(seconds: 5)); // the message
        await t.pumpAndSettle();
      }
      expect(t.widget<NeonButton>(bonus()).onPressed, isNull);
      expect(await medals(), 15);
      await reopenOn(DateTime(2026, 12, 23, 12));
      await shop();
      expect(t.widget<NeonButton>(bonus()).onPressed, isNotNull);
    });

    check('AD-3 an ad closed early pays nothing', () async {
      await signUp();
      await shop();
      await t.ensureVisible(bonus());
      await t.pumpAndSettle();
      await t.tap(bonus());
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(key('sampleAdClose'));
      await t.pump(const Duration(seconds: 1));
      expect(textWith('Watch the ad to the end'), findsOneWidget);
      await t.pumpAndSettle();
      expect(await medals(), 0);
    });

    check('AD-4 an ad doubles the workout, once a day', () async {
      await signUp();
      await tab('Log');
      await add('bench_press', 'bench', [('80', '10')]);
      await save();
      final button = find.descendant(
        of: key('doubleMedals'),
        matching: find.byType(NeonButton),
      );
      await _scrollTo(button);
      await watch(button);
      expect(key('doubleMedals'), findsNothing);
      // The message must not cover the button.
      expect(textWith('+40 medals added.'), findsOneWidget);
      await _scrollTo(find.text('Done'));
      await t.drag(key('summary'), const Offset(0, -3000));
      await t.pumpAndSettle();
      expect(find.text('Done').hitTestable(), findsOneWidget);
      await done();
      expect(await medals(), 80);
    });
  });

  group('Settings', () {
    Future<void> settings() => tap(find.byTooltip('Settings'));

    check('SE-1 language changes at once and is remembered', () async {
      await signUp();
      await settings();
      await tap(find.text('Korean'));
      expect(find.text('설정'), findsOneWidget);
      await open();
      expect(find.text('이번 주 운동'), findsOneWidget);
    });

    check('SE-2 pounds and miles change what is shown, not saved', () async {
      await signUp();
      await oneLift('100');
      await settings();
      await tap(textWith('lb'));
      await open();
      await tab('Stats');
      await tap(find.text('Progress'));
      expect(textOf('progressLatest'), '202.8 lb');
      await tap(key('bodyWeightLog'));
      expect(fieldOf('bodyWeightField'), '202.8');
      await tap(key('bodyWeightSave'));
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await see('220.46 lb × 10');
      await t.pageBack();
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await tab('Home');
      await settings();
      await tap(textWith('kg'));
      await open();
      await tab('Log');
      await tap(find.byTooltip('Calendar'));
      await tap(find.text('Push Day'));
      await see('100 kg × 10');
      await t.pageBack();
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await tab('Stats');
      await tap(find.text('Progress'));
      expect(textOf('progressLatest'), '92 kg');
    });

    check('SE-6 weight, distance and height units are chosen apart', () async {
      await signUp();
      await settings();
      await tap(find.text('mi'));
      await open();
      await settings();
      await tap(find.text('Edit profile'));
      await see('Weight (kg)');
      await see('Height (cm)');
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(find.text('lb'));
      await tap(find.text('km'));
      await open();
      await settings();
      await tap(find.text('Edit profile'));
      await see('Weight (lb)');
      await see('Height (cm)');
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(find.text('kg'));
      await tap(find.text('in'));
      await open();
      await settings();
      await tap(find.text('Edit profile'));
      await see('Weight (kg)');
      await see('Height (in)');
      expect(find.text('70.1'), findsOneWidget);
    });

    check('SE-3 an edited profile shows everywhere', () async {
      await signUp();
      await settings();
      await tap(find.text('Edit profile'));
      await type('profileName', 'Sam');
      await type('profileWeight', '75');
      await tap(find.text('Save profile'));
      await t.pageBack();
      await t.pumpAndSettle();
      await tab('Character');
      expect(find.text('Sam'), findsOneWidget);
      await tab('Rankings');
      expect(textWith('70 – 80 kg'), findsWidgets);
    });

    check('SE-4 reset asks first, then empties the phone', () async {
      await signUp();
      await oneLift('80');
      await settings();
      await tap(find.text('Reset all data'));
      await tap(find.text('Cancel'));
      expect(find.text('Settings'), findsOneWidget);
      await tap(find.text('Reset all data'));
      await tap(key('settingsResetConfirm'));
      expect(key('welcome'), findsOneWidget);
      await signUp();
      expect(await medals(), 0);
      await see('Welcome! Start here');
    });

    check('SE-5 reset keeps the bought medals', () async {
      await signUp();
      await oneLift('80');
      await tab('Character');
      await tap(find.text('Buy medals & history'));
      await tap(key('medalPack_small'));
      await tap(key('medalBuyConfirm'));
      expect(textOf('medalsPaid'), '100');
      await tap(find.byType(BackButton));
      await tab('Home');
      await settings();
      await tap(find.text('Reset all data'));
      await see('The 100 medals you bought stay.');
      await tap(key('settingsResetConfirm'));
      await signUp();
      expect(await medals(), 100);
    });
  });
}
