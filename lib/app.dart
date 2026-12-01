import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_spacing.dart';
import 'core/router/app_router.dart';
import 'core/services/fcm_service.dart';
import 'core/services/notification_service.dart';
import 'features/notifications/presentation/notification_inbox_controller.dart';
import 'shared/widgets/app_snackbar.dart';
import 'shared/widgets/foreground_notification_banner.dart';

class YukDietApp extends ConsumerStatefulWidget {
  const YukDietApp({super.key});

  @override
  ConsumerState<YukDietApp> createState() => _YukDietAppState();
}

class _YukDietAppState extends ConsumerState<YukDietApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrapServices);
  }

  Future<void> _bootstrapServices() async {
    final notifications = ref.read(notificationServiceProvider);
    notifications.attachInboxHandler(({
      required title,
      required body,
      required route,
      required source,
      bool showBanner = true,
    }) {
      if (!mounted) return;
      ref
          .read(notificationInboxControllerProvider.notifier)
          .pushIncoming(
            title: title,
            body: body,
            route: route,
            source: source,
            showBanner: showBanner,
          );
    });
    await notifications.initialize();
    notifications.attachRouteHandler((route) {
      if (!mounted) return;
      ref.read(appRouterProvider).push(route);
    });
    await ref.read(fcmServiceProvider).initializeSafely();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'yukDiet',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: AppSnackbar.messengerKey,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            ?child,
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ForegroundNotificationBanner(),
            ),
          ],
        );
      },
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          error: AppColors.danger,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? AppColors.onPrimary
                : AppColors.surface;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.outline;
          }),
        ),
      ),
    );
  }
}
