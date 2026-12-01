import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../domain/auth_user.dart';
import 'auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _minHoldTimer;
  Timer? _dotTimer;
  bool _minHoldElapsed = false;
  bool _disableAnimations = false;
  bool _navigated = false;
  int _activeDot = 0;

  @override
  void initState() {
    super.initState();
    _minHoldTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      _minHoldElapsed = true;
      _tryNavigate(ref.read(authControllerProvider));
    });
    _dotTimer = Timer.periodic(const Duration(milliseconds: 350), (_) {
      if (!mounted || _disableAnimations) return;
      setState(() => _activeDot = (_activeDot + 1) % 3);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _minHoldTimer?.cancel();
    _dotTimer?.cancel();
    super.dispose();
  }

  void _tryNavigate(AsyncValue<AuthUser?> authAsync) {
    if (!mounted || _navigated || !_minHoldElapsed || authAsync.isLoading) {
      return;
    }
    _navigated = true;
    final user = authAsync.valueOrNull;
    if (user == null) {
      context.go('/auth/login');
    } else if (!user.hasProfile) {
      context.go('/onboarding/profile');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthUser?>>(authControllerProvider, (_, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryNavigate(next);
      });
    });

    final authAsync = ref.watch(authControllerProvider);
    if (_minHoldElapsed && !authAsync.isLoading && !_navigated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryNavigate(ref.read(authControllerProvider));
      });
    }

    return Scaffold(
      backgroundColor: AppColors.primarySoft,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                Image.asset(
                  'assets/images/logo.png',
                  width: 220,
                  fit: BoxFit.contain,
                ),
                const Spacer(flex: 2),
                Text(
                  'Catat makan dalam hitungan detik',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleSm(color: AppColors.onPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'AI Nutritionist & Pengingat Offline-First',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySm(
                    color: AppColors.onPrimary.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    final active = index == _activeDot;
                    return AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active ? AppColors.onPrimary : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    );
                  }),
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
