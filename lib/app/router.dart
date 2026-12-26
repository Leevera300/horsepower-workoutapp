import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/features/ads/ad_banner_bar.dart';
import 'package:horsepower/features/ai_coach/ai_coach_screen.dart';
import 'package:horsepower/features/character/character_screen.dart';
import 'package:horsepower/features/history/history_screen.dart';
import 'package:horsepower/features/history/workout_detail_screen.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/features/log/log_screen.dart';
import 'package:horsepower/features/medals/medal_history_screen.dart';
import 'package:horsepower/features/muscle_map/muscle_map_screen.dart';
import 'package:horsepower/features/onboarding/language_screen.dart';
import 'package:horsepower/features/onboarding/profile_setup_screen.dart';
import 'package:horsepower/features/onboarding/welcome_screen.dart';
import 'package:horsepower/features/pro/pro_screen.dart';
import 'package:horsepower/features/rankings/rankings_screen.dart';
import 'package:horsepower/features/records/records_screen.dart';
import 'package:horsepower/features/settings/edit_profile_screen.dart';
import 'package:horsepower/features/settings/settings_screen.dart';
import 'package:horsepower/features/stats/exercise_progress_screen.dart';
import 'package:horsepower/features/stats/stat_detail_screen.dart';
import 'package:horsepower/features/stats/stats_screen.dart';
import 'package:horsepower/features/summary/summary_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/design_gallery.dart';
import 'package:horsepower/shared/neon_tab_bar.dart';
import 'package:material_ui/material_ui.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    // An address the app does not know; /welcome still catches new users.
    onException: (_, _, router) => router.go('/dashboard'),
    redirect: (context, state) {
      final hasProfile = ref.read(hasProfileProvider);
      final inOnboarding = state.matchedLocation.startsWith('/welcome');
      if (!hasProfile && !inOnboarding) return '/welcome';
      if (hasProfile && inOnboarding) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const WelcomeScreen(),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => const LanguageScreen(),
            routes: [
              GoRoute(
                path: 'profile',
                builder: (_, _) => const ProfileSetupScreen(),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _AppShell(shell),
        branches: [
          _branch('/dashboard', const HomeScreen()),
          _branch('/log', const LogScreen()),
          _branch('/stats', const StatsScreen()),
          _branch('/rankings', const RankingsScreen()),
          _branch('/character', const CharacterScreen()),
        ],
      ),
      GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
      GoRoute(
        path: '/workout/:id',
        builder: (_, state) => WorkoutDetailScreen(state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) =>
                WorkoutEditScreen(state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/workout-summary',
        builder: (_, _) => const SummaryScreen(),
      ),
      GoRoute(
        path: '/stat/:statKey',
        builder: (_, state) =>
            StatDetailScreen(statKey: state.pathParameters['statKey']!),
      ),
      GoRoute(
        path: '/exercise/:id',
        builder: (_, state) =>
            ExerciseProgressScreen(state.pathParameters['id']!),
      ),
      GoRoute(path: '/records', builder: (_, _) => const RecordsScreen()),
      GoRoute(path: '/muscle-map', builder: (_, _) => const MuscleMapScreen()),
      GoRoute(
        path: '/medal-shop',
        redirect: (_, _) {
          // Later: a deep link redirects while the tree is building, when
          // providers must not change.
          scheduleMicrotask(
            () => ref
                .read(characterTabProvider.notifier)
                .select(CharacterTab.shop),
          );
          return '/character';
        },
      ),
      GoRoute(
        path: '/medal-history',
        builder: (_, state) => MedalHistoryScreen(
          item: catalogItem(state.uri.queryParameters['item']),
        ),
      ),
      GoRoute(path: '/pro', builder: (_, _) => const ProScreen()),
      GoRoute(path: '/ai-coach', builder: (_, _) => const AiCoachScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (_, _) => const EditProfileScreen(),
          ),
        ],
      ),
      if (kDebugMode)
        GoRoute(path: '/gallery', builder: (_, _) => const DesignGallery()),
    ],
  );
  // Refresh (not rebuild) so tab state survives the profile change.
  ref
    ..listen(hasProfileProvider, (_, _) => router.refresh())
    ..onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);

class _AppShell extends StatelessWidget {
  const _AppShell(this.shell);

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Never on Log, where taps between sets go astray.
          if (shell.currentIndex != 1) const AdBannerBar(),
          _tabBar(l),
        ],
      ),
    );
  }

  Widget _tabBar(AppLocalizations l) => NeonTabBar(
    selectedIndex: shell.currentIndex,
    onSelected: (i) =>
        shell.goBranch(i, initialLocation: i == shell.currentIndex),
    destinations: [
      NavigationDestination(icon: const Icon(Icons.home), label: l.tabHome),
      NavigationDestination(
        icon: const Icon(Icons.fitness_center),
        label: l.tabLog,
      ),
      NavigationDestination(icon: const Icon(Icons.bar_chart), label: l.stats),
      NavigationDestination(
        icon: const Icon(Icons.emoji_events),
        label: l.rankings,
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        label: l.character,
      ),
    ],
  );
}
