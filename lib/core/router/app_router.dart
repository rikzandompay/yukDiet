import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/food_logging/presentation/food_preview_screen.dart';
import '../../features/food_logging/presentation/log_food_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/presentation/notification_permission_screen.dart';
import '../../features/onboarding/presentation/profile_stepper_screen.dart';
import '../../features/onboarding/presentation/target_summary_screen.dart';
import '../../features/settings/presentation/notification_prefs_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/water_tracker/presentation/water_screen.dart';
import '../../features/weight_progress/presentation/weight_screen.dart';
import '../../features/workouts/presentation/workout_screen.dart';
import '../network/api_client.dart';

final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final navigatorKey = ref.watch(rootNavigatorKeyProvider);
  final refreshNotifier = ValueNotifier<int>(0);
  ref.onDispose(refreshNotifier.dispose);

  ref.listen(authControllerProvider, (_, _) {
    refreshNotifier.value++;
  });
  ref.listen(unauthorizedSignalProvider, (prev, next) {
    if (prev != next) {
      ref.read(authControllerProvider.notifier).handleUnauthorized();
    }
  });

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;

      final authAsync = ref.read(authControllerProvider);
      if (authAsync.isLoading) return null;

      final user = authAsync.valueOrNull;
      if (user == null) {
        return loc == '/auth/login' ? null : '/auth/login';
      }

      if (!user.hasProfile && !loc.startsWith('/onboarding')) {
        return '/onboarding/profile';
      }

      if (loc == '/auth/login') {
        return user.hasProfile ? '/home' : '/onboarding/profile';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding/profile',
        builder: (context, state) => const ProfileStepperScreen(),
      ),
      GoRoute(
        path: '/onboarding/target',
        builder: (context, state) => const TargetSummaryScreen(),
      ),
      GoRoute(
        path: '/onboarding/notifications',
        builder: (context, state) => const NotificationPermissionScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/log-food',
        builder: (context, state) =>
            LogFoodScreen(initialMeal: state.uri.queryParameters['meal']),
      ),
      GoRoute(
        path: '/log-food/preview',
        builder: (context, state) => const FoodPreviewScreen(),
      ),
      GoRoute(path: '/water', builder: (context, state) => const WaterScreen()),
      GoRoute(
        path: '/progress',
        builder: (context, state) => const WeightScreen(),
      ),
      GoRoute(
        path: '/progress/add-weight',
        builder: (context, state) => const WeightScreen(openAddOnStart: true),
      ),
      GoRoute(
        path: '/workouts',
        builder: (context, state) => const WorkoutScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/notifications',
        builder: (context, state) => const NotificationPrefsScreen(),
      ),
    ],
  );
});
