import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/shared/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart';

// Titles and labels are hardcoded English until #4 (localization).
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
        builder: (_, _) => const PlaceholderScreen(
          title: 'Welcome',
          links: [('Next', '/welcome/language')],
        ),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => const PlaceholderScreen(
              title: 'Language',
              links: [('Next', '/welcome/language/profile')],
            ),
            routes: [
              GoRoute(
                path: 'profile',
                builder: (_, _) => PlaceholderScreen(
                  title: 'Profile setup',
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
            const PlaceholderScreen(
              title: 'Dashboard',
              links: [
                ('Settings', '/settings'),
                ('AI coach', '/ai-coach'),
                ('Stat: strength', '/stat/strength'),
                ('Add workout', '/add-workout'),
              ],
            ),
          ),
          _branch(
            '/log',
            const PlaceholderScreen(
              title: 'Log',
              links: [('Add workout', '/add-workout')],
            ),
          ),
          _branch(
            '/stats',
            const PlaceholderScreen(
              title: 'Stats: overall',
              links: [
                ('Records', '/records'),
                ('Muscle map', '/muscle-map'),
                ('Stat: endurance', '/stat/endurance'),
              ],
            ),
          ),
          _branch('/rankings', const PlaceholderScreen(title: 'Rankings')),
          _branch(
            '/character',
            const PlaceholderScreen(
              title: 'Character',
              links: [('Medal shop', '/medal-shop')],
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/add-workout',
        builder: (_, _) => const PlaceholderScreen(
          title: 'Add workout',
          links: [('Workout summary', '/workout-summary')],
        ),
      ),
      GoRoute(
        path: '/workout-summary',
        builder: (_, _) => const PlaceholderScreen(title: 'Workout summary'),
      ),
      GoRoute(
        path: '/stat/:statKey',
        builder: (_, state) => PlaceholderScreen(
          title: 'Stat: ${state.pathParameters['statKey']}',
          links: const [('Records', '/records'), ('Muscle map', '/muscle-map')],
        ),
      ),
      GoRoute(
        path: '/records',
        builder: (_, _) => const PlaceholderScreen(title: 'Records'),
      ),
      GoRoute(
        path: '/muscle-map',
        builder: (_, _) => const PlaceholderScreen(title: 'Muscle map'),
      ),
      GoRoute(
        path: '/medal-shop',
        builder: (_, _) => const PlaceholderScreen(title: 'Medal shop'),
      ),
      GoRoute(
        path: '/ai-coach',
        builder: (_, _) => const PlaceholderScreen(title: 'AI coach'),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const PlaceholderScreen(title: 'Settings'),
      ),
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
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.speed), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Log'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Stats'),
          NavigationDestination(
            icon: Icon(Icons.emoji_events),
            label: 'Rankings',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_circle),
            label: 'Character',
          ),
        ],
      ),
    );
  }
}
