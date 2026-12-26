import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/shop_service.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/mock_rankings.dart';

/// My profile and standing records as the Rankings screen ranks them.
final myRankingProvider = Provider<RankingPerson>((ref) {
  final profile =
      ref.watch(profileProvider).value ?? ref.watch(initialProfileProvider);
  final name = profile?.name ?? '';
  return (
    name: (en: name, ko: name),
    // The app is behind the profile gate, so the fallbacks never show.
    gender: profile?.gender ?? Gender.other,
    weightClass: profile?.weightClass ?? WeightClass.from70to80,
    ageGroup: profile?.ageGroup ?? AgeGroup.from25to29,
    tint: 0,
    outfit: ref.watch(wardrobeProvider).equipped,
    values: {
      for (final r in ref.watch(standingRecordsProvider).values)
        r.type: r.value,
    },
  );
});
