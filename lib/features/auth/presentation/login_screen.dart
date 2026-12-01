import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../shared/widgets/app_card.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _submitting = false;
  String? _errorMessage;

  Future<void> _handleGoogleSignIn() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final user = await ref
          .read(authControllerProvider.notifier)
          .signInWithGoogle();
      if (!mounted) return;
      context.go(user.hasProfile ? '/home' : '/onboarding/profile');
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Tidak dapat masuk saat ini. Coba beberapa saat lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.outline),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Masuk ke yukDiet', style: AppTextStyles.displayMd()),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Satu akun Google untuk menyimpan progres kalori, hidrasi, berat badan, dan jadwal pengingatmu.',
                style: AppTextStyles.bodyMd(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppCard(
                color: AppColors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BenefitRow(
                      icon: Icons.bolt_rounded,
                      text: 'Catat makanan Bahasa Indonesia lewat AI.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _BenefitRow(
                      icon: Icons.calculate_outlined,
                      text: 'Target defisit kalori aman berbasis BMR & TDEE.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _BenefitRow(
                      icon: Icons.notifications_active_outlined,
                      text: 'Pengingat offline-first sesuai jam tenangmu.',
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: AppTextStyles.bodySm(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: _submitting ? null : _handleGoogleSignIn,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'G',
                              style: AppTextStyles.titleSm(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Masuk dengan Google',
                            style: AppTextStyles.titleSm(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Kami hanya memakai nama, email, dan foto profil Google untuk akunmu.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySm(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: AppColors.primaryDeep, size: 18),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySm(color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
