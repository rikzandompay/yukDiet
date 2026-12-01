import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../../shared/widgets/medical_disclaimer_box.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../dashboard/presentation/dashboard_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Pengingat lokal akan dihentikan sementara sampai kamu masuk kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/auth/login');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summary = ref.watch(dashboardControllerProvider).valueOrNull;
    final profile = summary?.profile;
    final target = summary?.target;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxxxl,
          ),
          children: [
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  semanticLabel: 'Kembali',
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/home'),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('Pengaturan', style: AppTextStyles.titleLg()),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primaryTint,
                    backgroundImage:
                        (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
                        ? NetworkImage(user.avatarUrl!)
                        : null,
                    child: (user?.avatarUrl == null || user!.avatarUrl!.isEmpty)
                        ? Text(
                            (user?.displayName ?? 'Y')
                                .substring(0, 1)
                                .toUpperCase(),
                            style: AppTextStyles.titleMd(
                              color: AppColors.primaryDeep,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.fullName ??
                              user?.displayName ??
                              'Pengguna Google',
                          style: AppTextStyles.titleSm(),
                        ),
                        Text(user?.email ?? '', style: AppTextStyles.bodySm()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (target != null && profile != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Target Harian Aktif', style: AppTextStyles.titleSm()),
                    const SizedBox(height: AppSpacing.sm),
                    _InfoRow(
                      label: 'Kalori Target',
                      value: AppFormatters.kcal(target.targetCalories),
                    ),
                    _InfoRow(
                      label: 'BMR / TDEE',
                      value:
                          '${AppFormatters.kcal(target.bmr)} / ${AppFormatters.kcal(target.tdee)}',
                    ),
                    _InfoRow(
                      label: 'Aktivitas',
                      value: profile.activityLevel.labelId,
                    ),
                    _InfoRow(
                      label: 'Target Air',
                      value: AppFormatters.ml(target.targetWaterMl),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              onTap: () => context.push('/settings/notifications'),
              child: Row(
                children: [
                  const IconBadge(
                    icon: Icons.notifications_active_outlined,
                    backgroundColor: AppColors.primaryTint,
                    foregroundColor: AppColors.primaryDeep,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengaturan Notifikasi',
                          style: AppTextStyles.titleSm(),
                        ),
                        Text(
                          'Jadwal makan, air, olahraga, dan jam tenang.',
                          style: AppTextStyles.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () => context.push('/onboarding/profile'),
              child: Row(
                children: [
                  const IconBadge(
                    icon: Icons.tune_rounded,
                    backgroundColor: AppColors.carbsTint,
                    foregroundColor: AppColors.carbs,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ubah Profil & Aktivitas',
                          style: AppTextStyles.titleSm(),
                        ),
                        Text(
                          'Hitung ulang BMR, TDEE, dan target makromu.',
                          style: AppTextStyles.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const MedicalDisclaimerBox(),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context, ref),
              icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
              label: Text(
                'Keluar dari Google',
                style: AppTextStyles.titleSm(color: AppColors.danger),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(
                  color: AppColors.danger.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(label, style: AppTextStyles.bodySm()),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.titleSm(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
