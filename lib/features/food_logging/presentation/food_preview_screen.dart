import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/medical_disclaimer_box.dart';
import '../../../shared/widgets/quota_banner.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/food_models.dart';
import 'food_logging_controller.dart';

class FoodPreviewScreen extends ConsumerWidget {
  const FoodPreviewScreen({super.key});

  static const _portionPresets = [0.5, 1.0, 1.5, 2.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(foodLoggingControllerProvider);
    final notifier = ref.read(foodLoggingControllerProvider.notifier);
    final draft = state.draftResult;
    final summary = ref.watch(dashboardControllerProvider).valueOrNull;

    if (draft == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: EmptyStateCard(
            icon: Icons.restaurant_outlined,
            title: 'Belum ada hasil analisis',
            subtitle: 'Mulai dengan mencatat makanan di layar sebelumnya.',
            actionLabel: 'Catat Makanan',
            onAction: () => context.go('/log-food'),
          ),
        ),
      );
    }

    final existingCalories = summary?.consumedCalories ?? 0;
    final targetCalories = summary?.target.targetCalories ?? 2000;
    final projectedCalories = existingCalories + draft.totalCalories;
    final existingCarbs = summary?.consumedCarbsG ?? 0;
    final targetCarbs = summary?.target.targetCarbsG ?? 200;
    final projectedCarbs = existingCarbs + draft.totalCarbsG;
    final showQuotaWarning =
        draft.quotaWarning ||
        NutritionCalculator.shouldWarnQuota(
          consumedCalories: projectedCalories,
          targetCalories: targetCalories,
          consumedCarbsG: projectedCarbs,
          targetCarbsG: targetCarbs,
        );
    final progressRatio = targetCalories > 0
        ? (projectedCalories / targetCalories).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Kembali',
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Preview Hasil AI',
                      style: AppTextStyles.titleLg(),
                    ),
                  ),
                  if (draft.fromCache)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        'Instan',
                        style: AppTextStyles.label(
                          color: AppColors.primaryDeep,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (showQuotaWarning) ...[
                    QuotaBanner(
                      message: projectedCalories > targetCalories
                          ? 'Menu ini membuat total kalori harianmu menjadi ${AppFormatters.kcal(projectedCalories)} dari target ${AppFormatters.kcal(targetCalories)}.'
                          : 'Setelah menyimpan menu ini, kuota harianmu sudah mencapai 90% lebih.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Dampak ke Kuota Hari Ini',
                              style: AppTextStyles.label(),
                            ),
                            Text(
                              '${AppFormatters.kcal(projectedCalories)} / ${AppFormatters.kcal(targetCalories)}',
                              style: AppTextStyles.label(
                                color: projectedCalories > targetCalories
                                    ? AppColors.danger
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            value: progressRatio,
                            minHeight: 8,
                            backgroundColor: AppColors.surfaceMuted,
                            color: projectedCalories > targetCalories
                                ? AppColors.danger
                                : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          draft.adjustmentAdvice,
                          style: AppTextStyles.bodySm(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Rincian Item (${draft.items.length})',
                    style: AppTextStyles.titleSm(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (draft.items.isEmpty)
                    EmptyStateCard(
                      icon: Icons.remove_circle_outline_rounded,
                      title: 'Semua item dihapus',
                      subtitle:
                          'Kembali ke layar sebelumnya untuk analisis ulang.',
                      actionLabel: 'Kembali',
                      onAction: () => context.pop(),
                    )
                  else
                    ...List.generate(draft.items.length, (index) {
                      final item = draft.items[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Dismissible(
                          key: ValueKey('draft-$index-${item.name}'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) {
                            final removed = notifier.removeItemAt(index);
                            if (removed != null) {
                              AppSnackbar.show(
                                context,
                                '${removed.$2.name} dihapus.',
                                actionLabel: 'Urungkan',
                                onAction: () => notifier.restoreItem(
                                  removed.$1,
                                  removed.$2,
                                ),
                              );
                            }
                          },
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(
                              right: AppSpacing.lg,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.dangerBg,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                            ),
                          ),
                          child: _DraftItemCard(
                            item: item,
                            portionPresets: _portionPresets,
                            onPortionChanged: (mult) =>
                                notifier.setPortionMultiplier(index, mult),
                            onMethodChanged: (method) =>
                                notifier.setCookingMethod(index, method),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: AppSpacing.sm),
                  const MedicalDisclaimerBox(),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.outline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Estimasi', style: AppTextStyles.label()),
                          Text(
                            'K ${AppFormatters.grams(draft.totalCarbsG)}  P ${AppFormatters.grams(draft.totalProteinG)}  L ${AppFormatters.grams(draft.totalFatG)}',
                            style: AppTextStyles.bodySm(),
                          ),
                        ],
                      ),
                      Text(
                        AppFormatters.kcal(draft.totalCalories),
                        style: AppTextStyles.titleLg(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: (state.isSaving || draft.items.isEmpty)
                        ? null
                        : () async {
                            final ok = await notifier.saveDraft();
                            if (!context.mounted) return;
                            if (ok) {
                              AppSnackbar.show(
                                context,
                                'Catatan makanan berhasil disimpan.',
                              );
                              context.go('/home');
                            } else {
                              AppSnackbar.show(
                                context,
                                state.errorMessage ??
                                    'Gagal menyimpan catatan.',
                                isError: true,
                              );
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: const StadiumBorder(),
                    ),
                    child: state.isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Text(
                            'Simpan ke Catatan',
                            style: AppTextStyles.titleSm(
                              color: AppColors.onPrimary,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftItemCard extends StatelessWidget {
  const _DraftItemCard({
    required this.item,
    required this.portionPresets,
    required this.onPortionChanged,
    required this.onMethodChanged,
  });

  final FoodItemDraft item;
  final List<double> portionPresets;
  final ValueChanged<double> onPortionChanged;
  final ValueChanged<CookingMethod> onMethodChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: AppTextStyles.titleSm()),
                    Text(item.portionDesc, style: AppTextStyles.bodySm()),
                  ],
                ),
              ),
              Text(
                AppFormatters.kcal(item.scaledCalories),
                style: AppTextStyles.titleSm(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'K ${AppFormatters.grams(item.scaledCarbsG)}  P ${AppFormatters.grams(item.scaledProteinG)}  L ${AppFormatters.grams(item.scaledFatG)}',
            style: AppTextStyles.bodySm(),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  children: portionPresets.map((preset) {
                    final selected =
                        (item.portionMultiplier - preset).abs() < 0.01;
                    return ChoiceChip(
                      label: Text('${AppFormatters.decimal(preset)}x'),
                      selected: selected,
                      onSelected: (_) => onPortionChanged(preset),
                      selectedColor: AppColors.primaryTint,
                      labelStyle: AppTextStyles.label(
                        color: AppColors.textPrimary,
                      ),
                    );
                  }).toList(),
                ),
              ),
              CircleIconButton(
                icon: Icons.remove_rounded,
                semanticLabel: 'Kurangi porsi ${item.name}',
                onPressed: item.portionMultiplier > 0.25
                    ? () => onPortionChanged(item.portionMultiplier - 0.25)
                    : null,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${AppFormatters.decimal(item.portionMultiplier)}x',
                style: AppTextStyles.titleSm(),
              ),
              const SizedBox(width: AppSpacing.xs),
              CircleIconButton(
                icon: Icons.add_rounded,
                semanticLabel: 'Tambah porsi ${item.name}',
                onPressed: item.portionMultiplier < 5.0
                    ? () => onPortionChanged(item.portionMultiplier + 0.25)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: CookingMethod.values.map((method) {
                final selected = item.selectedMethod == method;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(method.labelId),
                    selected: selected,
                    onSelected: (_) => onMethodChanged(method),
                    selectedColor: AppColors.primarySoft,
                    labelStyle: AppTextStyles.label(
                      color: AppColors.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
