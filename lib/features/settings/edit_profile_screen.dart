import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/features/onboarding/profile_form.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).settingsEditProfile),
      ),
      body: SafeArea(
        // The form reads its initial values once, so wait for them.
        child: profile == null
            ? const SizedBox.shrink()
            : ProfileForm(
                initial: profile,
                onSave: (p) async {
                  await ref.read(profileRepositoryProvider).save(p);
                  if (!context.mounted) return;
                  context.canPop() ? context.pop() : context.go('/settings');
                },
              ),
      ),
    );
  }
}
