import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/onboarding/screens/goals_screen.dart';
import '../../features/onboarding/screens/focus_time_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/progress/screens/progress_screen.dart';
import '../../features/decisions/screens/decisions_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/splash/splash_screen.dart';

// ---------------------------------------------------------------------------
// Route names
// ---------------------------------------------------------------------------

abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String goals = '/onboarding/goals';
  static const String focusTime = '/onboarding/focus-time';

  static const String home = '/home';
  static const String progress = '/progress';
  static const String decisions = '/decisions';
  static const String settings = '/settings';
}

// ---------------------------------------------------------------------------
// Transition helper
// ---------------------------------------------------------------------------

CustomTransitionPage<void> _fadeSlideTransition({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final slide = Tween<Offset>(
        begin: const Offset(0, 0.04),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Router provider
// ---------------------------------------------------------------------------

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const SplashScreen()),
      ),

      // ── Onboarding ──────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const OnboardingScreen()),
        routes: [
          GoRoute(
            path: 'goals',
            name: 'goals',
            pageBuilder: (c, s) => _fadeSlideTransition(
                context: c, state: s, child: const GoalsScreen()),
          ),
          GoRoute(
            path: 'focus-time',
            name: 'focusTime',
            pageBuilder: (c, s) => _fadeSlideTransition(
                context: c, state: s, child: const FocusTimeScreen()),
          ),
        ],
      ),

      // ── Main app ────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const HomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.progress,
        name: 'progress',
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const ProgressScreen()),
      ),
      GoRoute(
        path: AppRoutes.decisions,
        name: 'decisions',
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const DecisionsScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (c, s) => _fadeSlideTransition(
            context: c, state: s, child: const SettingsScreen()),
      ),
    ],
  );
});
