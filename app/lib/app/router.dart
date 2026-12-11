import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/discover/presentation/discover_screen.dart';
import '../features/explore/presentation/explore_screen.dart';
import '../features/matches/presentation/matches_screen.dart';
import '../features/messages/presentation/messages_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import 'home_shell.dart';

abstract final class RomieRoutes {
  static const discover = '/discover';
  static const explore = '/explore';
  static const matches = '/matches';
  static const messages = '/messages';
  static const profile = '/profile';
}

/// Router principal. En la Fase 2 se añaden las rutas de auth/onboarding y un
/// `redirect` que obliga a completar el onboarding antes de entrar a los tabs.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RomieRoutes.discover,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RomieRoutes.discover,
                builder: (_, _) => const DiscoverScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RomieRoutes.explore,
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RomieRoutes.matches,
                builder: (_, _) => const MatchesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RomieRoutes.messages,
                builder: (_, _) => const MessagesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RomieRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
