import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/coach_controller.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/medal_store.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/data/workout_csv.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/pro/pro_screen.dart' show proPlanName;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/language_toggle.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/units_toggle.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

/// Empty when the platform cannot tell.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version} (${info.buildNumber})';
  } on Exception {
    return '';
  }
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      final workouts = await ref.read(workoutRepositoryProvider).load();
      if (workouts.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l.noWorkoutsYet)));
        return;
      }
      final csv = workoutsCsv(workouts, (id) => exerciseName(l, id));
      const name = 'horsepower-workouts.csv';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              // The mark in front makes Excel read Korean correctly.
              utf8.encode('\uFEFF$csv'),
              mimeType: 'text/csv',
              name: name,
            ),
          ],
          fileNameOverrides: const [name],
          // Where the sheet points to on an iPad.
          sharePositionOrigin: origin,
        ),
      );
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final medals = ref.read(medalStoreProvider);
    final paid = ref.read(medalSplitProvider).paid;
    final drafts = ref.read(draftStoreProvider);
    final coach = ref.read(coachProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final body = [
      l.settingsResetBody,
      if (paid > 0) l.settingsResetPaid(paid),
      if (ref.read(coachProvider).waits(refreshToday(ref)))
        l.settingsResetCoachWait,
    ].join(' ');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        scrollable: true,
        title: Text(ko ? keepAll(l.settingsResetTitle) : l.settingsResetTitle),
        content: Text(ko ? keepAll(body) : body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('settingsResetConfirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: AppColors.bg,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.settingsResetConfirm),
          ),
        ],
      ),
    );
    // The empty database sends the router back to Welcome.
    if (!(confirmed ?? false)) return;
    try {
      await drafts.write(null);
      await coach.reset();
      await medals.resetData();
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final version = ref.watch(appVersionProvider).value ?? '';
    final pro = ref.watch(proMembershipProvider);
    const gap = SizedBox(height: AppSpacing.md);

    Widget link(IconData icon, String label, String location) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(location),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            PanelCard(
              accent: AppColors.medalGold,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  key: const Key('settingsPro'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.workspace_premium,
                    color: AppColors.medalGold,
                  ),
                  title: Text(l.proTitle),
                  subtitle: Text(
                    pro == null
                        ? l.proFreePlan
                        : pro.cancelled
                        ? l.proPlanEnds(
                            proPlanName(l, pro.plan),
                            formatDate(context, pro.until),
                          )
                        : proPlanName(l, pro.plan),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/pro'),
                ),
              ),
            ),
            gap,
            PanelCard(
              icon: Icons.language,
              title: l.language,
              child: const LanguageToggle(),
            ),
            gap,
            PanelCard(
              icon: Icons.straighten,
              title: l.settingsUnits,
              child: const UnitsToggle(),
            ),
            gap,
            PanelCard(
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    link(
                      Icons.person_outline,
                      l.settingsEditProfile,
                      '/settings/profile',
                    ),
                    link(Icons.history, l.transactionHistory, '/medal-history'),
                    Builder(
                      builder: (context) => ListTile(
                        key: const Key('settingsExport'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.ios_share,
                          color: AppColors.primary,
                        ),
                        title: Text(l.settingsExport),
                        subtitle: Text(l.settingsExportHint),
                        onTap: () => _export(context, ref),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (kDebugMode) ...[
              gap,
              NeonButton(
                icon: Icons.palette,
                label: l.designGallery,
                onPressed: () => context.push('/gallery'),
              ),
            ],
            gap,
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 48),
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning),
              ),
              icon: const Icon(Icons.delete_forever),
              label: Text(l.settingsReset),
              onPressed: () => _reset(context, ref),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (version.isNotEmpty)
              Text(
                l.settingsVersion(version),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}
