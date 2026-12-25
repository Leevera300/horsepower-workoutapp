import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/features/onboarding/profile_form.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ProfileSetupScreen extends ConsumerWidget {
  const ProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).profileSetup)),
      // Saving flips hasProfileProvider, and the router moves on to Home.
      body: SafeArea(
        child: ProfileForm(onSave: ref.read(profileRepositoryProvider).save),
      ),
    );
  }
}
