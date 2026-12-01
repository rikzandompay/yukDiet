import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/medical_disclaimer_box.dart';
import 'onboarding_controller.dart';

class TargetSummaryScreen extends ConsumerWidget {
  const TargetSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(onboardingControllerProvider).result;
    if (result == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/onboarding/profile'),
            child: const Text('Isi Profil Terlebih Dahulu'),
          ),
        ),
      );
    }

    final t = result.target;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target harianmu siap',
                      style: AppTextStyles.titleLg(),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Dihitung memakai rumus Mifflin-St Jeor dengan defisit aman 500 kkal/hari.',
                      style: AppTextStyles.bodyMd(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppCard(
                      color: AppColors.primaryTint,
                      borderColor: AppColors.primary,
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Kalori Harian',
                            style: AppTextStyles.label(
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppFormatters.kcal(t.targetCalories),
                            style: AppTextStyles.displayLg(
                              color: AppColors.onPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: _StatChip(
                                  label: 'BMR',
                                  value: AppFormatters.kcal(t.bmr),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _StatChip(
                                  label: 'TDEE',
                                  value: AppFormatters.kcal(t.tdee),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (result.hitSafeMinimum) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warningBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Text(
                          'Batas kalori aman diaktifkan agar kebutuhan energi dasarmu tetap terpenuhi.',
                          style: AppTextStyles.bodySm(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Pembagian Makro & Air',
                      style: AppTextStyles.titleSm(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _MacroSummaryTile(
                            label: 'Karbo (40%)',
                            value: '${AppFormatters.integer(t.targetCarbsG)} g',
                            tint: AppColors.carbsTint,
                            accent: AppColors.carbs,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _MacroSummaryTile(
                            label: 'Protein (30%)',
                            value:
                                '${AppFormatters.integer(t.targetProteinG)} g',
                            tint: AppColors.proteinTint,
                            accent: AppColors.protein,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _MacroSummaryTile(
                            label: 'Lemak (30%)',
                            value: '${AppFormatters.integer(t.targetFatG)} g',
                            tint: AppColors.fatTint,
                            accent: AppColors.fat,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _MacroSummaryTile(
                            label: 'Target Air',
                            value: AppFormatters.ml(t.targetWaterMl),
                            tint: AppColors.waterTint,
                            accent: AppColors.water,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const MedicalDisclaimerBox(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.sm,
                AppSpacing.xxl,
                AppSpacing.xl,
              ),
              child: FilledButton(
                onPressed: () => context.go('/onboarding/notifications'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Atur Pengingat',
                  style: AppTextStyles.titleSm(color: AppColors.onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label()),
          const SizedBox(height: 2),
          Text(value, style: AppTextStyles.titleSm()),
        ],
      ),
    );
  }
}

class _MacroSummaryTile extends StatelessWidget {
  const _MacroSummaryTile({
    required this.label,
    required this.value,
    required this.tint,
    required this.accent,
  });

  final String label;
  final String value;
  final Color tint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label(color: accent)),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTextStyles.titleMd()),
        ],
      ),
    );
  }
}
