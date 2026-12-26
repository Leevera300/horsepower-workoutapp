import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/profile_repository.dart';

import 'test_database.dart';

void main() {
  late AppDatabase db;
  late BodyWeightRepository weights;
  late ProfileRepository profiles;
  DateTime day(int d) => DateTime.utc(2026, 12, d);

  setUp(() async {
    db = memoryDatabase();
    weights = BodyWeightRepository(db);
    profiles = ProfileRepository(db, () => DateTime(2026, 12, 10, 23, 30));
    await profiles.save(sampleProfile);
  });
  tearDown(() => db.close());

  Future<double> profileKg() async => (await profiles.load())!.weightKg;

  test('the profile gives the first entry, and later only changes', () async {
    expect(await weights.watch().first, [(date: day(10), kg: 92.0)]);
    await weights.delete(day(10));
    await profiles.save(sampleProfile.copyWith(name: 'Sam'));
    expect(await weights.watch().first, isEmpty);
    await profiles.save(sampleProfile.copyWith(weightKg: 90));
    expect(await weights.watch().first, [(date: day(10), kg: 90.0)]);
  });

  test('the profile follows the latest entry only', () async {
    await weights.save(day(5), 95);
    expect(await profileKg(), 92);
    await weights.save(day(12), 91);
    expect(await profileKg(), 91);
    await weights.save(day(12), 90.5);
    expect(await profileKg(), 90.5);
    expect(await weights.watch().first, [
      (date: day(5), kg: 95.0),
      (date: day(10), kg: 92.0),
      (date: day(12), kg: 90.5),
    ]);
    await weights.delete(day(12));
    expect(await profileKg(), 92);
  });

  test('a deleted day can be saved again, and reset empties it', () async {
    await weights.save(day(12), 91);
    await weights.delete(day(12));
    await weights.save(day(12), 91);
    expect(await weights.watch().first, hasLength(2));
    await db.reset();
    expect(await weights.watch().first, isEmpty);
  });
}
