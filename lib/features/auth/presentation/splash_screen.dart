import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../domain/auth_user.dart';
import 'auth_controller.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<AuthUser?>>(authControllerProvider, (prev, next) {
      if (next.isLoading) return;
      final user = next.valueOrNull;
      if (user == null) {
        context.go('/auth/login');
      } else if (!user.hasProfile) {
        context.go('/onboarding/profile');
      } else {
        context.go('/home');
      }
    });

    final authAsync = ref.watch(authControllerProvider);
    if (!authAsync.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final user = authAsync.valueOrNull;
        if (user == null) {
          context.go('/auth/login');
        } else if (!user.hasProfile) {
          context.go('/onboarding/profile');
        } else {
          context.go('/home');
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.primarySoft,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: AppColors.outline),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('yukDiet', style: AppTextStyles.displayMd()),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Catat makan dalam hitungan detik.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMd(color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
