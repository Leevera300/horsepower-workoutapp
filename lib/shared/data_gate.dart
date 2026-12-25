import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Holds [child] back until the stored data has arrived, so that a user with
/// history never sees an empty app.
class DataGate extends ConsumerWidget {
  const DataGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = <AsyncValue<Object?>>[
      ref.watch(profileProvider),
      ref.watch(workoutsProvider),
      ref.watch(ledgerProvider),
      ref.watch(userCharacterProvider),
    ];
    if (values.every((v) => v.hasValue)) return child;
    return Center(
      child: values.any((v) => v.hasError && !v.hasValue)
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                AppLocalizations.of(context).loadFailed,
                textAlign: TextAlign.center,
              ),
            )
          : const CircularProgressIndicator(),
    );
  }
}
