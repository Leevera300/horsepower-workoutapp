import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/domain/profile.dart';

/// The profile as loaded before the first frame; overridden in main().
final initialProfileProvider = Provider<Profile?>((ref) => null);

/// True when a profile exists in the database.
final hasProfileProvider = Provider<bool>((ref) {
  final live = ref.watch(profileProvider);
  final profile = live.hasValue
      ? live.value
      : ref.watch(initialProfileProvider);
  return profile != null;
});
