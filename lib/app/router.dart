import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/design_gallery.dart';
import 'package:horsepower/shared/neon_tab_bar.dart';
import 'package:horsepower/shared/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/dashboard',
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
        builder: (_, _) => PlaceholderScreen(
          title: (l) => l.welcomeTitle,
          links: [((l) => l.next, '/welcome/language')],
        ),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => PlaceholderScreen(
              title: (l) => l.language,
              languageToggle: true,
              links: [((l) => l.next, '/welcome/language/profile')],
            ),
            routes: [
              GoRoute(
                path: 'profile',
                builder: (_, _) => PlaceholderScreen(
                  title: (l) => l.profileSetup,
                  onDone: () =>
                      ref.read(hasProfileProvider.notifier).complete(),
                ),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _AppShell(shell),
        branches: [
          _branch(
            '/dashboard',
            PlaceholderScreen(
              title: (l) => l.dashboard,
              links: [
                ((l) => l.settings, '/settings'),
                ((l) => l.aiCoach, '/ai-coach'),
                ((l) => l.statTitle('strength'), '/stat/strength'),
                ((l) => l.addWorkout, '/add-workout'),
              ],
            ),
          ),
          _branch(
            '/log',
            PlaceholderScreen(
              title: (l) => l.log,
              links: [((l) => l.addWorkout, '/add-workout')],
            ),
          ),
          _branch(
            '/stats',
            PlaceholderScreen(
              title: (l) => l.statTitle('overall'),
              links: [
                ((l) => l.records, '/records'),
                ((l) => l.muscleMap, '/muscle-map'),
                ((l) => l.statTitle('endurance'), '/stat/endurance'),
              ],
            ),
          ),
          _branch('/rankings', PlaceholderScreen(title: (l) => l.rankings)),
          _branch(
            '/character',
            PlaceholderScreen(
              title: (l) => l.character,
              links: [((l) => l.medalShop, '/medal-shop')],
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/add-workout',
        builder: (_, _) => PlaceholderScreen(
          title: (l) => l.addWorkout,
          links: [((l) => l.workoutSummary, '/workout-summary')],
        ),
      ),
      GoRoute(
        path: '/workout-summary',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.workoutSummary),
      ),
      GoRoute(
        path: '/stat/:statKey',
        builder: (_, state) => PlaceholderScreen(
          title: (l) => l.statTitle(state.pathParameters['statKey']!),
          links: [
            ((l) => l.records, '/records'),
            ((l) => l.muscleMap, '/muscle-map'),
          ],
        ),
      ),
      GoRoute(
        path: '/records',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.records),
      ),
      GoRoute(
        path: '/muscle-map',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.muscleMap),
      ),
      GoRoute(
        path: '/medal-shop',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.medalShop),
      ),
      GoRoute(
        path: '/ai-coach',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.aiCoach),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => PlaceholderScreen(
          title: (l) => l.settings,
          languageToggle: true,
          links: [if (kDebugMode) ((l) => l.designGallery, '/gallery')],
        ),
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
      bottomNavigationBar: NeonTabBar(
        selectedIndex: shell.currentIndex,
        onSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home),
            label: l.dashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center),
            label: l.log,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart),
            label: l.stats,
          ),
          NavigationDestination(
            icon: const Icon(Icons.emoji_events),
            label: l.rankings,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: l.character,
          ),
        ],
      ),
    );
  }
}
